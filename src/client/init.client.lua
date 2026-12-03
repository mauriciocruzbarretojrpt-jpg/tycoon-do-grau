--[[
	Tycoon do Grau - ponto de entrada do cliente.
]]

local Controllers = script:WaitForChild("Controllers")

local order = {
	"HUD",
	"ButtonLabels",
	"BikeController",
	"WheelieController",
	"RagdollClient",
}

for _, name in ipairs(order) do
	local controller = require(Controllers:WaitForChild(name))
	local ok, err = pcall(controller.Start)
	if not ok then
		warn("[Client] Falha ao iniciar " .. name .. ": " .. tostring(err))
	end
end
