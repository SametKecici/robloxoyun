-- Build menu on the right side of the screen. Every building that can be bought
-- right now shows up here as a card; the quest's building glows and a hand
-- points at it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("VolcanoShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local remotes = ReplicatedStorage:WaitForChild("VolcanoRemotes")

local T = Kit.Theme
local make = Kit.make
local rgb = Color3.fromRGB

local KIND = {
	belt = { "🛤️", "Conveyor", rgb(150, 150, 165) },
	drill = { "⛏️", "Production", T.lava },
	upgrader = { "⚙️", "Upgrader", T.blue },
	decor = { "🏛️", "Decoration", T.purple },
}

local panel = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -16, 0.56, 0),
	Size = UDim2.fromOffset(330, 470),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.08,
}, Kit.Gui)
Kit.corner(panel, 18)
Kit.stroke(panel, T.lava, 3)

local header = make("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = T.lava }, panel)
Kit.corner(header, 18)
make("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), BackgroundColor3 = T.lava, BorderSizePixel = 0 }, header)
Kit.gradient(header, rgb(255, 255, 255), rgb(190, 190, 190))
Kit.label({ Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(10, 7), Text = "🏗️", AutoLocalize = false, Stroke = false }, header)
Kit.label({ Size = UDim2.fromOffset(150, 34), Position = UDim2.fromOffset(54, 10), Text = "BUILD", Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left }, header)
local progress = Kit.number({ Size = UDim2.fromOffset(80, 28), Position = UDim2.new(1, -130, 0, 13), Text = "0/20", TextXAlignment = Enum.TextXAlignment.Right }, header)

local toggle = make("TextButton", { Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -44, 0, 9), BackgroundColor3 = T.bg, Text = "–", AutoLocalize = false, Font = Kit.FontNumber, TextScaled = true, TextColor3 = T.text }, header)
Kit.corner(toggle, 10)

local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 62),
	Size = UDim2.new(1, -20, 1, -72),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
local done = Kit.label({
	Size = UDim2.new(1, -20, 0, 90), Position = UDim2.fromOffset(10, 90), TextWrapped = true, Visible = false, TextColor3 = T.gold,
	Text = "Your mine is complete! Use the Descent Portal to reach a new depth.",
}, panel)

local collapsed = false
toggle.Activated:Connect(function()
	collapsed = not collapsed
	list.Visible = not collapsed
	panel.Size = if collapsed then UDim2.fromOffset(330, 54) else UDim2.fromOffset(330, 470)
	toggle.Text = if collapsed then "+" else "–"
	Kit.sfx("Click")
end)

-- hand that points at the quest card
local pointer = Kit.label({ Size = UDim2.fromOffset(56, 56), Text = "👉", AutoLocalize = false, Visible = false, Stroke = false, ZIndex = 5 }, Kit.Gui)

local cards = {} -- id -> { frame, stroke, setColor, price }
local lastKey = nil

