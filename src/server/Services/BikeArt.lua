--[[
	BikeArt: visual procedural das motos (usado enquanto o Dev 2 não coloca
	modelos em ServerStorage.BikeModels).

	Espaço local: origem no EIXO TRASEIRO (Pivot), frente = -Z, cima = +Y,
	chão em Y = -1.1 (raio da roda). Tudo é multiplicado por cfg.Scale.

	Cada roda é um grupo preso a uma peça "WheelCore" por WeldConstraint;
	o WheelCore fica preso ao Pivot por um Weld chamado "SpinWeld"
	(atributos BaseC0 e Radius). O BikeController gira o C0 para a roda rodar.

	Estilos (Bikes.lua, campo Style): scooter, street, sport, trail, naked, superbike
]]

local BikeArt = {}

local CHROME = Color3.fromRGB(215, 220, 228)
local DARK = Color3.fromRGB(32, 32, 38)
local TIRE = Color3.fromRGB(22, 22, 24)
local FRAME = Color3.fromRGB(45, 45, 52)
local SEAT = Color3.fromRGB(26, 24, 26)
local LIGHT = Color3.fromRGB(255, 248, 220)
local TAIL = Color3.fromRGB(255, 30, 40)
local SIGNAL = Color3.fromRGB(255, 150, 20)

local M = Enum.Material

-- Construtor ----------------------------------------------------------------

local Builder = {}
Builder.__index = Builder

local function newBuilder(visual, pivot, s)
	return setmetatable({ visual = visual, pivot = pivot, pcf = pivot.CFrame, s = s }, Builder)
end

-- CFrame local (sem escala) -> CFrame no mundo
function Builder:cf(x, y, z, rx, ry, rz)
	local s = self.s
	return self.pcf
		* CFrame.new(x * s, y * s, z * s)
		* CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

function Builder:part(name, size, worldCf, color, material, opts)
	opts = opts or {}
	local p = Instance.new(opts.class or "Part")
	p.Name = name
	p.Size = size * self.s
	p.CFrame = worldCf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = opts.shadow ~= false
	if opts.shape then
		p.Shape = opts.shape
	end
	if opts.reflect then
		p.Reflectance = opts.reflect
	end
	if opts.transparency then
		p.Transparency = opts.transparency
	end
	if opts.mesh then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = opts.mesh
		mesh.Parent = p
	end
	p.Parent = opts.parent or self.visual
	local w = Instance.new("WeldConstraint")
	w.Part0 = opts.weldTo or self.pivot
	w.Part1 = p
	w.Parent = p
	return p
end

function Builder:box(name, size, x, y, z, rx, ry, rz, color, material, opts)
	return self:part(name, size, self:cf(x, y, z, rx, ry, rz), color, material, opts)
end

-- elipsoide (tanques, carenagens arredondadas)
function Builder:blob(name, size, x, y, z, rx, color, material, opts)
	opts = opts or {}
	opts.mesh = Enum.MeshType.Sphere
	return self:part(name, size, self:cf(x, y, z, rx), color, material, opts)
end

function Builder:wedge(name, size, x, y, z, rx, ry, rz, color, material, opts)
	opts = opts or {}
	opts.class = "WedgePart"
	return self:part(name, size, self:cf(x, y, z, rx, ry, rz), color, material, opts)
end

-- tubo cilíndrico de a até b (coordenadas locais sem escala)
function Builder:tube(name, a, b, d, color, material, opts)
	local s = self.s
	local wa = self.pcf * (a * s)
	local wb = self.pcf * (b * s)
	local len = (wb - wa).Magnitude / s
	-- tubo vertical: o "up" não pode ser paralelo à direção
	local up = self.pcf.UpVector
	if math.abs((wb - wa).Unit:Dot(up)) > 0.98 then
		up = self.pcf.LookVector
	end
	local cf = CFrame.lookAt((wa + wb) / 2, wb, up) * CFrame.Angles(0, math.rad(90), 0)
	opts = opts or {}
	opts.shape = Enum.PartType.Cylinder
	return self:part(name, Vector3.new(len, d, d), cf, color, material, opts)
end

-- espelha um tubo nos dois lados (x e -x)
function Builder:tubePair(name, a, b, d, color, material, opts)
	self:tube(name, a, b, d, color, material, opts and table.clone(opts))
	self:tube(name, Vector3.new(-a.X, a.Y, a.Z), Vector3.new(-b.X, b.Y, b.Z), d, color, material, opts and table.clone(opts))
end

-- Peças comuns ----------------------------------------------------------------

