-- Guidance: the opening story cinematic and the quest arrow that always shows
-- the player where to go next (glowing trail + marker + screen-edge arrow).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("VolcanoShared")
local Config = require(Shared:WaitForChild("Config"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local remotes = ReplicatedStorage:WaitForChild("VolcanoRemotes")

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

local function findTarget(): BasePart?
	local target = player:GetAttribute("QuestTarget")
	local plot = myPlot()
	if target == "button" and plot then
		local buttons = plot:FindFirstChild("Buttons")
		if not buttons then
			return nil
		end
		local item = player:GetAttribute("QuestItem")
		if item and item ~= "" then
			local b = buttons:FindFirstChild("Button_" .. item)
			if b then
				return b:FindFirstChild("Pad")
			end
		end
		local best, bestPrice = nil, math.huge
		for _, b in buttons:GetChildren() do
			local def = Config.ItemsById[string.sub(b.Name, 8)]
			if def and def.price < bestPrice then
				best, bestPrice = b:FindFirstChild("Pad"), def.price
			end
		end
		return best
	elseif target == "pad" and plot then
		return plot:FindFirstChild("CollectPad", true)
	elseif target == "rock" and plot then
		local list = {}
		local rocks = plot:FindFirstChild("Rocks")
		for _, m in (rocks and rocks:GetChildren() or {}) do
			local main = m:FindFirstChild("Rock")
			if main and main.Transparency < 0.5 then
				table.insert(list, main)
			end
		end
		return nearest(list)
	elseif target == "egg" then
		return Workspace:FindFirstChild("EggAltarAnchor", true)
	elseif target == "portal" then
		return Workspace:FindFirstChild("PortalAnchor", true)
	elseif target == "volcano" then
		local folder = Workspace:FindFirstChild("Eruption")
		local cores = {}
		for _, c in (folder and folder:GetChildren() or {}) do
			if c.Name == "MagmaCore" then
				table.insert(cores, c)
			end
		end
		return nearest(cores)
	end
	return nil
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
	{ "Long ago, Mount Ember fell into a deep sleep...", CFrame.lookAt(Vector3.new(260, 160, 260), Vector3.new(0, 60, 0)), CFrame.lookAt(Vector3.new(-260, 140, 260), Vector3.new(0, 60, 0)) },
	{ "Today, the volcano has woken up. Its lava forges priceless gems!", CFrame.lookAt(Vector3.new(60, 150, 60), Vector3.new(0, 110, 0)), CFrame.lookAt(Vector3.new(-60, 140, 70), Vector3.new(0, 110, 0)) },
	{ "Build your mine, collect ore and survive the eruptions.", CFrame.lookAt(Vector3.new(0, 60, 260), Vector3.new(0, 10, 160)), CFrame.lookAt(Vector3.new(80, 50, 240), Vector3.new(0, 10, 170)) },
	{ "Hatch fire pets, descend deeper and become the Volcano King!", CFrame.lookAt(Vector3.new(-120, 40, 40), Vector3.new(-50, 15, 90)), CFrame.lookAt(Vector3.new(-90, 30, 140), Vector3.new(-50, 10, 90)) },
}

local function playIntro()
	introPlaying = true
	local cam = Workspace.CurrentCamera
	local screen = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60 }, Kit.Gui)
	-- cinematic black bars
	local topBar = make("Frame", { Size = UDim2.new(1, 0, 0.12, 0), BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, ZIndex = 60 }, screen)
	local bottomBar = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.2, 0), BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, ZIndex = 60 }, screen)
	_ = topBar
	local title = Kit.label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(900, 110), Text = "VOLCANO MINE TYCOON", Font = Kit.FontTitle, TextColor3 = T.lava2, ZIndex = 61, TextTransparency = 1 }, screen)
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
	screen:Destroy()
	introPlaying = false
	remotes.Request:FireServer("introDone")
	Kit.toast("quest", "Follow the glowing arrow!", "Your first quest is waiting.")
end

task.spawn(function()
	-- wait until the server has loaded our data
	local started = os.clock()
	while player:GetAttribute("IntroSeen") == nil and os.clock() - started < 20 do
		task.wait(0.2)
	end
	if player:GetAttribute("IntroSeen") == false then
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		task.wait(1)
		playIntro()
	end
end)
