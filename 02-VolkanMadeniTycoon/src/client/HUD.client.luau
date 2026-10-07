-- Main HUD: currencies, quest card, eruption timer, menu and most panels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("VolcanoShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local remotes = ReplicatedStorage:WaitForChild("VolcanoRemotes")

local T = Kit.Theme
local make = Kit.make
local gui = Kit.Gui
local rgb = Color3.fromRGB

local function attr(name: string, default)
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end

local function request(action: string, arg)
	remotes.Request:FireServer(action, arg)
end

---------------------------------------------------------------- currency bar

local top = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(640, 96),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 12),
}, top)

local function pill(icon: string, color: Color3, width: number)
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

local cashLabel, cashPill = pill("💵", T.green, 250)
local gemLabel, gemPill = pill("💎", T.blue, 160)
local shardLabel, shardPill = pill("🔥", T.purple, 140)

local incomeRow = make("Frame", { Size = UDim2.fromOffset(240, 24), Position = UDim2.fromOffset(0, 60), BackgroundTransparency = 1 }, cashPill)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }, incomeRow)
local incomeLabel = Kit.number({ Size = UDim2.fromOffset(100, 24), Text = "+$0", TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Right }, incomeRow)
Kit.label({ Size = UDim2.fromOffset(120, 22), Text = "per second", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left }, incomeRow)

---------------------------------------------------------------- eruption timer

local eruptBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 104),
	Size = UDim2.fromOffset(340, 44),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.15,
}, gui)
Kit.corner(eruptBar, 22)
local eruptStroke = Kit.stroke(eruptBar, T.lava, 2.5)
Kit.label({ Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(8, 5), Text = "🌋", AutoLocalize = false, Stroke = false }, eruptBar)
local eruptCalm = Kit.label({ Size = UDim2.new(1, -140, 0, 26), Position = UDim2.fromOffset(46, 9), Text = "Next eruption", TextXAlignment = Enum.TextXAlignment.Left }, eruptBar)
local eruptWarn = Kit.label({ Size = UDim2.new(1, -140, 0, 26), Position = UDim2.fromOffset(46, 9), Text = "Eruption incoming!", TextColor3 = T.lava2, TextXAlignment = Enum.TextXAlignment.Left, Visible = false }, eruptBar)
local eruptLive = Kit.label({ Size = UDim2.new(1, -140, 0, 26), Position = UDim2.fromOffset(46, 9), Text = "ERUPTION! x2 cash", TextColor3 = T.red, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, Font = Kit.FontTitle }, eruptBar)
local eruptTime = Kit.number({ Size = UDim2.fromOffset(80, 30), Position = UDim2.new(1, -92, 0, 7), Text = "5:00", TextColor3 = T.lava2, TextXAlignment = Enum.TextXAlignment.Right }, eruptBar)

---------------------------------------------------------------- depth badge + quest card (top left)

local left = make("Frame", { Position = UDim2.fromOffset(16, 70), Size = UDim2.fromOffset(330, 400), BackgroundTransparency = 1 }, gui)

local depthCard = make("Frame", { Size = UDim2.fromOffset(330, 58), BackgroundColor3 = T.bg, BackgroundTransparency = 0.1 }, left)
Kit.corner(depthCard, 16)
local depthStroke = Kit.stroke(depthCard, T.lava, 3)
Kit.label({ Size = UDim2.fromOffset(70, 20), Position = UDim2.fromOffset(12, 6), Text = "DEPTH", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left }, depthCard)
local depthNum = Kit.number({ Size = UDim2.fromOffset(40, 26), Position = UDim2.fromOffset(12, 26), Text = "1", TextColor3 = T.lava2, TextXAlignment = Enum.TextXAlignment.Left }, depthCard)
local depthName = Kit.label({ Size = UDim2.fromOffset(180, 28), Position = UDim2.fromOffset(52, 22), Text = Config.Depths[1].name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left }, depthCard)
Kit.label({ Size = UDim2.fromOffset(80, 18), Position = UDim2.new(1, -92, 0, 6), Text = "Cash bonus", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Right }, depthCard)
local multLabel = Kit.number({ Size = UDim2.fromOffset(80, 26), Position = UDim2.new(1, -92, 0, 25), Text = "x1", TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Right }, depthCard)