--[[
	Roda: pneu preto, aro colorido, "vazio" escuro, raios, cubo cromado e disco.
	As camadas ficam cada vez mais largas para aparecerem de lado.
]]
function Builder:wheel(name, z, y, opts)
	local s = self.s
	local r = opts.radius or 1.1
	local w = opts.width or 0.7
	local axle = CFrame.new(0, y * s, z * s)

	local core = Instance.new("Part")
	core.Name = name .. "Core"
	core.Size = Vector3.new(0.2, 0.2, 0.2)
	core.CFrame = self.pcf * axle
	core.Transparency = 1
	core.CanCollide = false
	core.CanTouch = false
	core.CanQuery = false
	core.Massless = true
	core.Parent = self.visual
	local spin = Instance.new("Weld")
	spin.Name = "SpinWeld"
	spin.Part0 = self.pivot
	spin.Part1 = core
	spin.C0 = axle
	spin:SetAttribute("BaseC0", axle)
	spin:SetAttribute("Radius", r * s)
	spin.Parent = core

	local o = { weldTo = core }
	local function ring(n, width, diam, color, material, extra)
		local t = table.clone(o)
		t.shape = Enum.PartType.Cylinder
		if extra then
			for k, v in pairs(extra) do
				t[k] = v
			end
		end
		return self:part(n, Vector3.new(width, diam, diam), core.CFrame, color, material, t)
	end

	ring(name .. "Tire", w, r * 2, TIRE, M.SmoothPlastic)
	ring(name .. "Rim", w + 0.04, r * 1.42, opts.rim, M.Metal, { reflect = 0.15 })
	ring(name .. "Void", w + 0.06, r * 1.22, DARK, M.SmoothPlastic, { shadow = false })

	-- raios: barras atravessando o centro
	local spokes = opts.spokes or 3
	for i = 1, spokes do
		local t = table.clone(o)
		t.shadow = false
		self:part(name .. "Spoke", Vector3.new(w + 0.1, r * 1.3, 0.16), core.CFrame * CFrame.Angles(math.rad(i * 180 / spokes), 0, 0), opts.rim, M.Metal, t)
	end
	ring(name .. "Hub", w + 0.16, r * 0.38, CHROME, M.Metal, { reflect = 0.3 })

	-- disco de freio do lado esquerdo
	local disc = table.clone(o)
	disc.shape = Enum.PartType.Cylinder
	disc.reflect = 0.25
	self:part(name .. "Disc", Vector3.new(0.05, r * 1.05, r * 1.05), core.CFrame * CFrame.new(-(w / 2 + 0.1) * s, 0, 0), CHROME, M.Metal, disc)

	-- cravos (moto de trilha)
	if opts.knobby then
		for i = 0, 15 do
			local a = math.rad(i * 22.5)
			local t = table.clone(o)
			t.shadow = false
			self:part(name .. "Knob", Vector3.new(w * 0.9, 0.18, 0.26),
				core.CFrame * CFrame.Angles(a, 0, 0) * CFrame.new(0, r * s, 0), TIRE, M.SmoothPlastic, t)
		end
	end
	return core
end

function Builder:headlightRound(x, y, z, d)
	d = d or 0.7
	self:tube("HeadlightShell", Vector3.new(x, y, z + 0.25), Vector3.new(x, y, z - 0.05), d, DARK, M.Metal)
	local lens = self:tube("Headlight", Vector3.new(x, y, z - 0.04), Vector3.new(x, y, z - 0.1), d * 0.82, LIGHT, M.Neon)
	self:tube("HeadlightRing", Vector3.new(x, y, z - 0.03), Vector3.new(x, y, z - 0.07), d * 0.95, CHROME, M.Metal, { reflect = 0.3 })
	return lens
end

function Builder:spot(lensPart)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Right -- o eixo X do tubo aponta para a frente
	light.Brightness = 3
	light.Range = 28
	light.Angle = 70
	light.Color = LIGHT
	light.Parent = lensPart
end

function Builder:handlebar(y, z, half, gripColor)
	self:tube("Handlebar", Vector3.new(-half, y, z), Vector3.new(half, y, z), 0.14, DARK, M.Metal)
	self:tube("Grip", Vector3.new(half - 0.32, y, z), Vector3.new(half + 0.04, y, z), 0.24, gripColor or SEAT, M.SmoothPlastic)
	self:tube("Grip", Vector3.new(-half + 0.32, y, z), Vector3.new(-half - 0.04, y, z), 0.24, gripColor or SEAT, M.SmoothPlastic)
	-- manetes
	self:tubePair("Lever", Vector3.new(half - 0.4, y + 0.02, z - 0.1), Vector3.new(half - 0.05, y - 0.05, z - 0.35), 0.06, CHROME, M.Metal)
end

function Builder:mirrors(y, z, half, color)
	for _, side in ipairs({ -1, 1 }) do
		self:tube("MirrorStem", Vector3.new(side * (half - 0.35), y, z), Vector3.new(side * (half - 0.15), y + 0.55, z - 0.05), 0.06, DARK, M.Metal)
		self:blob("Mirror", Vector3.new(0.48, 0.3, 0.12), side * (half - 0.12), y + 0.62, z - 0.06, 0, color, M.SmoothPlastic)
	end
