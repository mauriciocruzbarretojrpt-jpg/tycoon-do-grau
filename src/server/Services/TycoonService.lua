--[[
	TycoonService: terrenos, botões de compra e renda passiva (GDD 3.2).

	- Cada jogador ganha um terreno livre de workspace.Plots ao carregar os dados.
	- Botões só aparecem quando o item anterior (Requires) já foi comprado.
	- Os rótulos dos botões são criados no CLIENTE (idioma de cada um):
	  o servidor só marca o botão com a tag "TycoonButton" e atributos.
	- Renda passiva: soma de Income dos itens, paga a cada segundo.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TycoonItems = require(Shared.Config.TycoonItems)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)

local TycoonService = {}

local plotOf = {} -- [player] = plot Model
local incomeOf = {} -- [player] = $/s
local touchDebounce = {} -- [player] = os.clock()

local function plotOrigin(plot)
	local base = plot.PrimaryPart
	return base.CFrame * CFrame.new(0, base.Size.Y / 2, 0)
end

local function folderIn(plot, name)
	local folder = plot:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = plot
	end
	return folder
end

local function addSign(target, text)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(0, 255, 230)
	label.Text = text
	label.Parent = gui
	gui.Parent = target
end

local function spawnItem(player, plot, item)
	local items = folderIn(plot, "Items")
	if items:FindFirstChild(item.Id) then
		return
	end
	local target = plotOrigin(plot) * item.Offset
	local art = ServerStorage:FindFirstChild("TycoonItems")
	art = art and art:FindFirstChild(item.Id)

	local obj
	if art and art:IsA("Model") then
		obj = art:Clone()
		obj:PivotTo(target)
	else
		obj = Instance.new("Part")
		obj.Anchored = true
		obj.Size = item.Size or Vector3.new(4, 4, 4)
		obj.CFrame = target
		obj.Color = item.Color or Color3.new(1, 1, 1)
		obj.Material = item.Material or Enum.Material.SmoothPlastic
		obj.TopSurface = Enum.SurfaceType.Smooth
		obj.BottomSurface = Enum.SurfaceType.Smooth
	end
	obj.Name = item.Id
	if item.SignText then
		local signPart = obj:IsA("BasePart") and obj or obj.PrimaryPart
		if signPart then
			addSign(signPart, item.SignText .. "\n" .. string.upper(player.DisplayName))
		end
	end
	obj.Parent = items
end

local function isAvailable(data, item)
	if data.Items[item.Id] then
		return false
	end
	return item.Requires == nil or data.Items[item.Requires] == true
end

local refreshButtons -- forward

local function tryPurchase(player, plot, item)
	local data = DataService.Get(player)
	if not data or plotOf[player] ~= plot or not isAvailable(data, item) then
		return
	end
	if not DataService.Spend(player, item.Price) then
		Remotes.Notify:FireClient(player, "NotEnoughCash", {})
		return
	end
	data.Items[item.Id] = true
	spawnItem(player, plot, item)
	if item.UnlocksBike then
		DataService.GrantBike(player, item.UnlocksBike)
		Remotes.Notify:FireClient(player, "BikeUnlocked", { item.UnlocksBike })
	else
		Remotes.Notify:FireClient(player, "Purchased", { item.Name })
	end
	TycoonService.RecalculateIncome(player)
	refreshButtons(player)
end

local function makeButton(plot, item)
	local button = Instance.new("Part")
	button.Name = "Button_" .. item.Id
	button.Anchored = true
	button.CanCollide = false
	button.Size = Vector3.new(6, 0.4, 6)
	button.CFrame = plotOrigin(plot) * TycoonItems.ButtonOffset(item.Slot)
	button.Color = item.UnlocksBike and Color3.fromRGB(255, 170, 0) or Color3.fromRGB(40, 220, 90)
	button.Material = Enum.Material.Neon
	button:SetAttribute("ItemId", item.Id)
	button:SetAttribute("Price", item.Price)
	CollectionService:AddTag(button, "TycoonButton")

	button.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local now = os.clock()
		if touchDebounce[player] and now - touchDebounce[player] < 0.6 then
			return
		end
		touchDebounce[player] = now
		if plotOf[player] ~= plot then
			Remotes.Notify:FireClient(player, "NeedOwnPlot", {})
			return
		end
		tryPurchase(player, plot, item)
	end)

	button.Parent = folderIn(plot, "Buttons")