local quest = make("Frame", { Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(330, 168), BackgroundColor3 = T.bg, BackgroundTransparency = 0.1 }, left)
Kit.corner(quest, 16)
local questStroke = Kit.stroke(quest, T.purple, 3)
local questTag = make("Frame", { Size = UDim2.fromOffset(110, 26), Position = UDim2.fromOffset(12, -12), BackgroundColor3 = T.purple }, quest)
Kit.corner(questTag, 13)
Kit.label({ Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = "📜 QUEST", Font = Kit.FontTitle }, questTag)
local questTitle = Kit.label({ Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 20), Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.gold }, quest)
local questText = Kit.label({
	Size = UDim2.new(1, -24, 0, 48), Position = UDim2.fromOffset(12, 52), Font = Enum.Font.GothamMedium,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Stroke = false,
}, quest)
local barBg = make("Frame", { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 106), BackgroundColor3 = T.panel2 }, quest)
Kit.corner(barBg, 11)
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.purple }, barBg)
Kit.corner(barFill, 11)
Kit.gradient(barFill, rgb(255, 255, 255), rgb(170, 170, 170))
local barText = Kit.number({ Size = UDim2.fromScale(1, 0.85), Position = UDim2.fromScale(0, 0.08), Text = "0 / 1", ZIndex = 2 }, barBg)
local rewardRow = make("Frame", { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 136), BackgroundTransparency = 1 }, quest)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center }, rewardRow)
Kit.label({ Size = UDim2.fromOffset(80, 22), Text = "Reward", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left }, rewardRow)
local rewardCash = Kit.number({ Size = UDim2.fromOffset(100, 22), TextColor3 = T.green, TextXAlignment = Enum.TextXAlignment.Left }, rewardRow)
local rewardGems = Kit.number({ Size = UDim2.fromOffset(100, 22), TextColor3 = T.blue, TextXAlignment = Enum.TextXAlignment.Left }, rewardRow)

---------------------------------------------------------------- side menu

local menu = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.62, 0),
	Size = UDim2.fromOffset(190, 300),
	BackgroundTransparency = 1,
}, gui)
make("UIGridLayout", { CellSize = UDim2.fromOffset(88, 92), CellPadding = UDim2.fromOffset(10, 10) }, menu)

local menuButtons = {}
local function menuButton(name: string, icon: string, text: string, color: Color3)
	local b = make("TextButton", { BackgroundColor3 = color, Text = "", AutoButtonColor = true }, menu)
	Kit.corner(b, 18)
	Kit.gradient(b, rgb(255, 255, 255), rgb(150, 150, 150))
	Kit.stroke(b, rgb(20, 10, 10), 3)
	Kit.label({ Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 8), Text = icon, AutoLocalize = false, Stroke = false }, b)
	Kit.label({ Size = UDim2.new(1, -8, 0, 24), Position = UDim2.new(0, 4, 1, -30), Text = text, Font = Kit.FontTitle }, b)
	local dot = make("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -16, 0, -6), BackgroundColor3 = T.red, Visible = false }, b)
	Kit.corner(dot, 11)
	Kit.label({ Size = UDim2.fromScale(1, 1), Text = "!", AutoLocalize = false, Font = Kit.FontNumber }, dot)
	b.Activated:Connect(function()
		Kit.open(name)
	end)
	menuButtons[name] = { button = b, dot = dot }
	return b
end
menuButton("pets", "🐾", "Pets", rgb(255, 140, 60))
menuButton("pickaxe", "⛏️", "Pickaxe", rgb(150, 150, 165))
menuButton("descend", "🌀", "Descend", rgb(170, 90, 255))
menuButton("shop", "🛒", "Shop", rgb(60, 200, 110))
menuButton("daily", "🎁", "Daily", rgb(255, 80, 120))
menuButton("help", "❓", "Help", rgb(70, 160, 255))

---------------------------------------------------------------- shop panel

local shopContent = Kit.panel("shop", "Shop", "🛒", T.green, Vector2.new(820, 540))
local shopScroll = make("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 10,
}, shopContent)
make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, shopScroll)

