-- Pets: inventory panel, egg hatch animation and pets that follow every player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("BloomShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local PetModels = require(Shared:WaitForChild("PetModels"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local remotes = ReplicatedStorage:WaitForChild("BloomRemotes")

local T = Kit.Theme
local make = Kit.make
local rgb = Color3.fromRGB

-- Puts a pet model in a ViewportFrame with a camera looking at its face.
local function viewport(parent: Instance, petId: string, zIndex: number)
	local vp = make("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = rgb(200, 200, 200),
		LightColor = rgb(255, 240, 230),
		ZIndex = zIndex,
	}, parent)
	local model = PetModels.build(petId)
	model:PivotTo(CFrame.new())
	model.Parent = vp
	local cam = make("Camera", { FieldOfView = 40 }, vp)
	cam.CFrame = CFrame.lookAt(Vector3.new(2.2, 1.6, -6.5), Vector3.new(0, 0.1, 0))
	vp.CurrentCamera = cam
	return vp, model
end

---------------------------------------------------------------- inventory panel

local content = Kit.panel("pets", "Pets", "🐾", rgb(255, 140, 60), Vector2.new(880, 580))
local header = make("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = T.panel2, ZIndex = 11 }, content)
Kit.corner(header, 14)
Kit.label({ Size = UDim2.fromOffset(110, 24), Position = UDim2.fromOffset(14, 6), Text = "Equipped", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, header)
local slotsLabel = Kit.number({ Size = UDim2.fromOffset(110, 24), Position = UDim2.fromOffset(14, 28), Text = "0/3", TextColor3 = T.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, header)
Kit.label({ Size = UDim2.fromOffset(140, 24), Position = UDim2.fromOffset(140, 6), Text = "Pet bonus", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, header)
local bonusLabel = Kit.number({ Size = UDim2.fromOffset(140, 24), Position = UDim2.fromOffset(140, 28), Text = "+0%", TextColor3 = T.green, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, header)
Kit.label({ Size = UDim2.fromOffset(120, 24), Position = UDim2.fromOffset(300, 6), Text = "Pets", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, header)
local countLabel = Kit.number({ Size = UDim2.fromOffset(120, 24), Position = UDim2.fromOffset(300, 28), Text = "0/60", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, header)
local bestBtn, bestHolder = Kit.button("Equip Best", T.green, header, UDim2.fromOffset(170, 42))
bestHolder.Position = UDim2.new(1, -184, 0, 5)
bestHolder.ZIndex = 12
bestBtn.ZIndex = 13
bestBtn.Activated:Connect(function()
	remotes.Request:FireServer("equipBest")
end)

local scroll = make("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -66), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11,
}, content)
make("UIGridLayout", { CellSize = UDim2.fromOffset(150, 186), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
local empty = Kit.label({
	Size = UDim2.new(1, -40, 0, 80), Position = UDim2.fromOffset(20, 140), Text = "You have no pets yet. Buy an egg at the Pet Shop in the village!",
	TextWrapped = true, TextColor3 = T.muted, ZIndex = 12, Visible = false,
}, content)

local TYPE_NAMES = { grow = "Growth", sell = "Sell price", luck = "Luck" }
local cards = {}
local lastJson = nil
local pendingDelete = nil

local function rebuild()
	local json = player:GetAttribute("PetsJson")
	if json == lastJson then
		return
	end
	lastJson = json
	for _, c in cards do
		c:Destroy()
	end
	cards = {}
	local pets = Kit.json("PetsJson", {})
	table.sort(pets, function(a, b)
		if a[3] ~= b[3] then
			return a[3] == true
		end
		return Config.Pets[a[2]].bonus > Config.Pets[b[2]].bonus
	end)
	empty.Visible = #pets == 0
	local equipped, bonus = 0, 0
	for i, pet in pets do
		local uid, id, eq = pet[1], pet[2], pet[3]
		local def = Config.Pets[id]
		local rarity = Config.Rarities[def.rarity]
		if eq then
			equipped += 1
			bonus += def.bonus
		end
		local card = make("TextButton", { BackgroundColor3 = T.panel2, Text = "", AutoButtonColor = true, LayoutOrder = i, ZIndex = 12 }, scroll)
		Kit.corner(card, 14)
		Kit.stroke(card, if eq then T.green else rarity.color, if eq then 4 else 2)
		local view = make("Frame", { Size = UDim2.new(1, -12, 0, 100), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = rarity.color, BackgroundTransparency = 0.75, ZIndex = 12 }, card)
		Kit.corner(view, 10)
		viewport(view, id, 13)
		Kit.label({ Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 108), Text = def.name, Font = Kit.FontTitle, ZIndex = 13 }, card)
		Kit.label({ Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 130), Text = def.rarity, TextColor3 = rarity.color, ZIndex = 13 }, card)
		local typeRow = make("Frame", { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 150), BackgroundTransparency = 1, ZIndex = 13 }, card)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4) }, typeRow)
		Kit.number({ Size = UDim2.fromOffset(50, 20), Text = "+" .. math.floor(def.bonus * 100) .. "%", TextColor3 = T.green, ZIndex = 13 }, typeRow)
		Kit.label({ Size = UDim2.fromOffset(80, 18), Text = TYPE_NAMES[def.type] or "", TextColor3 = T.muted, ZIndex = 13 }, typeRow)
		if eq then
			local badge = make("Frame", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(-6, -6), BackgroundColor3 = T.green, ZIndex = 14 }, card)
			Kit.corner(badge, 15)
			Kit.label({ Size = UDim2.fromScale(1, 1), Text = "✔", AutoLocalize = false, ZIndex = 15 }, badge)
		end
		local trash = make("TextButton", { Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -26, 0, -6), BackgroundColor3 = T.red, Text = "🗑", AutoLocalize = false, TextScaled = true, ZIndex = 14 }, card)
		Kit.corner(trash, 15)
		trash.Activated:Connect(function()
			if pendingDelete == uid then
				remotes.Request:FireServer("delete", uid)
				pendingDelete = nil
			else
				pendingDelete = uid
				Kit.toast("info", "Tap the trash again to delete this pet.")
			end
		end)
		card.Activated:Connect(function()
			remotes.Request:FireServer("equip", uid)
		end)
		table.insert(cards, card)
	end
	slotsLabel.Text = tostring(equipped) .. "/" .. tostring(player:GetAttribute("PetSlots") or Config.PetSlots)
	bonusLabel.Text = "+" .. math.floor(bonus * 100) .. "%"
	countLabel.Text = tostring(#pets) .. "/" .. tostring(Config.MaxPets)
end

Kit.onOpen("pets", rebuild)
player:GetAttributeChangedSignal("PetsJson"):Connect(function()
	if Kit.isOpen("pets") then
		rebuild()
	end
end)

---------------------------------------------------------------- hatch animation

local overlay = make("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 5, 8), BackgroundTransparency = 0.15,
	Text = "", AutoButtonColor = false, Visible = false, ZIndex = 50,
}, Kit.Gui)
local stage = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(360, 360), BackgroundTransparency = 1, ZIndex = 51 }, overlay)
local glow = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3), BackgroundColor3 = T.gold, BackgroundTransparency = 1, ZIndex = 51 }, stage)
Kit.corner(glow, 999)
local rarityLabel = Kit.label({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0.72, 0), Font = Kit.FontTitle, ZIndex = 52, Visible = false }, overlay)
local nameLabel = Kit.label({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.new(0, 0, 0.72, 40), Font = Kit.FontTitle, ZIndex = 52, Visible = false }, overlay)
local bonusRow = make("Frame", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.72, 104), BackgroundTransparency = 1, ZIndex = 52, Visible = false }, overlay)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }, bonusRow)
Kit.label({ Size = UDim2.fromOffset(140, 30), Text = "Bonus", TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 52 }, bonusRow)
local bonusValue = Kit.number({ Size = UDim2.fromOffset(120, 30), TextColor3 = T.green, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 52 }, bonusRow)
local tapLabel = Kit.label({ Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 1, -60), Text = "Tap to continue", TextColor3 = T.muted, ZIndex = 52, Visible = false }, overlay)

