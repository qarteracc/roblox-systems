--!strict
-- Turns the object under the mouse red, sends the click to the server, and plays the effects.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local folder = ReplicatedStorage:WaitForChild("ClickToDelete")
local Config = require(folder:WaitForChild("Config"))
local deleteRemote = folder:WaitForChild("DeleteObject") :: RemoteEvent
local deleteAction = folder:WaitForChild("Input"):WaitForChild("Delete") :: InputAction

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "ClickToDelete"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None -- so positions match the mouse
gui.Parent = player:WaitForChild("PlayerGui")

local highlight = Instance.new("Highlight")
highlight.FillColor = Color3.fromRGB(255, 0, 0)
highlight.FillTransparency = 0.7
highlight.OutlineColor = Color3.new(0, 0, 0)
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Parent = gui

local sound = Instance.new("Sound")
sound.SoundId = Config.SoundId
sound.Volume = 3 -- this recording is very quiet
sound.Parent = gui

local function makeCircle(): Frame
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.BackgroundColor3 = Color3.new(1, 1, 1)
	circle.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle
	circle.Parent = gui
	return circle
end

-- A small dot instead of the mouse arrow.
local dot = makeCircle()
dot.Size = UDim2.fromOffset(6, 6)
dot.ZIndex = 2
local ring = Instance.new("UIStroke")
ring.Thickness = 2
ring.Parent = dot
UserInputService.MouseIconEnabled = false

-- These block clicks on anything behind them, even when they look empty.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

local function findTarget(mouse: Vector2): Model?
	local camera = workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: Instance }
	local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)

	-- The mouse hits one part, so go up until we reach the whole object.
	local object: Instance? = result and result.Instance
	while object and not Config.canDelete(player.Character, object) do
		object = object.Parent
	end
	return object :: Model?
end

RunService.PreRender:Connect(function()
	local mouse = UserInputService:GetMouseLocation()
	dot.Position = UDim2.fromOffset(mouse.X, mouse.Y)
	highlight.Adornee = findTarget(mouse)
end)

local function playCircle(mouse: Vector2)
	local height = gui.AbsoluteSize.Y
	local circle = makeCircle()
	circle.Position = UDim2.fromOffset(mouse.X, mouse.Y)
	circle.Size = UDim2.fromOffset(height * 0.05, height * 0.05)
	circle.BackgroundTransparency = 0.1
	local tween = TweenService:Create(circle, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
		Size = UDim2.fromOffset(height * 0.15, height * 0.15),
		BackgroundTransparency = 1,
	})
	tween.Completed:Once(function()
		circle:Destroy()
	end)
	tween:Play()
end

deleteAction.Pressed:Connect(function()
	local mouse = UserInputService:GetMouseLocation()
	local target = findTarget(mouse)
	if target then
		deleteRemote:FireServer(target)
		playCircle(mouse)
		sound.PlaybackSpeed = 1.3 + math.random() * 0.2 -- a little different every time
		sound:Play()
	end
end)

-- Jumps up fast, then hangs there while it fades.
local function floatAway(object: Instance)
	if not object:IsA("Model") then
		return
	end
	local start = object:GetPivot()
	local looks: { [any]: number } = {}
	for _, thing in object:GetDescendants() do
		if thing:IsA("BasePart") or thing:IsA("Decal") then
			looks[thing] = thing.Transparency
		end
	end

	local elapsed = 0
	while elapsed < Config.FadeTime and object.Parent do
		elapsed += RunService.PreRender:Wait()
		local rise = math.min(elapsed / Config.RiseTime, 1)
		rise = TweenService:GetValue(rise, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
		object:PivotTo(start + Vector3.yAxis * Config.RiseHeight * rise)
		local fade = math.min(elapsed / Config.FadeTime, 1)
		for thing, transparency in looks do
			thing.Transparency = transparency + (1 - transparency) * fade
		end
	end
end

CollectionService:GetInstanceAddedSignal("Deleting"):Connect(floatAway)