local passButtons = {}
local function shopSection(title: string, order: number)
	Kit.label({ Size = UDim2.new(1, -12, 0, 32), Text = title, TextColor3 = T.gold, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, ZIndex = 11 }, shopScroll)
	local grid = make("Frame", { Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order + 1, ZIndex = 10 }, shopScroll)
	make("UIGridLayout", { CellSize = UDim2.new(0.5, -8, 0, 120), CellPadding = UDim2.fromOffset(12, 12) }, grid)
	return grid
end

local function shopCard(grid, entry, isPass: boolean)
	local card = make("Frame", { BackgroundColor3 = T.panel2, ZIndex = 11 }, grid)
	Kit.corner(card, 16)
	Kit.stroke(card, rgb(90, 60, 50), 2)
	Kit.label({ Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(10, 12), Text = entry.icon, AutoLocalize = false, ZIndex = 12, Stroke = false }, card)
	Kit.label({ Size = UDim2.new(1, -96, 0, 28), Position = UDim2.fromOffset(84, 10), Text = entry.name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, card)
	Kit.label({
		Size = UDim2.new(1, -96, 0, 40), Position = UDim2.fromOffset(84, 40), Text = entry.description, Font = Enum.Font.GothamMedium,
		TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 12, Stroke = false,
	}, card)
	local buy, holder = Kit.button("Buy", T.green, card, UDim2.fromOffset(120, 34))
	holder.Position = UDim2.new(1, -132, 1, -44)
	holder.ZIndex = 12
	buy.ZIndex = 13
	buy.Activated:Connect(function()
		if entry.id == 0 then
			Kit.toast("info", "This item is not for sale yet.")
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

local passGrid = shopSection("GAME PASSES", 1)
for _, pass in Config.GamePasses do
	shopCard(passGrid, pass, true)
end
local productGrid = shopSection("GEMS AND BOOSTS", 10)
for _, product in Config.Products do
	shopCard(productGrid, product, false)
end

---------------------------------------------------------------- daily panel

local dailyContent = Kit.panel("daily", "Daily Rewards", "🎁", rgb(255, 80, 120), Vector2.new(760, 440))
Kit.label({ Size = UDim2.new(1, 0, 0, 28), Text = "Come back every day! Your reward grows with your streak.", TextColor3 = T.muted, ZIndex = 11 }, dailyContent)
local dayGrid = make("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 230), BackgroundTransparency = 1, ZIndex = 10 }, dailyContent)
make("UIGridLayout", { CellSize = UDim2.new(1 / 7, -8, 1, 0), CellPadding = UDim2.fromOffset(8, 0) }, dayGrid)
local dayTiles = {}
for i, reward in Config.DailyRewards do
	local tile = make("Frame", { BackgroundColor3 = T.panel2, ZIndex = 11, LayoutOrder = i }, dayGrid)
	Kit.corner(tile, 14)
	local stroke = Kit.stroke(tile, rgb(90, 60, 50), 2)
	Kit.label({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 10), Text = "Day", TextColor3 = T.muted, ZIndex = 12 }, tile)
	Kit.number({ Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 32), Text = tostring(i), ZIndex = 12 }, tile)
	Kit.label({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 80), Text = if i == 7 then "👑" else "🎁", AutoLocalize = false, ZIndex = 12, Stroke = false }, tile)
	Kit.number({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 140), Text = Format.money(reward.cash), TextColor3 = T.green, ZIndex = 12 }, tile)
	Kit.number({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 168), Text = "💎" .. reward.gems, TextColor3 = T.blue, ZIndex = 12 }, tile)
	dayTiles[i] = { tile = tile, stroke = stroke }