end

function Builder:forks(topY, topZ, lowerColor, spread)
	spread = spread or 0.32
	local axle = Vector3.new(spread, 0, -4.4)
	local top = Vector3.new(spread, topY, topZ)
	local mid = axle:Lerp(top, 0.45)
	self:tubePair("ForkLower", axle, mid, 0.3, lowerColor, M.Metal, { reflect = 0.2 })
	self:tubePair("ForkUpper", mid, top, 0.22, CHROME, M.Metal, { reflect = 0.35 })
	self:box("TripleClamp", Vector3.new(spread * 2 + 0.35, 0.16, 0.4), 0, topY - 0.15, topZ - 0.03, 0, 0, 0, DARK, M.Metal)
end

function Builder:plate(z, y, userId)
	local plate = self:box("Placa", Vector3.new(1.05, 0.62, 0.06), 0, y, z, 0, 0, 0, Color3.fromRGB(245, 245, 245), M.SmoothPlastic)
	self:tube("PlateHolder", Vector3.new(0, y + 0.55, z - 0.5), Vector3.new(0, y + 0.1, z - 0.02), 0.1, DARK, M.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	local band = Instance.new("Frame")
	band.Size = UDim2.fromScale(1, 0.28)
	band.BackgroundColor3 = Color3.fromRGB(20, 60, 170)
	band.BorderSizePixel = 0
	band.Parent = gui
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 0.72)
	label.Position = UDim2.fromScale(0, 0.28)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(20, 20, 20)
	label.Text = string.format("GRA%d%03d", math.floor(userId / 1000) % 10, userId % 1000)
	label.Parent = gui
	gui.Parent = plate
end

function Builder:signals(rearZ, rearY, frontZ, frontY, spread)
	for _, side in ipairs({ -1, 1 }) do
		self:tube("SignalStem", Vector3.new(side * 0.25, rearY, rearZ - 0.05), Vector3.new(side * spread, rearY, rearZ), 0.07, DARK, M.Metal)
		self:box("Signal", Vector3.new(0.22, 0.14, 0.18), side * (spread + 0.08), rearY, rearZ, 0, 0, 0, SIGNAL, M.Neon, { shadow = false })
		self:box("Signal", Vector3.new(0.22, 0.14, 0.18), side * (spread + 0.08), frontY, frontZ, 0, 0, 0, SIGNAL, M.Neon, { shadow = false })
	end
end

-- motor com aletas (monocilíndrico) ou bloco grande (4 cilindros)
function Builder:engine(big, accent)
	local w = big and 1.25 or 0.95
	self:box("EngineBlock", Vector3.new(w, 0.95, 1.3), 0, 0.72, -2.3, 0, 0, 0, Color3.fromRGB(58, 58, 64), M.Metal)
	for i = 0, 3 do
		self:box("Fin", Vector3.new(w + 0.12, 0.07, 0.95), 0, 1.24 + i * 0.11, -2.65, -12, 0, 0, Color3.fromRGB(150, 150, 158), M.Metal, { shadow = false })
	end
	self:tube("EngineCover", Vector3.new(w / 2 - 0.05, 0.68, -2.15), Vector3.new(w / 2 + 0.12, 0.68, -2.15), 0.78, CHROME, M.Metal, { reflect = 0.35 })
	self:tube("EngineCoverL", Vector3.new(-w / 2 + 0.05, 0.75, -2.5), Vector3.new(-w / 2 - 0.1, 0.75, -2.5), 0.6, accent or CHROME, M.Metal, { reflect = 0.2 })
	-- pedais
	self:tubePair("Footpeg", Vector3.new(0.4, 0.5, -1.55), Vector3.new(0.82, 0.5, -1.55), 0.13, DARK, M.Metal)
end

function Builder:swingarm(color)
	self:tubePair("Swingarm", Vector3.new(0.42, 0, 0), Vector3.new(0.32, 0.62, -1.6), 0.24, color, M.Metal)
	self:tube("Shock", Vector3.new(0, 1.55, -1.15), Vector3.new(0.12, 0.55, -0.75), 0.14, CHROME, M.Metal)
end

-- escape: cano que sai do motor e termina na ponteira com a Attachment do fogo
function Builder:exhaust(points, muffler, color, tipColor)
	for i = 1, #points - 1 do
		self:tube("ExhaustPipe", points[i], points[i + 1], 0.17, color, M.Metal, { reflect = 0.3 })
	end
	local m = self:tube("Exhaust", muffler[1], muffler[2], muffler[3], color, M.Metal, { reflect = 0.35 })
	local dir = (muffler[2] - muffler[1]).Unit
	self:tube("ExhaustTipCap", muffler[2], muffler[2] + dir * 0.12, muffler[3] * 0.72, tipColor or DARK, M.Metal)
	local att = Instance.new("Attachment")
	att.Name = "ExhaustTip"
	att.Parent = m
	att.WorldPosition = self.pcf * ((muffler[2] + dir * 0.2) * self.s)
	return m
