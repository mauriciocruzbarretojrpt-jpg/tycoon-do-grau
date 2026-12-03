--[[
	ButtonLabels: põe nome + preço em cima de cada botão da oficina,
	no idioma de quem está vendo. Só mostra rótulo nos botões do próprio terreno.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TycoonItems = require(Shared.Config.TycoonItems)
local Locale = require(Shared.Locale)
local Format = require(Shared.Format)

local player = Players.LocalPlayer
local lang = Locale.LangOf(player)

local ButtonLabels = {}

local function isMine(button)
	local plot = button:FindFirstAncestorWhichIsA("Model")
	return plot ~= nil and plot:GetAttribute("OwnerUserId") == player.UserId
end

local function label(button)
	if not isMine(button) then
		return
	end
	local item = TycoonItems.ById[button:GetAttribute("ItemId")]
	if not item then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(180, 60)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = 70
	gui.AlwaysOnTop = false
	gui.Adornee = button

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0.55, 0)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.Text = Locale.Pick(lang, item.Name)
	name.Parent = gui

	local price = Instance.new("TextLabel")
	price.Size = UDim2.new(1, 0, 0.45, 0)
	price.Position = UDim2.fromScale(0, 0.55)
	price.BackgroundTransparency = 1
	price.Font = Enum.Font.FredokaOne
	price.TextScaled = true
	price.TextStrokeTransparency = 0.3
	price.Text = Format.Cash(item.Price)
	price.Parent = gui

	local function updateColor()
		local cash = player:GetAttribute("Cash") or 0
		price.TextColor3 = cash >= item.Price and Color3.fromRGB(90, 255, 120) or Color3.fromRGB(255, 90, 90)
	end
	updateColor()
	local conn = player:GetAttributeChangedSignal("Cash"):Connect(updateColor)
	gui.Destroying:Connect(function()
		conn:Disconnect()
	end)

	gui.Parent = button
end

function ButtonLabels.Start()
	CollectionService:GetInstanceAddedSignal("TycoonButton"):Connect(label)
	for _, button in ipairs(CollectionService:GetTagged("TycoonButton")) do
		label(button)
	end
end

return ButtonLabels
