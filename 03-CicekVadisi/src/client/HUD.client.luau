-- Main HUD: coins, backpack, weather timer, quest card, menu and panels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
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
local gui = Kit.Gui
local rgb = Color3.fromRGB

local function attr(name, default)
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end
local function request(action, arg)
	remotes.Request:FireServer(action, arg)
end

---------------------------------------------------------------- top bar

local top = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(560, 92), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12) }, top)

local function pill(icon, color, width)
	local f = make("Frame", { Size = UDim2.fromOffset(width, 56), BackgroundColor3 = T.bg, BackgroundTransparency = 0.1 }, top)
	Kit.corner(f, 28)
	Kit.stroke(f, color, 3)
	local iconBg = make("Frame", { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = color }, f)
	Kit.corner(iconBg, 24)
	Kit.gradient(iconBg, rgb(255, 255, 255), rgb(170, 170, 170))
	Kit.label({ Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = icon, AutoLocalize = false, Stroke = false }, iconBg)
	local value = Kit.number({ Size = UDim2.new(1, -70, 0, 38), Position = UDim2.fromOffset(60, 9), Text = "0", TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left }, f)
	return value, f
end
local coinLabel = pill("🪙", T.gold, 250)
local bagLabel, bagPill = pill("🎒", T.lava, 190)
local bagValue = Kit.number({ Size = UDim2.fromOffset(190, 22), Position = UDim2.fromOffset(0, 60), Text = "", TextColor3 = T.muted }, bagPill)

-- weather timer
local wBar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 98), Size = UDim2.fromOffset(380, 44), BackgroundColor3 = T.bg, BackgroundTransparency = 0.15 }, gui)
Kit.corner(wBar, 22)
local wStroke = Kit.stroke(wBar, T.blue, 2.5)
local wIcon = Kit.label({ Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(8, 5), Text = "☀️", AutoLocalize = false, Stroke = false }, wBar)
local wCalm = Kit.label({ Size = UDim2.new(1, -140, 0, 26), Position = UDim2.fromOffset(46, 9), Text = "Next weather", TextXAlignment = Enum.TextXAlignment.Left }, wBar)
local wNames = {}
for _, w in Config.Weathers do
	wNames[w.id] = Kit.label({ Size = UDim2.new(1, -140, 0, 26), Position = UDim2.fromOffset(46, 9), Text = w.name, Font = Kit.FontTitle, TextColor3 = T.blue, TextXAlignment = Enum.TextXAlignment.Left, Visible = false }, wBar)
end
local wTime = Kit.number({ Size = UDim2.fromOffset(80, 30), Position = UDim2.new(1, -92, 0, 7), Text = "5:00", TextColor3 = T.lava2, TextXAlignment = Enum.TextXAlignment.Right }, wBar)

---------------------------------------------------------------- quest card (top left)

local left = make("Frame", { Position = UDim2.fromOffset(16, 70), Size = UDim2.fromOffset(330, 200), BackgroundTransparency = 1 }, gui)
local quest = make("Frame", { Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(330, 168), BackgroundColor3 = T.bg, BackgroundTransparency = 0.1 }, left)
Kit.corner(quest, 16)
local questStroke = Kit.stroke(quest, T.purple, 3)
local tag = make("Frame", { Size = UDim2.fromOffset(110, 26), Position = UDim2.fromOffset(12, -12), BackgroundColor3 = T.purple }, quest)
Kit.corner(tag, 13)
Kit.label({ Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = "📜 QUEST", Font = Kit.FontTitle }, tag)
local qTitle = Kit.label({ Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 20), Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.gold }, quest)
local qText = Kit.label({ Size = UDim2.new(1, -24, 0, 48), Position = UDim2.fromOffset(12, 52), Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Stroke = false }, quest)
local barBg = make("Frame", { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 106), BackgroundColor3 = T.panel2 }, quest)
Kit.corner(barBg, 11)
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.purple }, barBg)
Kit.corner(barFill, 11)
local barText = Kit.number({ Size = UDim2.fromScale(1, 0.85), Position = UDim2.fromScale(0, 0.08), Text = "0 / 1", ZIndex = 2 }, barBg)
local rewardRow = make("Frame", { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 136), BackgroundTransparency = 1 }, quest)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, rewardRow)
Kit.label({ Size = UDim2.fromOffset(80, 22), Text = "Reward", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left }, rewardRow)
local rewardCash = Kit.number({ Size = UDim2.fromOffset(120, 22), TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left }, rewardRow)

