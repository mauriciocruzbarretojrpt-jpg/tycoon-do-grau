--[[
	BikeService: cria e controla a posse das motos (GDD 3.1 - física ARCADE).

	Montagem da moto (sem física real de duas rodas):
	  Chassis   caixa invisível, sem colisão; raiz da montagem
	  WheelR/F  esferas invisíveis com colisão e atrito zero (deslizam em lombadas)
	  Drive     LinearVelocity no plano horizontal (gravidade continua agindo)
	  Upright   AlignOrientation: mantém a moto em pé e aponta a direção
	  Pivot     peça no eixo traseiro, presa por Weld "PivotWeld";
	            todo o visual + banco ficam presos no Pivot.
	            Empinar = girar PivotWeld.C0 (só visual, não mexe na física)

	O piloto é dono da rede (network owner) e controla tudo no cliente
	(BikeController). O ângulo do grau é replicado pelo atributo "Pitch".

	Arte: se existir ServerStorage.BikeModels.<BikeId> (Model cujo PrimaryPart
	fica no eixo traseiro, frente para -Z), ele substitui o visual placeholder.
	Se o modelo tiver um VehicleSeat chamado "DriverSeat", ele é usado.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bikes = require(Shared.Config.Bikes)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local TycoonService = require(script.Parent.TycoonService)

local BikeService = {}

local bikeOf = {} -- [player] = Model
local lastSpawn = {} -- [player] = os.clock()

local bikesFolder = workspace:FindFirstChild("Bikes")
if not bikesFolder then
	bikesFolder = Instance.new("Folder")
	bikesFolder.Name = "Bikes"
	bikesFolder.Parent = workspace
end

local function newPart(parent, props)
	local p = Instance.new(props.ClassName or "Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Anchored = false
	for k, v in pairs(props) do
		if k ~= "ClassName" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function weldTo(part0, part1)
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
end

-- Visual placeholder: offsets relativos ao Pivot (eixo traseiro), frente = -Z
local function buildPlaceholderVisual(visual, pivot, cfg, s)
	local pcf = pivot.CFrame
	local color = cfg.Color
	local metal = Color3.fromRGB(60, 60, 65)
	local function add(name, size, offset, partColor, material, shape)
		local p = newPart(visual, {
			Name = name,
			Size = size * s,
			CFrame = pcf * offset,
			Color = partColor,
			Material = material or Enum.Material.SmoothPlastic,
			Massless = true,
		})
		if shape then
			p.Shape = shape
		end
		weldTo(pivot, p)
		return p
	end
	add("RearWheel", Vector3.new(0.7, 2.2, 2.2), CFrame.new(0, 0, 0), Color3.fromRGB(20, 20, 20), Enum.Material.Fabric, Enum.PartType.Cylinder)
	add("FrontWheel", Vector3.new(0.6, 2.2, 2.2), CFrame.new(0, 0, -4.4 * s), Color3.fromRGB(20, 20, 20), Enum.Material.Fabric, Enum.PartType.Cylinder)
	add("Frame", Vector3.new(0.5, 0.5, 4.2), CFrame.new(0, 0.9 * s, -2.2 * s), metal, Enum.Material.Metal)
	add("Tank", Vector3.new(1.2, 0.9, 1.6), CFrame.new(0, 1.7 * s, -2.9 * s), color)
	add("Fork", Vector3.new(0.3, 2.4, 0.3), CFrame.new(0, 1.1 * s, -4.2 * s) * CFrame.Angles(math.rad(-15), 0, 0), metal, Enum.Material.Metal)
	add("Handlebar", Vector3.new(2.2, 0.25, 0.25), CFrame.new(0, 2.3 * s, -3.9 * s), metal, Enum.Material.Metal)
	add("Headlight", Vector3.new(0.7, 0.5, 0.3), CFrame.new(0, 1.9 * s, -4.5 * s), Color3.fromRGB(255, 250, 210), Enum.Material.Neon)
	add("Tail", Vector3.new(0.9, 0.5, 1.6), CFrame.new(0, 1.6 * s, -0.2 * s), color)
	add("Placa", Vector3.new(1, 0.6, 0.1), CFrame.new(0, 1.2 * s, 0.7 * s), Color3.fromRGB(240, 240, 240))
	local exhaust = add("Exhaust", Vector3.new(0.35, 0.35, 1.8), CFrame.new(0.6 * s, 0.6 * s, -0.5 * s), Color3.fromRGB(180, 180, 185), Enum.Material.Metal)
	local att = Instance.new("Attachment")
	att.Name = "ExhaustTip"
	att.Position = Vector3.new(0, 0, 0.9 * s)
	att.Parent = exhaust

	local seat = newPart(visual, {
		ClassName = "VehicleSeat",
		Name = "DriverSeat",
		Size = Vector3.new(1.2, 0.4, 2) * s,
		CFrame = pcf * CFrame.new(0, 1.7 * s, -1.4 * s),
		Color = Color3.fromRGB(30, 30, 30),
		Massless = true,
		CanCollide = false,
		MaxSpeed = 0,
		Torque = 0,
		TurnSpeed = 0,
		HeadsUpDisplay = false,
	})
	weldTo(pivot, seat)
	return seat
end

local function buildCustomVisual(visual, pivot, art)
	local clone = art:Clone()
	clone:PivotTo(pivot.CFrame)
	local seat
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.Massless = true
			weldTo(pivot, d)
			if d:IsA("VehicleSeat") and d.Name == "DriverSeat" then
				seat = d
			end
		end
	end
	clone.Parent = visual
	return seat
end

function BikeService.Build(player, bikeId, spawnCFrame)
	local cfg = Bikes.Get(bikeId)
	local s = cfg.Scale or 1
	local model = Instance.new("Model")
	model.Name = "Bike_" .. player.UserId
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("BikeId", bikeId)
	model:SetAttribute("Pitch", 0)

	local chassis = newPart(model, {
		Name = "Chassis",
		Size = Vector3.new(2, 1.5, 6) * s,
		CFrame = spawnCFrame,
		Transparency = 1,
		CanCollide = false,
		RootPriority = 10,
		CustomPhysicalProperties = PhysicalProperties.new(2, 0, 0, 100, 1),
	})
	model.PrimaryPart = chassis

	for _, info in ipairs({ { "WheelR", 2.2 * s }, { "WheelF", -2.2 * s } }) do
		local wheel = newPart(model, {
			Name = info[1],
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2.2, 2.2, 2.2) * s,
			CFrame = spawnCFrame * CFrame.new(0, -0.4 * s, info[2]),
			Transparency = 1,
			CanCollide = true,
			CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1),
		})
		weldTo(chassis, wheel)
	end

	local root = Instance.new("Attachment")
	root.Name = "Root"
	root.Parent = chassis

	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = root
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	drive.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	drive.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	drive.PlaneVelocity = Vector2.new(0, 0)
	drive.MaxForce = 60000
	drive.Parent = chassis

	local upright = Instance.new("AlignOrientation")
	upright.Name = "Upright"
	upright.Mode = Enum.OrientationAlignmentMode.OneAttachment
	upright.Attachment0 = root
	upright.MaxTorque = 1e7
	upright.Responsiveness = 40
	local _, yaw = spawnCFrame:ToEulerAnglesYXZ()
	upright.CFrame = CFrame.fromEulerAnglesYXZ(0, yaw, 0)
	upright.Parent = chassis

	local pivotOffset = CFrame.new(0, -0.4 * s, 2.2 * s)
	local pivot = newPart(model, {
		Name = "Pivot",
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = spawnCFrame * pivotOffset,
		Transparency = 1,
		Massless = true,
	})
	local pivotWeld = Instance.new("Weld")
	pivotWeld.Name = "PivotWeld"
	pivotWeld.Part0 = chassis
	pivotWeld.Part1 = pivot
	pivotWeld.C0 = pivotOffset
	pivotWeld.Parent = chassis
	pivot:SetAttribute("BaseC0", pivotOffset)

	local visual = Instance.new("Model")
	visual.Name = "Visual"
	visual.Parent = model

	local seat
	local artFolder = ServerStorage:FindFirstChild("BikeModels")
	local art = artFolder and artFolder:FindFirstChild(bikeId)
	if art and art:IsA("Model") then
		seat = buildCustomVisual(visual, pivot, art)
	end
	if not seat then
		if not art then
			seat = buildPlaceholderVisual(visual, pivot, cfg, s)
		else
			seat = newPart(visual, {
				ClassName = "VehicleSeat", Name = "DriverSeat",
				Size = Vector3.new(1.2, 0.4, 2) * s,
				CFrame = pivot.CFrame * CFrame.new(0, 1.7 * s, -1.4 * s),
				Transparency = 1, Massless = true, MaxSpeed = 0, Torque = 0, TurnSpeed = 0,
				HeadsUpDisplay = false,
			})
			weldTo(pivot, seat)
		end
	end

	-- Escapamento "Só o Cano" (fogo quando tem o pass; o cliente liga no grau)
	local tip = model:FindFirstChild("ExhaustTip", true)
	if tip then
		local fire = Instance.new("Fire")
		fire.Name = "ExhaustFire"
		fire.Enabled = false
		fire.Size = 2
		fire.Heat = 4
		fire.Parent = tip.Parent
	end

	model.Parent = bikesFolder
	return model, seat
end

local function onOccupantChanged(player, model, seat)
	local humanoid = seat.Occupant
	local chassis = model.PrimaryPart
	-- a moto pode estar sendo apagada (trocou de moto / saiu do jogo)
	if not chassis or not model.Parent or not chassis:FindFirstChild("Upright") then
		return
	end
	if humanoid then
		local rider = Players:GetPlayerFromCharacter(humanoid.Parent)
		if rider ~= player then
			-- só o dono pilota
			local weld = seat:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
			humanoid.Sit = false
			return
		end
		chassis:SetNetworkOwner(player)
	else
		-- estacionou: para a moto e mantém a direção atual
		local _, yaw = chassis.CFrame:ToEulerAnglesYXZ()
		chassis.Upright.CFrame = CFrame.fromEulerAnglesYXZ(0, yaw, 0)
		chassis.Drive.PlaneVelocity = Vector2.new(0, 0)
		model:SetAttribute("Pitch", 0)
		if chassis:CanSetNetworkOwnership() then
			chassis:SetNetworkOwner(nil)
		end
	end
end

function BikeService.Despawn(player)
	local model = bikeOf[player]
	if model then
		model:Destroy()
	end
	bikeOf[player] = nil
end

function BikeService.Spawn(player, bikeId)
	local data = DataService.Get(player)
	if not data or not Bikes.Get(bikeId) or not data.Bikes[bikeId] then
		return nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local spawnCFrame = TycoonService.GetBikeSpawn(player)
	if not spawnCFrame then
		return nil
	end

	BikeService.Despawn(player)
	data.EquippedBike = bikeId
	player:SetAttribute("EquippedBike", bikeId)

	local model, seat = BikeService.Build(player, bikeId, spawnCFrame)
	bikeOf[player] = model
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		onOccupantChanged(player, model, seat)
	end)
	if player:GetAttribute("Pass_ExhaustFire") then
		model:SetAttribute("HasFire", true)
	end

	-- Coloca o jogador direto na moto
	character:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
	task.wait(0.15)
	if seat.Parent and humanoid.Parent then
		seat:Sit(humanoid)
	end
	return model
end

function BikeService.Get(player)
	return bikeOf[player]
end

-- Retorna true se o jogador está sentado na própria moto
function BikeService.IsRiding(player)
	local model = bikeOf[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not model or not humanoid then
		return false
	end
	local seat = model:FindFirstChild("DriverSeat", true)
	return seat ~= nil and humanoid.SeatPart == seat
end

-- Tira o jogador da moto (usado na queda)
function BikeService.Eject(player)
	local model = bikeOf[player]
	local seat = model and model:FindFirstChild("DriverSeat", true)
	if seat then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
	end
end

function BikeService.Init()
	Remotes.SpawnBike.OnServerEvent:Connect(function(player, bikeId)
		if type(bikeId) ~= "string" then
			return
		end
		local now = os.clock()
		if lastSpawn[player] and now - lastSpawn[player] < 2 then
			return
		end
		lastSpawn[player] = now
		BikeService.Spawn(player, bikeId)
	end)

	Players.PlayerRemoving:Connect(function(player)
		BikeService.Despawn(player)
		lastSpawn[player] = nil
	end)
end

return BikeService
