--[[
	Itens da oficina (GDD 3.2). Cada item vira um botão no chão do terreno.

	Coordenadas no espaço LOCAL do terreno:
	  origem = centro do topo do piso do terreno (80 x 80 studs)
	  -Z     = frente, virada para a avenida
	  +X     = direita de quem olha para a avenida

	Requires     id do item que precisa estar comprado antes (ou nil)
	Income       renda passiva por segundo (mecânicos, elevadores, ...)
	UnlocksBike  id da moto liberada ao comprar
	Slot         posição do botão na grade da frente (1..20)

	Arte: se existir ServerStorage.TycoonItems.<Id> (Model com PrimaryPart),
	ele é usado no lugar do bloco placeholder, posicionado em Offset.
]]

local TycoonItems = {}

local function cf(x, y, z, ry)
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(ry or 0), 0)
end

TycoonItems.List = {
	{
		Id = "Piso", Slot = 1, Price = 30,
		Name = { pt = "Piso da Oficina", en = "Shop Floor" },
		Offset = cf(0, 0.5, 10), Size = Vector3.new(50, 1, 40),
		Color = Color3.fromRGB(120, 120, 125), Material = Enum.Material.Concrete,
	},
	{
		Id = "ParedeEsq", Slot = 2, Price = 80, Requires = "Piso",
		Name = { pt = "Parede Esquerda", en = "Left Wall" },
		Offset = cf(-25, 8, 10), Size = Vector3.new(1, 14, 40),
		Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.Brick,
	},
	{
		Id = "ParedeDir", Slot = 3, Price = 80, Requires = "Piso",
		Name = { pt = "Parede Direita", en = "Right Wall" },
		Offset = cf(25, 8, 10), Size = Vector3.new(1, 14, 40),
		Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.Brick,
	},
	{
		Id = "ParedeFundo", Slot = 4, Price = 150, Requires = "Piso",
		Name = { pt = "Parede do Fundo", en = "Back Wall" },
		Offset = cf(0, 8, 30), Size = Vector3.new(50, 14, 1),
		Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.Brick,
	},
	{
		Id = "Bancada", Slot = 5, Price = 250, Requires = "ParedeFundo", Income = 1,
		Name = { pt = "Bancada", en = "Workbench" },
		Offset = cf(-17, 2.5, 26), Size = Vector3.new(10, 3, 3),
		Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood,
	},
	{
		Id = "Ferramentas", Slot = 6, Price = 400, Requires = "Bancada", Income = 2,
		Name = { pt = "Painel de Ferramentas", en = "Tool Board" },
		Offset = cf(-17, 7, 29), Size = Vector3.new(8, 5, 0.5),
		Color = Color3.fromRGB(200, 40, 40), Material = Enum.Material.Metal,
	},
	{
		Id = "EstoquePneus", Slot = 7, Price = 600, Requires = "ParedeDir", Income = 3,
		Name = { pt = "Estoque de Pneus", en = "Tire Stock" },
		Offset = cf(19, 3.5, 25), Size = Vector3.new(6, 6, 6),
		Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Fabric,
	},
	{
		Id = "Elevador1", Slot = 8, Price = 900, Requires = "Bancada", Income = 4,
		Name = { pt = "Elevador de Moto", en = "Bike Lift" },
		Offset = cf(-10, 1.5, 12), Size = Vector3.new(4, 1, 9),
		Color = Color3.fromRGB(250, 200, 30), Material = Enum.Material.Metal,
	},
	{
		Id = "Mecanico1", Slot = 9, Price = 1300, Requires = "Elevador1", Income = 6,
		Name = { pt = "Mecânico Júnior", en = "Junior Mechanic" },
		Offset = cf(-14, 3.5, 12), Size = Vector3.new(2, 5, 1.5),
		Color = Color3.fromRGB(40, 80, 200), Material = Enum.Material.SmoothPlastic,
	},
	{
		Id = "LiberaGC160", Slot = 10, Price = 1800, Requires = "Elevador1", UnlocksBike = "GC160",
		Name = { pt = "Liberar GC 160", en = "Unlock GC 160" },
		Offset = cf(-16, 1, -4), Size = Vector3.new(6, 1, 10),
		Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.DiamondPlate,
	},
	{
		Id = "Telhado", Slot = 11, Price = 4000, Requires = "ParedeFundo",
		Name = { pt = "Telhado", en = "Roof" },
		Offset = cf(0, 15.5, 10), Size = Vector3.new(52, 1, 42),
		Color = Color3.fromRGB(90, 90, 95), Material = Enum.Material.CorrodedMetal,
	},
	{
		Id = "Neon", Slot = 12, Price = 7000, Requires = "Telhado", Income = 10,
		Name = { pt = "Iluminação Neon", en = "Neon Lights" },
		Offset = cf(0, 14.5, -9.5), Size = Vector3.new(48, 0.5, 0.5),
		Color = Color3.fromRGB(0, 255, 230), Material = Enum.Material.Neon,
	},
	{
		Id = "Elevador2", Slot = 13, Price = 11000, Requires = "Mecanico1", Income = 14,
		Name = { pt = "Elevador de Moto 2", en = "Bike Lift 2" },
		Offset = cf(0, 1.5, 12), Size = Vector3.new(4, 1, 9),
		Color = Color3.fromRGB(250, 200, 30), Material = Enum.Material.Metal,
	},
	{
		Id = "Mecanico2", Slot = 14, Price = 17000, Requires = "Elevador2", Income = 20,
		Name = { pt = "Mecânico Brabo", en = "Pro Mechanic" },
		Offset = cf(4, 3.5, 12), Size = Vector3.new(2, 5, 1.5),
		Color = Color3.fromRGB(40, 160, 80), Material = Enum.Material.SmoothPlastic,
	},
	{
		Id = "LiberaFazerinha250", Slot = 15, Price = 26000, Requires = "Mecanico2", UnlocksBike = "Fazerinha250",
		Name = { pt = "Liberar Fazerinha 250", en = "Unlock Fazerinha 250" },
		Offset = cf(-6, 1, -4), Size = Vector3.new(6, 1, 10),
		Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.DiamondPlate,
	},
	{
		Id = "Letreiro", Slot = 16, Price = 45000, Requires = "Neon", Income = 30,
		Name = { pt = "Letreiro da Oficina", en = "Shop Sign" },
		Offset = cf(0, 19.5, -9.5), Size = Vector3.new(30, 6, 1),
		Color = Color3.fromRGB(20, 20, 25), Material = Enum.Material.SmoothPlastic,
		SignText = "OFICINA DO GRAU",
	},
	{
		Id = "AreaVIP", Slot = 17, Price = 70000, Requires = "Letreiro", Income = 45,
		Name = { pt = "Área VIP", en = "VIP Area" },
		Offset = cf(16, 1.3, -1), Size = Vector3.new(14, 0.6, 12),
		Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Glass,
	},
	{
		Id = "LiberaXTrail300", Slot = 18, Price = 100000, Requires = "AreaVIP", UnlocksBike = "XTrail300",
		Name = { pt = "Liberar X-Trail 300", en = "Unlock X-Trail 300" },
		Offset = cf(4, 1, -4), Size = Vector3.new(6, 1, 10),
		Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.DiamondPlate,
	},
	{
		Id = "Mecanico3", Slot = 19, Price = 170000, Requires = "Mecanico2", Income = 70,
		Name = { pt = "Chefe de Oficina", en = "Shop Boss" },
		Offset = cf(12, 3.5, 12), Size = Vector3.new(2, 5, 1.5),
		Color = Color3.fromRGB(150, 40, 180), Material = Enum.Material.SmoothPlastic,
	},
	{
		Id = "LiberaTigre800", Slot = 20, Price = 360000, Requires = "LiberaXTrail300", UnlocksBike = "Tigre800",
		Name = { pt = "Liberar Tigre 800", en = "Unlock Tigre 800" },
		Offset = cf(-16, 1, 5) , Size = Vector3.new(6, 1, 10),
		Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.DiamondPlate,
	},
}

TycoonItems.ById = {}
for _, item in ipairs(TycoonItems.List) do
	TycoonItems.ById[item.Id] = item
end

-- Grade de botões na frente do terreno: 5 colunas x 4 linhas
function TycoonItems.ButtonOffset(slot)
	local index = slot - 1
	local col = index % 5
	local row = math.floor(index / 5)
	return CFrame.new(-24 + col * 12, 0.3, -36 + row * 7)
end

return TycoonItems
