--[[
	Game Passes e Developer Products (GDD 4).

	Os IDs vêm do Creator Dashboard (depois de publicar o jogo no Grupo).
	Para colar todos de uma vez, sem editar este arquivo à mão:
	  node tools/set-ids.js DoubleCash=123456 CashSmall=789012 ...
	Enquanto o Id for 0 o item aparece na loja como "Em breve" e é ignorado.

	SuggestedRobux é só a sugestão de preço para criar no Dashboard
	(veja GUIA-MONETIZACAO.md). A loja mostra o preço REAL lido do Roblox.
]]

return {
	-- true: no Studio todo jogador ganha todos os passes (para testar os efeitos)
	GiveAllPassesInStudio = false,

	Passes = {
		DoubleCash = {
			Id = 0,
			SuggestedRobux = 249,
			Name = { pt = "2x Dinheiro", en = "2x Cash" },
			Description = { pt = "Dobra os ganhos na oficina e na rua.", en = "Doubles shop and street earnings." },
		},
		AutoBalance = {
			Id = 0,
			SuggestedRobux = 149,
			Name = { pt = "Grau Fácil", en = "Easy Wheelie" },
			Description = { pt = "Equilíbrio muito mais tranquilo.", en = "Much easier wheelie balance." },
		},
		VipBike = {
			Id = 0,
			SuggestedRobux = 299,
			Name = { pt = "Moto VIP", en = "VIP Bike" },
			Description = { pt = "Libera o Hornetão VIP logo de cara.", en = "Unlocks the Hornet VIP right away." },
			UnlocksBike = "Hornetao",
		},
		ExhaustFire = {
			Id = 0,
			SuggestedRobux = 99,
			Name = { pt = "Escape Só o Cano", en = "Straight Pipe" },
			Description = { pt = "Fogo no escapamento durante o grau.", en = "Exhaust flames while wheeling." },
		},
	},

	Products = {
		-- Proporcional à progressão (Tigre 800 custa $360K): o Mega adianta ~30 min, não pula o jogo
		CashSmall = {
			Id = 0, SuggestedRobux = 25, Cash = 1500,
			Name = { pt = "Pacote Pequeno", en = "Small Pack" },
		},
		CashMedium = {
			Id = 0, SuggestedRobux = 79, Cash = 7500,
			Name = { pt = "Pacote Médio", en = "Medium Pack" },
		},
		CashLarge = {
			Id = 0, SuggestedRobux = 199, Cash = 30000,
			Name = { pt = "Pacote Grande", en = "Large Pack" },
		},
		CashMega = {
			Id = 0, SuggestedRobux = 499, Cash = 120000,
			Name = { pt = "Pacote Mega", en = "Mega Pack" },
		},
		ServerBoost = {
			Id = 0, SuggestedRobux = 79,
			Duration = 15 * 60,
			Multiplier = 2,
			Name = { pt = "Boost 2x no Servidor (15 min)", en = "2x Server Boost (15 min)" },
		},
	},
}
