--[[
	Tycoon do Grau - ponto de entrada do servidor.
	A ordem importa: mapa -> dados -> passes -> oficina -> motos -> grau.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Cria os RemoteEvents antes de qualquer cliente procurar por eles
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Services = script:WaitForChild("Services")

local MapBuilder = require(Services.MapBuilder)
MapBuilder.EnsureMap()

local order = {
	"DataService",
	"MonetizationService",
	"TycoonService",
	"BikeService",
	"WheelieService",
}

for _, name in ipairs(order) do
	local service = require(Services[name])
	local ok, err = pcall(service.Init)
	if not ok then
		warn("[Server] Falha ao iniciar " .. name .. ": " .. tostring(err))
	end
end

print("[Tycoon do Grau] servidor pronto")