end

function Builder:seatPart(s)
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(1.2, 0.4, 2) * s
	seat.CFrame = self.pcf * CFrame.new(0, 1.7 * s, -1.4 * s)
	seat.Transparency = 1
	seat.CanCollide = false
	seat.Massless = true
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
	seat.Parent = self.visual
	local w = Instance.new("WeldConstraint")
	w.Part0 = self.pivot
	w.Part1 = seat
	w.Parent = seat
	return seat
end

-- Estilos ----------------------------------------------------------------------

local Styles = {}

-- Popinha 50: scooter "cinquentinha" com escudo e traseira arredondada
function Styles.scooter(b, c)
	b:wheel("RearWheel", 0, -0.1, { radius = 1.0, width = 0.62, rim = c.Rim, spokes = 2 })
	b:wheel("FrontWheel", -4.4, -0.1, { radius = 1.0, width = 0.55, rim = c.Rim, spokes = 2 })
	-- garfo único
	b:tube("Fork", Vector3.new(0.3, -0.1, -4.4), Vector3.new(0.1, 2.3, -3.75), 0.22, CHROME, M.Metal, { reflect = 0.3 })
	b:tube("Fork", Vector3.new(-0.3, -0.1, -4.4), Vector3.new(-0.1, 2.3, -3.75), 0.22, CHROME, M.Metal, { reflect = 0.3 })
	b:blob("FrontFender", Vector3.new(0.75, 0.55, 1.7), 0, 0.95, -4.4, 0, c.Color, M.SmoothPlastic)
	-- assoalho e escudo frontal
	b:box("Floorboard", Vector3.new(1.05, 0.28, 2.0), 0, 0.18, -2.35, 0, 0, 0, c.Accent, M.SmoothPlastic)
	b:box("FloorMat", Vector3.new(0.9, 0.05, 1.7), 0, 0.34, -2.35, 0, 0, 0, DARK, M.SmoothPlastic)
	b:box("LegShield", Vector3.new(1.25, 2.1, 0.28), 0, 1.25, -3.5, -16, 0, 0, c.Color, M.SmoothPlastic)
	b:blob("LegShieldRound", Vector3.new(1.3, 0.8, 0.5), 0, 2.25, -3.75, -16, c.Color, M.SmoothPlastic)
	b:box("ShieldStripe", Vector3.new(1.27, 0.18, 0.3), 0, 1.6, -3.6, -16, 0, 0, c.Accent, M.SmoothPlastic)
	-- traseira bojuda cobrindo a roda
	b:blob("RearBody", Vector3.new(1.35, 1.25, 2.6), 0, 1.1, -0.55, 0, c.Color, M.SmoothPlastic)
	b:blob("RearBodyStripe", Vector3.new(1.38, 0.35, 2.3), 0, 1.0, -0.55, 0, c.Accent, M.SmoothPlastic)
	b:box("SeatBase", Vector3.new(0.95, 0.5, 2.0), 0, 1.45, -1.1, 0, 0, 0, c.Color, M.SmoothPlastic)
	b:blob("SeatCushion", Vector3.new(1.0, 0.45, 2.1), 0, 1.82, -1.1, 0, Color3.fromRGB(110, 60, 35), M.SmoothPlastic)
	-- guidão com farol embutido
	b:tube("Stem", Vector3.new(0, 2.2, -3.75), Vector3.new(0, 2.6, -3.6), 0.2, c.Color, M.SmoothPlastic)
	b:blob("HandlebarCover", Vector3.new(1.3, 0.45, 0.8), 0, 2.65, -3.6, 0, c.Color, M.SmoothPlastic)
	b:handlebar(2.65, -3.5, 0.95, c.Accent)
	b:mirrors(2.7, -3.5, 0.95, c.Accent)
	local lens = b:headlightRound(0, 2.62, -3.98, 0.5)
	b:spot(lens)
	-- bagageiro e lanterna
	b:tubePair("Rack", Vector3.new(0.4, 1.75, 0.2), Vector3.new(0.4, 1.75, 0.9), 0.08, CHROME, M.Metal)
	b:box("RackBar", Vector3.new(0.85, 0.08, 0.08), 0, 1.75, 0.9, 0, 0, 0, CHROME, M.Metal)
	b:box("TailLight", Vector3.new(0.6, 0.22, 0.12), 0, 1.4, 0.75, 0, 0, 0, TAIL, M.Neon, { shadow = false })
	b:plate(0.95, 0.85, c.UserId)
	b:signals(0.7, 1.35, -3.95, 2.55, 0.55)
	b:exhaust(
		{ Vector3.new(0.25, 0.1, -1.4), Vector3.new(0.45, 0.25, -0.6) },
		{ Vector3.new(0.45, 0.25, -0.6), Vector3.new(0.55, 0.45, 0.55), 0.34 },
		CHROME, DARK
	)