end

refreshButtons = function(player)
	local plot = plotOf[player]
	local data = DataService.Get(player)
	if not plot or not data then
		return
	end
	local buttons = folderIn(plot, "Buttons")
	for _, item in ipairs(TycoonItems.List) do
		local existing = buttons:FindFirstChild("Button_" .. item.Id)
		local available = isAvailable(data, item)
		if available and not existing then
			makeButton(plot, item)
		elseif not available and existing then
			existing:Destroy()
		end
	end
end

local function clearPlot(plot)
	for _, name in ipairs({ "Items", "Buttons" }) do
		local folder = plot:FindFirstChild(name)
		if folder then
			folder:Destroy()
		end
	end
	plot:SetAttribute("OwnerUserId", nil)
	plot:SetAttribute("OwnerName", nil)
end

local function claimPlot(player)
	local plots = workspace:WaitForChild("Plots")
	for _, plot in ipairs(plots:GetChildren()) do
		if plot:IsA("Model") and plot.PrimaryPart and plot:GetAttribute("OwnerUserId") == nil then
			plot:SetAttribute("OwnerUserId", player.UserId)
			plot:SetAttribute("OwnerName", player.DisplayName)
			return plot
		end
	end
	return nil
end

local function teleportToPlot(player)
	local plot = plotOf[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if plot and root then
		character:PivotTo(plotOrigin(plot) * CFrame.new(0, 4, -22))
	end
end

local function onLoaded(player, data)
	local plot = claimPlot(player)
	if not plot then
		Remotes.Notify:FireClient(player, "NoPlot", {})
		return
	end
	plotOf[player] = plot
	for _, item in ipairs(TycoonItems.List) do
		if data.Items[item.Id] then
			spawnItem(player, plot, item)
		end
	end
	TycoonService.RecalculateIncome(player)
	refreshButtons(player)

	player.CharacterAdded:Connect(function()
		task.wait(0.1)
		teleportToPlot(player)
	end)
	teleportToPlot(player)
end

-- API -----------------------------------------------------------------------

function TycoonService.Init()
	DataService.OnLoaded(onLoaded)

	Players.PlayerRemoving:Connect(function(player)
		local plot = plotOf[player]
		if plot then
			clearPlot(plot)
		end
		plotOf[player] = nil
		incomeOf[player] = nil
		touchDebounce[player] = nil
	end)

	-- Renda passiva
	task.spawn(function()
		while true do
			task.wait(1)
			for player, income in pairs(incomeOf) do
				if income > 0 and player.Parent then
					DataService.AddCash(player, income * MonetizationService.CashMultiplier(player))
				end
			end
		end
	end)
end

function TycoonService.RecalculateIncome(player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local total = 0
	for _, item in ipairs(TycoonItems.List) do
		if data.Items[item.Id] and item.Income then
			total = total + item.Income
		end
	end
	incomeOf[player] = total
	player:SetAttribute("Income", total)
end

function TycoonService.GetPlot(player)
	return plotOf[player]
end

-- CFrame onde a moto do jogador nasce: na avenida em frente ao terreno
function TycoonService.GetBikeSpawn(player)
	local plot = plotOf[player]
	if not plot then
		return nil
	end
	return plotOrigin(plot) * CFrame.new(0, 3, -62) * CFrame.Angles(0, math.rad(90), 0)
end

return TycoonService
