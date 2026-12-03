--[[
	Números de balanceamento. Mexa aqui, não no código dos sistemas.
]]

return {
	StartingCash = 100,
	AutosaveInterval = 60, -- segundos
	RagdollTime = 3, -- segundos caído depois de perder o grau

	Wheelie = {
		-- Servidor (dinheiro)
		BaseRate = 6, -- $/s no grau, zona verde, moto x1, sem combo
		ZoneMultiplier = { [1] = 1, [2] = 2.5 }, -- 1 = verde, 2 = vermelha ("ralando a placa")
		ComboGrowth = 0.15, -- +15% por segundo seguido no grau
		ComboMax = 4, -- teto do multiplicador de combo
		MinSpeed = 10, -- studs/s mínimos para o grau contar

		-- Cliente (sensação do equilíbrio). Ângulo vai de 0 (chão) a 1 (cai pra trás)
		-- Ajustado com tools/sim-grau.js (03/12/2026): verde é seguro para todos;
		-- vermelho paga ~2x e só jogador de reflexo rápido segura sem cair.
		MaxPitchDegrees = 75, -- ângulo visual quando o ponteiro chega em 1
		Lift = 2.5, -- força para cima enquanto segura o botão
		Drop = 4.7, -- força para baixo ao soltar
		BalancePoint = 0.64, -- acima disso a moto "quer" continuar subindo
		Instability = 1.3, -- quanto ela "quer" subir acima do BalancePoint
		Damping = 4.4,
		GreenStart = 0.12, -- abaixo disso ainda não conta
		RedStart = 0.66, -- zona de bônus
		CrashAt = 1,

		-- Game Pass Auto-Equilíbrio
		AutoBalanceInstabilityScale = 0.5,
		AutoBalanceDampingBonus = 1.5,
	},
}