end

-- base comum das motos de rua (GC, Fazerinha)
local function streetBase(b, c, o)
	b:wheel("RearWheel", 0, 0, { radius = 1.1, width = o.rearW or 0.75, rim = c.Rim, spokes = o.spokes or 3 })
	b:wheel("FrontWheel", -4.4, 0, { radius = 1.1, width = 0.6, rim = c.Rim, spokes = o.spokes or 3 })
	b:forks(2.35, -3.6, c.ForkColor or DARK)
	b:swingarm(o.swingColor or FRAME)
	b:tubePair("FrameSpar", Vector3.new(0.3, 2.1, -3.5), Vector3.new(0.36, 0.95, -1.45), 0.2, o.frameColor or FRAME, M.Metal)
	b:tubePair("SubFrame", Vector3.new(0.32, 1.0, -1.45), Vector3.new(0.3, 1.75, 0.35), 0.14, o.frameColor or FRAME, M.Metal)
	b:engine(o.bigEngine, c.Accent)
	-- tanque com faixa lateral
	b:blob("Tank", Vector3.new(1.35, 1.0, 1.95), 0, 2.0, -2.6, -6, c.Color, M.SmoothPlastic, { reflect = 0.08 })
	b:blob("TankStripe", Vector3.new(1.38, 0.35, 1.75), 0, 1.92, -2.6, -6, c.Accent, M.SmoothPlastic)
	b:tube("TankCap", Vector3.new(0, 2.48, -2.4), Vector3.new(0, 2.56, -2.4), 0.3, CHROME, M.Metal, { reflect = 0.4 })
	b:box("SideCover", Vector3.new(1.0, 0.65, 1.0), 0, 1.35, -1.15, 0, 0, 0, c.Color, M.SmoothPlastic)
	-- banco
	b:box("SeatPan", Vector3.new(1.0, 0.18, 2.05), 0, 1.72, -1.05, 0, 0, 0, DARK, M.SmoothPlastic)
	b:blob("SeatCushion", Vector3.new(1.05, 0.42, 2.1), 0, 1.86, -1.05, 0, SEAT, M.SmoothPlastic)
	-- rabeta
	b:wedge("TailCowl", Vector3.new(0.95, 0.5, 1.3), 0, 1.92, 0.3, 0, 0, 0, c.Color, M.SmoothPlastic)
	b:wedge("TailCowlStripe", Vector3.new(0.97, 0.16, 1.1), 0, 1.78, 0.35, 0, 0, 0, c.Accent, M.SmoothPlastic)
	b:box("TailLight", Vector3.new(0.65, 0.22, 0.08), 0, 1.9, 0.97, 0, 0, 0, TAIL, M.Neon, { shadow = false })
	b:box("FrontFender", Vector3.new(0.55, 0.1, 1.5), 0, 1.3, -4.45, 6, 0, 0, c.Color, M.SmoothPlastic)
	b:handlebar(2.62, -3.45, 1.0)
	b:mirrors(2.62, -3.45, 1.0, DARK)
	b:plate(1.05, 1.0, c.UserId)
	b:signals(0.8, 1.45, -3.95, 2.0, 0.5)
	b:exhaust(
		{ Vector3.new(0.2, 1.05, -2.95), Vector3.new(0.5, 0.35, -2.1), Vector3.new(0.55, 0.45, -0.7) },
		{ Vector3.new(0.55, 0.45, -0.7), Vector3.new(0.62, 0.95, 0.5), 0.42 },
		CHROME, DARK
	)
end

-- GC 160: moto de rua clássica, farol redondo
function Styles.street(b, c)
	streetBase(b, c, {})
	b:spot(b:headlightRound(0, 2.05, -3.95, 0.72))
end

-- Fazerinha 250: rua esportiva com carenagem de farol, para-brisa e rodas de 5 raios
function Styles.sport(b, c)
	streetBase(b, c, { spokes = 5, rearW = 0.82, frameColor = c.Accent })
	b:wedge("HeadCowl", Vector3.new(1.1, 0.95, 0.75), 0, 2.1, -3.95, 0, 0, 0, c.Color, M.SmoothPlastic)
	b:wedge("HeadCowlStripe", Vector3.new(1.12, 0.3, 0.6), 0, 1.85, -3.97, 0, 0, 0, c.Accent, M.SmoothPlastic)
	local lens = b:box("Headlight", Vector3.new(0.75, 0.28, 0.1), 0, 1.8, -4.33, 0, 0, 0, LIGHT, M.Neon, { shadow = false })
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Brightness = 3
	light.Range = 28
	light.Angle = 70
	light.Parent = lens
	b:box("Windscreen", Vector3.new(0.85, 0.6, 0.05), 0, 2.62, -3.85, -35, 0, 0, Color3.fromRGB(120, 160, 200), M.Glass, { transparency = 0.45 })
	-- aletas laterais do tanque
	for _, side in ipairs({ -1, 1 }) do
		b:wedge("TankShroud", Vector3.new(0.12, 0.7, 1.1), side * 0.72, 1.75, -3.05, 0, 0, 0, c.Accent, M.SmoothPlastic)
	end
	b:box("BellyPan", Vector3.new(1.1, 0.3, 1.2), 0, 0.2, -2.35, 0, 0, 0, c.Color, M.SmoothPlastic)