end
local claimBtn, claimHolder, setClaimColor = Kit.button("Claim", T.green, dailyContent, UDim2.fromOffset(240, 60))
claimHolder.AnchorPoint = Vector2.new(0.5, 0)
claimHolder.Position = UDim2.new(0.5, 0, 0, 286)
claimHolder.ZIndex = 11
claimBtn.ZIndex = 12
local claimWait = Kit.label({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 300), Text = "Come back tomorrow for your next reward!", TextColor3 = T.muted, ZIndex = 11, Visible = false }, dailyContent)
claimBtn.Activated:Connect(function()
	if attr("DailyReady", false) then
		request("daily")
		Kit.close()
	end
end)

---------------------------------------------------------------- help panel

local helpContent = Kit.panel("help", "How to Play", "❓", T.blue, Vector2.new(780, 560))
local helpScroll = make("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 10,
}, helpContent)
make("UIListLayout", { Padding = UDim.new(0, 10) }, helpScroll)
local HELP = {
	{ "🏗️", "Build your mine", "Open the Build menu on the right side of the screen and press Buy. A green button means you can afford it." },
	{ "🔥", "Ore and the furnace", "Drills drop ore onto your conveyors. Upgraders make ore worth more. The furnace sells it and the money goes into your vault." },
	{ "💰", "Collect your cash", "Step on the green pad next to the vault to collect your money." },
	{ "⛏️", "Mine lava rocks", "Click the glowing rocks on your plot. They drop cash and sometimes gems. The Blacksmith sells stronger pickaxes." },
	{ "🌋", "Eruptions", "Every few minutes the volcano erupts! Production doubles, lava bombs fall and magma cores appear. Grab the cores and dodge the red circles." },
	{ "🐾", "Pets", "Spend gems at the Egg Altar to hatch pets. Every equipped pet boosts your cash. Rare pets are much stronger!" },
	{ "🌀", "Descend", "When your mine is big enough, use the Descent Portal. You start over, but you get Ember Shards, a permanent cash bonus and a brand new depth." },
	{ "🔮", "Ember Shards", "Spend shards in the Descend menu on permanent upgrades that never reset." },
	{ "📜", "Quests", "Follow the glowing arrow and finish quests for free cash and gems." },
}
for i, h in HELP do
	local row = make("Frame", { Size = UDim2.new(1, -14, 0, 96), BackgroundColor3 = T.panel2, LayoutOrder = i, ZIndex = 11 }, helpScroll)
	Kit.corner(row, 14)
	Kit.label({ Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(12, 16), Text = h[1], AutoLocalize = false, ZIndex = 12, Stroke = false }, row)
	Kit.label({ Size = UDim2.new(1, -100, 0, 28), Position = UDim2.fromOffset(88, 8), Text = h[2], Font = Kit.FontTitle, TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, row)
	Kit.label({
		Size = UDim2.new(1, -100, 0, 52), Position = UDim2.fromOffset(88, 38), Text = h[3], Font = Enum.Font.GothamMedium, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 12, Stroke = false,
	}, row)
end

---------------------------------------------------------------- pickaxe panel

local pickContent = Kit.panel("pickaxe", "Blacksmith", "⛏️", rgb(150, 150, 165), Vector2.new(700, 520))
Kit.label({ Size = UDim2.new(1, 0, 0, 26), Text = "Stronger pickaxes break lava rocks faster.", TextColor3 = T.muted, ZIndex = 11 }, pickContent)
local pickList = make("Frame", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), BackgroundTransparency = 1, ZIndex = 10 }, pickContent)
make("UIListLayout", { Padding = UDim.new(0, 8) }, pickList)
local pickRows = {}
for i, pick in Config.Pickaxes do
	local row = make("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = T.panel2, LayoutOrder = i, ZIndex = 11 }, pickList)
	Kit.corner(row, 12)
	local stroke = Kit.stroke(row, rgb(90, 60, 50), 2)
	local swatch = make("Frame", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(10, 9), BackgroundColor3 = pick.color, ZIndex = 12 }, row)
	Kit.corner(swatch, 10)
	Kit.label({ Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = "⛏️", AutoLocalize = false, ZIndex = 13, Stroke = false }, swatch)
	Kit.label({ Size = UDim2.new(0.45, 0, 0, 28), Position = UDim2.fromOffset(62, 6), Text = pick.name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, row)
	local dmgRow = make("Frame", { Size = UDim2.new(0.45, 0, 0, 20), Position = UDim2.fromOffset(62, 34), BackgroundTransparency = 1, ZIndex = 12 }, row)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, dmgRow)
	Kit.label({ Size = UDim2.fromOffset(70, 20), Text = "Power", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, dmgRow)
	Kit.number({ Size = UDim2.fromOffset(60, 20), Text = tostring(pick.damage), TextColor3 = T.lava2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, dmgRow)
	local price = Kit.number({ Size = UDim2.fromOffset(120, 26), Position = UDim2.new(1, -270, 0, 16), Text = Format.money(pick.price), TextColor3 = T.green, ZIndex = 12 }, row)
	local buy, holder, setColor = Kit.button("Buy", T.green, row, UDim2.fromOffset(130, 40))
	holder.Position = UDim2.new(1, -142, 0, 8)
	holder.ZIndex = 12
	buy.ZIndex = 13
	local owned = Kit.label({ Size = UDim2.fromOffset(130, 30), Position = UDim2.new(1, -142, 0, 14), Text = "Owned", TextColor3 = T.green, Font = Kit.FontTitle, ZIndex = 12, Visible = false }, row)
	local locked = Kit.label({ Size = UDim2.fromOffset(130, 30), Position = UDim2.new(1, -142, 0, 14), Text = "Locked", TextColor3 = T.muted, Font = Kit.FontTitle, ZIndex = 12, Visible = false }, row)
	buy.Activated:Connect(function()
		request("pickaxe")
	end)
	pickRows[i] = { stroke = stroke, price = price, holder = holder, owned = owned, locked = locked, setColor = setColor }
end

---------------------------------------------------------------- descend panel

local descContent = Kit.panel("descend", "Descent Portal", "🌀", T.purple, Vector2.new(940, 560))
local descLeft = make("Frame", { Size = UDim2.new(0.42, -8, 1, 0), BackgroundColor3 = T.panel2, ZIndex = 11 }, descContent)
Kit.corner(descLeft, 16)
Kit.label({
	Size = UDim2.new(1, -24, 0, 92), Position = UDim2.fromOffset(12, 12), Font = Enum.Font.GothamMedium, TextWrapped = true, ZIndex = 12, Stroke = false,
	Text = "Descend deeper into the volcano! Your cash and buildings reset, but you keep your pets, gems and pickaxe and earn powerful rewards.",
}, descLeft)
local function statRow(y: number, title: string, color: Color3)
	Kit.label({ Size = UDim2.new(0.55, -12, 0, 26), Position = UDim2.fromOffset(12, y), Text = title, TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, descLeft)
	return Kit.number({ Size = UDim2.new(0.45, -12, 0, 26), Position = UDim2.new(0.55, 0, 0, y), TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 12 }, descLeft)
end
local descPrice = statRow(116, "Price", T.green)
local descShards = statRow(150, "Ember Shards", T.purple)
local descBonus = statRow(184, "New cash bonus", T.gold)
Kit.label({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 222), Text = "Next depth", TextColor3 = T.muted, ZIndex = 12 }, descLeft)
local descNext = Kit.label({ Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 246), Font = Kit.FontTitle, TextColor3 = T.lava2, ZIndex = 12 }, descLeft)
local descBtn, descHolder, setDescColor = Kit.button("DESCEND", T.purple, descLeft, UDim2.new(1, -24, 0, 64))
descHolder.Position = UDim2.new(0, 12, 1, -84)
descHolder.ZIndex = 12
descBtn.ZIndex = 13
local descNeed = Kit.label({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 1, -110), Text = "You need more cash.", TextColor3 = T.red, ZIndex = 12 }, descLeft)
descBtn.Activated:Connect(function()
	if attr("Cash", 0) >= attr("RebirthPrice", math.huge) then
		request("rebirth")
		Kit.close()
	else
		Kit.toast("error", "You need more cash to descend!")
	end
end)

