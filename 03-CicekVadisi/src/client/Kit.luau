-- UI kit shared by all client scripts: theme, builders, panels and toasts.
-- Every Text set through this kit is a fixed English sentence so that
-- Roblox auto-translation (and the Turkish table) can translate it.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local Kit = {}

local rgb = Color3.fromRGB
Kit.Theme = {
	bg = rgb(26, 36, 30),
	panel = rgb(36, 50, 40),
	panel2 = rgb(50, 68, 54),
	stroke = rgb(120, 210, 100),
	lava = rgb(110, 200, 90),
	lava2 = rgb(255, 215, 90),
	green = rgb(70, 225, 120),
	red = rgb(240, 70, 80),
	blue = rgb(90, 200, 255),
	purple = rgb(190, 110, 255),
	gold = rgb(255, 205, 60),
	text = rgb(255, 245, 235),
	muted = rgb(185, 205, 185),
}
local T = Kit.Theme

Kit.FontTitle = Enum.Font.FredokaOne
Kit.FontBody = Enum.Font.GothamBold
Kit.FontNumber = Enum.Font.GothamBlack

local gui = Instance.new("ScreenGui")
gui.Name = "VolcanoUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
Kit.Gui = gui

-- Scale the whole UI with the screen so it fits phones and big monitors.
local uiScale = Instance.new("UIScale")
uiScale.Parent = gui
local function rescale()
	local cam = Workspace.CurrentCamera
	if cam then
		local v = cam.ViewportSize
		uiScale.Scale = math.clamp(math.min(v.X / 1300, v.Y / 820), 0.55, 1.15)
	end
end
rescale()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
end

---------------------------------------------------------------- sound effects

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("BloomShared"):WaitForChild("Config"))
local sfxCache = {}

function Kit.sfx(name: string, pitch: number?, volume: number?)
	local id = Config.Sounds[name]
	if not id or Kit.muted then
		return
	end
	local s = sfxCache[name]
	if not s then
		s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = volume or 0.5
		s.Parent = SoundService
		sfxCache[name] = s
	end
	s.PlaybackSpeed = pitch or 1
	SoundService:PlayLocalSound(s)
end

function Kit.make(className: string, props, parent: Instance?)
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local make = Kit.make

function Kit.corner(obj, radius: number?)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 14) }, obj)
end

function Kit.stroke(obj, color: Color3?, thickness: number?)
	return make("UIStroke", {
		Color = color or rgb(0, 0, 0),
		Thickness = thickness or 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
end

function Kit.gradient(obj, top: Color3, bottom: Color3)
	return make("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 }, obj)
end

function Kit.label(props, parent)
	local base = {
		BackgroundTransparency = 1,
		Font = Kit.FontBody,
		TextColor3 = T.text,
		TextScaled = true,
		Text = "",
	}
	for k, v in props do
		if k ~= "Stroke" then
			base[k] = v
		end
	end
	local l = make("TextLabel", base, parent)
	if props.Stroke ~= false then
		make("UIStroke", { Thickness = 1.5, Transparency = 0.4 }, l)
	end
	return l
end

function Kit.number(props, parent)
	props.AutoLocalize = false
	props.Font = props.Font or Kit.FontNumber
	return Kit.label(props, parent)
end

-- Chunky game button with a darker "lip" for a 3D look and a press animation.
function Kit.button(text: string, color: Color3, parent, size: UDim2?)
	local holder = make("Frame", { BackgroundTransparency = 1, Size = size or UDim2.fromOffset(160, 52) }, parent)
	local lip = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.fromOffset(0, 4),
		BackgroundColor3 = Color3.new(color.R * 0.55, color.G * 0.55, color.B * 0.55),
	}, holder)
	Kit.corner(lip, 12)
	local b = make("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = color,
		Font = Kit.FontTitle,
		Text = text,
		TextScaled = true,
		TextColor3 = T.text,
		AutoButtonColor = false,
	}, holder)
	Kit.corner(b, 12)
	Kit.gradient(b, Color3.new(1, 1, 1), Color3.new(0.78, 0.78, 0.78))
	make("UIStroke", { Thickness = 2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	make("UIPadding", {
		PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0),
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
	}, b)
	make("UIStroke", { Thickness = 1.5 }, b)
	b.MouseButton1Down:Connect(function()
		b.Position = UDim2.fromOffset(0, 3)
	end)
	b.Activated:Connect(function()
		Kit.sfx("Click", 1.1, 0.4)
	end)
	b.MouseButton1Up:Connect(function()
		b.Position = UDim2.fromOffset(0, 0)
	end)
	b.MouseLeave:Connect(function()
		b.Position = UDim2.fromOffset(0, 0)
	end)
	local function setColor(c: Color3)
		b.BackgroundColor3 = c
		lip.BackgroundColor3 = Color3.new(c.R * 0.55, c.G * 0.55, c.B * 0.55)
	end
	return b, holder, setColor
end

---------------------------------------------------------------- panels

local panels = {}
local openName: string? = nil
local blocker = make("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = rgb(0, 0, 0),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 5,
}, gui)

