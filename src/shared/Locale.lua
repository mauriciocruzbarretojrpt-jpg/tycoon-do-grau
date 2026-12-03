--[[
	Textos PT-BR / EN (GDD: tradução nativa desde o dia 1).
	Uso: Locale.T(lang, "Key", ...)  -> string.format com os argumentos.
]]

local Locale = {}

local STRINGS = {
	pt = {
		Cash = "Grana",
		Grau = "GRAU",
		Garage = "Garagem",
		Shop = "Loja",
		Close = "Fechar",
		Ride = "Pilotar",
		Locked = "Libere na oficina",
		VipLocked = "Game Pass VIP",
		Owned = "Já é seu",
		ComingSoon = "Em breve",
		Buy = "Comprar",
		NotEnoughCash = "Grana insuficiente!",
		NeedOwnPlot = "Esse terreno não é seu.",
		Purchased = "Comprado: %s",
		BikeUnlocked = "Moto liberada: %s!",
		WheelieBanked = "+%s  •  grau de %.1fs",
		WheelieCrash = "CAIU! Perdeu %s",
		Combo = "x%.1f",
		HoldToWheelie = "Segure GRAU (Shift no PC)",
		HoldToWheelieTouch = "Segure o botão GRAU para empinar",
		ServerBoost = "BOOST 2x NO SERVIDOR! %s",
		BoostActivated = "%s ativou Boost 2x para o servidor!",
		PassesHeader = "Game Passes",
		ProductsHeader = "Pacotes de Grana",
		NoPlot = "Todos os terrenos estão ocupados.",
		Speed = "%d km/h",
	},
	en = {
		Cash = "Cash",
		Grau = "WHEELIE",
		Garage = "Garage",
		Shop = "Shop",
		Close = "Close",
		Ride = "Ride",
		Locked = "Unlock in your shop",
		VipLocked = "VIP Game Pass",
		Owned = "Owned",
		ComingSoon = "Soon",
		Buy = "Buy",
		NotEnoughCash = "Not enough cash!",
		NeedOwnPlot = "This is not your plot.",
		Purchased = "Purchased: %s",
		BikeUnlocked = "Bike unlocked: %s!",
		WheelieBanked = "+%s  •  %.1fs wheelie",
		WheelieCrash = "CRASHED! Lost %s",
		Combo = "x%.1f",
		HoldToWheelie = "Hold WHEELIE (Shift on PC)",
		HoldToWheelieTouch = "Hold the WHEELIE button",
		ServerBoost = "2x SERVER BOOST! %s",
		BoostActivated = "%s activated a 2x Boost for the server!",
		PassesHeader = "Game Passes",
		ProductsHeader = "Cash Packs",
		NoPlot = "All plots are taken.",
		Speed = "%d km/h",
	},
}

function Locale.LangOf(player)
	local id = player and player.LocaleId or "en-us"
	if string.sub(string.lower(id), 1, 2) == "pt" then
		return "pt"
	end
	return "en"
end

function Locale.T(lang, key, ...)
	local tbl = STRINGS[lang] or STRINGS.en
	local text = tbl[key] or STRINGS.en[key] or key
	if select("#", ...) > 0 then
		return string.format(text, ...)
	end
	return text
end

-- Escolhe o campo certo de uma tabela { pt = ..., en = ... }
function Locale.Pick(lang, names)
	if type(names) ~= "table" then
		return tostring(names)
	end
	return names[lang] or names.en or names.pt or "?"
end

return Locale
