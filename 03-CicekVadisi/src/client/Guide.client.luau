-- Guidance: the opening story cinematic and the quest arrow that always shows
-- the player where to go next (glowing trail + marker + screen-edge arrow).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("BloomShared")
local Kit = require(script.Parent:WaitForChild("Kit"))
local remotes = ReplicatedStorage:WaitForChild("BloomRemotes")

local T = Kit.Theme
local make = Kit.make
local rgb = Color3.fromRGB

---------------------------------------------------------------- target lookup

local function myPlot()
	local plots = Workspace:FindFirstChild("Plots")
	local index = player:GetAttribute("PlotIndex")
	return plots and index and plots:FindFirstChild("Plot" .. index)
end

local function rootPos(): Vector3?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

local function nearest(parts: { BasePart }): BasePart?
	local from = rootPos()
	if not from then
		return parts[1]
	end
	local best, bestDist = nil, math.huge
	for _, p in parts do
		local d = (p.Position - from).Magnitude
		if d < bestDist then
			best, bestDist = p, d
		end
	end
	return best
end

local function bedsWithState(state: string)
	local plot = myPlot()
	local list = {}
	if plot then
		for _, d in plot:GetChildren() do
			if string.sub(d.Name, 1, 3) == "Bed" and d:IsA("BasePart") and d:GetAttribute("State") == state then
				table.insert(list, d)
			end
		end
	end
	return list
end

local function findTarget(): BasePart?
	local target = player:GetAttribute("QuestTarget")
	if target == "bed" then
		return nearest(bedsWithState("empty"))
	elseif target == "ripe" then
		return nearest(bedsWithState("ripe"))
	elseif target == "market" then
		return Workspace:FindFirstChild("MarketAnchor", true)
	elseif target == "egg" then
		return Workspace:FindFirstChild("PetShopAnchor", true)
	end
	return nil -- UI targets (seed shop, garden menu) glow on screen instead
end

---------------------------------------------------------------- arrow visuals

local anchor = make("Part", {
	Name = "GuideAnchor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
	Transparency = 1, Size = Vector3.one,
}, Workspace)
local targetAttach = make("Attachment", {}, anchor)
local beam = make("Beam", {
	Attachment1 = targetAttach,
	Color = ColorSequence.new(rgb(255, 230, 90), rgb(255, 110, 30)),
	LightEmission = 1,
	LightInfluence = 0,
	FaceCamera = true,
	Width0 = 0.9,
	Width1 = 0.9,
	Segments = 30,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.15, 0.25),
		NumberSequenceKeypoint.new(1, 0.1),
	}),
	Enabled = false,
}, anchor)

local marker = make("BillboardGui", {
	Size = UDim2.fromOffset(120, 150), StudsOffset = Vector3.new(0, 6, 0), AlwaysOnTop = true,
	LightInfluence = 0, Adornee = anchor, Enabled = false,
}, anchor)
local arrowText = Kit.label({ Size = UDim2.fromOffset(120, 96), Text = "⬇", AutoLocalize = false, TextColor3 = T.lava2, Font = Kit.FontNumber }, marker)
local distText = Kit.number({ Size = UDim2.fromOffset(120, 30), Position = UDim2.fromOffset(0, 100), Text = "", TextColor3 = T.text }, marker)

local edge = Kit.label({
	AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(64, 64), Text = "➤", AutoLocalize = false,
	TextColor3 = T.lava2, Font = Kit.FontNumber, Visible = false,
}, Kit.Gui)

local function ensureRootAttachment(): Attachment?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local a = root:FindFirstChild("GuideAttachment")
	if not a then
		a = make("Attachment", { Name = "GuideAttachment", Position = Vector3.new(0, -2, 0) }, root)
	end
	return a
end

local introPlaying = false

RunService.RenderStepped:Connect(function()
	local target = if introPlaying then nil else findTarget()
	local from = rootPos()
	if not (target and from and target.Parent) then
		beam.Enabled = false
		marker.Enabled = false
		edge.Visible = false
		return
	end
	anchor.Position = target.Position + Vector3.new(0, 0.8, 0)
	beam.Attachment0 = ensureRootAttachment()
	local dist = (target.Position - from).Magnitude
	beam.Enabled = dist > 8
	marker.Enabled = true
	local bob = math.sin(os.clock() * 5) * 0.8
	marker.StudsOffset = Vector3.new(0, 6 + bob, 0)
	distText.Text = tostring(math.floor(dist)) .. "m"
	arrowText.TextColor3 = T.lava2:Lerp(T.gold, 0.5 + 0.5 * math.sin(os.clock() * 6))

	-- screen-edge arrow when the target is off-screen
	local cam = Workspace.CurrentCamera
	local screen, onScreen = cam:WorldToViewportPoint(anchor.Position)
	if onScreen and screen.Z > 0 then
		edge.Visible = false
	else
		local size = cam.ViewportSize
		local center = size / 2
		local dir = Vector2.new(screen.X, screen.Y) - center
		if screen.Z < 0 then
			dir = -dir
		end
		if dir.Magnitude < 1 then
			dir = Vector2.new(0, 1)
		end
		dir = dir.Unit
		local margin = 70
		local scale = math.min((center.X - margin) / math.max(math.abs(dir.X), 0.001), (center.Y - margin) / math.max(math.abs(dir.Y), 0.001))
		local pos = center + dir * scale
		local uiScale = Kit.Gui:FindFirstChildOfClass("UIScale")
		local s = if uiScale then uiScale.Scale else 1
		edge.Position = UDim2.fromOffset(pos.X / s, pos.Y / s)
		edge.Rotation = math.deg(math.atan2(dir.Y, dir.X))
		edge.Visible = true
	end
end)

