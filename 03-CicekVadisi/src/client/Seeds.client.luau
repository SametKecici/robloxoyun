-- Seed Shop (right side) and the seed bar (bottom of the screen).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("BloomShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local remotes = ReplicatedStorage:WaitForChild("BloomRemotes")

local T = Kit.Theme
local make = Kit.make
local rgb = Color3.fromRGB

---------------------------------------------------------------- shop panel

local panel = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -16, 0.54, 0),
	Size = UDim2.fromOffset(330, 480),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.08,
}, Kit.Gui)
Kit.corner(panel, 18)
local panelStroke = Kit.stroke(panel, T.lava, 3)
local header = make("Frame", { Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = T.lava }, panel)
Kit.corner(header, 18)
make("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), BackgroundColor3 = T.lava, BorderSizePixel = 0 }, header)
Kit.gradient(header, rgb(255, 255, 255), rgb(190, 190, 190))
Kit.label({ Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(10, 6), Text = "🌱", AutoLocalize = false, Stroke = false }, header)
Kit.label({ Size = UDim2.fromOffset(200, 32), Position = UDim2.fromOffset(54, 8), Text = "SEED SHOP", Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left }, header)
Kit.label({ Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(14, 46), Text = "New stock in", TextXAlignment = Enum.TextXAlignment.Left }, header)
local restock = Kit.number({ Size = UDim2.fromOffset(80, 22), Position = UDim2.fromOffset(160, 45), Text = "5:00", TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left }, header)
local toggle = make("TextButton", { Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -44, 0, 8), BackgroundColor3 = T.bg, Text = "–", AutoLocalize = false, Font = Kit.FontNumber, TextScaled = true, TextColor3 = T.text }, header)
Kit.corner(toggle, 10)

local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 82), Size = UDim2.new(1, -20, 1, -92), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local collapsed = false
toggle.Activated:Connect(function()
	collapsed = not collapsed
	list.Visible = not collapsed
	panel.Size = if collapsed then UDim2.fromOffset(330, 74) else UDim2.fromOffset(330, 480)
	toggle.Text = if collapsed then "+" else "–"
end)