local descRight = make("ScrollingFrame", {
	Position = UDim2.new(0.42, 8, 0, 0), Size = UDim2.new(0.58, -8, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11,
}, descContent)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, descRight)
Kit.label({ Size = UDim2.new(1, -14, 0, 30), Text = "Permanent upgrades", Font = Kit.FontTitle, TextColor3 = T.purple, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12, LayoutOrder = 0 }, descRight)
local shardRows = {}
for i, up in Config.ShardUpgrades do
	local row = make("Frame", { Size = UDim2.new(1, -14, 0, 80), BackgroundColor3 = T.panel2, LayoutOrder = i, ZIndex = 12 }, descRight)
	Kit.corner(row, 12)
	Kit.label({ Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(8, 16), Text = up.icon, AutoLocalize = false, ZIndex = 13, Stroke = false }, row)
	Kit.label({ Size = UDim2.new(1, -220, 0, 26), Position = UDim2.fromOffset(64, 6), Text = up.name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 }, row)
	Kit.label({
		Size = UDim2.new(1, -220, 0, 36), Position = UDim2.fromOffset(64, 34), Text = up.description, Font = Enum.Font.GothamMedium, TextColor3 = T.muted,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13, Stroke = false,
	}, row)
	local lvl = Kit.number({ Size = UDim2.fromOffset(70, 22), Position = UDim2.new(1, -150, 0, 8), Text = "0/10", TextColor3 = T.gold, ZIndex = 13 }, row)
	local buy, holder, setColor = Kit.button("🔥 1", T.purple, row, UDim2.fromOffset(130, 40))
	buy.AutoLocalize = false
	holder.Position = UDim2.new(1, -140, 0, 32)
	holder.ZIndex = 13
	buy.ZIndex = 14
	buy.Activated:Connect(function()
		request("shard", up.key)
	end)
	shardRows[up.key] = { level = lvl, buy = buy, setColor = setColor, def = up }
