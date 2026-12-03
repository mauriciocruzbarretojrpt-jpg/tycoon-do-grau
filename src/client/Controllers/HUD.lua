--[[
	HUD (mobile first, GDD 5): tudo criado por código para o Dev 2 trocar
	depois pelo visual final. Botões grandes, poucos elementos.

	- Grana + renda/s (topo)
	- Barra de equilíbrio do grau + combo (direita, só pilotando)
	- Botão GRAU (canto inferior direito, só pilotando)
	- Garagem e Loja (esquerda)
	- Avisos (toasts)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bikes = require(Shared.Config.Bikes)
local Economy = require(Shared.Config.Economy)
local Monetization = require(Shared.Config.Monetization)
local Locale = require(Shared.Locale)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local ClientState = require(script.Parent.Parent.ClientState)

local W = Economy.Wheelie
local player = Players.LocalPlayer
local lang = Locale.LangOf(player)
local function T(key, ...)
	return Locale.T(lang, key, ...)
end

local FONT = Enum.Font.FredokaOne
local YELLOW = Color3.fromRGB(255, 210, 40)
local DARK = Color3.fromRGB(20, 20, 28)

local HUD = {}

local gui
local toastHolder

-- helpers -------------------------------------------------------------------

local function make(className, props, children)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end

local function corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

local function stroke(thickness, color)
	return make("UIStroke", { Thickness = thickness or 2, Color = color or Color3.new(0, 0, 0) })
end

local function textButton(props)
	props.Font = props.Font or FONT
	props.TextScaled = true
	props.AutoButtonColor = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	return make("TextButton", props, { corner(14), stroke(3), make("UITextSizeConstraint", { MaxTextSize = 34 }) })
end

local function toast(text, color)
	local label = make("TextLabel", {
		Parent = toastHolder,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.25,
		Font = FONT,
		TextScaled = true,
		TextColor3 = color or Color3.new(1, 1, 1),
		Text = text,
	}, { corner(10), make("UITextSizeConstraint", { MaxTextSize = 28 }) })
	task.delay(2.6, function()
		local tween = TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
		label:Destroy()
	end)
end

-- partes do HUD ---------------------------------------------------------------

local function buildTop()
	local frame = make("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(260, 74),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.2,
	}, { corner(16), stroke(3, YELLOW) })

	local cash = make("TextLabel", {
		Parent = frame,
		Size = UDim2.new(1, -16, 0.62, 0),
		Position = UDim2.fromOffset(8, 2),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = YELLOW,
		Text = "$0",
	})
	local income = make("TextLabel", {
		Parent = frame,
		Size = UDim2.new(1, -16, 0.34, 0),
		Position = UDim2.new(0, 8, 0.62, 0),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(150, 255, 150),
		Text = "+$0/s",
	})
	local boost = make("TextLabel", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 88),
		Size = UDim2.fromOffset(320, 30),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(255, 120, 255),
		TextStrokeTransparency = 0.2,
		Visible = false,
	})

	local function refresh()
		cash.Text = Format.Cash(player:GetAttribute("Cash") or 0)
		income.Text = "+" .. Format.Cash(player:GetAttribute("Income") or 0) .. "/s"
	end
	player:GetAttributeChangedSignal("Cash"):Connect(refresh)
	player:GetAttributeChangedSignal("Income"):Connect(refresh)
	refresh()

	task.spawn(function()
		while gui.Parent do
			local untilTime = workspace:GetAttribute("ServerBoostUntil") or 0
			local left = untilTime - os.time()
			boost.Visible = left > 0
			if left > 0 then
				boost.Text = T("ServerBoost", Format.Time(left))
			end
			task.wait(1)
		end
	end)
end

