--!strict
-- One R6 dummy stands in the middle of the arena. It comes back three seconds after it dies.

local Players = game:GetService("Players")

local RESPAWN_SECONDS = 3
local RETURN_SECONDS = 4
local YELLOW, BLUE, GREEN = Color3.fromHex("#F5CD30"), Color3.fromHex("#0D69AC"), Color3.fromHex("#4B974B")
local MIDDLE = CFrame.new(0, 4, 0) * CFrame.Angles(0, math.pi, 0) -- faces the south spawn

local Dummies = {}

local function spawnDummy()
	local look = Instance.new("HumanoidDescription")
	-- Classic colours: a blank description comes out black.
	look.HeadColor, look.LeftArmColor, look.RightArmColor = YELLOW, YELLOW, YELLOW
	look.TorsoColor = BLUE
	look.LeftLegColor, look.RightLegColor = GREEN, GREEN
	local dummy = Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R6)
	dummy.Name = "Dummy"
	dummy:PivotTo(MIDDLE)
	dummy.Parent = workspace

	local humanoid = dummy:WaitForChild("Humanoid") :: Humanoid

	-- After a knockdown Roblox can decide it tripped and keep it on the floor for three more seconds, so tripping is off.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)

	-- Walks back to the middle once nobody has hit it for a while, so a kick doesn't leave it by the cliffs.
	local lastHit = os.clock()
	humanoid.HealthChanged:Connect(function()
		lastHit = os.clock()
	end)
	task.spawn(function()
		while dummy.Parent and humanoid.Health > 0 do
			task.wait(1)
			local away = (dummy:GetPivot().Position - MIDDLE.Position) * Vector3.new(1, 0, 1)
			if os.clock() - lastHit > RETURN_SECONDS and away.Magnitude > 3 then
				humanoid:MoveTo(MIDDLE.Position)
			end
		end
	end)

	humanoid.Died:Once(function()
		task.wait(RESPAWN_SECONDS)
		dummy:Destroy()
		spawnDummy()
	end)
end

function Dummies.spawnAll()
	spawnDummy()
end

return Dummies
