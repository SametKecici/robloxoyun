-- Player HUD: cash, income, tips, notifications, shop and rebirth panels.
-- Every sentence is a fixed English string (numbers live in separate labels),
-- so Roblox Automatic Translation can translate all of it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local remotes = ReplicatedStorage:WaitForChild("TycoonRemotes")

local rgb = Color3.fromRGB
local THEME = {
	panel = rgb(22, 24, 34),
	panel2 = rgb(34, 37, 52),
	accent = rgb(255, 200, 40),
	green = rgb(60, 220, 120),
	red = rgb(235, 70, 80),
	purple = rgb(150, 90, 255),
	text = rgb(245, 245, 250),
	muted = rgb(170, 175, 195),
}

local gui = Instance.new("ScreenGui")
gui.Name = "TycoonHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className: string, props, parent: Instance?)
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local function round(obj, radius: number?)
	make("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, obj)
end

local function stroke(obj, color: Color3?, thickness: number?)
	make("UIStroke", { Color = color or rgb(0, 0, 0), Thickness = thickness or 2, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end

local function label(props, parent)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = THEME.text,
		TextScaled = true,
	}
	for k, v in props do
		base[k] = v
	end
	return make("TextLabel", base, parent)
end

local function button(text: string, color: Color3, parent)
	local b = make("TextButton", {
		BackgroundColor3 = color,
		Font = Enum.Font.GothamBlack,
		Text = text,
		TextScaled = true,
		TextColor3 = THEME.text,
		AutoButtonColor = true,
	}, parent)
	round(b, 10)
	stroke(b)
	make("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0.06, 0), PaddingRight = UDim.new(0.06, 0) }, b)
	return b
end

---------------------------------------------------------------- top bar (cash)

local top = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(260, 78),
	BackgroundColor3 = THEME.panel,
	BackgroundTransparency = 0.1,
}, gui)
round(top, 16)
stroke(top, THEME.accent, 2)
local cashLabel = label({
	Size = UDim2.new(1, -20, 0, 46),
	Position = UDim2.fromOffset(10, 4),
	Font = Enum.Font.GothamBlack,
	TextColor3 = THEME.green,
	AutoLocalize = false,
	Text = "$0",
}, top)
local incomeRow = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 50), Size = UDim2.new(1, -20, 0, 22) }, top)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }, incomeRow)
local incomeLabel = label({ Size = UDim2.fromOffset(90, 22), TextXAlignment = Enum.TextXAlignment.Right, AutoLocalize = false, Text = "$0", TextColor3 = THEME.accent }, incomeRow)
label({ Size = UDim2.fromOffset(110, 22), TextXAlignment = Enum.TextXAlignment.Left, Text = "per second", TextColor3 = THEME.muted }, incomeRow)

---------------------------------------------------------------- side buttons

local side = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(120, 150),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 10) }, side)
local shopBtn = button("🛒 SHOP", THEME.purple, side)
shopBtn.Size = UDim2.fromOffset(120, 46)
local rebirthBtn = button("♻️ REBIRTH", rgb(230, 120, 40), side)
rebirthBtn.Size = UDim2.fromOffset(120, 46)
local bonusLabel = label({ Size = UDim2.fromOffset(120, 24), AutoLocalize = false, Text = "x1", TextColor3 = THEME.accent, TextStrokeTransparency = 0.3 }, side)

---------------------------------------------------------------- tip bar

local tip = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0.6, 0, 0, 42),
	BackgroundColor3 = THEME.panel,
	BackgroundTransparency = 0.25,
}, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(640, 42) }, tip)
round(tip, 12)
local tipLabel = label({ Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = Config.Tips.First }, tip)
local progressBg = make("Frame", { Position = UDim2.new(0, 10, 1, -4), Size = UDim2.new(1, -20, 0, 3), BackgroundColor3 = THEME.panel2, BorderSizePixel = 0 }, tip)
local progressFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = THEME.green, BorderSizePixel = 0 }, progressBg)

---------------------------------------------------------------- notifications