local function rebuild()
	local key = player:GetAttribute("Unlocked") or ""
	if key == lastKey then
		return
	end
	lastKey = key
	for _, c in cards do
		c.frame:Destroy()
	end
	cards = {}
	local ids = {}
	for id in string.gmatch(key, "[^,]+") do
		if Config.ItemsById[id] then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return Config.ItemsById[a].price < Config.ItemsById[b].price
	end)
	for order, id in ids do
		local item = Config.ItemsById[id]
		local kind = KIND[item.kind]
		local frame = make("Frame", { Size = UDim2.new(1, -8, 0, 104), BackgroundColor3 = T.panel2, LayoutOrder = order }, list)
		Kit.corner(frame, 14)
		local stroke = Kit.stroke(frame, rgb(90, 60, 50), 2)
		local icon = make("Frame", { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(8, 10), BackgroundColor3 = kind[3] }, frame)
		Kit.corner(icon, 24)
		Kit.gradient(icon, rgb(255, 255, 255), rgb(160, 160, 160))
		Kit.label({ Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), Text = kind[1], AutoLocalize = false, Stroke = false }, icon)
		Kit.label({ Size = UDim2.new(1, -72, 0, 24), Position = UDim2.fromOffset(64, 6), Text = item.name, Font = Kit.FontTitle, TextXAlignment = Enum.TextXAlignment.Left }, frame)
		Kit.label({ Size = UDim2.new(1, -72, 0, 16), Position = UDim2.fromOffset(64, 30), Text = kind[2], TextColor3 = kind[3], TextXAlignment = Enum.TextXAlignment.Left }, frame)
		Kit.label({
			Size = UDim2.new(1, -72, 0, 28), Position = UDim2.fromOffset(64, 46), Text = item.hint or "", Font = Enum.Font.GothamMedium,
			TextColor3 = T.muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Stroke = false,
		}, frame)
		local price = Kit.number({ Size = UDim2.fromOffset(120, 24), Position = UDim2.new(0, 10, 1, -30), Text = Format.money(item.price), TextColor3 = T.green, TextXAlignment = Enum.TextXAlignment.Left }, frame)
		local buy, holder, setColor = Kit.button("Buy", T.green, frame, UDim2.fromOffset(110, 32))
		holder.Position = UDim2.new(1, -120, 1, -40)
		buy.Activated:Connect(function()
			remotes.Request:FireServer("buy", id)
		end)
		cards[id] = { frame = frame, stroke = stroke, setColor = setColor, price = price, item = item }
	end
	done.Visible = #ids == 0
end

local function questCard()
	if player:GetAttribute("QuestTarget") ~= "button" then
		return nil
	end
	local item = player:GetAttribute("QuestItem")
	if item and item ~= "" and cards[item] then
		return cards[item]
	end
	local best
	for _, c in cards do
		if not best or c.item.price < best.item.price then
			best = c
		end
	end
	return best
end

local function refresh()
	rebuild()
	local cash = player:GetAttribute("Cash") or 0
	for _, c in cards do
		local ok = cash >= c.item.price
		c.setColor(if ok then T.green else rgb(110, 100, 100))
		c.price.TextColor3 = if ok then T.green else T.red
	end
	progress.Text = tostring(player:GetAttribute("OwnedCount") or 0) .. "/" .. tostring(#Config.Items)
end
player.AttributeChanged:Connect(refresh)
refresh()

RunService.RenderStepped:Connect(function()
	local target = questCard()
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 6)
	for _, c in cards do
		if c == target then
			c.stroke.Color = T.gold:Lerp(T.lava, pulse)
			c.stroke.Thickness = 3 + pulse * 2
		else
			c.stroke.Color = rgb(90, 60, 50)
			c.stroke.Thickness = 2
		end
	end
	if target and not collapsed and Kit.Gui.Enabled then
		local pos = target.frame.AbsolutePosition
		local size = target.frame.AbsoluteSize
		local scale = Kit.Gui:FindFirstChildOfClass("UIScale")
		local s = if scale then scale.Scale else 1
		local inView = pos.Y + size.Y > list.AbsolutePosition.Y and pos.Y < list.AbsolutePosition.Y + list.AbsoluteSize.Y
		pointer.Visible = inView
		pointer.Position = UDim2.fromOffset((pos.X - 62 - math.abs(math.sin(os.clock() * 5)) * 14) / s, (pos.Y + size.Y / 2 - 28) / s)
	elseif target and collapsed then
		pointer.Visible = true
		pointer.Position = UDim2.fromOffset((panel.AbsolutePosition.X - 62 - math.abs(math.sin(os.clock() * 5)) * 14) / ((Kit.Gui:FindFirstChildOfClass("UIScale") or { Scale = 1 }).Scale), (panel.AbsolutePosition.Y) / ((Kit.Gui:FindFirstChildOfClass("UIScale") or { Scale = 1 }).Scale))
	else
		pointer.Visible = false
	end
end)