local cards = {}
for i, seed in Config.Seeds do
	local rarity = Config.Rarities[seed.rarity]
	local f = make("Frame", { Size = UDim2.new(1, -8, 0, 92), BackgroundColor3 = T.panel2, LayoutOrder = i }, list)
	Kit.corner(f, 14)
	local stroke = Kit.stroke(f, rarity.color, 2)
	local iconBg = make("Frame", { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = rarity.color, BackgroundTransparency = 0.6 }, f)
	Kit.corner(iconBg, 14)
	Kit.label({ Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = seed.icon, AutoLocalize = false, Stroke = false }, iconBg)
	Kit.label({ Size = UDim2.new(1, -150, 0, 24), Position = UDim2.fromOffset(72, 6), Text = seed.name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left }, f)
	Kit.label({ Size = UDim2.new(1, -150, 0, 16), Position = UDim2.fromOffset(72, 30), Text = seed.rarity, TextColor3 = rarity.color, TextXAlignment = Enum.TextXAlignment.Left }, f)
	local info = make("Frame", { Size = UDim2.new(1, -150, 0, 18), Position = UDim2.fromOffset(72, 48), BackgroundTransparency = 1 }, f)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, info)
	Kit.number({ Size = UDim2.fromOffset(70, 18), Text = "⏱ " .. (if seed.grow >= 60 then (seed.grow // 60) .. "m" else seed.grow .. "s"), TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left }, info)
	if seed.regrow then
		Kit.label({ Size = UDim2.fromOffset(90, 18), Text = "Regrows", TextColor3 = T.lava, TextXAlignment = Enum.TextXAlignment.Left }, info)
	end
	local price = Kit.number({ Size = UDim2.fromOffset(110, 20), Position = UDim2.new(0, 72, 1, -24), Text = Format.money(seed.price), TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left }, f)
	local stock = Kit.number({ Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -74, 0, 8), Text = "x0", TextXAlignment = Enum.TextXAlignment.Right }, f)
	local noStock = Kit.label({ Size = UDim2.fromOffset(100, 30), Position = UDim2.new(1, -108, 1, -40), Text = "No stock", TextColor3 = T.red, Visible = false }, f)
	local buy, holder, setColor = Kit.button("Buy", T.green, f, UDim2.fromOffset(100, 32))
	holder.Position = UDim2.new(1, -108, 1, -42)
	buy.Activated:Connect(function()
		remotes.Request:FireServer("buySeed", seed.id)
	end)
	cards[seed.id] = { frame = f, stroke = stroke, rarity = rarity, price = price, stock = stock, noStock = noStock, holder = holder, setColor = setColor, seed = seed }
end

---------------------------------------------------------------- seed bar

local bar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(700, 96),
	BackgroundTransparency = 1,
}, Kit.Gui)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
local barEmpty = Kit.label({ Size = UDim2.fromOffset(420, 40), Text = "No seeds. Buy some in the Seed Shop!", TextColor3 = T.muted, Visible = false }, bar)
local slots = {}

local function rebuildBar()
	for _, s in slots do
		s:Destroy()
	end
	slots = {}
	local seeds = Kit.json("SeedsJson", {})
	local selected = player:GetAttribute("Selected") or ""
	local any = false
	for _, seed in Config.Seeds do
		local n = seeds[seed.id]
		if n and n > 0 then
			any = true
			local b = make("TextButton", { Size = UDim2.fromOffset(78, 86), BackgroundColor3 = T.bg, BackgroundTransparency = 0.05, Text = "", LayoutOrder = seed.index }, bar)
			Kit.corner(b, 16)
			Kit.stroke(b, if seed.id == selected then T.gold else Config.Rarities[seed.rarity].color, if seed.id == selected then 4 else 2)
			Kit.label({ Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 6), Text = seed.icon, AutoLocalize = false, Stroke = false }, b)
			Kit.number({ Size = UDim2.new(1, -6, 0, 20), Position = UDim2.fromOffset(3, 52), Text = "x" .. n }, b)
			if seed.id == selected then
				Kit.pop(b)
			end
			b.Activated:Connect(function()
				Kit.sfx("Click")
				remotes.Request:FireServer("select", seed.id)
			end)
			table.insert(slots, b)
		end
	end
	barEmpty.Visible = not any
end

---------------------------------------------------------------- refresh

local function refresh()
	local cash = player:GetAttribute("Cash") or 0
	local stockList = Kit.json("StockJson", {})
	for id, c in cards do
		local n = stockList[id] or 0
		c.stock.Text = "x" .. n
		c.noStock.Visible = n <= 0
		c.holder.Visible = n > 0
		c.frame.BackgroundTransparency = if n > 0 then 0 else 0.45
		c.setColor(if cash >= c.seed.price then T.green else rgb(100, 110, 100))
		c.price.TextColor3 = if cash >= c.seed.price then T.gold else T.red
	end
	rebuildBar()
end
player.AttributeChanged:Connect(function(name)
	if name == "Cash" or name == "StockJson" or name == "SeedsJson" or name == "Selected" then
		refresh()
	end
end)
refresh()

RunService.Heartbeat:Connect(function()
	local at = Workspace:GetAttribute("RestockAt") or 0
	local left = math.max(0, math.floor(at - Workspace:GetServerTimeNow()))
	restock.Text = string.format("%d:%02d", left // 60, left % 60)
	local pulseUntil = (Kit.Gui:GetAttribute("PulseSeeds") or -10) + 4
	local wants = player:GetAttribute("QuestTarget") == "seedshop" or os.clock() < pulseUntil
	if wants then
		panelStroke.Color = T.gold:Lerp(T.lava, 0.5 + 0.5 * math.sin(os.clock() * 6))
		panelStroke.Thickness = 5
		if collapsed then
			collapsed = false
			list.Visible = true
			panel.Size = UDim2.fromOffset(330, 480)
			toggle.Text = "–"
		end
	else
		panelStroke.Color = T.lava
		panelStroke.Thickness = 3
	end
end)
