--[[
	MapBuilder: cria um mapa PROVISÓRIO (colorido) se o Dev 2 ainda não montou o dele.
	(GDD 5: uma avenida longa e reta, lombadas/rampas, 6 terrenos de oficina.)

	Convenção que o mapa definitivo deve seguir:
	  workspace.Map                      (qualquer coisa)
	  workspace.Plots.<Plot1..Plot6>     Model com PrimaryPart "Base"
	    Base: piso do terreno 80x80, com a FRENTE (-Z / LookVector) virada para a avenida
	  O mapa definitivo substitui este automaticamente: se workspace.Plots já
	  existir, nada aqui é criado. A iluminação só é ajustada junto com o mapa
	  provisório.

	Layout (eixo X atravessa a avenida, Z ao longo dela):
	  |x| < 20        avenida        20..24  calçada     24..32  canteiro (palmeiras)
	  32..112         terrenos (|z| < 160)                125..196 prédios do fundo
	  36..68          prédios da frente (190 < |z| < 790)
	  |z| 800..940    praças de retorno
]]

local Lighting = game:GetService("Lighting")

local MapBuilder = {}

local AVENUE_LENGTH = 1600
local AVENUE_WIDTH = 40
local PLOT_SIZE = 80
local PLOT_X = 72 -- distância do centro do terreno ao eixo da avenida
local PLOT_Z = { -120, 0, 120 }
local GROUND_X, GROUND_Z = 400, AVENUE_LENGTH + 320

local rng = Random.new(2026) -- sempre o mesmo mapa

local PALETTE = {
	Color3.fromRGB(255, 95, 95), -- coral
	Color3.fromRGB(255, 165, 45), -- laranja
	Color3.fromRGB(255, 215, 60), -- amarelo
	Color3.fromRGB(80, 210, 110), -- verde
	Color3.fromRGB(50, 190, 235), -- ciano
	Color3.fromRGB(110, 120, 255), -- azul
	Color3.fromRGB(235, 95, 200), -- rosa
	Color3.fromRGB(165, 105, 235), -- roxo
	Color3.fromRGB(70, 220, 195), -- turquesa
	Color3.fromRGB(255, 130, 165), -- rosa claro
}
local FLAG_COLORS = {
	Color3.fromRGB(255, 50, 60), Color3.fromRGB(255, 220, 30), Color3.fromRGB(40, 200, 80),
	Color3.fromRGB(30, 140, 255), Color3.fromRGB(255, 90, 200), Color3.fromRGB(255, 140, 20),
}
local SHOP_NAMES = {
	"OFICINA DO ZÉ", "MOTO PEÇAS", "AÇAÍ", "PASTELARIA", "BORRACHARIA", "GRAU 24H",
	"LAVA JATO", "SORVETES", "BARBEARIA", "LANCHONETE", "ESCAPAMENTOS", "ADESIVOS",
}
local WHITE = Color3.fromRGB(250, 250, 250)

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