local toasts = make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(280, 400),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right }, toasts)

local KIND_COLORS = { success = THEME.green, error = THEME.red, info = THEME.accent, cash = THEME.green }

local function toast(kind: string, title: string, detail: string?)
	local card = make("Frame", {
		Size = UDim2.fromOffset(280, if detail then 62 else 40),
		BackgroundColor3 = THEME.panel,
		BackgroundTransparency = 0.05,
	}, toasts)
	round(card, 10)
	stroke(card, KIND_COLORS[kind] or THEME.accent, 2)
	label({ Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 8), Text = title, TextColor3 = KIND_COLORS[kind] or THEME.text }, card)
	if detail then
		label({ Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 33), Text = detail, Font = Enum.Font.Gotham }, card)
	end
	local scale = make("UIScale", { Scale = 0.6 }, card)
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(3.5, function()
		local t = TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 })
		t:Play()
		t.Completed:Wait()
		card:Destroy()
	end)
end

remotes:WaitForChild("Notify").OnClientEvent:Connect(toast)

---------------------------------------------------------------- panels

local function panel(titleText: string)
	local frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 420),
		BackgroundColor3 = THEME.panel,
		Visible = false,
	}, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(520, 420) }, frame)
	make("UIAspectRatioConstraint", { AspectRatio = 520 / 420 }, frame)
	frame.Size = UDim2.fromScale(0.9, 0.9)
	round(frame, 18)
	stroke(frame, THEME.accent, 3)
	label({ Size = UDim2.new(1, -80, 0, 40), Position = UDim2.fromOffset(20, 12), Text = titleText, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = THEME.accent }, frame)
	local close = button("X", THEME.red, frame)
	close.Size = UDim2.fromOffset(40, 40)
	close.Position = UDim2.new(1, -52, 0, 12)
	close.Activated:Connect(function()
		frame.Visible = false
	end)
	return frame
end

local function openOnly(frame, others)
	for _, f in others do
		f.Visible = false
	end
	frame.Visible = not frame.Visible
end

-- Shop
local shop = panel("🛒 SHOP")
local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(16, 64),
	Size = UDim2.new(1, -32, 1, -80),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, shop)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local passButtons = {}

local function shopRow(entry, isPass: boolean, order: number)
	local row = make("Frame", { Size = UDim2.new(1, -8, 0, 70), BackgroundColor3 = THEME.panel2, LayoutOrder = order }, list)
	round(row, 12)
	label({ Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(10, 10), Text = entry.icon, AutoLocalize = false }, row)
	label({ Size = UDim2.new(1, -200, 0, 26), Position = UDim2.fromOffset(70, 8), Text = entry.name, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left }, row)
	label({ Size = UDim2.new(1, -200, 0, 28), Position = UDim2.fromOffset(70, 36), Text = entry.description, Font = Enum.Font.Gotham, TextColor3 = THEME.muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }, row)
	local buy = button("BUY", THEME.green, row)
	buy.Size = UDim2.fromOffset(110, 44)
	buy.Position = UDim2.new(1, -120, 0.5, -22)
	buy.Activated:Connect(function()
		if entry.id == 0 then
			toast("error", "This item is not available yet.")
			return
		end
		if isPass then
			MarketplaceService:PromptGamePassPurchase(player, entry.id)
		else
			MarketplaceService:PromptProductPurchase(player, entry.id)
		end
	end)
	if isPass then
		passButtons[entry.key] = buy
	end
end

label({ Size = UDim2.new(1, -8, 0, 26), Text = "GAME PASSES", TextColor3 = THEME.accent, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0 }, list)
for i, pass in Config.GamePasses do
	shopRow(pass, true, i)
end
label({ Size = UDim2.new(1, -8, 0, 26), Text = "CASH PACKS", TextColor3 = THEME.accent, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 100 }, list)
for i, product in Config.Products do
	shopRow(product, false, 100 + i)
end

