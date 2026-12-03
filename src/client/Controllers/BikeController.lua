--[[
	BikeController: pilotagem arcade no cliente (o piloto é dono da rede).

	Entrada vem do próprio VehicleSeat: o PlayerModule do Roblox já converte
	teclado (WASD), analógico do celular e gamepad em ThrottleFloat/SteerFloat.

	Também aplica o ângulo do grau (visual) de TODAS as motos:
	  - a própria: ângulo local, sem atraso
	  - as dos outros: atributo "Pitch" replicado pelo servidor, suavizado
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bikes = require(Shared.Config.Bikes)
local Economy = require(Shared.Config.Economy)

local ClientState = require(script.Parent.Parent.ClientState)

local player = Players.LocalPlayer
local MAX_PITCH = math.rad(Economy.Wheelie.MaxPitchDegrees)

local BikeController = {}

local yaw = 0
local driveConn = nil
local visualPitch = {} -- [Model] = ângulo suavizado
local wheelWelds = {} -- [Model] = { Weld } (rodas que giram, de BikeArt)
local wheelSpin = {} -- [Model] = ângulo acumulado das rodas
local wheelScan = {} -- [Model] = os.clock() da última busca

-- Gira as rodas de acordo com a velocidade (só visual)
local function spinWheels(model, chassis, dt)
	local welds = wheelWelds[model]
	if not welds or (#welds == 0 and os.clock() - (wheelScan[model] or 0) > 2) then
		welds = {}
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Weld") and d.Name == "SpinWeld" then
				table.insert(welds, d)
			end
		end
		wheelWelds[model] = welds
		wheelScan[model] = os.clock()
	end
	if #welds == 0 then
		return
	end
	local speed
	if model == ClientState.Bike then
		speed = ClientState.Speed
	else
		speed = chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector)
	end
	local radius = welds[1]:GetAttribute("Radius") or 1.1
	local angle = ((wheelSpin[model] or 0) - speed / radius * dt) % (math.pi * 2)
	wheelSpin[model] = angle
	local spin = CFrame.Angles(angle, 0, 0)
	for _, weld in ipairs(welds) do
		local base = weld:GetAttribute("BaseC0")
		if base then
			weld.C0 = base * spin
		end
	end
end

local function stopDriving()
	if driveConn then
		driveConn:Disconnect()
		driveConn = nil
	end
	ClientState.Riding = false
	ClientState.Bike = nil
	ClientState.Seat = nil
	ClientState.Config = nil
	ClientState.Speed = 0
	ClientState.Steer = 0
end

local function startDriving(model, seat)
	local chassis = model.PrimaryPart
	local drive = chassis and chassis:FindFirstChild("Drive")
	local upright = chassis and chassis:FindFirstChild("Upright")
	local cfg = Bikes.Get(model:GetAttribute("BikeId"))
	if not drive or not upright or not cfg then
		return
	end

	ClientState.Riding = true
	ClientState.Bike = model
	ClientState.Seat = seat
	ClientState.BikeId = model:GetAttribute("BikeId")
	ClientState.Config = cfg
	ClientState.Speed = 0

	local _, y = chassis.CFrame:ToEulerAnglesYXZ()
	yaw = y

	-- Por padrão a câmera segue o VehicleSeat, que empina junto no grau e
	-- joga a visão para o céu. Seguindo o Humanoid ela fica estável.
	task.delay(0.1, function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and ClientState.Seat == seat then
			workspace.CurrentCamera.CameraSubject = humanoid
		end
	end)

	driveConn = RunService.Heartbeat:Connect(function(dt)
		if not chassis.Parent then
			stopDriving()
			return
		end
		local throttle = seat.ThrottleFloat
		local steer = seat.SteerFloat
		if ClientState.Locked then
			throttle, steer = 0, 0
		end

		-- velocidade alvo; no grau a moto puxa um pouco mais
		local wheelieBoost = ClientState.Zone > 0 and 1.08 or 1
		local target = throttle * cfg.MaxSpeed * wheelieBoost
		if throttle < 0 then
			target = throttle * cfg.MaxSpeed * 0.35 -- ré lenta
		end
		local speed = ClientState.Speed
		local rate = cfg.Acceleration
		if (target < speed and speed > 0) or (target > speed and speed < 0) then
			rate = rate * 2.2 -- freio mais forte que aceleração
		end
		if math.abs(target - speed) <= rate * dt then
			speed = target
		else
			speed = speed + math.sign(target - speed) * rate * dt
		end
		ClientState.Speed = speed
		ClientState.Steer = steer

		-- curva: mais lenta parada, invertida na ré
		local grip = math.clamp(math.abs(speed) / 12, 0, 1)
		yaw = yaw - steer * cfg.TurnSpeed * grip * math.sign(speed) * dt

		local heading = CFrame.fromEulerAnglesYXZ(0, yaw, 0)
		upright.CFrame = heading
		local forward = heading.LookVector * speed
		drive.PlaneVelocity = Vector2.new(forward.X, forward.Z)
	end)
end

local function onSeated(active, seatPart)
	stopDriving()
	if not active or not seatPart or seatPart.Name ~= "DriverSeat" then
		return
	end
	local model = seatPart.Parent
	while model and model ~= workspace and model:GetAttribute("OwnerUserId") == nil do
		model = model.Parent
	end
	if model and model ~= workspace and model:GetAttribute("OwnerUserId") == player.UserId then
		startDriving(model, seatPart)
	end
end

local function hookCharacter(character)
	stopDriving()
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Seated:Connect(onSeated)
end

local function updateVisuals(dt)
	local folder = workspace:FindFirstChild("Bikes")
	if not folder then
		return
	end
	for _, model in ipairs(folder:GetChildren()) do
		local chassis = model.PrimaryPart
		local weld = chassis and chassis:FindFirstChild("PivotWeld")
		local pivot = model:FindFirstChild("Pivot")
		if weld and pivot then
			local baseC0 = pivot:GetAttribute("BaseC0") or weld.C0
			local angle, roll
			if model == ClientState.Bike then
				angle = ClientState.Angle
				roll = -ClientState.Steer * 0.25 * math.clamp(math.abs(ClientState.Speed) / 20, 0, 1)
			else
				local current = visualPitch[model] or 0
				local target = model:GetAttribute("Pitch") or 0
				angle = current + (target - current) * math.min(1, dt * 10)
				roll = 0
			end
			visualPitch[model] = angle
			weld.C0 = baseC0 * CFrame.Angles(angle * MAX_PITCH, 0, roll)
		end
		if chassis then
			spinWheels(model, chassis, dt)
		end
	end
	for model in pairs(visualPitch) do
		if not model.Parent then
			visualPitch[model] = nil
		end
	end
	for model in pairs(wheelWelds) do
		if not model.Parent then
			wheelWelds[model] = nil
			wheelSpin[model] = nil
			wheelScan[model] = nil
		end
	end
end

function BikeController.Start()
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
	player.CharacterAdded:Connect(hookCharacter)
	RunService.RenderStepped:Connect(updateVisuals)
end

return BikeController