local function part(props)
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Parent" and k ~= "ClassName" then
			p[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

-- enfeite: sem colisão, sem sombra (mais leve no celular)
local function decor(props)
	props.CanCollide = false
	props.CanTouch = false
	props.CanQuery = false
	if props.CastShadow == nil then
		props.CastShadow = false
	end
	return part(props)
end

local function tube(parent, a, b, d, color, material, collide)
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	local props = {
		Name = "Tube", Parent = parent, Shape = Enum.PartType.Cylinder,
		Size = Vector3.new((b - a).Magnitude, d, d), CFrame = cf,
		Color = color, Material = material or Enum.Material.Metal,
	}
	if collide then
		return part(props)
	end
	return decor(props)
end

local function sign(target, face, text, textColor, bgColor)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0.3
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = bgColor and 0 or 1
	label.BackgroundColor3 = bgColor or Color3.new()
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = textColor
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	gui.Parent = target
	return gui
end

-- Avenida -------------------------------------------------------------------

local function buildAvenue(map)
	part({
		Name = "Ground", Parent = map,
		Size = Vector3.new(GROUND_X, 2, GROUND_Z),
		CFrame = CFrame.new(0, -1, 0),
		Color = Color3.fromRGB(95, 200, 85), Material = Enum.Material.Grass,
	})
	part({
		Name = "Avenue", Parent = map,
		Size = Vector3.new(AVENUE_WIDTH, 0.2, AVENUE_LENGTH),
		CFrame = CFrame.new(0, 0.1, 0),
		Color = Color3.fromRGB(52, 50, 62), Material = Enum.Material.Asphalt,
	})
	-- faixa dupla amarela no meio e linhas brancas nas bordas
	for _, x in ipairs({ -0.45, 0.45 }) do
		decor({
			Name = "CenterLine", Parent = map,
			Size = Vector3.new(0.4, 0.05, AVENUE_LENGTH), CFrame = CFrame.new(x, 0.22, 0),
			Color = Color3.fromRGB(255, 205, 30), Material = Enum.Material.SmoothPlastic,
		})
	end
	for _, x in ipairs({ -17.6, 17.6 }) do
		decor({
			Name = "EdgeLine", Parent = map,
			Size = Vector3.new(0.5, 0.05, AVENUE_LENGTH), CFrame = CFrame.new(x, 0.22, 0),
			Color = WHITE, Material = Enum.Material.SmoothPlastic,
		})
	end
	-- zebrado vermelho e branco nas bordas (estilo pista)
	local index = 0
	for z = -AVENUE_LENGTH / 2 + 4, AVENUE_LENGTH / 2 - 4, 8 do
		index = index + 1
		for _, x in ipairs({ -19.2, 19.2 }) do
			decor({
				Name = "Kerb", Parent = map,
				Size = Vector3.new(1.6, 0.12, 8), CFrame = CFrame.new(x, 0.25, z),
				Color = index % 2 == 0 and Color3.fromRGB(235, 40, 50) or WHITE,
				Material = Enum.Material.SmoothPlastic,
			})
		end
	end
	-- faixas de pedestre em frente às oficinas
	for _, z in ipairs(PLOT_Z) do
		for x = -15.3, 15.3, 3.4 do
			decor({
				Name = "Crosswalk", Parent = map,
				Size = Vector3.new(1.8, 0.05, 7), CFrame = CFrame.new(x, 0.23, z),
				Color = WHITE, Material = Enum.Material.SmoothPlastic,
			})
		end
	end
	-- calçadas coloridas com meio-fio
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "Sidewalk", Parent = map,
			Size = Vector3.new(4, 0.6, AVENUE_LENGTH),
			CFrame = CFrame.new(side * (AVENUE_WIDTH / 2 + 2), 0.3, 0),
			Color = Color3.fromRGB(245, 190, 140), Material = Enum.Material.Pavement,
		})
		decor({
			Name = "Curb", Parent = map,
			Size = Vector3.new(0.5, 0.7, AVENUE_LENGTH),
			CFrame = CFrame.new(side * (AVENUE_WIDTH / 2 + 0.25), 0.33, 0),
			Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Concrete,
		})
	end
	-- lombadas zebradas amarelo/preto
	for _, z in ipairs({ -500, -300, 300, 500 }) do
		local segments = 8
		local w = (AVENUE_WIDTH - 2) / segments
		for i = 0, segments - 1 do
			part({
				Name = "Lombada", Parent = map,
				Size = Vector3.new(w, 0.6, 3),
				CFrame = CFrame.new(-(AVENUE_WIDTH - 2) / 2 + w * (i + 0.5), 0.3, z),
				Color = i % 2 == 0 and Color3.fromRGB(255, 210, 20) or Color3.fromRGB(30, 30, 30),
				Material = Enum.Material.SmoothPlastic,
			})
		end
	end
	-- praças de retorno nas pontas: a moto mais rápida precisa de ~90 studs para virar
	for _, side in ipairs({ -1, 1 }) do
		local cz = side * (AVENUE_LENGTH / 2 + 70)
		part({
			Name = "PracaRetorno", Parent = map,
			Size = Vector3.new(200, 0.2, 140),
			CFrame = CFrame.new(0, 0.1, cz),
			Color = Color3.fromRGB(60, 55, 80), Material = Enum.Material.Asphalt,
		})
		-- círculos pintados no chão (pista de manobra)
		for i, info in ipairs({ { 110, Color3.fromRGB(255, 200, 30) }, { 104, Color3.fromRGB(60, 55, 80) }, { 40, Color3.fromRGB(255, 80, 160) }, { 34, Color3.fromRGB(60, 55, 80) } }) do
			decor({
				Name = "PracaCircle", Parent = map, Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.05, info[1], info[1]),
				CFrame = CFrame.new(0, 0.21 + i * 0.01, cz) * CFrame.Angles(0, 0, math.rad(90)),
				Color = info[2], Material = Enum.Material.SmoothPlastic,
			})
		end
		-- outdoor gigante no fim da praça
		local bz = side * (GROUND_Z / 2 - 10)
		local facing = CFrame.lookAt(Vector3.new(0, 26, bz), Vector3.new(0, 26, 0))
		local board = part({
			Name = "Outdoor", Parent = map,
			Size = Vector3.new(90, 24, 1.5), CFrame = facing,
			Color = Color3.fromRGB(25, 20, 45), Material = Enum.Material.SmoothPlastic,
		})
		sign(board, Enum.NormalId.Front, "TYCOON DO GRAU", Color3.fromRGB(255, 220, 40))
		for _, edge in ipairs({ { 0, 12.5, 92, 1 }, { 0, -12.5, 92, 1 }, { 45.5, 0, 1, 26 }, { -45.5, 0, 1, 26 } }) do
			decor({
				Name = "OutdoorNeon", Parent = map,
				Size = Vector3.new(edge[3], edge[4], 1.7),
				CFrame = facing * CFrame.new(edge[1], edge[2], 0),
				Color = Color3.fromRGB(255, 60, 180), Material = Enum.Material.Neon,
			})
		end
		for _, x in ipairs({ -30, 30 }) do
			tube(map, Vector3.new(x, 0, bz), Vector3.new(x, 14, bz), 1.6, Color3.fromRGB(60, 60, 70), Enum.Material.Metal, true)
		end
	end
	-- muretas grafitadas em volta de tudo: ninguém cai do mapa
	local segment = 40
	local n = 0
	for _, wall in ipairs({
		{ Vector3.new(0, 0, GROUND_Z / 2), Vector3.new(1, 0, 0), GROUND_X },
		{ Vector3.new(0, 0, -GROUND_Z / 2), Vector3.new(1, 0, 0), GROUND_X },
		{ Vector3.new(GROUND_X / 2, 0, 0), Vector3.new(0, 0, 1), GROUND_Z },
		{ Vector3.new(-GROUND_X / 2, 0, 0), Vector3.new(0, 0, 1), GROUND_Z },
	}) do
		local count = math.floor(wall[3] / segment)
		for i = 0, count - 1 do
			n = n + 1
			local offset = -wall[3] / 2 + segment * (i + 0.5)
			local center = wall[1] + wall[2] * offset + Vector3.new(0, 4, 0)
			local size = wall[2].X ~= 0 and Vector3.new(segment, 8, 2) or Vector3.new(2, 8, segment)
			part({
				Name = "Mureta", Parent = map, Size = size, CFrame = CFrame.new(center),
				Color = PALETTE[(n % #PALETTE) + 1], Material = Enum.Material.Concrete,
			})
		end
	end

	-- rampas nas pontas (uma em cada sentido), com trilhos neon
	for _, info in ipairs({ { z = -650, ry = 0 }, { z = 650, ry = 180 } }) do
		local cf = CFrame.new(-8, 2.2, info.z) * CFrame.Angles(0, math.rad(info.ry), 0)
		part({
			ClassName = "WedgePart", Name = "Rampa", Parent = map,
			Size = Vector3.new(14, 4, 24), CFrame = cf,
			Color = Color3.fromRGB(255, 60, 140), Material = Enum.Material.DiamondPlate,
		})
		for _, x in ipairs({ -7.2, 7.2 }) do
			local a = (cf * CFrame.new(x, -2, -12)).Position
			local b = (cf * CFrame.new(x, 2, 12)).Position
			tube(map, a + Vector3.new(0, 0.3, 0), b + Vector3.new(0, 0.3, 0), 0.5, Color3.fromRGB(0, 255, 230), Enum.Material.Neon)
		end
		-- faixas neon no chão antes da rampa
		for i = 1, 3 do
			decor({
				Name = "Aviso", Parent = map,
				Size = Vector3.new(12, 0.1, 1.5),
				CFrame = cf * CFrame.new(0, -2.05, -12 - i * 6),
				Color = Color3.fromRGB(255, 230, 40), Material = Enum.Material.Neon,
			})
		end
	end
end

-- Enfeites --------------------------------------------------------------------

local function palm(parent, base)
	local lean = Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
	local height = rng:NextNumber(18, 24)
	local prev = base
	local top
	for i = 1, 4 do
		local t = i / 4
		top = base + Vector3.new(0, height * t, 0) + lean * (t * t) * 2
		tube(parent, prev, top, 1.6 - i * 0.15, Color3.fromRGB(150, 105, 60), Enum.Material.Wood, i == 1)
		prev = top
	end
	local leafColor = Color3.fromRGB(40, 190, 70)
	for i = 0, 6 do
		local yaw = math.rad(i * (360 / 7) + rng:NextNumber(-10, 10))
		local cf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -4.5)
		decor({
			Name = "Leaf", Parent = parent,
			Size = Vector3.new(2.6, 0.3, 9), CFrame = cf,
			Color = i % 2 == 0 and leafColor or Color3.fromRGB(70, 215, 90), Material = Enum.Material.SmoothPlastic,
		})
	end
	for i = 0, 2 do
		local a = math.rad(i * 120)
		decor({
			Name = "Coco", Parent = parent, Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.3, 1.3, 1.3), CFrame = CFrame.new(top + Vector3.new(math.cos(a), -1, math.sin(a))),
			Color = Color3.fromRGB(110, 75, 40), Material = Enum.Material.SmoothPlastic,
		})
	end