-- Rebirth
local rebirth = panel("♻️ REBIRTH")
label({ Size = UDim2.new(1, -40, 0, 80), Position = UDim2.fromOffset(20, 70), TextWrapped = true, Font = Enum.Font.Gotham,
	Text = "Rebirth resets your cash and buildings, but every rebirth gives you +50% cash forever!" }, rebirth)
label({ Size = UDim2.new(0.5, -20, 0, 30), Position = UDim2.fromOffset(20, 170), Text = "Price", TextColor3 = THEME.muted }, rebirth)
local rbPrice = label({ Size = UDim2.new(0.5, -20, 0, 44), Position = UDim2.fromOffset(20, 200), Text = "$0", AutoLocalize = false, Font = Enum.Font.GothamBlack, TextColor3 = THEME.green }, rebirth)
label({ Size = UDim2.new(0.5, -20, 0, 30), Position = UDim2.new(0.5, 0, 0, 170), Text = "Next bonus", TextColor3 = THEME.muted }, rebirth)
local rbNext = label({ Size = UDim2.new(0.5, -20, 0, 44), Position = UDim2.new(0.5, 0, 0, 200), Text = "x1.5", AutoLocalize = false, Font = Enum.Font.GothamBlack, TextColor3 = THEME.accent }, rebirth)
local rbConfirm = button("REBIRTH NOW", rgb(230, 120, 40), rebirth)
rbConfirm.AnchorPoint = Vector2.new(0.5, 1)
rbConfirm.Position = UDim2.new(0.5, 0, 1, -24)
rbConfirm.Size = UDim2.fromOffset(240, 60)
rbConfirm.Activated:Connect(function()
	remotes.Rebirth:FireServer()
	rebirth.Visible = false
end)

shopBtn.Activated:Connect(function()
	openOnly(shop, { rebirth })
end)
rebirthBtn.Activated:Connect(function()
	openOnly(rebirth, { shop })
end)

---------------------------------------------------------------- live updates

local shownCash = 0
local cashTween: Tween? = nil
local cashValue = make("NumberValue", { Value = 0 }, script)
cashValue.Changed:Connect(function(v)
	cashLabel.Text = Format.money(v)
end)

local function refresh()
	local cash = player:GetAttribute("Cash") or 0
	if cash ~= shownCash then
		shownCash = cash
		if cashTween then
			cashTween:Cancel()
		end
		cashTween = TweenService:Create(cashValue, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Value = cash })
		cashTween:Play()
	end
	incomeLabel.Text = Format.money(player:GetAttribute("IncomePerSec") or 0)
	local mult = player:GetAttribute("Multiplier") or 1
	bonusLabel.Text = string.format("x%.2g", mult)
	local rebirths = player:GetAttribute("Rebirths") or 0
	rbPrice.Text = Format.money(player:GetAttribute("RebirthPrice") or Config.RebirthBasePrice)
	rbNext.Text = string.format("x%.2g", 1 + (rebirths + 1) * Config.RebirthBonus)
	local canRebirth = cash >= (player:GetAttribute("RebirthPrice") or math.huge)
	rbConfirm.BackgroundColor3 = if canRebirth then rgb(230, 120, 40) else rgb(90, 90, 100)

	local owned = player:GetAttribute("OwnedCount") or 0
	local total = player:GetAttribute("TotalItems") or #Config.Items
	progressFill.Size = UDim2.fromScale(owned / math.max(total, 1), 1)
	local text
	if owned >= total then
		text = Config.Tips.Rebirth
	elseif owned == 0 then
		text = Config.Tips.First
	elseif player:GetAttribute("Pass_AutoCollect") then
		text = Config.Tips.AutoCollect
	elseif (player:GetAttribute("Register") or 0) > 0 and owned < 4 then
		text = Config.Tips.Collect
	else
		text = Config.Tips.Grow
	end
	tipLabel.Text = text

	for key, b in passButtons do
		if player:GetAttribute("Pass_" .. key) then
			b.Text = "OWNED"
			b.BackgroundColor3 = rgb(90, 90, 100)
			b.Active = false
		end
	end
end

player.AttributeChanged:Connect(refresh)
refresh()