---------------------------------------------------------------- side menu

local menu = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.6, 0), Size = UDim2.fromOffset(190, 300), BackgroundTransparency = 1 }, gui)
make("UIGridLayout", { CellSize = UDim2.fromOffset(88, 92), CellPadding = UDim2.fromOffset(10, 10) }, menu)
local menuButtons = {}
local function menuButton(name, icon, text, color, onClick)
	local b = make("TextButton", { BackgroundColor3 = color, Text = "", AutoButtonColor = true }, menu)
	Kit.corner(b, 18)
	Kit.gradient(b, rgb(255, 255, 255), rgb(150, 150, 150))
	local stroke = Kit.stroke(b, rgb(15, 25, 15), 3)
	Kit.label({ Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 8), Text = icon, AutoLocalize = false, Stroke = false }, b)
	Kit.label({ Size = UDim2.new(1, -8, 0, 24), Position = UDim2.new(0, 4, 1, -30), Text = text, Font = Kit.FontTitle }, b)
	local dot = make("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -16, 0, -6), BackgroundColor3 = T.red, Visible = false }, b)
	Kit.corner(dot, 11)
	Kit.label({ Size = UDim2.fromScale(1, 1), Text = "!", AutoLocalize = false, Font = Kit.FontNumber }, dot)
	b.Activated:Connect(onClick or function()
		Kit.open(name)
	end)
	menuButtons[name] = { button = b, dot = dot, stroke = stroke }
end
menuButton("bag", "🎒", "Backpack", rgb(110, 200, 90))
menuButton("garden", "🏡", "Garden", rgb(200, 150, 90))
menuButton("pets", "🐾", "Pets", rgb(255, 150, 70))
menuButton("shop", "🛒", "Shop", rgb(90, 160, 255))
menuButton("daily", "🎁", "Daily", rgb(255, 90, 130))
menuButton("help", "❓", "Help", rgb(150, 110, 230))

---------------------------------------------------------------- backpack panel

local bagContent = Kit.panel("bag", "Backpack", "🎒", T.lava, Vector2.new(760, 540))
local bagTop = make("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = T.panel2, ZIndex = 11 }, bagContent)
Kit.corner(bagTop, 14)
Kit.label({ Size = UDim2.fromOffset(160, 22), Position = UDim2.fromOffset(14, 6), Text = "Total value", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, bagTop)
local bagTotal = Kit.number({ Size = UDim2.fromOffset(220, 28), Position = UDim2.fromOffset(14, 28), TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, bagTop)
local sellBtn, sellHolder = Kit.button("Sell All", T.gold, bagTop, UDim2.fromOffset(170, 44))
sellHolder.Position = UDim2.new(1, -184, 0, 6)
sellHolder.ZIndex = 12
sellBtn.ZIndex = 13
sellBtn.Activated:Connect(function()
	request("sell")
end)
local bagHint = Kit.label({ Size = UDim2.fromOffset(260, 20), Position = UDim2.new(1, -460, 0, 20), Text = "Sell at the Market in the village.", TextColor3 = T.muted, ZIndex = 12 }, bagTop)
local bagScroll = make("ScrollingFrame", { Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 1, -70), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11 }, bagContent)
make("UIGridLayout", { CellSize = UDim2.fromOffset(130, 120), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, bagScroll)
local bagEmpty = Kit.label({ Size = UDim2.new(1, -40, 0, 60), Position = UDim2.fromOffset(20, 150), Text = "Your backpack is empty. Harvest ripe plants in your garden!", TextWrapped = true, TextColor3 = T.muted, ZIndex = 12 }, bagContent)

local function rebuildBag()
	for _, c in bagScroll:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local list = Kit.json("BackpackJson", {})
	-- group identical fruit (seed + mutation)
	local groups, order = {}, {}
	for _, f in list do
		local key = f.s .. "|" .. (f.m or "")
		if not groups[key] then
			groups[key] = { s = f.s, m = f.m, n = 0 }
			table.insert(order, key)
		end
		groups[key].n += 1
	end
	bagEmpty.Visible = #order == 0
	for i, key in order do
		local g = groups[key]
		local seed = Config.SeedsById[g.s]
		local mut = g.m and Config.Mutations[g.m]
		local card = make("Frame", { BackgroundColor3 = T.panel2, LayoutOrder = i, ZIndex = 12 }, bagScroll)
		Kit.corner(card, 14)
		Kit.stroke(card, if mut then mut.color else rgb(70, 90, 70), if mut then 3 else 2)
		Kit.label({ Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 6), Text = seed.icon, AutoLocalize = false, ZIndex = 13, Stroke = false }, card)
		Kit.label({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 58), Text = seed.name, Font = Kit.FontTitle, ZIndex = 13 }, card)
		if mut then
			Kit.label({ Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 80), Text = mut.name, TextColor3 = mut.color, ZIndex = 13 }, card)
		end
		Kit.number({ Size = UDim2.fromOffset(50, 22), Position = UDim2.new(1, -54, 0, 4), Text = "x" .. g.n, ZIndex = 13 }, card)
	end
end
Kit.onOpen("bag", rebuildBag)

---------------------------------------------------------------- garden panel (upgrades)

local gardenContent = Kit.panel("garden", "Garden", "🏡", rgb(200, 150, 90), Vector2.new(700, 420))
local function upgradeRow(y, icon, title, text, action)
	local row = make("Frame", { Size = UDim2.new(1, 0, 0, 150), Position = UDim2.fromOffset(0, y), BackgroundColor3 = T.panel2, ZIndex = 11 }, gardenContent)
	Kit.corner(row, 16)
	Kit.label({ Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(14, 20), Text = icon, AutoLocalize = false, ZIndex = 12, Stroke = false }, row)
	Kit.label({ Size = UDim2.new(1, -300, 0, 30), Position = UDim2.fromOffset(96, 12), Text = title, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, row)
	Kit.label({ Size = UDim2.new(1, -300, 0, 44), Position = UDim2.fromOffset(96, 46), Text = text, Font = Enum.Font.GothamMedium, TextColor3 = T.muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 12, Stroke = false }, row)
	local level = Kit.number({ Size = UDim2.fromOffset(180, 28), Position = UDim2.fromOffset(96, 104), TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, row)
	local price = Kit.number({ Size = UDim2.fromOffset(170, 28), Position = UDim2.new(1, -190, 0, 30), TextColor3 = T.gold, ZIndex = 12 }, row)
	local btn, holder, setColor = Kit.button("Buy", T.green, row, UDim2.fromOffset(170, 52))
	holder.Position = UDim2.new(1, -190, 0, 72)
	holder.ZIndex = 12
	btn.ZIndex = 13
	btn.Activated:Connect(function()
		request(action)
	end)
	return { level = level, price = price, holder = holder, setColor = setColor }
end
local bedRow = upgradeRow(0, "🌱", "New Garden Bed", "More beds means more plants growing at the same time.", "bed")
local packRow = upgradeRow(162, "🎒", "Bigger Backpack", "Carry more fruit before you need to sell.", "backpack")

---------------------------------------------------------------- shop panel

local shopContent = Kit.panel("shop", "Shop", "🛒", T.blue, Vector2.new(820, 540))
local shopScroll = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 10 }, shopContent)
make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, shopScroll)
local passButtons = {}
local function section(title, order)
	Kit.label({ Size = UDim2.new(1, -12, 0, 32), Text = title, TextColor3 = T.gold, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, ZIndex = 11 }, shopScroll)
	local grid = make("Frame", { Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order + 1, ZIndex = 10 }, shopScroll)
	make("UIGridLayout", { CellSize = UDim2.new(0.5, -8, 0, 120), CellPadding = UDim2.fromOffset(12, 12) }, grid)
	return grid