end

local function lamp(parent, side, z)
	local x = side * 23
	local top = Vector3.new(x, 15, z)
	tube(parent, Vector3.new(x, 0.6, z), top, 0.6, Color3.fromRGB(40, 40, 55), Enum.Material.Metal, true)
	local tip = Vector3.new(side * 18.5, 15.5, z)
	tube(parent, top, tip, 0.4, Color3.fromRGB(40, 40, 55))
	decor({
		Name = "LampHead", Parent = parent,
		Size = Vector3.new(2.2, 0.5, 1.2), CFrame = CFrame.new(tip - Vector3.new(0, 0.35, 0)),
		Color = Color3.fromRGB(255, 235, 170), Material = Enum.Material.Neon,
	})
end

-- linha de bandeirinhas de festa atravessando a avenida
local function bunting(parent, z)
	local y = 16
	for _, side in ipairs({ -1, 1 }) do
		tube(parent, Vector3.new(side * 23, 0.6, z), Vector3.new(side * 23, y + 1, z), 0.5, Color3.fromRGB(255, 255, 255), Enum.Material.Wood, true)
	end
	tube(parent, Vector3.new(-23, y, z), Vector3.new(23, y, z), 0.12, Color3.fromRGB(30, 30, 30))
	local i = 0
	for x = -21, 21, 3 do
		i = i + 1
		local color = FLAG_COLORS[(i % #FLAG_COLORS) + 1]
		local h, l = 1.8, 1.1
		-- dois WedgeParts espelhados = triângulo apontando para baixo
		local frame = CFrame.new(x, y - h / 2 - 0.1, z) * CFrame.Angles(0, math.rad(90), 0)
		decor({
			ClassName = "WedgePart", Name = "Flag", Parent = parent,
			Size = Vector3.new(0.05, h, l), CFrame = frame * CFrame.new(0, 0, -l / 2) * CFrame.Angles(0, 0, math.pi),
			Color = color, Material = Enum.Material.SmoothPlastic,
		})
		decor({
			ClassName = "WedgePart", Name = "Flag", Parent = parent,
			Size = Vector3.new(0.05, h, l), CFrame = frame * CFrame.new(0, 0, l / 2) * CFrame.Angles(0, math.pi, math.pi),
			Color = color, Material = Enum.Material.SmoothPlastic,
		})
	end
end

--[[
	Prédio colorido com janelas por andar, toldo listrado e letreiro.
	xNear/xFar: distância ao eixo da avenida; a fachada fica virada para x = 0.
]]
local function building(parent, side, xNear, xFar, z0, z1, height, withShop)
	local color = pick(PALETTE)
	local depth = xFar - xNear
	local width = z1 - z0
	local cx = side * (xNear + xFar) / 2
	local cz = (z0 + z1) / 2
	part({
		Name = "Building", Parent = parent,
		Size = Vector3.new(depth, height, width), CFrame = CFrame.new(cx, height / 2, cz),
		Color = color, Material = Enum.Material.SmoothPlastic,
	})
	decor({
		Name = "Roof", Parent = parent,
		Size = Vector3.new(depth + 1, 1.2, width + 1), CFrame = CFrame.new(cx, height + 0.6, cz),
		Color = Color3.fromRGB(225, 222, 230), Material = Enum.Material.SmoothPlastic,
	})
	-- fachada: CFrame cuja frente (-Z) aponta para a avenida
	local fx = side * xNear
	local facade = CFrame.lookAt(Vector3.new(fx, 0, cz), Vector3.new(0, 0, cz))
	local glass = Color3.fromRGB(150, 215, 255)
	for y = 13, height - 5, 9 do
		decor({
			Name = "Window", Parent = parent,
			Size = Vector3.new(width - 5, 3.6, 0.3), CFrame = facade * CFrame.new(0, y, -0.1),
			Color = glass, Material = Enum.Material.Glass, Reflectance = 0.2, Transparency = 0.1,
		})
		decor({
			Name = "Sill", Parent = parent,
			Size = Vector3.new(width - 4, 0.4, 0.8), CFrame = facade * CFrame.new(0, y - 2, -0.3),
			Color = WHITE, Material = Enum.Material.SmoothPlastic,
		})
	end
	if withShop then
		decor({
			Name = "ShopWindow", Parent = parent,
			Size = Vector3.new(width - 8, 5, 0.3), CFrame = facade * CFrame.new(-2, 3.5, -0.1),
			Color = glass, Material = Enum.Material.Glass, Reflectance = 0.15,
		})
		decor({
			Name = "Door", Parent = parent,
			Size = Vector3.new(3, 6.5, 0.3), CFrame = facade * CFrame.new(width / 2 - 3, 3.25, -0.12),
			Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood,
		})
		-- toldo listrado
		local stripes = math.max(3, math.floor((width - 2) / 3))
		local sw = (width - 2) / stripes
		local awningColor = pick(FLAG_COLORS)
		for i = 0, stripes - 1 do
			decor({
				ClassName = "WedgePart", Name = "Awning", Parent = parent,
				Size = Vector3.new(sw, 1.6, 3),
				CFrame = facade * CFrame.new(-(width - 2) / 2 + sw * (i + 0.5), 7.6, -1.5),
				Color = i % 2 == 0 and awningColor or WHITE, Material = Enum.Material.Fabric,
			})
		end
		local board = decor({
			Name = "ShopSign", Parent = parent,
			Size = Vector3.new(width - 6, 2.6, 0.4), CFrame = facade * CFrame.new(0, 10, -0.3),
			Color = Color3.fromRGB(30, 25, 45), Material = Enum.Material.SmoothPlastic,
		})
		sign(board, Enum.NormalId.Front, pick(SHOP_NAMES), pick(FLAG_COLORS))
	end
end

local function buildingRow(parent, side, xNear, depthRange, zFrom, zTo, heightRange, withShop)
	local z = zFrom
	while z < zTo - 14 do
		local width = math.min(rng:NextInteger(22, 36), zTo - z)
		local depth = rng:NextInteger(depthRange[1], depthRange[2])
		building(parent, side, xNear, xNear + depth, z, z + width, rng:NextInteger(heightRange[1], heightRange[2]), withShop)
		z = z + width + rng:NextInteger(2, 5)
	end
end

local function buildCity(map)
	local city = Instance.new("Folder")
	city.Name = "Cidade"
	city.Parent = map
	for _, side in ipairs({ -1, 1 }) do
		-- fundo (atrás das oficinas e ao longo de toda a avenida)
		buildingRow(city, side, 125, { 30, 60 }, -GROUND_Z / 2 + 4, GROUND_Z / 2 - 4, { 28, 70 }, true)
		-- frente, perto da avenida, fora da área das oficinas
		buildingRow(city, side, 36, { 22, 32 }, -AVENUE_LENGTH / 2 + 10, -190, { 14, 38 }, true)
		buildingRow(city, side, 36, { 22, 32 }, 190, AVENUE_LENGTH / 2 - 10, { 14, 38 }, true)
	end

	local street = Instance.new("Folder")
	street.Name = "Rua"
	street.Parent = map
	for _, side in ipairs({ -1, 1 }) do
		for z = -AVENUE_LENGTH / 2 + 30, AVENUE_LENGTH / 2 - 30, 60 do
			palm(street, Vector3.new(side * 28, 0, z))
			lamp(street, side, z + 30)
		end
	end
	for z = -150, 150, 50 do
		bunting(street, z)
	end
end

-- Horizonte: chão além das muretas e morros ao longe (o mapa não "flutua")
local function buildHorizon(map)
	local folder = Instance.new("Folder")
	folder.Name = "Horizonte"
	folder.Parent = map
	local size = 2048
	for gx = -1, 1 do
		for gz = -1, 1 do
			decor({
				Name = "OuterGround", Parent = folder,
				Size = Vector3.new(size, 2, size), CFrame = CFrame.new(gx * size, -1.6, gz * size),
				Color = Color3.fromRGB(85, 185, 80), Material = Enum.Material.Grass,
			})
		end
	end
	local hillColors = { Color3.fromRGB(70, 175, 85), Color3.fromRGB(95, 200, 90), Color3.fromRGB(60, 160, 100) }
	for i = 1, 18 do
		local angle = (i / 18) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local dist = rng:NextNumber(1250, 1700)
		local d = rng:NextNumber(380, 650)
		decor({
			Name = "Morro", Parent = folder, Shape = Enum.PartType.Ball,
			Size = Vector3.new(d, d, d),
			CFrame = CFrame.new(math.cos(angle) * dist * 0.7, -d * 0.3, math.sin(angle) * dist),
			Color = hillColors[(i % #hillColors) + 1], Material = Enum.Material.Grass,
		})
	end
end

-- Terrenos --------------------------------------------------------------------

local function buildPlots()
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	local index = 0
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs(PLOT_Z) do
			index = index + 1
			local color = PALETTE[((index * 3) % #PALETTE) + 1]
			local model = Instance.new("Model")
			model.Name = "Plot" .. index
			local center = Vector3.new(side * PLOT_X, 0.1, z)
			local base = part({
				Name = "Base", Parent = model,
				Size = Vector3.new(PLOT_SIZE, 0.2, PLOT_SIZE),
				-- LookVector aponta para a avenida
				CFrame = CFrame.lookAt(center, Vector3.new(0, 0.1, z)),
				Color = Color3.fromRGB(215, 210, 200), Material = Enum.Material.Concrete,
			})
			model.PrimaryPart = base
			local origin = base.CFrame
			-- moldura colorida em volta do terreno
			for _, edge in ipairs({ { 0, -39.25, 80, 1.5 }, { 0, 39.25, 80, 1.5 }, { -39.25, 0, 1.5, 80 }, { 39.25, 0, 1.5, 80 } }) do
				decor({
					Name = "Border", Parent = model,
					Size = Vector3.new(edge[3], 0.3, edge[4]), CFrame = origin * CFrame.new(edge[1], 0.2, edge[2]),
					Color = color, Material = Enum.Material.SmoothPlastic,
				})
			end
			-- arco de entrada virado para a avenida
			for _, x in ipairs({ -37, 37 }) do
				part({
					Name = "ArchPillar", Parent = model,
					Size = Vector3.new(2.5, 18, 2.5), CFrame = origin * CFrame.new(x, 9, -38),
					Color = color, Material = Enum.Material.SmoothPlastic,
				})
			end
			local beam = decor({
				Name = "ArchSign", Parent = model, CastShadow = true,
				Size = Vector3.new(77, 4, 1.5), CFrame = origin * CFrame.new(0, 19, -38),
				Color = Color3.fromRGB(30, 25, 45), Material = Enum.Material.SmoothPlastic,
			})
			sign(beam, Enum.NormalId.Front, "OFICINA " .. index, color)
			decor({
				Name = "ArchNeon", Parent = model,
				Size = Vector3.new(77, 0.4, 1.7), CFrame = origin * CFrame.new(0, 21.1, -38),
				Color = color, Material = Enum.Material.Neon,
			})
			model.Parent = plots
		end
	end
	plots.Parent = workspace
end

-- Iluminação: fim de tarde quente, cores saturadas, brilho no neon -----------

local function effect(className, name, props)
	local obj = Lighting:FindFirstChild(name) or Instance.new(className)
	obj.Name = name
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = Lighting
	return obj
end

local function setupLighting()
	Lighting.ClockTime = 15.8
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(95, 85, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 140, 165)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 225, 190)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	effect("Atmosphere", "GrauAtmosphere", {
		Density = 0.28, Offset = 0.15, Color = Color3.fromRGB(255, 200, 220),
		Decay = Color3.fromRGB(120, 90, 160), Glare = 0.4, Haze = 1.2,
	})
	effect("ColorCorrectionEffect", "GrauColor", {
		Saturation = 0.25, Contrast = 0.1, Brightness = 0.02, TintColor = Color3.fromRGB(255, 247, 240),
	})
	effect("BloomEffect", "GrauBloom", { Intensity = 0.7, Size = 24, Threshold = 1.4 })
	effect("SunRaysEffect", "GrauSunRays", { Intensity = 0.05, Spread = 0.8 })
	pcall(function()
		local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		clouds.Cover = 0.55
		clouds.Density = 0.6
		clouds.Color = Color3.fromRGB(255, 240, 250)
		clouds.Parent = workspace.Terrain
	end)
end

function MapBuilder.EnsureMap()
	if not workspace:FindFirstChild("Map") then
		local map = Instance.new("Folder")
		map.Name = "Map"
		buildAvenue(map)
		buildCity(map)
		buildHorizon(map)
		map.Parent = workspace
		setupLighting()
	end
	if not workspace:FindFirstChild("Plots") then
		buildPlots()
	end
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
end

return MapBuilder
