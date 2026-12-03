--[[
	Motos do jogo (GDD 3.3). Nomes genéricos: NUNCA usar marcas reais.

	MaxSpeed      studs/s em linha reta
	Acceleration  studs/s²
	TurnSpeed     rad/s em velocidade máxima
	WheelieMult   multiplicador de dinheiro no grau
	Stability     >1 = mais fácil equilibrar o grau
	Scale         tamanho do modelo
	Style         visual em BikeArt.lua: scooter, street, sport, trail, naked, superbike
	Color/Accent  cor principal e cor de detalhe; Rim = aros; Glow = neon (VIP)
	VipOnly       só libera com o Game Pass "Moto VIP"
]]

local Bikes = {}

Bikes.Default = "Popinha50"

Bikes.Order = { "Popinha50", "GC160", "Fazerinha250", "XTrail300", "Tigre800", "Hornetao" }

Bikes.List = {
	Popinha50 = {
		DisplayName = { pt = "Popinha 50", en = "Popinha 50" },
		Tier = 1,
		MaxSpeed = 38,
		Acceleration = 16,
		TurnSpeed = 2.4,
		WheelieMult = 1,
		Stability = 1.15,
		Scale = 0.85,
		Style = "scooter",
		Color = Color3.fromRGB(255, 75, 120),
		Accent = Color3.fromRGB(255, 240, 215),
		Rim = Color3.fromRGB(235, 235, 240),
	},
	GC160 = {
		DisplayName = { pt = "GC 160", en = "GC 160" },
		Tier = 2,
		MaxSpeed = 52,
		Acceleration = 22,
		TurnSpeed = 2.2,
		WheelieMult = 1.8,
		Stability = 1.05,
		Scale = 0.95,
		Style = "street",
		Color = Color3.fromRGB(230, 30, 45),
		Accent = Color3.fromRGB(250, 250, 250),
		Rim = Color3.fromRGB(30, 30, 35),
	},
	Fazerinha250 = {
		DisplayName = { pt = "Fazerinha 250", en = "Fazerinha 250" },
		Tier = 2,
		MaxSpeed = 64,
		Acceleration = 28,
		TurnSpeed = 2.1,
		WheelieMult = 2.8,
		Stability = 1,
		Scale = 1,
		Style = "sport",
		Color = Color3.fromRGB(25, 95, 235),
		Accent = Color3.fromRGB(255, 255, 255),
		Rim = Color3.fromRGB(255, 210, 30),
	},
	XTrail300 = {
		DisplayName = { pt = "X-Trail 300", en = "X-Trail 300" },
		Tier = 3,
		MaxSpeed = 72,
		Acceleration = 34,
		TurnSpeed = 2.1,
		WheelieMult = 4.5,
		Stability = 0.95,
		Scale = 1.1,
		Style = "trail",
		Color = Color3.fromRGB(130, 235, 30),
		Accent = Color3.fromRGB(30, 30, 35),
		Rim = Color3.fromRGB(230, 230, 235),
	},
	Tigre800 = {
		DisplayName = { pt = "Tigre 800", en = "Tigre 800" },
		Tier = 3,
		MaxSpeed = 88,
		Acceleration = 42,
		TurnSpeed = 2,
		WheelieMult = 7,
		Stability = 0.9,
		Scale = 1.15,
		Style = "naked",
		Color = Color3.fromRGB(255, 120, 0),
		Accent = Color3.fromRGB(25, 25, 30),
		Rim = Color3.fromRGB(255, 120, 0),
	},
	Hornetao = {
		DisplayName = { pt = "Hornetão VIP", en = "Hornet VIP" },
		Tier = 4,
		MaxSpeed = 95,
		Acceleration = 48,
		TurnSpeed = 2,
		WheelieMult = 6,
		Stability = 1,
		Scale = 1.15,
		Style = "superbike",
		Color = Color3.fromRGB(255, 200, 20),
		Accent = Color3.fromRGB(20, 20, 25),
		Rim = Color3.fromRGB(240, 175, 30),
		Glow = Color3.fromRGB(0, 240, 255),
		VipOnly = true,
	},
}

function Bikes.Get(id)
	return Bikes.List[id]
end

return Bikes