end
local function card(grid, entry, isPass)
	local c = make("Frame", { BackgroundColor3 = T.panel2, ZIndex = 11 }, grid)
	Kit.corner(c, 16)
	Kit.label({ Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(10, 12), Text = entry.icon, AutoLocalize = false, ZIndex = 12, Stroke = false }, c)
	Kit.label({ Size = UDim2.new(1, -96, 0, 28), Position = UDim2.fromOffset(84, 10), Text = entry.name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, c)
	Kit.label({ Size = UDim2.new(1, -96, 0, 40), Position = UDim2.fromOffset(84, 40), Text = entry.description, Font = Enum.Font.GothamMedium, TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 12, Stroke = false }, c)
	local buy, holder = Kit.button("Buy", T.green, c, UDim2.fromOffset(120, 34))
	holder.Position = UDim2.new(1, -132, 1, -44)
	holder.ZIndex = 12
	buy.ZIndex = 13
	buy.Activated:Connect(function()
		if entry.id == 0 then
			Kit.toast("info", "This item is not for sale yet.")
		elseif isPass then
			MarketplaceService:PromptGamePassPurchase(player, entry.id)
		else
			MarketplaceService:PromptProductPurchase(player, entry.id)
		end
	end)
	if isPass then
		passButtons[entry.key] = buy
	end
end
local pg = section("GAME PASSES", 1)
for _, p in Config.GamePasses do
	card(pg, p, true)
end
local prg = section("BOOSTS", 10)
for _, p in Config.Products do
	card(prg, p, false)
end

---------------------------------------------------------------- daily panel

local dailyContent = Kit.panel("daily", "Daily Rewards", "🎁", rgb(255, 90, 130), Vector2.new(780, 450))
Kit.label({ Size = UDim2.new(1, 0, 0, 28), Text = "Come back every day! Your reward grows with your streak.", TextColor3 = T.muted, ZIndex = 11 }, dailyContent)
local dayGrid = make("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 240), BackgroundTransparency = 1, ZIndex = 10 }, dailyContent)
make("UIGridLayout", { CellSize = UDim2.new(1 / 7, -8, 1, 0), CellPadding = UDim2.fromOffset(8, 0) }, dayGrid)
local dayTiles = {}
for i, r in Config.DailyRewards do
	local tile = make("Frame", { BackgroundColor3 = T.panel2, ZIndex = 11, LayoutOrder = i }, dayGrid)
	Kit.corner(tile, 14)
	local stroke = Kit.stroke(tile, rgb(70, 90, 70), 2)
	Kit.label({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 10), Text = "Day", TextColor3 = T.muted, ZIndex = 12 }, tile)
	Kit.number({ Size = UDim2.new(1, -8, 0, 32), Position = UDim2.fromOffset(4, 32), Text = tostring(i), ZIndex = 12 }, tile)
	Kit.label({ Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 78), Text = Config.SeedsById[r.seed].icon, AutoLocalize = false, ZIndex = 12, Stroke = false }, tile)
	Kit.number({ Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 126), Text = "x" .. r.seeds, ZIndex = 12 }, tile)
	Kit.number({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 160), Text = Format.money(r.cash), TextColor3 = T.gold, ZIndex = 12 }, tile)
	dayTiles[i] = stroke