local function buildWheelie()
	local panel = make("Frame", {
		Parent = gui,
		-- à esquerda do botão GRAU, sem sobrepor
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -176, 1, -40),
		Size = UDim2.fromOffset(150, 240),
		BackgroundTransparency = 1,
		Visible = false,
	})

	local bar = make("Frame", {
		Parent = panel,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 44, 1, 0),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.2,
		ClipsDescendants = true,
	}, { corner(10), stroke(3) })

	-- zonas (de baixo pra cima): cinza, verde, vermelha
	local function zone(from, to, color)
		make("Frame", {
			Parent = bar,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1 - from / W.CrashAt),
			Size = UDim2.fromScale(1, (to - from) / W.CrashAt),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		})
	end
	zone(0, W.GreenStart, Color3.fromRGB(80, 80, 90))
	zone(W.GreenStart, W.RedStart, Color3.fromRGB(50, 200, 90))
	zone(W.RedStart, W.CrashAt, Color3.fromRGB(230, 50, 50))

	local pointer = make("Frame", {
		Parent = bar,
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, { stroke(2) })

	local combo = make("TextLabel", {
		Parent = panel,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -52, 0, 0),
		Size = UDim2.fromOffset(98, 44),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = YELLOW,
		TextStrokeTransparency = 0,
		Text = "",
	})
	local pending = make("TextLabel", {
		Parent = panel,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -52, 0, 46),
		Size = UDim2.fromOffset(98, 32),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(150, 255, 150),
		TextStrokeTransparency = 0,
		Text = "",
	})
	local speed = make("TextLabel", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(180, 40),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		Visible = false,
	})

	local grau = textButton({
		Parent = gui,
		Name = "GrauButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -150),
		Size = UDim2.fromOffset(130, 130),
		BackgroundColor3 = Color3.fromRGB(230, 50, 50),
		Text = T("Grau"),
		Visible = false,
	})
	grau.UICorner.CornerRadius = UDim.new(1, 0)

	grau.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			ClientState.GrauButtonHeld = true
		end
	end)
	grau.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			ClientState.GrauButtonHeld = false
		end
	end)

	local hint = make("TextLabel", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -60),
		Size = UDim2.fromOffset(340, 26),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
		Text = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and T("HoldToWheelieTouch") or T("HoldToWheelie"),
		Visible = false,
	})

	RunService.RenderStepped:Connect(function()
		local riding = ClientState.Riding
		panel.Visible = riding
		grau.Visible = riding
		speed.Visible = riding
		hint.Visible = riding and ClientState.Angle == 0 and ClientState.Pending == 0
		if not riding then
			ClientState.GrauButtonHeld = false
			return
		end
		pointer.Position = UDim2.fromScale(0, 1 - math.clamp(ClientState.Angle / W.CrashAt, 0, 1))
		-- 1 stud/s ≈ 1.1 km/h só para exibir
		speed.Text = T("Speed", math.floor(math.abs(ClientState.Speed) * 1.1))
		if ClientState.Zone > 0 then
			combo.Text = T("Combo", ClientState.Multiplier)
			pending.Text = "+" .. Format.Cash(ClientState.Pending)
		else
			combo.Text = ""
			pending.Text = ""
		end
	end)
end