---------------------------------------------------------------- intro cinematic

local STORY = {
	{ "Long ago, Bloom Valley was the most beautiful garden in the world...", CFrame.lookAt(Vector3.new(300, 120, 300), Vector3.new(0, 10, 0)), CFrame.lookAt(Vector3.new(-300, 110, 300), Vector3.new(0, 10, 0)) },
	{ "Then a long winter froze every flower.", CFrame.lookAt(Vector3.new(60, 40, 90), Vector3.new(0, 8, 0)), CFrame.lookAt(Vector3.new(-70, 35, 80), Vector3.new(0, 8, 0)) },
	{ "Now spring is back! Plant magic seeds and grow rare fruits.", CFrame.lookAt(Vector3.new(120, 45, 200), Vector3.new(80, 2, 139)), CFrame.lookAt(Vector3.new(40, 40, 210), Vector3.new(80, 2, 139)) },
	{ "Catch weather mutations, sell at the Market and bring the valley back to life!", CFrame.lookAt(Vector3.new(0, 30, 90), Vector3.new(0, 6, 40)), CFrame.lookAt(Vector3.new(50, 28, 70), Vector3.new(0, 6, 40)) },
}

local function playIntro()
	introPlaying = true
	local cam = Workspace.CurrentCamera
	-- hide every other UI during the story
	Kit.Gui.Enabled = false
	local StarterGui = game:GetService("StarterGui")
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	local introGui = make("ScreenGui", { Name = "Intro", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 10 }, player:WaitForChild("PlayerGui"))
	local screen = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60 }, introGui)
	-- cinematic black bars
	local topBar = make("Frame", { Size = UDim2.new(1, 0, 0.12, 0), BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, ZIndex = 60 }, screen)
	local bottomBar = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.2, 0), BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, ZIndex = 60 }, screen)
	_ = topBar
	local title = Kit.label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(900, 110), Text = "BLOOM VALLEY", Font = Kit.FontTitle, TextColor3 = T.lava2, ZIndex = 61, TextTransparency = 1 }, screen)
	local caption = Kit.label({ Size = UDim2.new(0.8, 0, 0.5, 0), Position = UDim2.fromScale(0.1, 0.22), Font = Kit.FontTitle, TextWrapped = true, ZIndex = 61 }, bottomBar)
	local skip, skipHolder = Kit.button("Skip", rgb(90, 80, 85), screen, UDim2.fromOffset(130, 46))
	skipHolder.Position = UDim2.new(1, -150, 0, 20)
	skipHolder.ZIndex = 62
	skip.ZIndex = 63
	local skipped = false
	skip.Activated:Connect(function()
		skipped = true
	end)

	cam.CameraType = Enum.CameraType.Scriptable
	for i, shot in STORY do
		if skipped then
			break
		end
		caption.Text = shot[1]
		cam.CFrame = shot[2]
		TweenService:Create(cam, TweenInfo.new(4.5, Enum.EasingStyle.Sine), { CFrame = shot[3] }):Play()
		if i == 1 then
			TweenService:Create(title, TweenInfo.new(1), { TextTransparency = 0 }):Play()
		elseif i == 2 then
			TweenService:Create(title, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		end
		local t0 = os.clock()
		while os.clock() - t0 < 4.5 and not skipped do
			task.wait(0.05)
		end
	end
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	introGui:Destroy()
	Kit.Gui.Enabled = true
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
	introPlaying = false
	remotes.Request:FireServer("introDone")
	Kit.toast("quest", "Follow the glowing arrow!", "Your first quest is waiting.")
end

task.spawn(function()
	-- keep the HUD hidden until we know whether the story should play
	Kit.Gui.Enabled = false
	local started = os.clock()
	while player:GetAttribute("IntroSeen") == nil and os.clock() - started < 20 do
		task.wait(0.2)
	end
	if player:GetAttribute("IntroSeen") ~= false then
		Kit.Gui.Enabled = true
	else
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		task.wait(1)
		playIntro()
	end
end)