end

-- X-Trail 300: trilha, pneus com cravos, para-lamas altos, placa de número
function Styles.trail(b, c)
	b:wheel("RearWheel", 0, 0, { radius = 1.1, width = 0.72, rim = c.Rim, spokes = 6, knobby = true })
	b:wheel("FrontWheel", -4.4, 0, { radius = 1.1, width = 0.55, rim = c.Rim, spokes = 6, knobby = true })
	b:forks(2.55, -3.65, c.ForkColor or Color3.fromRGB(240, 170, 30), 0.34)
	b:swingarm(CHROME)
	b:tubePair("FrameSpar", Vector3.new(0.28, 2.3, -3.55), Vector3.new(0.34, 0.8, -1.4), 0.18, c.Accent, M.Metal)
	b:tubePair("SubFrame", Vector3.new(0.3, 0.9, -1.4), Vector3.new(0.28, 1.9, 0.6), 0.13, c.Accent, M.Metal)
	b:engine(false, c.Accent)
	b:blob("Tank", Vector3.new(1.15, 0.85, 1.5), 0, 2.02, -2.85, -10, c.Color, M.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		b:wedge("Radiator", Vector3.new(0.14, 1.0, 1.25), side * 0.62, 1.6, -3.0, 0, 0, 0, c.Accent, M.SmoothPlastic)
		b:box("SideNumber", Vector3.new(0.08, 0.6, 0.95), side * 0.5, 1.5, -0.6, 0, 0, 0, c.Color, M.SmoothPlastic)
	end
	b:box("SeatPan", Vector3.new(0.85, 0.2, 2.6), 0, 1.75, -1.35, -3, 0, 0, DARK, M.SmoothPlastic)
	b:box("SeatCushion", Vector3.new(0.88, 0.3, 2.55), 0, 1.9, -1.35, -3, 0, 0, c.Accent, M.SmoothPlastic)
	-- para-lama traseiro longo e alto
	b:box("RearFender", Vector3.new(0.75, 0.12, 1.9), 0, 1.95, 0.85, -14, 0, 0, c.Color, M.SmoothPlastic)
	b:box("TailLight", Vector3.new(0.4, 0.15, 0.08), 0, 1.68, 1.25, 0, 0, 0, TAIL, M.Neon, { shadow = false })
	-- "bico" alto e placa de número na frente
	b:box("BeakFender", Vector3.new(0.6, 0.1, 1.9), 0, 2.15, -4.4, 8, 0, 0, c.Color, M.SmoothPlastic)
	b:wedge("Beak", Vector3.new(0.55, 0.35, 0.8), 0, 2.32, -4.25, 0, 0, 0, c.Color, M.SmoothPlastic)
	local plate = b:box("NumberPlate", Vector3.new(1.0, 0.95, 0.1), 0, 2.55, -3.95, -20, 0, 0, c.Accent, M.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 0.6)
	label.Position = UDim2.fromScale(0, 0.05)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = c.Color
	label.Text = "300"
	label.Parent = gui
	gui.Parent = plate
	local lens = b:box("Headlight", Vector3.new(0.4, 0.25, 0.08), 0, 2.32, -4.12, -20, 0, 0, LIGHT, M.Neon, { shadow = false })
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Brightness = 3
	light.Range = 26
	light.Parent = lens
	b:handlebar(2.85, -3.5, 1.2)
	for _, side in ipairs({ -1, 1 }) do
		b:wedge("HandGuard", Vector3.new(0.12, 0.35, 0.55), side * 1.05, 2.88, -3.7, 0, 0, 0, c.Accent, M.SmoothPlastic)
	end
	b:plate(1.4, 1.35, c.UserId)
	b:exhaust(
		{ Vector3.new(0.2, 1.1, -3.0), Vector3.new(0.45, 0.75, -2.3), Vector3.new(0.5, 1.2, -1.2) },
		{ Vector3.new(0.5, 1.2, -1.2), Vector3.new(0.55, 1.6, 0.55), 0.36 },
		CHROME, DARK
	)
end

-- Tigre 800: naked grande, tanque musculoso, farol duplo, dois escapes curtos
function Styles.naked(b, c)
	b:wheel("RearWheel", 0, 0, { radius = 1.1, width = 0.95, rim = c.Rim, spokes = 5 })
	b:wheel("FrontWheel", -4.4, 0, { radius = 1.1, width = 0.65, rim = c.Rim, spokes = 5 })
	b:forks(2.35, -3.6, c.ForkColor or Color3.fromRGB(230, 170, 40), 0.36)
	b:swingarm(Color3.fromRGB(150, 150, 160))
	b:tubePair("FrameSpar", Vector3.new(0.34, 2.1, -3.5), Vector3.new(0.42, 1.0, -1.45), 0.26, c.Accent, M.Metal)
	b:tubePair("SubFrame", Vector3.new(0.32, 1.05, -1.45), Vector3.new(0.28, 1.85, 0.3), 0.14, c.Accent, M.Metal)
	b:engine(true, c.Accent)
	for i = -1.5, 1.5 do -- quatro coletores na frente do motor
		b:tube("Header", Vector3.new(i * 0.22, 1.15, -3.0), Vector3.new(i * 0.18, 0.15, -2.7), 0.13, CHROME, M.Metal, { reflect = 0.3 })
	end
	b:box("Radiator", Vector3.new(1.35, 1.0, 0.18), 0, 1.25, -3.45, -10, 0, 0, DARK, M.Metal)
	b:blob("Tank", Vector3.new(1.6, 1.1, 2.0), 0, 2.05, -2.6, -6, c.Color, M.SmoothPlastic, { reflect = 0.1 })
	b:blob("TankStripe", Vector3.new(0.5, 1.16, 1.95), 0, 2.08, -2.6, -6, c.Accent, M.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		b:wedge("TankShroud", Vector3.new(0.14, 0.9, 1.3), side * 0.82, 1.7, -3.1, 0, 0, 0, c.Color, M.SmoothPlastic)
		b:wedge("ShroudAccent", Vector3.new(0.16, 0.35, 1.0), side * 0.83, 1.45, -3.15, 0, 0, 0, c.Accent, M.SmoothPlastic)
	end
	b:box("SeatPan", Vector3.new(1.05, 0.2, 1.8), 0, 1.72, -1.1, 0, 0, 0, DARK, M.SmoothPlastic)
	b:blob("SeatCushion", Vector3.new(1.08, 0.42, 1.85), 0, 1.86, -1.1, 0, SEAT, M.SmoothPlastic)
	b:wedge("TailCowl", Vector3.new(0.9, 0.6, 1.6), 0, 2.0, 0.35, 0, 0, 0, c.Color, M.SmoothPlastic)
	b:wedge("TailCowlAccent", Vector3.new(0.92, 0.2, 1.3), 0, 1.8, 0.45, 0, 0, 0, c.Accent, M.SmoothPlastic)
	b:box("TailLight", Vector3.new(0.6, 0.12, 0.08), 0, 2.05, 1.16, 0, 0, 0, TAIL, M.Neon, { shadow = false })
	b:box("FrontFender", Vector3.new(0.6, 0.1, 1.4), 0, 1.3, -4.45, 6, 0, 0, c.Color, M.SmoothPlastic)
	-- farol duplo agressivo
	b:wedge("HeadCowl", Vector3.new(0.95, 0.65, 0.5), 0, 2.2, -3.9, 0, 0, 0, DARK, M.SmoothPlastic)
	local lens
	for _, side in ipairs({ -1, 1 }) do
		lens = b:box("Headlight", Vector3.new(0.34, 0.2, 0.08), side * 0.2, 1.98, -4.15, 0, 0, side * 10, LIGHT, M.Neon, { shadow = false })
	end
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Brightness = 3
	light.Range = 30
	light.Parent = lens
	b:handlebar(2.62, -3.4, 1.05)
	b:mirrors(2.62, -3.4, 1.05, DARK)
	b:plate(1.05, 1.0, c.UserId)
	b:signals(0.85, 1.5, -3.9, 2.05, 0.5)
	-- escape duplo curto embaixo da rabeta
	b:exhaust(
		{ Vector3.new(0.3, 0.15, -2.4), Vector3.new(0.5, 0.35, -1.2) },
		{ Vector3.new(0.5, 0.35, -1.2), Vector3.new(0.6, 0.75, -0.1), 0.45 },
		Color3.fromRGB(90, 90, 100), CHROME
	)
	b:tube("ExhaustL", Vector3.new(-0.5, 0.35, -1.2), Vector3.new(-0.6, 0.75, -0.1), 0.45, Color3.fromRGB(90, 90, 100), M.Metal, { reflect = 0.3 })
end

-- Hornetão VIP: superesportiva dourada com carenagem completa e luz neon embaixo
function Styles.superbike(b, c)
	b:wheel("RearWheel", 0, 0, { radius = 1.1, width = 0.95, rim = c.Rim, spokes = 5 })
	b:wheel("FrontWheel", -4.4, 0, { radius = 1.1, width = 0.65, rim = c.Rim, spokes = 5 })
	b:forks(2.3, -3.55, c.Rim, 0.36)
	b:swingarm(c.Rim)
	b:engine(true, c.Accent)
	-- carenagem
	b:wedge("Nose", Vector3.new(1.3, 1.0, 1.3), 0, 2.05, -3.85, 0, 0, 0, c.Color, M.SmoothPlastic, { reflect = 0.12 })
	b:wedge("NoseAccent", Vector3.new(1.32, 0.35, 1.0), 0, 1.72, -3.92, 0, 0, 0, c.Accent, M.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		b:box("SideFairing", Vector3.new(0.12, 1.15, 2.2), side * 0.7, 1.15, -2.7, 0, 0, 0, c.Color, M.SmoothPlastic, { reflect = 0.12 })
		b:box("FairingNeon", Vector3.new(0.14, 0.1, 2.0), side * 0.71, 1.0, -2.7, 0, 0, 0, c.Glow, M.Neon, { shadow = false })
		b:wedge("FairingTip", Vector3.new(0.12, 1.15, 0.8), side * 0.7, 1.15, -4.2, 0, 0, 0, c.Color, M.SmoothPlastic)
		b:box("Headlight", Vector3.new(0.42, 0.14, 0.08), side * 0.32, 1.95, -4.45, 0, 0, side * 14, LIGHT, M.Neon, { shadow = false })
	end
	b:box("BellyPan", Vector3.new(1.3, 0.3, 2.0), 0, 0.2, -2.5, 0, 0, 0, c.Accent, M.SmoothPlastic)
	b:box("Windscreen", Vector3.new(1.0, 0.85, 0.05), 0, 2.72, -3.45, -55, 0, 0, Color3.fromRGB(60, 60, 70), M.Glass, { transparency = 0.35 })
	b:blob("Tank", Vector3.new(1.4, 0.95, 1.6), 0, 2.05, -2.45, -8, c.Color, M.SmoothPlastic, { reflect = 0.12 })
	b:blob("TankStripe", Vector3.new(0.4, 1.0, 1.55), 0, 2.08, -2.45, -8, c.Accent, M.SmoothPlastic)
	b:box("SeatPan", Vector3.new(1.0, 0.2, 1.5), 0, 1.75, -1.2, 0, 0, 0, DARK, M.SmoothPlastic)
	b:blob("SeatCushion", Vector3.new(1.0, 0.36, 1.5), 0, 1.88, -1.2, 0, SEAT, M.SmoothPlastic)
	b:wedge("TailCowl", Vector3.new(1.0, 0.75, 1.9), 0, 2.08, 0.35, 0, 0, 0, c.Color, M.SmoothPlastic, { reflect = 0.12 })
	b:wedge("TailAccent", Vector3.new(1.02, 0.25, 1.6), 0, 1.85, 0.45, 0, 0, 0, c.Accent, M.SmoothPlastic)
	b:box("TailLight", Vector3.new(0.75, 0.12, 0.08), 0, 2.2, 1.3, 0, 0, 0, TAIL, M.Neon, { shadow = false })
	b:box("FrontFender", Vector3.new(0.6, 0.1, 1.4), 0, 1.3, -4.45, 6, 0, 0, c.Accent, M.SmoothPlastic)
	b:handlebar(2.35, -3.35, 0.85)
	b:plate(1.1, 1.0, c.UserId)
	b:signals(0.9, 1.5, -4.2, 1.6, 0.5)
	-- luz neon por baixo (o charme do VIP)
	local glow = b:box("Underglow", Vector3.new(0.8, 0.06, 3.2), 0, 0.05, -2.2, 0, 0, 0, c.Glow, M.Neon, { shadow = false })
	local point = Instance.new("PointLight")
	point.Color = c.Glow
	point.Brightness = 2
	point.Range = 10
	point.Parent = glow
	b:exhaust(
		{ Vector3.new(0.3, 0.2, -2.5), Vector3.new(0.45, 0.4, -1.0) },
		{ Vector3.new(0.45, 0.4, -1.0), Vector3.new(0.55, 0.85, 0.2), 0.42 },
		c.Rim, DARK
	)
end

local DEFAULT_PALETTE = {
	Accent = Color3.fromRGB(245, 245, 245),
	Rim = Color3.fromRGB(40, 40, 45),
	Glow = Color3.fromRGB(0, 255, 230),
}

-- Monta o visual dentro de `visual`, preso ao `pivot`. Devolve o DriverSeat.
function BikeArt.Build(visual, pivot, cfg, scale, userId)
	local b = newBuilder(visual, pivot, scale)
	local c = {
		Color = cfg.Color,
		Accent = cfg.Accent or DEFAULT_PALETTE.Accent,
		Rim = cfg.Rim or DEFAULT_PALETTE.Rim,
		Glow = cfg.Glow or DEFAULT_PALETTE.Glow,
		ForkColor = cfg.ForkColor,
		UserId = userId or 0,
	}
	local style = Styles[cfg.Style or "street"] or Styles.street
	style(b, c)
	return b:seatPart(scale)
end

return BikeArt