local function buildModal(titleText)
	local modal = make("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.6, 0, 0.7, 0),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.05,
		Visible = false,
	}, {
		corner(18),
		stroke(4, YELLOW),
		make("UISizeConstraint", { MinSize = Vector2.new(320, 260), MaxSize = Vector2.new(620, 520) }),
	})
	make("TextLabel", {
		Parent = modal,
		Size = UDim2.new(1, -80, 0, 48),
		Position = UDim2.fromOffset(16, 8),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = YELLOW,
		Text = titleText,
	})
	local close = textButton({
		Parent = modal,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Color3.fromRGB(200, 50, 50),
		Text = "X",
	})
	close.Activated:Connect(function()
		modal.Visible = false
	end)
	local list = make("ScrollingFrame", {
		Parent = modal,
		Position = UDim2.fromOffset(12, 64),
		Size = UDim2.new(1, -24, 1, -76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	return modal, list
end

local function row(list, order, title, subtitle, buttonText, buttonColor, onClick)
	local frame = make("Frame", {
		Parent = list,
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 70),
		BackgroundColor3 = Color3.fromRGB(40, 40, 52),
	}, { corner(12) })
	make("TextLabel", {
		Parent = frame,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -170, 0, 32),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.new(1, 1, 1),
		Text = title,
	})
	make("TextLabel", {
		Parent = frame,
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(1, -170, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 190, 200),
		Text = subtitle or "",
	})
	local button = textButton({
		Parent = frame,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(140, 50),
		BackgroundColor3 = buttonColor,
		Text = buttonText,
	})
	if onClick then
		button.Activated:Connect(onClick)
	else
		button.AutoButtonColor = false
	end
	return frame
end

local function buildGarage()
	local modal, list = buildModal(T("Garage"))

	local function refresh()
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local owned = {}
		for id in string.gmatch(player:GetAttribute("OwnedBikes") or "", "[^,]+") do
			owned[id] = true
		end
		for i, id in ipairs(Bikes.Order) do
			local cfg = Bikes.Get(id)
			local subtitle = string.format("%s x%s  •  %d km/h", T("Grau"), tostring(cfg.WheelieMult), math.floor(cfg.MaxSpeed * 1.1))
			if owned[id] then
				row(list, i, Locale.Pick(lang, cfg.DisplayName), subtitle, T("Ride"), Color3.fromRGB(50, 180, 80), function()
					Remotes.SpawnBike:FireServer(id)
					modal.Visible = false
				end)
			elseif cfg.VipOnly then
				local passId = Monetization.Passes.VipBike.Id
				row(list, i, Locale.Pick(lang, cfg.DisplayName), subtitle, T("VipLocked"), Color3.fromRGB(200, 150, 20), passId ~= 0 and function()
					MarketplaceService:PromptGamePassPurchase(player, passId)
				end or nil)
			else
				row(list, i, Locale.Pick(lang, cfg.DisplayName), subtitle, T("Locked"), Color3.fromRGB(90, 90, 100), nil)
			end
		end
	end
	player:GetAttributeChangedSignal("OwnedBikes"):Connect(refresh)
	refresh()
	return modal
end

local function buildShop()
	local modal, list = buildModal(T("Shop"))
	local order = 0
	local function header(text)
		order = order + 1
		make("TextLabel", {
			Parent = list,
			LayoutOrder = order,
			Size = UDim2.new(1, -10, 0, 34),
			BackgroundTransparency = 1,
			Font = FONT,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = YELLOW,
			Text = text,
		})
	end

	local GRAY = Color3.fromRGB(90, 90, 100)
	local ROBUX = utf8.char(0xE002) -- ícone do Robux nas fontes do Roblox

	-- Mostra o preço real (do Roblox) no botão; "Em breve" enquanto o Id for 0
	local function showPrice(frame, id, infoType)
		local button = frame:FindFirstChildWhichIsA("TextButton")
		if id == 0 then
			button.Text = T("ComingSoon")
			button.BackgroundColor3 = GRAY
			button.AutoButtonColor = false
			return
		end
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(id, infoType)
			end)
			if ok and info and info.PriceInRobux and button.Text == T("Buy") then
				button.Text = ROBUX .. " " .. tostring(info.PriceInRobux)
			end
		end)
	end

	header(T("PassesHeader"))
	for _, key in ipairs({ "DoubleCash", "AutoBalance", "VipBike", "ExhaustFire" }) do
		local pass = Monetization.Passes[key]
		if pass then
			order = order + 1
			local frame = row(list, order, Locale.Pick(lang, pass.Name), Locale.Pick(lang, pass.Description), T("Buy"), Color3.fromRGB(50, 140, 230), function()
				if pass.Id ~= 0 and not player:GetAttribute("Pass_" .. key) then
					MarketplaceService:PromptGamePassPurchase(player, pass.Id)
				end
			end)
			showPrice(frame, pass.Id, Enum.InfoType.GamePass)
			local function updateOwned()
				local button = frame:FindFirstChildWhichIsA("TextButton")
				if button and player:GetAttribute("Pass_" .. key) then
					button.Text = T("Owned")
					button.BackgroundColor3 = GRAY
				end
			end
			player:GetAttributeChangedSignal("Pass_" .. key):Connect(updateOwned)
			updateOwned()
		end
	end

	header(T("ProductsHeader"))
	for _, key in ipairs({ "CashSmall", "CashMedium", "CashLarge", "CashMega", "ServerBoost" }) do
		local product = Monetization.Products[key]
		order = order + 1
		local subtitle = product.Cash and ("+" .. Format.Cash(product.Cash)) or ""
		local frame = row(list, order, Locale.Pick(lang, product.Name), subtitle, T("Buy"), Color3.fromRGB(50, 180, 80), function()
			if product.Id ~= 0 then
				MarketplaceService:PromptProductPurchase(player, product.Id)
			end
		end)
		showPrice(frame, product.Id, Enum.InfoType.Product)
	end
	return modal
