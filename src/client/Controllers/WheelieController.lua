--[[
	WheelieController: a barra de equilíbrio do grau (GDD 3.1).

	Modelo de "pêndulo invertido" arcade, de 0 (roda no chão) a 1 (cai pra trás):
	  - segurar o botão dá força para cima, soltar puxa para baixo;
	  - passando do BalancePoint a moto quer continuar subindo (tem que dosar);
	  - chegou em CrashAt = queda + ragdoll + perde o combo;
	  - voltou ao chão sozinho = grau limpo, o servidor paga o combo.
	Pass "Grau Fácil" reduz a instabilidade e aumenta o amortecimento.

	Controles: botão GRAU na tela (celular), Shift/E (PC), X/R1 (controle).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Remotes = require(Shared.Remotes)

local ClientState = require(script.Parent.Parent.ClientState)

local W = Economy.Wheelie
local player = Players.LocalPlayer

local KEYS = { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.E }
local PAD_BUTTONS = { Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonR1 }

local WheelieController = {}

-- Lê o estado real das teclas a cada frame (não depende de eventos que podem se perder)
local function inputHeld()
	if UserInputService:GetFocusedTextBox() then
		return false -- digitando no chat
	end
	for _, key in ipairs(KEYS) do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	for _, pad in ipairs(UserInputService:GetConnectedGamepads()) do
		for _, button in ipairs(PAD_BUTTONS) do
			if UserInputService:IsGamepadButtonDown(pad, button) then
				return true
			end
		end
	end
	return false
end

local velocity = 0
local sendTimer = 0
local lastSentZone = 0
local SEND_INTERVAL = 0.2

local function zoneFor(angle)
	if angle < W.GreenStart then
		return 0
	elseif angle < W.RedStart then
		return 1
	end
	return 2
end

local function send(zone, angle)
	Remotes.WheelieUpdate:FireServer(zone, angle)
	lastSentZone = zone
	sendTimer = 0
end

local function reset()
	ClientState.Angle = 0
	ClientState.Zone = 0
	velocity = 0
end

local function crash()
	reset()
	ClientState.Locked = true
	Remotes.WheelieCrash:FireServer()
	lastSentZone = 0
	-- segurança: destrava mesmo se o servidor não mandar o "levantar"
	task.delay(Economy.RagdollTime + 1.5, function()
		ClientState.Locked = false
	end)
end

local function step(dt)
	if not ClientState.Riding or ClientState.Locked then
		if ClientState.Angle > 0 or lastSentZone ~= 0 then
			reset()
			send(0, 0)
		end
		return
	end

	local held = ClientState.GrauButtonHeld or inputHeld()
	local cfg = ClientState.Config
	local stability = cfg and cfg.Stability or 1
	local autoBalance = player:GetAttribute("Pass_AutoBalance") == true
	local instabilityScale = autoBalance and W.AutoBalanceInstabilityScale or 1
	local damping = W.Damping + (autoBalance and W.AutoBalanceDampingBonus or 0)
	local fastEnough = math.abs(ClientState.Speed) >= W.MinSpeed

	local angle = ClientState.Angle
	local accel = 0
	if held and fastEnough then
		accel = W.Lift
	elseif angle > 0 then
		accel = -W.Drop
	end
	-- Acima do ponto de equilíbrio a moto quer continuar subindo (tem que dosar).
	-- Mesmo modelo de tools/sim-grau.js: se mudar aqui, mude lá.
	if angle > W.BalancePoint then
		accel = accel + (angle - W.BalancePoint) * W.Instability * instabilityScale / stability
	end
	-- devagar demais a moto desce sozinha
	if not fastEnough and angle > 0 then
		accel = accel - W.Drop
	end

	velocity = velocity + accel * dt
	velocity = velocity * math.max(0, 1 - damping * dt)
	angle = angle + velocity * dt

	if angle >= W.CrashAt then
		crash()
		return
	end
	if angle <= 0 then
		angle = 0
		velocity = math.max(velocity, 0)
	end

	ClientState.Angle = angle
	local zone = zoneFor(angle)
	ClientState.Zone = zone

	sendTimer = sendTimer + dt
	if zone ~= lastSentZone or (zone > 0 and sendTimer >= SEND_INTERVAL) then
		send(zone, angle)
	end
end

function WheelieController.Start()
	RunService.Heartbeat:Connect(step)

	Remotes.WheelieStatus.OnClientEvent:Connect(function(pending, multiplier)
		ClientState.Pending = pending or 0
		ClientState.Multiplier = multiplier or 1
	end)
	Remotes.WheelieResult.OnClientEvent:Connect(function()
		ClientState.Pending = 0
		ClientState.Multiplier = 1
	end)
end

return WheelieController
