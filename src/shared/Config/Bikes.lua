--[[
	Motos do jogo (GDD 3.3). Nomes genéricos: NUNCA usar marcas reais.

	MaxSpeed      studs/s em linha reta
	Acceleration  studs/s²
	TurnSpeed     rad/s em velocidade máxima
	WheelieMult   multiplicador de dinheiro no grau
	Stability     >1 = mais fácil equilibrar o grau
	Scale         tamanho do modelo placeholder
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
		Color = Color3.fromRGB(235, 70, 70),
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
		Color = Color3.fromRGB(40, 40, 45),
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
		Color = Color3.fromRGB(30, 90, 200),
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
		Color = Color3.fromRGB(245, 245, 245),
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
		Color = Color3.fromRGB(240, 140, 20),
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
		Color = Color3.fromRGB(255, 205, 40),
		VipOnly = true,
	},
}

function Bikes.Get(id)
	return Bikes.List[id]
end

return Bikes
