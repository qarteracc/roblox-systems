--!strict
-- Shift locks the camera behind your shoulder and hides the cursor. Press it again to let go.
-- Roblox's own shift lock only works for players who turned it on in their settings, so the game has its own.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local UserGameSettings = UserSettings():GetService("UserGameSettings")

local SHOULDER = Vector3.new(1.75, 0, 0)

local locked = false

local function follow()
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	UserGameSettings.RotationType = Enum.RotationType.CameraRelative
	local camera = workspace.CurrentCamera
	-- In first person there is no shoulder to look over.
	if (camera.CFrame.Position - camera.Focus.Position).Magnitude > 1 then
		-- Characters turn towards the Focus, so it has to move over with the camera or you stand at an angle.
		camera.Focus += camera.CFrame:VectorToWorldSpace(SHOULDER)
		camera.CFrame *= CFrame.new(SHOULDER)
	end
end

local function setLocked(on: boolean)
	if on == locked then
		return
	end
	locked = on
	UserInputService.MouseIconEnabled = not on
	if on then
		RunService:BindToRenderStep("ShiftLock", Enum.RenderPriority.Camera.Value + 1, follow)
	else
		RunService:UnbindFromRenderStep("ShiftLock")
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserGameSettings.RotationType = Enum.RotationType.MovementRelative
	end
end

local context = Instance.new("InputContext")
context.Name = "ShiftLockContext"
local action = Instance.new("InputAction")
action.Name = "ShiftLock"
local binding = Instance.new("InputBinding")
binding.KeyCode = Enum.KeyCode.LeftShift
binding.Parent = action
action.Parent = context
context.Parent = ReplicatedStorage

action.Pressed:Connect(function()
	setLocked(not locked)
end)