end

local function buildSideButtons(garage, shop)
	local holder = make("Frame", {
		Parent = gui,
		-- abaixo da janela do chat (canto superior esquerdo)
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.6, 0),
		Size = UDim2.fromOffset(110, 130),
		BackgroundTransparency = 1,
	}, { make("UIListLayout", { Padding = UDim.new(0, 10) }) })

	local garageButton = textButton({
		Parent = holder,
		Size = UDim2.fromOffset(110, 60),
		BackgroundColor3 = Color3.fromRGB(240, 140, 20),
		Text = T("Garage"),
	})
	garageButton.Activated:Connect(function()
		shop.Visible = false
		garage.Visible = not garage.Visible
	end)

	local shopButton = textButton({
		Parent = holder,
		Size = UDim2.fromOffset(110, 60),
		BackgroundColor3 = Color3.fromRGB(50, 140, 230),
		Text = T("Shop"),
	})
	shopButton.Activated:Connect(function()
		garage.Visible = false
		shop.Visible = not shop.Visible
	end)
end

local function resolveArg(arg)
	if type(arg) == "table" then
		return Locale.Pick(lang, arg)
	end
	if type(arg) == "string" and Bikes.Get(arg) then
		return Locale.Pick(lang, Bikes.Get(arg).DisplayName)
	end
	return tostring(arg)
end

-- API -----------------------------------------------------------------------

function HUD.Start()
	gui = make("ScreenGui", {
		Name = "GrauHUD",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	toastHolder = make("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 124),
		Size = UDim2.fromOffset(420, 200),
		BackgroundTransparency = 1,
	}, { make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }) })

	buildTop()
	buildWheelie()
	local garage = buildGarage()
	local shop = buildShop()
	buildSideButtons(garage, shop)

	Remotes.Notify.OnClientEvent:Connect(function(key, args)
		local resolved = {}
		for i, arg in ipairs(type(args) == "table" and args or {}) do
			resolved[i] = resolveArg(arg)
		end
		local color = (key == "NotEnoughCash" or key == "NeedOwnPlot") and Color3.fromRGB(255, 100, 100) or nil
		toast(T(key, table.unpack(resolved)), color)
	end)

	Remotes.WheelieResult.OnClientEvent:Connect(function(info)
		if info.crashed then
			if (info.lost or 0) > 0 then
				toast(T("WheelieCrash", Format.Cash(info.lost)), Color3.fromRGB(255, 90, 90))
			end
		elseif (info.banked or 0) > 0 then
			toast(T("WheelieBanked", Format.Cash(info.banked), info.seconds or 0), YELLOW)
		end
	end)
end

return HUD
