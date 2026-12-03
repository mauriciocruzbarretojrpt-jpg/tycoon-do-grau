--[[
	MonetizationService: Game Passes + Developer Products (GDD 4).

	Passes viram atributos no Player: Pass_DoubleCash, Pass_AutoBalance, Pass_VipBike.
	Boost do servidor vira atributo no workspace: ServerBoostUntil (os.time()).
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.Monetization)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)

local MonetizationService = {}

local passById = {} -- [passId] = key
for key, pass in pairs(Monetization.Passes) do
	if pass.Id ~= 0 then
		passById[pass.Id] = key
	end
end

local productById = {}
for key, product in pairs(Monetization.Products) do
	if product.Id ~= 0 then
		productById[product.Id] = key
	end
end

local function applyPass(player, key)
	player:SetAttribute("Pass_" .. key, true)
	local pass = Monetization.Passes[key]
	if pass and pass.UnlocksBike then
		DataService.GrantBike(player, pass.UnlocksBike)
	end
end

local function checkPasses(player)
	local giveAll = Monetization.GiveAllPassesInStudio and RunService:IsStudio()
	for key, pass in pairs(Monetization.Passes) do
		local owns = giveAll
		if not owns and pass.Id ~= 0 then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
			end)
			owns = ok and result
		end
		if owns then
			applyPass(player, key)
		end
	end
end

local function boostActive()
	local untilTime = workspace:GetAttribute("ServerBoostUntil") or 0
	return os.time() < untilTime
end

local function grantProduct(player, key)
	local product = Monetization.Products[key]
	if product.Cash then
		return DataService.AddCash(player, product.Cash)
	end
	if key == "ServerBoost" then
		local now = os.time()
		local current = workspace:GetAttribute("ServerBoostUntil") or 0
		workspace:SetAttribute("ServerBoostUntil", math.max(now, current) + product.Duration)
		for _, other in ipairs(Players:GetPlayers()) do
			Remotes.Notify:FireClient(other, "BoostActivated", { player.DisplayName })
		end
		return true
	end
	return false
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not DataService.IsLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = productById[receipt.ProductId]
	if not key then
		warn("[Monetization] Produto desconhecido: " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if DataService.HasReceipt(player, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not grantProduct(player, key) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.AddReceipt(player, receipt.PurchaseId)
	if not DataService.SaveNow(player) then
		-- O Roblox vai tentar de novo; o recibo fica marcado em memória para não duplicar
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- API -----------------------------------------------------------------------

local function warnMissingIds()
	local missing = {}
	for key, pass in pairs(Monetization.Passes) do
		if pass.Id == 0 then
			table.insert(missing, key)
		end
	end
	for key, product in pairs(Monetization.Products) do
		if product.Id == 0 then
			table.insert(missing, key)
		end
	end
	if #missing > 0 then
		table.sort(missing)
		warn("[Monetization] Sem ID (aparecem como 'Em breve' na loja): " .. table.concat(missing, ", ")
			.. "  ->  node tools/set-ids.js Nome=ID")
	end
end

function MonetizationService.Init()
	warnMissingIds()
	DataService.OnLoaded(function(player)
		checkPasses(player)
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passById[passId] then
			applyPass(player, passById[passId])
		end
	end)

	MarketplaceService.ProcessReceipt = processReceipt
end

function MonetizationService.HasPass(player, key)
	return player:GetAttribute("Pass_" .. key) == true
end

-- Multiplicador geral de grana (2x pass * boost do servidor)
function MonetizationService.CashMultiplier(player)
	local mult = 1
	if MonetizationService.HasPass(player, "DoubleCash") then
		mult = mult * 2
	end
	if boostActive() then
		mult = mult * Monetization.Products.ServerBoost.Multiplier
	end
	return mult
end

return MonetizationService