end

---------------------------------------------------------------- offline popup

local offContent = Kit.panel("offline", "Welcome back!", "🌙", T.gold, Vector2.new(520, 360))
Kit.label({ Size = UDim2.new(1, 0, 0, 30), Text = "While you were away, your mine kept working.", Font = Enum.Font.GothamMedium, TextWrapped = true, ZIndex = 11 }, offContent)
Kit.label({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 50), Text = "You earned", TextColor3 = T.muted, ZIndex = 11 }, offContent)
local offAmount = Kit.number({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 76), TextColor3 = T.green, ZIndex = 11 }, offContent)
Kit.label({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 146), Text = "Time away", TextColor3 = T.muted, ZIndex = 11 }, offContent)
local offTime = Kit.number({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 170), TextColor3 = T.gold, ZIndex = 11 }, offContent)
local okBtn, okHolder = Kit.button("Awesome!", T.green, offContent, UDim2.fromOffset(220, 56))
okHolder.AnchorPoint = Vector2.new(0.5, 1)
okHolder.Position = UDim2.new(0.5, 0, 1, -8)
okHolder.ZIndex = 11
okBtn.ZIndex = 12
okBtn.Activated:Connect(Kit.close)

remotes:WaitForChild("Offline").OnClientEvent:Connect(function(amount, seconds)
	offAmount.Text = "+" .. Format.money(amount)
	offTime.Text = string.format("%dh %02dm", seconds // 3600, (seconds % 3600) // 60)
	task.delay(1, function()
		if attr("IntroSeen", false) then
			Kit.open("offline")
		end
	end)
end)

---------------------------------------------------------------- descended overlay

local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(160, 80, 255), BackgroundTransparency = 1, ZIndex = 40, Visible = false }, gui)
Kit.label({ Size = UDim2.new(1, 0, 0, 50), Position = UDim2.new(0, 0, 0.36, 0), Text = "NEW DEPTH REACHED", Font = Kit.FontTitle, ZIndex = 41 }, flash)
local flashName = Kit.label({ Size = UDim2.new(1, 0, 0, 90), Position = UDim2.new(0, 0, 0.36, 56), Font = Kit.FontTitle, TextColor3 = T.lava2, ZIndex = 41 }, flash)
remotes:WaitForChild("Descended").OnClientEvent:Connect(function(depthIndex)
	flashName.Text = Config.Depths[depthIndex].name
	flash.Visible = true
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
	task.delay(3, function()
		flash.Visible = false
	end)
end)

