--[[
	DataService: salvamento com DataStore (GDD 5 / MVP).

	- Carrega com retentativas. Se falhar, o jogador é expulso em vez de jogar
	  com dados zerados (evita sobrescrever o save bom dele).
	- Trava de sessão simples: se outro servidor salvou há menos de 2 min e
	  ainda segura a trava, espera e tenta de novo.
	- Autosave periódico + salvamento ao sair + BindToClose.
	- No Studio sem "Enable Studio Access to API Services", roda sem salvar.

	Dados públicos replicados por atributos no Player:
	  Cash (number), OwnedBikes ("A,B,C"), EquippedBike, BestWheelie
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Bikes = require(Shared.Config.Bikes)

local STORE_NAME = "TycoonDoGrau_v1"
local LOCK_TIMEOUT = 120
local MAX_RECEIPTS = 50

local DataService = {}

local profiles = {} -- [player] = { Data = {...}, CanSave = bool }
local loadedCallbacks = {}
local store = nil
local storeOk = pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local function template()
	local bikes = {}
	bikes[Bikes.Default] = true
	return {
		Version = 1,
		Cash = Economy.StartingCash,
		TotalEarned = 0,
		Items = {},
		Bikes = bikes,
		EquippedBike = Bikes.Default,
		BestWheelie = 0,
		Receipts = {}, -- PurchaseIds já processados (lista, mais novos no fim)
	}
end

local function reconcile(data)
	local base = template()
	for key, value in pairs(base) do
		if data[key] == nil then
			data[key] = value
		end
	end
	return data
end

local function retry(fn, attempts)
	local lastErr
	for i = 1, attempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		task.wait(math.min(2 ^ i, 8))
	end
	return false, lastErr
end

local function keyFor(player)
	return "Player_" .. player.UserId
end

local function publish(player, profile)
	local data = profile.Data
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("BestWheelie", data.BestWheelie)
	player:SetAttribute("EquippedBike", data.EquippedBike)
	local owned = {}
	for _, id in ipairs(Bikes.Order) do
		if data.Bikes[id] then
			table.insert(owned, id)
		end
	end
	player:SetAttribute("OwnedBikes", table.concat(owned, ","))

	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Cash.Value = data.Cash
		stats.Grau.Value = math.floor(data.BestWheelie * 10) / 10
	end
end

local function makeLeaderstats(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("NumberValue")
	cash.Name = "Cash"
	cash.Parent = stats
	local grau = Instance.new("NumberValue")
	grau.Name = "Grau"
	grau.Parent = stats
	stats.Parent = player
end

local function save(player, releaseLock)
	local profile = profiles[player]
	if not profile or not profile.CanSave or not store then
		return true
	end
	local data = profile.Data
	local ok, err = retry(function()
		store:UpdateAsync(keyFor(player), function(old)
			-- Não sobrescreve se outro servidor pegou a trava (ex.: teleporte rápido)
			if old and old.Lock and old.Lock.JobId ~= game.JobId and os.time() - old.Lock.Time < LOCK_TIMEOUT then
				return nil
			end
			local copy = {}
			for k, v in pairs(data) do
				copy[k] = v
			end
			if releaseLock then
				copy.Lock = nil
			else
				copy.Lock = { JobId = game.JobId, Time = os.time() }
			end
			return copy
		end)
	end, 3)
	if not ok then
		warn("[DataService] Falha ao salvar " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

local function load(player)
	if not storeOk or not store then
		if RunService:IsStudio() then
			warn("[DataService] DataStore indisponível no Studio: jogando sem salvar.")
			return { Data = template(), CanSave = false }
		end
		return nil
	end

	for _ = 1, 5 do
		local stolenLock = false
		local ok, result = retry(function()
			local loaded
			store:UpdateAsync(keyFor(player), function(old)
				if old and old.Lock and old.Lock.JobId ~= game.JobId and os.time() - old.Lock.Time < LOCK_TIMEOUT then
					stolenLock = true
					loaded = nil
					return nil
				end
				stolenLock = false
				local data = reconcile(old or template())
				data.Lock = { JobId = game.JobId, Time = os.time() }
				loaded = data
				return data
			end)
			return loaded
		end, RunService:IsStudio() and 1 or 3)

		if not ok then
			if RunService:IsStudio() then
				warn("[DataService] Erro no DataStore (API Services desligado?): jogando sem salvar. " .. tostring(result))
				return { Data = template(), CanSave = false }
			end
			return nil
		end
		if result then
			result.Lock = nil
			return { Data = result, CanSave = true }
		end
		if stolenLock then
			task.wait(6) -- outro servidor ainda está salvando; espera e tenta de novo
		end
		if not player.Parent then
			return nil
		end
	end
	return nil
end

local function onPlayerAdded(player)
	makeLeaderstats(player)
	local profile = load(player)
	if not player.Parent then
		return
	end
	if not profile then
		player:Kick("Não foi possível carregar seus dados. Tente de novo em instantes. / Could not load your data, please rejoin.")
		return
	end
	profiles[player] = profile
	publish(player, profile)
	for _, callback in ipairs(loadedCallbacks) do
		task.spawn(callback, player, profile.Data)
	end
end

local function onPlayerRemoving(player)
	if profiles[player] then
		save(player, true)
		profiles[player] = nil
	end
end

-- API -----------------------------------------------------------------------

function DataService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	task.spawn(function()
		while true do
			task.wait(Economy.AutosaveInterval)
			for player in pairs(profiles) do
				task.spawn(save, player, false)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in pairs(profiles) do
			pending = pending + 1
			task.spawn(function()
				save(player, true)
				pending = pending - 1
			end)
		end
		local start = os.clock()
		while pending > 0 and os.clock() - start < 25 do
			task.wait(0.2)
		end
	end)
end

-- Chama callback(player, data) quando o perfil carrega (também para quem já carregou)
function DataService.OnLoaded(callback)
	table.insert(loadedCallbacks, callback)
	for player, profile in pairs(profiles) do
		task.spawn(callback, player, profile.Data)
	end
end

function DataService.Get(player)
	local profile = profiles[player]
	return profile and profile.Data or nil
end

function DataService.IsLoaded(player)
	return profiles[player] ~= nil
end

function DataService.Refresh(player)
	local profile = profiles[player]
	if profile then
		publish(player, profile)
	end
end

function DataService.AddCash(player, amount)
	local data = DataService.Get(player)
	if not data or type(amount) ~= "number" or amount ~= amount then
		return false
	end
	data.Cash = math.max(0, data.Cash + amount)
	if amount > 0 then
		data.TotalEarned = data.TotalEarned + amount
	end
	player:SetAttribute("Cash", data.Cash)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Cash.Value = data.Cash
	end
	return true
end

function DataService.Spend(player, amount)
	local data = DataService.Get(player)
	if not data or data.Cash < amount then
		return false
	end
	return DataService.AddCash(player, -amount)
end

function DataService.GrantBike(player, bikeId)
	local data = DataService.Get(player)
	if not data or not Bikes.Get(bikeId) then
		return false
	end
	data.Bikes[bikeId] = true
	publish(player, profiles[player])
	return true
end

function DataService.HasReceipt(player, purchaseId)
	local data = DataService.Get(player)
	if not data then
		return false
	end
	for _, id in ipairs(data.Receipts) do
		if id == purchaseId then
			return true
		end
	end
	return false
end

function DataService.AddReceipt(player, purchaseId)
	local data = DataService.Get(player)
	if not data then
		return
	end
	table.insert(data.Receipts, purchaseId)
	while #data.Receipts > MAX_RECEIPTS do
		table.remove(data.Receipts, 1)
	end
end

function DataService.SaveNow(player)
	return save(player, false)
end

return DataService