local hatching = false
local canClose = false
overlay.Activated:Connect(function()
	if canClose then
		overlay.Visible = false
		hatching = false
	end
end)

local function eggViewport(color: Color3)
	local vp = make("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = rgb(220, 220, 220), ZIndex = 52 }, stage)
	local egg = make("Part", { Size = Vector3.new(3.4, 4.4, 3.4), Color = color, Material = Enum.Material.SmoothPlastic, Anchored = true }, vp)
	make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, egg)
	local cam = make("Camera", { FieldOfView = 40 }, vp)
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -9), Vector3.zero)
	vp.CurrentCamera = cam
	return vp, egg
end

remotes:WaitForChild("Hatched").OnClientEvent:Connect(function(eggId, petId)
	while hatching do
		task.wait(0.1)
	end
	hatching = true
	canClose = false
	local egg
	for _, e in Config.Eggs do
		if e.id == eggId then
			egg = e
		end
	end
	local def = Config.Pets[petId]
	local rarity = Config.Rarities[def.rarity]
	for _, c in stage:GetChildren() do
		if c:IsA("ViewportFrame") then
			c:Destroy()
		end
	end
	rarityLabel.Visible, nameLabel.Visible, bonusRow.Visible, tapLabel.Visible = false, false, false, false
	glow.BackgroundTransparency = 1
	overlay.Visible = true

	local vp, eggPart = eggViewport(egg and egg.color or T.lava)
	-- three shakes, each stronger
	for i = 1, 3 do
		for _ = 1, 6 do
			local a = (math.random() - 0.5) * 0.25 * i
			eggPart.CFrame = CFrame.Angles(0, 0, a)
			task.wait(0.04)
		end
		eggPart.CFrame = CFrame.new()
		task.wait(0.35)
	end
	-- flash
	glow.BackgroundColor3 = rarity.color
	glow.BackgroundTransparency = 0
	vp:Destroy()
	local petVp, model = viewport(stage, petId, 52)
	TweenService:Create(glow, TweenInfo.new(1.2), { BackgroundTransparency = 0.75 }):Play()
	rarityLabel.Text = def.rarity
	rarityLabel.TextColor3 = rarity.color
	nameLabel.Text = def.name
	bonusValue.Text = "+" .. math.floor(def.bonus * 100) .. "%"
	rarityLabel.Visible, nameLabel.Visible, bonusRow.Visible = true, true, true
	Kit.pop(nameLabel)
	local spin = 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		spin += dt * 1.5
		model:PivotTo(CFrame.Angles(0, spin, 0))
	end)
	task.wait(0.8)
	tapLabel.Visible = true
	canClose = true
	local started = os.clock()
	while overlay.Visible and os.clock() - started < 5 do
		task.wait(0.1)
	end
	conn:Disconnect()
	petVp:Destroy()
	overlay.Visible = false
	hatching = false
	_ = Format
