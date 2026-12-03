--[[
	Ragdoll: troca as juntas Motor6D por BallSocketConstraints (R15 e R6).
	O cliente dono do personagem coloca o Humanoid no estado Physics
	(ver client/Controllers/RagdollClient).
]]

local Ragdoll = {}

local SKIP = {
	Root = true, -- R15: LowerTorso <-> HumanoidRootPart
	RootJoint = true, -- R6
}

function Ragdoll.Enable(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or character:GetAttribute("Ragdolled") then
		return false
	end
	character:SetAttribute("Ragdolled", true)
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false

	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and not SKIP[motor.Name] and motor.Part0 and motor.Part1 then
			local a0 = Instance.new("Attachment")
			a0.Name = "RagdollA0"
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0

			local a1 = Instance.new("Attachment")
			a1.Name = "RagdollA1"
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1

			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "RagdollSocket"
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.TwistLimitsEnabled = true
			socket.UpperAngle = 70
			socket.TwistLowerAngle = -45
			socket.TwistUpperAngle = 45
			socket.Parent = motor.Part0

			motor.Enabled = false
		end
	end
	return true
end

function Ragdoll.Disable(character)
	if not character:GetAttribute("Ragdolled") then
		return
	end
	character:SetAttribute("Ragdolled", nil)
	for _, d in ipairs(character:GetDescendants()) do
		if d.Name == "RagdollSocket" or d.Name == "RagdollA0" or d.Name == "RagdollA1" then
			d:Destroy()
		elseif d:IsA("Motor6D") then
			d.Enabled = true
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.RequiresNeck = true
	end
end

return Ragdoll