---------------------------------------------------------------- notifications + floating text

remotes:WaitForChild("Notify").OnClientEvent:Connect(function(kind, title, detail)
	Kit.toast(kind, title, detail)
end)

remotes:WaitForChild("OpenPanel").OnClientEvent:Connect(function(name)
	if not Kit.isOpen(name) then
		Kit.open(name)
	end
end)

local floatAnchor = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one }, nil)
remotes:WaitForChild("Float").OnClientEvent:Connect(function(position: Vector3, text: string, color: Color3)
	local p = floatAnchor:Clone()
	p.Position = position
	p.Parent = Workspace
	local bb = make("BillboardGui", { Size = UDim2.fromOffset(200, 50), AlwaysOnTop = true, MaxDistance = 150, Adornee = p }, p)
	local l = Kit.number({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color }, bb)
	local stroke = l:FindFirstChildOfClass("UIStroke")
	TweenService:Create(p, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = position + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, TweenInfo.new(1.2), { Transparency = 1 }):Play()
	end
	task.delay(1.3, function()
		p:Destroy()
	end)
end)

---------------------------------------------------------------- live refresh

local shown = { cash = -1, gems = -1, shards = -1 }

local function refresh()
	local cash, gems, shards = attr("Cash", 0), attr("Gems", 0), attr("Shards", 0)
	if cash ~= shown.cash then
		if cash > shown.cash and shown.cash >= 0 then
			Kit.pop(cashLabel)
		end
		shown.cash = cash
		cashLabel.Text = Format.money(cash)
	end
	if gems ~= shown.gems then
		if gems > shown.gems and shown.gems >= 0 then
			Kit.pop(gemLabel)
		end
		shown.gems = gems
		gemLabel.Text = tostring(gems)
	end
	if shards ~= shown.shards then
		shown.shards = shards
		shardLabel.Text = tostring(shards)
	end
	incomeLabel.Text = "+" .. Format.money(attr("IncomePerSec", 0))

	local depth = attr("Depth", 1)
	local depthDef = Config.Depths[depth]
	depthNum.Text = tostring(depth)
	depthName.Text = depthDef.name
	depthStroke.Color = depthDef.accent
	multLabel.Text = "x" .. Format.short(attr("Multiplier", 1))

	-- quest
	questTitle.Text = attr("QuestTitle", "")
	questText.Text = attr("QuestText", "")
	local progress, goal = attr("QuestProgress", 0), math.max(attr("QuestGoal", 1), 1)
	barFill.Size = UDim2.fromScale(math.clamp(progress / goal, 0, 1), 1)
	barText.Text = tostring(progress) .. " / " .. tostring(goal)
	local qc, qg = attr("QuestCash", 0), attr("QuestGems", 0)
	rewardCash.Text = if qc > 0 then Format.money(qc) else ""
	rewardGems.Text = if qg > 0 then "💎 " .. qg else ""
	rewardCash.Visible = qc > 0
	rewardGems.Visible = qg > 0
	questStroke.Color = if attr("QuestTutorial", true) then T.purple else T.gold

	-- shop
	for key, b in passButtons do
		if attr("Pass_" .. key, false) then
			b.Text = "Owned"
			b.Active = false
		end
	end

	-- daily
	local ready = attr("DailyReady", false)
	local streak = attr("DailyStreak", 1)
	menuButtons.daily.dot.Visible = ready
	claimHolder.Visible = ready
	claimWait.Visible = not ready
	setClaimColor(T.green)
	for i, d in dayTiles do
		d.stroke.Color = if i == streak then T.gold elseif i < streak then T.green else rgb(90, 60, 50)
		d.stroke.Thickness = if i == streak then 4 else 2
	end

	-- pickaxe
	local pick = attr("Pickaxe", 1)
	for i, row in pickRows do
		row.owned.Visible = i <= pick
		row.locked.Visible = i > pick + 1
		row.holder.Visible = i == pick + 1
		row.price.Visible = i > pick
		row.stroke.Color = if i == pick then T.gold elseif i == pick + 1 then T.green else rgb(90, 60, 50)
		if i == pick + 1 then
			row.setColor(if cash >= Config.Pickaxes[i].price then T.green else rgb(110, 100, 100))
		end
	end
	local nextPick = Config.Pickaxes[pick + 1]
	menuButtons.pickaxe.dot.Visible = nextPick ~= nil and cash >= nextPick.price

	-- descend
	local price = attr("RebirthPrice", Config.RebirthBasePrice)
	local rebirths = attr("Rebirths", 0)
	descPrice.Text = Format.money(price)
	descShards.Text = "+" .. tostring(attr("ShardReward", 3))
	descBonus.Text = "x" .. Format.short(1 + (rebirths + 1) * Config.RebirthCashBonus)
	descNext.Text = Config.depthFor(rebirths + 1).name
	local canDescend = cash >= price
	setDescColor(if canDescend then T.purple else rgb(110, 100, 110))
	descNeed.Visible = not canDescend
	menuButtons.descend.dot.Visible = canDescend
	local upgrades = Kit.json("UpgradesJson", {})
	for key, row in shardRows do
		local lvl = upgrades[key] or 0
		row.level.Text = tostring(lvl) .. "/" .. tostring(row.def.max)
		if lvl >= row.def.max then
			row.buy.Text = "MAX"
			row.setColor(rgb(110, 100, 110))
		else
			local cost = Config.shardUpgradeCost(lvl)
			row.buy.Text = "🔥 " .. cost
			row.setColor(if shards >= cost then T.purple else rgb(110, 100, 110))
		end
	end
end

player.AttributeChanged:Connect(refresh)
refresh()

-- eruption timer
RunService.Heartbeat:Connect(function()
	local state = Workspace:GetAttribute("EruptionState") or "calm"
	local ends = Workspace:GetAttribute("EruptionEnds") or 0
	local left = math.max(0, math.floor(ends - Workspace:GetServerTimeNow()))
	eruptTime.Text = string.format("%d:%02d", left // 60, left % 60)
	eruptCalm.Visible = state == "calm"
	eruptWarn.Visible = state == "warning"
	eruptLive.Visible = state == "erupting"
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 8)
	if state == "calm" then
		eruptStroke.Color = T.lava
		eruptBar.BackgroundColor3 = T.bg
	else
		eruptStroke.Color = T.red:Lerp(T.lava2, pulse)
		eruptBar.BackgroundColor3 = rgb(60, 10, 10):Lerp(rgb(110, 20, 10), pulse)
	end
end)

-- open the daily reward once the intro is done
task.spawn(function()
	while not attr("IntroSeen", false) do
		task.wait(1)
	end
	task.wait(1.5)
	if attr("DailyReady", false) then
		Kit.open("daily")
	end
end)