end)

---------------------------------------------------------------- following pets (everyone's)

local followers = {} -- [Player] = { key = "a,b", models = { Model } }
local petsFolder = make("Folder", { Name = "FollowingPets" }, Workspace)

local function syncFollowers(p: Player)
	local key = p:GetAttribute("Equipped") or ""
	local entry = followers[p]
	if entry and entry.key == key then
		return
	end
	if entry then
		for _, m in entry.models do
			m:Destroy()
		end
	end
	entry = { key = key, models = {}, positions = {} }
	for id in string.gmatch(key, "[^,]+") do
		if Config.Pets[id] then
			local m = PetModels.build(id)
			m.Parent = petsFolder
			table.insert(entry.models, m)
		end
	end
	followers[p] = entry
end

local function track(p: Player)
	syncFollowers(p)
	p:GetAttributeChangedSignal("Equipped"):Connect(function()
		syncFollowers(p)
	end)
end
for _, p in Players:GetPlayers() do
	track(p)
end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(p)
	local entry = followers[p]
	if entry then
		for _, m in entry.models do
			m:Destroy()
		end
	end
	followers[p] = nil
end)

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	for p, entry in followers do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		local n = #entry.models
		for i, m in entry.models do
			local spread = (i - (n + 1) / 2) * 3.4
			local bob = math.sin(t * 3 + i) * 0.35
			local goal = root.CFrame * CFrame.new(spread, 0.6 + bob, 5 + math.abs(spread) * 0.3)
			local current = entry.positions[i] or goal.Position
			local pos = current:Lerp(goal.Position, math.min(dt * 8, 1))
			entry.positions[i] = pos
			local look = root.CFrame.LookVector
			m:PivotTo(CFrame.lookAt(pos, pos + look))
		end
	end
end)
