--[[
	Todos os RemoteEvents num lugar só.
	Servidor cria; cliente espera.

	Cliente -> Servidor
	  WheelieUpdate(zone: 0|1|2, angle: number)  estado do grau (~5x por segundo)
	  WheelieCrash()                             perdeu o equilíbrio
	  SpawnBike(bikeId: string)                  pedir moto na garagem

	Servidor -> Cliente
	  WheelieStatus(pending, multiplier)         combo atual
	  WheelieResult(info)                        { banked, seconds } ou { crashed, lost }
	  Ragdoll(enabled, impulse)                  cair / levantar
	  Notify(key, ...)                           mensagem localizada no cliente
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"WheelieUpdate",
	"WheelieCrash",
	"SpawnBike",
	"WheelieStatus",
	"WheelieResult",
	"Ragdoll",
	"Notify",
}

local Remotes = {}

if RunService:IsServer() then
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in ipairs(NAMES) do
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		Remotes[name] = remote
	end
else
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in ipairs(NAMES) do
		Remotes[name] = folder:WaitForChild(name)
	end
end

return Remotes
