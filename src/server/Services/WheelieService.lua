--[[
	WheelieService: o DINHEIRO do grau é calculado aqui, no servidor (GDD 3.1).

	O cliente simula o equilíbrio e avisa ~5x/s em qual zona está:
	  0 = fora do grau, 1 = zona verde, 2 = zona vermelha (bônus)
	O servidor:
	  - só conta se o jogador está na PRÓPRIA moto e acima da velocidade mínima;
	  - mede o tempo com o próprio relógio (o cliente não informa duração);
	  - acumula o combo em "pending" e só paga quando o grau termina limpo;
	  - na queda zera o combo e derruba o jogador em ragdoll.
	Pior caso de um exploiter: ficar sempre na zona vermelha = teto de ganho/s.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Bikes = require(Shared.Config.Bikes)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local BikeService = require(script.Parent.BikeService)
local MonetizationService = require(script.Parent.MonetizationService)
local Ragdoll = require(script.Parent.Ragdoll)

local W = Economy.Wheelie

local WheelieService = {}

local state = {} -- [player] = { zone, last, combo, pending }

local function getState(player)
	local s = state[player]
	if not s then
		s = { zone = 0, last = os.clock(), combo = 0, pending = 0 }
		state[player] = s
	end
	return s
end

local function setFire(player, on)
	local model = BikeService.Get(player)
	if not model or not model:GetAttribute("HasFire") then
		return
	end
	local fire = model:FindFirstChild("ExhaustFire", true)
	if fire then
		fire.Enabled = on
	end
end

local function currentMultiplier(player, s, zone)
	local model = BikeService.Get(player)
	local cfg = model and Bikes.Get(model:GetAttribute("BikeId"))
	local bikeMult = cfg and cfg.WheelieMult or 1
	local zoneMult = W.ZoneMultiplier[zone] or 0
	local combo = math.min(1 + s.combo * W.ComboGrowth, W.ComboMax)
	return bikeMult * zoneMult * combo * MonetizationService.CashMultiplier(player)
end

-- Paga o tempo desde a última atualização usando a zona ANTERIOR
local function accrue(player, s)
	local now = os.clock()
	local dt = math.clamp(now - s.last, 0, 0.5)
	s.last = now
	if s.zone > 0 and dt > 0 then
		s.combo = s.combo + dt
		s.pending = s.pending + W.BaseRate * currentMultiplier(player, s, s.zone) * dt
	end
end

local function bank(player, s)
	if s.pending > 0 then
		local amount = math.floor(s.pending)
		DataService.AddCash(player, amount)
		local data = DataService.Get(player)
		if data and s.combo > data.BestWheelie then
			data.BestWheelie = s.combo
			DataService.Refresh(player)
		end
		Remotes.WheelieResult:FireClient(player, { banked = amount, seconds = s.combo })
	end
	s.pending = 0
	s.combo = 0
end

local function isValidRider(player)
	if not BikeService.IsRiding(player) then
		return false
	end
	local model = BikeService.Get(player)
	local chassis = model and model.PrimaryPart
	if not chassis then
		return false
	end
	local v = chassis.AssemblyLinearVelocity
	local horizontal = Vector3.new(v.X, 0, v.Z).Magnitude
	return horizontal >= W.MinSpeed * 0.7
end

local function onUpdate(player, zone, angle)
	if type(zone) ~= "number" or type(angle) ~= "number" or angle ~= angle then
		return
	end
	zone = math.floor(zone)
	if zone < 0 or zone > 2 then
		return
	end
	angle = math.clamp(angle, 0, 1)

	local s = getState(player)
	accrue(player, s)

	if zone > 0 and not isValidRider(player) then
		zone = 0
	end

	local model = BikeService.Get(player)
	if model then
		model:SetAttribute("Pitch", angle)
	end
	setFire(player, zone == 2)

	if zone == 0 then
		if s.zone > 0 then
			bank(player, s)
		end
	else
		Remotes.WheelieStatus:FireClient(player, math.floor(s.pending), currentMultiplier(player, s, zone))
	end
	s.zone = zone
end

local function onCrash(player)
	local s = getState(player)
	if s.crashing then
		return
	end
	s.crashing = true
	local lost = math.floor(s.pending)
	s.pending = 0
	s.combo = 0
	s.zone = 0
	setFire(player, false)
	Remotes.WheelieResult:FireClient(player, { crashed = true, lost = lost })

	local character = player.Character
	local model = BikeService.Get(player)
	local velocity = Vector3.new()
	if model and model.PrimaryPart then
		velocity = model.PrimaryPart.AssemblyLinearVelocity
		model:SetAttribute("Pitch", 0)
	end
	BikeService.Eject(player)

	if character and Ragdoll.Enable(character) then
		local impulse = velocity * 0.6 + Vector3.new(0, 30, 0)
		Remotes.Ragdoll:FireClient(player, true, impulse)
		task.delay(Economy.RagdollTime, function()
			if character.Parent then
				Ragdoll.Disable(character)
				Remotes.Ragdoll:FireClient(player, false)
			end
			s.crashing = false
		end)
	else
		s.crashing = false
	end
end

function WheelieService.Init()
	Remotes.WheelieUpdate.OnServerEvent:Connect(onUpdate)
	Remotes.WheelieCrash.OnServerEvent:Connect(onCrash)
	Players.PlayerRemoving:Connect(function(player)
		state[player] = nil
	end)
end

return WheelieService