function Kit.close()
	if openName then
		local p = panels[openName]
		openName = nil
		local scale = p.frame:FindFirstChildOfClass("UIScale")
		local t = TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 0.6 })
		t:Play()
		TweenService:Create(blocker, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
		t.Completed:Once(function()
			if openName == nil then
				p.frame.Visible = false
				blocker.Visible = false
			end
		end)
	end
end
blocker.Activated:Connect(Kit.close)

function Kit.open(name: string)
	local p = panels[name]
	if not p then
		return
	end
	if openName == name then
		Kit.close()
		return
	end
	if openName then
		panels[openName].frame.Visible = false
	end
	openName = name
	if p.onOpen then
		p.onOpen()
	end
	blocker.Visible = true
	TweenService:Create(blocker, TweenInfo.new(0.2), { BackgroundTransparency = 0.45 }):Play()
	p.frame.Visible = true
	local scale = p.frame:FindFirstChildOfClass("UIScale")
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Kit.isOpen(name: string): boolean
	return openName == name
end

-- Creates a centred modal window. Returns the content frame.
function Kit.panel(name: string, title: string, icon: string, accent: Color3, size: Vector2?)
	local s = size or Vector2.new(720, 500)
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(s.X, s.Y),
		BackgroundColor3 = T.panel,
		Visible = false,
		ZIndex = 10,
	}, gui)
	make("UIScale", { Scale = 1 }, frame)
	Kit.corner(frame, 22)
	Kit.stroke(frame, accent, 4)
	Kit.gradient(frame, rgb(255, 255, 255), rgb(200, 190, 190))
	-- header
	local header = make("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = accent, ZIndex = 10 }, frame)
	Kit.corner(header, 22)
	make("Frame", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -22), BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 10 }, header)
	Kit.gradient(header, rgb(255, 255, 255), rgb(190, 190, 190))
	Kit.label({ Size = UDim2.fromOffset(60, 52), Position = UDim2.fromOffset(16, 9), Text = icon, AutoLocalize = false, ZIndex = 11, Stroke = false }, header)
	Kit.label({
		Size = UDim2.new(1, -170, 0, 46), Position = UDim2.fromOffset(82, 12), Text = title,
		Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11,
	}, header)
	local close, closeHolder = Kit.button("X", T.red, header, UDim2.fromOffset(50, 50))
	closeHolder.Position = UDim2.new(1, -64, 0, 8)
	closeHolder.ZIndex = 11
	close.ZIndex = 12
	close.Activated:Connect(Kit.close)
	local content = make("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(18, 84),
		Size = UDim2.new(1, -36, 1, -100),
		BackgroundTransparency = 1,
		ZIndex = 10,
	}, frame)
	panels[name] = { frame = frame }
	return content, frame
end

function Kit.onOpen(name: string, fn)
	panels[name].onOpen = fn
end

---------------------------------------------------------------- toasts

local toastList = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -130),
	Size = UDim2.fromOffset(360, 300),
	BackgroundTransparency = 1,
	ZIndex = 30,
}, gui)
make("UIListLayout", {
	Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
}, toastList)

local KIND = {
	success = { T.green, "✅" },
	build = { T.green, "🏗️" },
	error = { T.red, "⚠️" },
	info = { T.gold, "ℹ️" },
	quest = { T.purple, "📜" },
	eruption = { T.blue, "🌦️" },
}

function Kit.toast(kind: string, title: string, detail: string?)
	local style = KIND[kind] or KIND.info
	if kind == "error" then
		Kit.sfx("Error", 0.6)
	elseif kind == "quest" then
		Kit.sfx("Quest", 1.4)
	elseif kind == "build" or kind == "success" then
		Kit.sfx("Buy", 1.2)
	elseif kind == "eruption" then
		Kit.sfx("Eruption", 0.6, 0.8)
	end
	local card = make("Frame", {
		Size = UDim2.fromOffset(330, if detail then 72 else 50),
		BackgroundColor3 = T.panel,
		ZIndex = 30,
	}, toastList)
	Kit.corner(card, 14)
	Kit.stroke(card, style[1], 3)
	Kit.label({ Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(10, 7), Text = style[2], AutoLocalize = false, ZIndex = 31, Stroke = false }, card)
	Kit.label({
		Size = UDim2.new(1, -62, 0, 26), Position = UDim2.fromOffset(52, 10), Text = title,
		TextColor3 = style[1], TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.FontTitle, ZIndex = 31,
	}, card)
	if detail then
		Kit.label({
			Size = UDim2.new(1, -62, 0, 24), Position = UDim2.fromOffset(52, 38), Text = detail,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31,
		}, card)
	end
	local scale = make("UIScale", { Scale = 0.3 }, card)
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(4, function()
		local t = TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 })
		t:Play()
		t.Completed:Wait()
		card:Destroy()
	end)
end

function Kit.pop(obj: GuiObject)
	local s = obj:FindFirstChild("PopScale") or make("UIScale", { Name = "PopScale" }, obj)
	s.Scale = 1.25
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Kit.json(attr: string, default)
	local raw = player:GetAttribute(attr)
	if type(raw) ~= "string" or raw == "" then
		return default
	end
	local ok, value = pcall(function()
		return game:GetService("HttpService"):JSONDecode(raw)
	end)
	return if ok then value else default
end

return Kit
