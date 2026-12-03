--[[
	MapBuilder: cria um mapa PLACEHOLDER se o Dev 2 ainda não montou o dele.
	(GDD 5: uma avenida longa e reta, lombadas/rampas, 6 terrenos de oficina.)

	Convenção que o mapa definitivo deve seguir:
	  workspace.Map                      (qualquer coisa)
	  workspace.Plots.<Plot1..Plot6>     Model com PrimaryPart "Base"
	    Base: piso do terreno 80x80, com a FRENTE (-Z / LookVector) virada para a avenida
	  O mapa definitivo substitui este automaticamente: se workspace.Plots já
	  existir, nada aqui é criado.
]]

local MapBuilder = {}

local AVENUE_LENGTH = 1600
local AVENUE_WIDTH = 40
local PLOT_SIZE = 80
local PLOT_X = 72 -- distância do centro do terreno ao eixo da avenida
local PLOT_Z = { -120, 0, 120 }

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

local function buildAvenue(map)
	part({
		Name = "Ground", Parent = map,
		Size = Vector3.new(400, 2, AVENUE_LENGTH + 320),
		CFrame = CFrame.new(0, -1, 0),
		Color = Color3.fromRGB(85, 120, 60), Material = Enum.Material.Grass,
	})
	part({
		Name = "Avenue", Parent = map,
		Size = Vector3.new(AVENUE_WIDTH, 0.2, AVENUE_LENGTH),
		CFrame = CFrame.new(0, 0.1, 0),
		Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.Asphalt,
	})
	-- faixas centrais
	for z = -AVENUE_LENGTH / 2 + 10, AVENUE_LENGTH / 2 - 10, 20 do
		part({
			Name = "Stripe", Parent = map, CanCollide = false,
			Size = Vector3.new(0.6, 0.05, 8),
			CFrame = CFrame.new(0, 0.22, z),
			Color = Color3.fromRGB(240, 220, 60), Material = Enum.Material.SmoothPlastic,
		})
	end
	-- calçadas
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "Sidewalk", Parent = map,
			Size = Vector3.new(4, 0.6, AVENUE_LENGTH),
			CFrame = CFrame.new(side * (AVENUE_WIDTH / 2 + 2), 0.3, 0),
			Color = Color3.fromRGB(170, 170, 170), Material = Enum.Material.Concrete,
		})
	end
	-- lombadas
	for _, z in ipairs({ -500, -300, 300, 500 }) do
		part({
			Name = "Lombada", Parent = map,
			Size = Vector3.new(AVENUE_WIDTH - 2, 0.6, 3),
			CFrame = CFrame.new(0, 0.3, z),
			Color = Color3.fromRGB(240, 200, 40), Material = Enum.Material.SmoothPlastic,
		})
	end
	-- praças de retorno nas pontas: a moto mais rápida precisa de ~90 studs para virar
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "PracaRetorno", Parent = map,
			Size = Vector3.new(200, 0.2, 140),
			CFrame = CFrame.new(0, 0.1, side * (AVENUE_LENGTH / 2 + 70)),
			Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.Asphalt,
		})
	end
	-- muretas em volta de tudo: ninguém cai do mapa
	local groundX, groundZ = 400, AVENUE_LENGTH + 320
	for _, wall in ipairs({
		{ Vector3.new(groundX, 5, 2), Vector3.new(0, 2.5, groundZ / 2) },
		{ Vector3.new(groundX, 5, 2), Vector3.new(0, 2.5, -groundZ / 2) },
		{ Vector3.new(2, 5, groundZ), Vector3.new(groundX / 2, 2.5, 0) },
		{ Vector3.new(2, 5, groundZ), Vector3.new(-groundX / 2, 2.5, 0) },
	}) do
		part({
			Name = "Mureta", Parent = map,
			Size = wall[1], CFrame = CFrame.new(wall[2]),
			Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.Concrete,
		})
	end

	-- rampas nas pontas (uma em cada sentido)
	for _, info in ipairs({ { z = -650, ry = 0 }, { z = 650, ry = 180 } }) do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Rampa"
		wedge.Anchored = true
		wedge.Size = Vector3.new(14, 4, 24)
		wedge.CFrame = CFrame.new(-8, 2.2, info.z) * CFrame.Angles(0, math.rad(info.ry), 0)
		wedge.Color = Color3.fromRGB(200, 90, 30)
		wedge.Material = Enum.Material.DiamondPlate
		wedge.Parent = map
	end
end

local function buildPlots()
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	local index = 0
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs(PLOT_Z) do
			index = index + 1
			local model = Instance.new("Model")
			model.Name = "Plot" .. index
			local center = Vector3.new(side * PLOT_X, 0.1, z)
			local base = part({
				Name = "Base", Parent = model,
				Size = Vector3.new(PLOT_SIZE, 0.2, PLOT_SIZE),
				-- LookVector aponta para a avenida
				CFrame = CFrame.lookAt(center, Vector3.new(0, 0.1, z)),
				Color = Color3.fromRGB(150, 150, 140), Material = Enum.Material.Slate,
			})
			model.PrimaryPart = base
			model.Parent = plots
		end
	end
	plots.Parent = workspace
end

function MapBuilder.EnsureMap()
	if not workspace:FindFirstChild("Map") then
		local map = Instance.new("Folder")
		map.Name = "Map"
		buildAvenue(map)
		map.Parent = workspace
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