end
local claim, claimHolder = Kit.button("Claim", T.green, dailyContent, UDim2.fromOffset(240, 60))
claimHolder.AnchorPoint = Vector2.new(0.5, 0)
claimHolder.Position = UDim2.new(0.5, 0, 0, 296)
claimHolder.ZIndex = 11
claim.ZIndex = 12
local claimWait = Kit.label({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 310), Text = "Come back tomorrow for your next reward!", TextColor3 = T.muted, ZIndex = 11, Visible = false }, dailyContent)
claim.Activated:Connect(function()
	request("daily")
	Kit.close()
end)

---------------------------------------------------------------- help panel

local helpContent = Kit.panel("help", "How to Play", "❓", rgb(150, 110, 230), Vector2.new(780, 560))
local helpScroll = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 10 }, helpContent)
make("UIListLayout", { Padding = UDim.new(0, 10) }, helpScroll)
local HELP = {
	{ "🌱", "Plant seeds", "Choose a seed in the bar at the bottom of the screen, then click an empty bed in your garden." },
	{ "⏳", "Watch them grow", "Plants grow even while you are offline. The timer above each bed shows how long is left." },
	{ "🧺", "Harvest", "When a plant glows and says Ready, click it. Bushes and trees give fruit again and again!" },
	{ "💰", "Sell", "Walk to the Market in the village and sell everything in your backpack." },
	{ "🛒", "Seed Shop", "Buy new seeds on the right side of the screen. The stock changes every few minutes, so check back often for rare seeds!" },
	{ "🌦️", "Weather and mutations", "Rain, snow, thunder, stars and rainbows give fruits mutations that make them worth much more." },
	{ "🐾", "Pets", "Buy eggs at the Pet Shop. Pets make plants grow faster, fruits sell for more or mutations happen more often." },
	{ "🏡", "Grow your garden", "Unlock more beds and a bigger backpack in the Garden menu." },
	{ "📜", "Quests", "Follow the glowing arrow and finish quests for free coins." },
}
for i, h in HELP do
	local row = make("Frame", { Size = UDim2.new(1, -14, 0, 96), BackgroundColor3 = T.panel2, LayoutOrder = i, ZIndex = 11 }, helpScroll)
	Kit.corner(row, 14)
	Kit.label({ Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(12, 16), Text = h[1], AutoLocalize = false, ZIndex = 12, Stroke = false }, row)
	Kit.label({ Size = UDim2.new(1, -100, 0, 28), Position = UDim2.fromOffset(88, 8), Text = h[2], Font = Kit.FontTitle, TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, row)
	Kit.label({ Size = UDim2.new(1, -100, 0, 52), Position = UDim2.fromOffset(88, 38), Text = h[3], Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 12, Stroke = false }, row)
end

---------------------------------------------------------------- events

remotes:WaitForChild("Notify").OnClientEvent:Connect(function(kind, title, detail)
	Kit.toast(kind, title, detail)
end)
remotes:WaitForChild("OpenPanel").OnClientEvent:Connect(function(name)
	if name == "seeds" then
		Kit.Gui:SetAttribute("PulseSeeds", os.clock())
	elseif not Kit.isOpen(name) then
		Kit.open(name)
	end
end)

local floatAnchor = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one })
remotes:WaitForChild("Float").OnClientEvent:Connect(function(position, text, color)
	local p = floatAnchor:Clone()
	p.Position = position
	p.Parent = Workspace
	local bb = make("BillboardGui", { Size = UDim2.fromOffset(200, 50), AlwaysOnTop = true, MaxDistance = 150, Adornee = p }, p)
	local l = Kit.number({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color }, bb)
	TweenService:Create(p, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { Position = position + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	task.delay(1.3, function()
		p:Destroy()
	end)
end)

---------------------------------------------------------------- refresh

local shownCash = -1
local function refresh()
	local cash = attr("Cash", 0)
	if cash ~= shownCash then
		if cash > shownCash and shownCash >= 0 then
			Kit.pop(coinLabel)
			Kit.sfx("Cash", 1.5, 0.3)
		end
		shownCash = cash
		coinLabel.Text = Format.money(cash)
	end
	local count, cap = attr("BackpackCount", 0), attr("BackpackCap", Config.BackpackStart)
	bagLabel.Text = tostring(count) .. "/" .. tostring(cap)
	bagLabel.TextColor3 = if count >= cap then T.red else T.lava
	bagValue.Text = Format.money(attr("BackpackValue", 0))
	bagTotal.Text = Format.money(attr("BackpackValue", 0))
	bagHint.Visible = not attr("Pass_SellAnywhere", false)
	menuButtons.bag.dot.Visible = count >= cap

	qTitle.Text = attr("QuestTitle", "")
	qText.Text = attr("QuestText", "")
	local prog, goal = attr("QuestProgress", 0), math.max(attr("QuestGoal", 1), 1)
	barFill.Size = UDim2.fromScale(math.clamp(prog / goal, 0, 1), 1)
	barText.Text = (if goal >= 10000 then Format.money(prog) .. " / " .. Format.money(goal) else tostring(prog) .. " / " .. tostring(goal))
	rewardCash.Text = Format.money(attr("QuestCash", 0))
	questStroke.Color = if attr("QuestTutorial", true) then T.purple else T.gold

	local beds = attr("Beds", Config.StartBeds)
	bedRow.level.Text = tostring(beds) .. " / " .. tostring(Config.BedCount)
	local bedPrice = attr("BedPrice", 0)
	bedRow.holder.Visible = beds < Config.BedCount
	bedRow.price.Text = if beds < Config.BedCount then Format.money(bedPrice) else "MAX"
	bedRow.setColor(if cash >= bedPrice then T.green else rgb(100, 110, 100))
	local packPrice = attr("BackpackPrice", 0)
	packRow.level.Text = tostring(cap)
	packRow.holder.Visible = packPrice > 0
	packRow.price.Text = if packPrice > 0 then Format.money(packPrice) else "MAX"
	packRow.setColor(if cash >= packPrice then T.green else rgb(100, 110, 100))
	menuButtons.garden.dot.Visible = beds < Config.BedCount and cash >= bedPrice

	for key, b in passButtons do
		if attr("Pass_" .. key, false) then
			b.Text = "Owned"
		end
	end

	local ready = attr("DailyReady", false)
	local streak = attr("DailyStreak", 1)
	menuButtons.daily.dot.Visible = ready
	claimHolder.Visible = ready
	claimWait.Visible = not ready
	for i, s in dayTiles do
		s.Color = if i == streak then T.gold elseif i < streak then T.green else rgb(70, 90, 70)
		s.Thickness = if i == streak then 4 else 2
	end
	if Kit.isOpen("bag") then
		rebuildBag()
	end
end
player.AttributeChanged:Connect(refresh)
refresh()

RunService.Heartbeat:Connect(function()
	local id = Workspace:GetAttribute("WeatherId") or ""
	local ends = Workspace:GetAttribute("WeatherEnds") or 0
	local leftSec = math.max(0, math.floor(ends - Workspace:GetServerTimeNow()))
	wTime.Text = string.format("%d:%02d", leftSec // 60, leftSec % 60)
	wCalm.Visible = id == ""
	local icon = "☀️"
	for wid, label in wNames do
		label.Visible = wid == id
	end
	for _, w in Config.Weathers do
		if w.id == id then
			icon = w.icon
		end
	end
	wIcon.Text = icon
	wStroke.Color = if id == "" then T.blue else T.gold:Lerp(T.blue, 0.5 + 0.5 * math.sin(os.clock() * 5))
	-- the Garden button pulses when the quest wants it
	local target = player:GetAttribute("QuestTarget")
	local g = menuButtons.garden.stroke
	if target == "garden" then
		g.Color = T.gold:Lerp(T.lava, 0.5 + 0.5 * math.sin(os.clock() * 6))
		g.Thickness = 5
	else
		g.Color = rgb(15, 25, 15)
		g.Thickness = 3
	end
end)

task.spawn(function()
	while not attr("IntroSeen", false) do
		task.wait(1)
	end
	task.wait(1.5)
	if attr("DailyReady", false) then
		Kit.open("daily")
	end
end)
