--[[
	RagdollClient: o estado do Humanoid é do cliente, então a queda
	(Physics) e o levantar (GettingUp) são feitos aqui.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local ClientState = require(script.Parent.Parent.ClientState)

local player = Players.LocalPlayer

local RagdollClient = {}

local collideConn = nil

local function setLimbCollision(character, on)
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.CanCollide = on
		end
	end
end

local function enable(impulse)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end
	ClientState.Locked = true
	humanoid.Sit = false
	humanoid.AutoRotate = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	-- o Humanoid reseta CanCollide dos membros; força a colisão enquanto caído
	if collideConn then
		collideConn:Disconnect()
	end
	collideConn = RunService.Stepped:Connect(function()
		if character.Parent then
			setLimbCollision(character, true)
		end
	end)

	if typeof(impulse) == "Vector3" then
		root:ApplyImpulse(impulse * root.AssemblyMass)
		root:ApplyAngularImpulse(Vector3.new(math.random(-20, 20), 0, math.random(-20, 20)) * root.AssemblyMass)
	end
end

local function disable()
	if collideConn then
		collideConn:Disconnect()
		collideConn = nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		setLimbCollision(character, false)
		humanoid.AutoRotate = true
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	ClientState.Locked = false
end

function RagdollClient.Start()
	Remotes.Ragdoll.OnClientEvent:Connect(function(enabled, impulse)
		if enabled then
			enable(impulse)
		else
			disable()
		end
	end)
	player.CharacterAdded:Connect(function()
		if collideConn then
			collideConn:Disconnect()
			collideConn = nil
		end
		ClientState.Locked = false
	end)
end

return RagdollClient
