-- BLOOM VALLEY - server: gardens, seeds, growth, harvest, weather, market,
-- pets, quests, daily rewards, saving and purchases.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("BloomShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local World = require(script.Parent.World)
local Parts = require(script.Parent.Parts)
local Library = require(script.Parent.Library)
local Data = require(script.Parent.Data)

local rgb = Color3.fromRGB
local M = Enum.Material

---------------------------------------------------------------- remotes

local remotes = Instance.new("Folder")
remotes.Name = "BloomRemotes"
local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local NotifyEvent = remote("Notify")
local RequestEvent = remote("Request")
local HatchedEvent = remote("Hatched")
local OpenPanelEvent = remote("OpenPanel")
local FloatEvent = remote("Float")
remote("Offline")
remote("Descended")
remotes.Parent = ReplicatedStorage

local world = World.build()
local plots = world.plots
local refs = world.refs
local states = {}
print("[Bloom] World built")

local function notify(player, kind, title, detail)
	NotifyEvent:FireClient(player, kind, title, detail)
end
local function notifyAll(kind, title, detail)
	NotifyEvent:FireAllClients(kind, title, detail)
end
local function float(player, pos, text, color)
	FloatEvent:FireClient(player, pos, text, color)
end
local function playSound(parent, pitch)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.5
	s.PlaybackSpeed = pitch or 1
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 2)
end

---------------------------------------------------------------- plant models (library + fallback)

local templates = {} -- seedId -> Model

local function fallbackPlant(seed): Model
	local m = Instance.new("Model")
	m.Name = seed.id
	local ctx = { cf = CFrame.new(), folder = m }
	local P = Parts.part
	local h = seed.height
	local leaf = rgb(70, 160, 60)
	local function ball(size, pos, color, mat)
		local b = P(ctx, Vector3.one * size, pos, color, mat or M.SmoothPlastic, { CanCollide = false })
		b.Shape = Enum.PartType.Ball
		return b
	end
	if seed.id == "pumpkin" or seed.id == "watermelon" then
		for i = 1, 4 do
			P(ctx, Vector3.new(2.6, 0.2, 1.4), CFrame.Angles(0, i * 1.6, 0) * CFrame.new(1.6, 0.2, 0), leaf, M.Grass, { CanCollide = false })
		end
		local fruit = ball(2.8, Vector3.new(0, 1.4, 0), seed.color)
		fruit.Size = Vector3.new(3, 2.4, 3)
		P(ctx, Vector3.new(0.3, 0.8, 0.3), Vector3.new(0, 2.9, 0), rgb(90, 120, 50), M.Wood, { CanCollide = false })
	elseif seed.id == "cactus" then
		Parts.cylinder(ctx, 2, h, Vector3.new(0, h / 2, 0), seed.color, M.Grass, { CanCollide = false })
		for _, side in { -1, 1 } do
			Parts.cylinder(ctx, 1.2, h * 0.35, Vector3.new(side * 1.6, h * 0.55, 0), seed.color, M.Grass, { CanCollide = false })
		end
		ball(1, Vector3.new(0, h + 0.3, 0), rgb(255, 90, 150))
	elseif seed.id == "mushroom" then
		Parts.cylinder(ctx, 1.6, h * 0.6, Vector3.new(0, h * 0.3, 0), rgb(240, 235, 220), M.SmoothPlastic, { CanCollide = false })
		local cap = ball(h * 0.75, Vector3.new(0, h * 0.62, 0), seed.color, M.Neon)
		cap.Size = Vector3.new(h * 0.8, h * 0.4, h * 0.8)
		Parts.light(cap, seed.color, 12, 1.5)
	elseif seed.id == "sunflower" then
		Parts.cylinder(ctx, 0.5, h, Vector3.new(0, h / 2, 0), leaf, M.Grass, { CanCollide = false })
		local head = Parts.cylinder(ctx, 3.4, 0.4, Vector3.new(0, h, 0), seed.color, M.SmoothPlastic, { CanCollide = false })
		head.CFrame = CFrame.new(0, h, 0.3) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		ball(1.6, Vector3.new(0, h, -0.1), rgb(110, 70, 30))
	elseif h >= 10 then -- tree
		Parts.cylinder(ctx, 1.4, h * 0.6, Vector3.new(0, h * 0.3, 0), rgb(110, 80, 50), M.Wood, { CanCollide = false })
		for i = 1, 4 do
			ball(h * 0.45, Vector3.new(math.cos(i * 1.6) * 1.8, h * 0.68 + (i % 2) * 1.2, math.sin(i * 1.6) * 1.8), leaf, M.Grass)
		end
		for i = 1, 7 do
			ball(1, Vector3.new(math.cos(i * 0.9) * 3.3, h * 0.6 + (i % 3) * 1.4, math.sin(i * 0.9) * 3.3), seed.color)
		end
	else -- bush / crop
		for i = 1, 5 do
			local a = i * 1.26
			P(ctx, Vector3.new(0.3, h * 0.8, 1.4), CFrame.new(math.cos(a) * 0.6, h * 0.4, math.sin(a) * 0.6) * CFrame.Angles(0, a, math.rad(15)), leaf, M.Grass, { CanCollide = false })
		end
		for i = 1, 4 do
			local a = i * 1.57 + 0.4
			ball(0.9, Vector3.new(math.cos(a) * 1.2, h * 0.55 + (i % 2) * 0.5, math.sin(a) * 1.2), seed.color)
		end
	end
	m.WorldPivot = CFrame.new()
	return m
end

-- Load every seed's model from the Creator Store in parallel.
local libraryReady = false
task.spawn(function()
	local pending = #Config.Seeds
	for _, seed in Config.Seeds do
		task.spawn(function()
			local t = Library.model("Plant_" .. seed.id, seed.search, { height = seed.height, maxWidth = 9, maxParts = 3000 })
			templates[seed.id] = t or fallbackPlant(seed)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.25)
	end
	for _, seed in Config.Seeds do
		templates[seed.id] = templates[seed.id] or fallbackPlant(seed)
	end
	libraryReady = true
end)

---------------------------------------------------------------- helpers

local function petBonus(st, kind: string): number
	local b = 0
	for _, pet in st.pets do
		local def = Config.Pets[pet.id]
		if pet.eq and def and def.type == kind then
			b += def.bonus
		end
	end
	return b
end

local function petSlots(st)
	return Config.PetSlots + (if st.passes.PetSlots then 2 else 0)
end

local weather = { id = nil, def = nil, endsAt = 0, nextAt = os.clock() + Config.WeatherEvery }

local function growSpeed(st): number
	local s = 1 + petBonus(st, "grow")
	if st.passes.FastGrow then
		s *= 1.5
	end
	if weather.def then
		s *= weather.def.growth
	end
	return s
end

local function luck(st): number
	return (if st.passes.Lucky then 2 else 1) * (1 + petBonus(st, "luck"))
end

local function sellMultiplier(st): number
	return (if st.passes.DoubleCash then 2 else 1) * (1 + petBonus(st, "sell"))
end

local function backpackCap(st): number
	return Config.BackpackStart + st.backpackLevel * Config.BackpackStep + (if st.passes.BigBackpack then 100 else 0)
end

local function fruitValue(st, fruit): number
	local seed = Config.SeedsById[fruit.s]
	local mut = fruit.m and Config.Mutations[fruit.m]
	return math.floor(seed.value * fruit.w * (if mut then mut.mult else 1) * sellMultiplier(st))
end

-- Not enough coins: offer a coin pack for Robux right away (or open the shop).
local function notEnoughCoins(player, detail)
	notify(player, "error", "Not enough coins!", detail)
	local st = player and states[player]
	if st and os.clock() - (st.lastOffer or 0) < 8 then
		return
	end
	if st then
		st.lastOffer = os.clock()
	end
	for _, product in Config.Products do
		if product.kind == "cash" and product.id > 0 then
			MarketplaceService:PromptProductPurchase(player, product.id)
			return
		end
	end
	OpenPanelEvent:FireClient(player, "shop")
end

local function addCash(player, amount)
	local st = states[player]
	if st then
		st.cash += amount
		player:SetAttribute("Cash", st.cash)
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			ls.Coins.Value = Format.money(st.cash)
		end
	end
end

---------------------------------------------------------------- quests

local function questDef(st)
	local q = st.quest
	if q.tut <= #Config.TutorialQuests then
		local def = Config.TutorialQuests[q.tut]
		return def, def.goal, def.cash or 0
	end
	local def = Config.RepeatQuests[((q.rep - 1) % #Config.RepeatQuests) + 1]
	local goal = math.floor(def.goal * (1 + q.round * 0.5))
	return def, goal, math.floor(goal * 60 * (1 + q.round) ^ 2)
end

local function questValue(st, def)
	if def.type == "beds" then
		return st.beds
	end
	return st.stats[def.type] or 0
end

local function isRelative(def)
	return def.type ~= "beds"
end

local function questProgress(st)
	local def, goal = questDef(st)
	local v = questValue(st, def)
	if isRelative(def) then
		v -= st.quest.start
	end
	return math.clamp(v, 0, goal), goal
end

local function startQuest(st)
	local def = questDef(st)
	st.quest.start = if isRelative(def) then questValue(st, def) else 0
end

local function publishQuest(player)
	local st = states[player]
	local def, goal, cash = questDef(st)
	player:SetAttribute("QuestTitle", def.title)
	player:SetAttribute("QuestText", def.text)
	player:SetAttribute("QuestProgress", (questProgress(st)))
	player:SetAttribute("QuestGoal", goal)
	player:SetAttribute("QuestTarget", def.target)
	player:SetAttribute("QuestItem", "")
	player:SetAttribute("QuestCash", cash)
	player:SetAttribute("QuestGems", 0)
	player:SetAttribute("QuestTutorial", st.quest.tut <= #Config.TutorialQuests)
end

local function checkQuest(player)
	local st = states[player]
	if not (st and st.loaded) then
		return
	end
	for _ = 1, 5 do
		local def, goal, cash = questDef(st)
		if questProgress(st) < goal then
			break
		end
		addCash(player, cash)
		notify(player, "quest", "Quest complete!", def.title)
		if st.quest.tut <= #Config.TutorialQuests then
			st.quest.tut += 1
		else
			st.quest.rep += 1
			if (st.quest.rep - 1) % #Config.RepeatQuests == 0 then
				st.quest.round += 1
			end
		end
		startQuest(st)
	end
	publishQuest(player)
end

---------------------------------------------------------------- stats sync

local function refreshStats(player)
	local st = states[player]
	if not st then
		return
	end
	player:SetAttribute("Cash", st.cash)
	player:SetAttribute("BackpackCount", #st.backpack)
	player:SetAttribute("BackpackCap", backpackCap(st))
	player:SetAttribute("Beds", st.beds)
	player:SetAttribute("BedPrice", Config.BedPrices[st.beds - Config.StartBeds + 1] or 0)
	player:SetAttribute("BackpackPrice", Config.BackpackPrices[st.backpackLevel + 1] or 0)
	player:SetAttribute("SeedsJson", HttpService:JSONEncode(st.seeds))
	player:SetAttribute("StockJson", HttpService:JSONEncode(st.stock))
	player:SetAttribute("Selected", st.selected or "")
	player:SetAttribute("GrowSpeed", growSpeed(st))
	player:SetAttribute("Multiplier", sellMultiplier(st))
	player:SetAttribute("Luck", luck(st))
	player:SetAttribute("PetSlots", petSlots(st))
	local value = 0
	for _, f in st.backpack do
		value += fruitValue(st, f)
	end
	player:SetAttribute("BackpackValue", value)
	player:SetAttribute("BackpackJson", HttpService:JSONEncode(st.backpack))
	local list, equipped = {}, {}
	for _, pet in st.pets do
		table.insert(list, { pet.uid, pet.id, pet.eq })
		if pet.eq then
			table.insert(equipped, pet.id)
		end
	end
	player:SetAttribute("PetsJson", HttpService:JSONEncode(list))
	player:SetAttribute("Equipped", table.concat(equipped, ","))
	for _, pass in Config.GamePasses do
		player:SetAttribute("Pass_" .. pass.key, st.passes[pass.key] == true)
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Coins.Value = Format.money(st.cash)
		ls.Harvested.Value = st.stats.harvest
	end
	publishQuest(player)
end

---------------------------------------------------------------- garden visuals

local function bedTopCFrame(plot, i): CFrame
	return plot.cf * CFrame.new(World.BED_POSITIONS[i] + Vector3.new(0, 1.25, 0))
end

local function updateBed(plot, i)
	local st = plot.owner and states[plot.owner]
	local bed = plot.beds[i]
	local vis = plot.visuals[i]
	local plant = st and st.plants[i]
	local unlocked = st ~= nil and i <= st.beds
	bed.soil.Color = if unlocked then rgb(95, 65, 45) else rgb(120, 115, 110)
	bed.ready.Visible = false
	bed.locked.Visible = st ~= nil and not unlocked
	bed.label.Text = ""
	bed.hit:SetAttribute("State", if not unlocked then "locked" elseif not plant then "empty" elseif plant.ripe then "ripe" else "growing")
	if not plant then
		if vis then
			vis.model:Destroy()
			plot.visuals[i] = nil
		end
		return
	end
	local seed = Config.SeedsById[plant.s]
	if not vis then
		local template = templates[plant.s] or fallbackPlant(seed)
		local model = template:Clone()
		vis = { model = model, base = model:GetScale(), shown = -1 }
		model.Parent = plot.plantsFolder
		plot.visuals[i] = vis
	end
	local stage = if plant.r then 1 else 0.25 + 0.75 * math.min(plant.p, 1)
	if math.abs(stage - vis.shown) > 0.03 then
		vis.shown = stage
		vis.model:ScaleTo(vis.base * stage)
	end
	vis.model:PivotTo(bedTopCFrame(plot, i))
	local hl = vis.model:FindFirstChild("RipeGlow")
	if plant.ripe then
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = "RipeGlow"
			hl.FillTransparency = 0.75
			hl.OutlineTransparency = 0
			hl.Parent = vis.model
		end
		local mut = plant.m and Config.Mutations[plant.m]
		hl.OutlineColor = if mut then mut.color else rgb(255, 255, 140)
		hl.FillColor = if mut then mut.color else rgb(255, 255, 200)
		bed.ready.Visible = true
		if plant.m then
			bed.label.Text = (seed.icon or "") .. " " .. plant.m
		end
	else
		if hl then
			hl:Destroy()
		end
		local total = if plant.r then (seed.regrow or seed.grow) else seed.grow
		local left = math.max(0, math.ceil((1 - plant.p) * total / growSpeed(st)))
		bed.label.Text = string.format("%d:%02d", left // 60, left % 60)
	end
end

local function updateAllBeds(plot)
	for i = 1, #plot.beds do
		updateBed(plot, i)
	end
end

local function clearPlot(plot)
	for i, vis in plot.visuals do
		vis.model:Destroy()
		plot.visuals[i] = nil
	end
end

---------------------------------------------------------------- garden actions

local function rollMutation(st): string?
	local l = luck(st)
	local rainbowBoost = if weather.id == "Rainbow" then 10 else 1
	if math.random() < Config.Mutations.Rainbow.chance * l * rainbowBoost then
		return "Rainbow"
	end
	if weather.def and weather.def.mutation ~= "Rainbow" and math.random() < weather.def.chance * l then
		return weather.def.mutation
	end
	if math.random() < Config.Mutations.Golden.chance * l then
		return "Golden"
	end
	return nil
end

local function plantSeed(player, st, i)
	local id = st.selected
	if not id or (st.seeds[id] or 0) <= 0 then
		-- pick any seed the player has
		id = nil
		for _, seed in Config.Seeds do
			if (st.seeds[seed.id] or 0) > 0 then
				id = seed.id
				break
			end
		end
		if not id then
			notify(player, "error", "You have no seeds! Buy some in the Seed Shop.")
			OpenPanelEvent:FireClient(player, "seeds")
			return
		end
		st.selected = id
	end
	st.seeds[id] -= 1
	if st.seeds[id] <= 0 then
		st.seeds[id] = nil
	end
	st.plants[i] = { s = id, p = 0, r = false, ripe = false }
	st.stats.plant += 1
	playSound(st.plot.beds[i].hit, 0.8)
	updateBed(st.plot, i)
	refreshStats(player)
	checkQuest(player)
end

local function harvest(player, st, i)
	local plant = st.plants[i]
	if #st.backpack >= backpackCap(st) then
		notify(player, "error", "Your backpack is full! Sell your fruit at the Market.")
		return
	end
	local seed = Config.SeedsById[plant.s]
	local fruit = { s = plant.s, m = plant.m, w = math.floor((0.8 + math.random() * 0.8) * 100) / 100 }
	table.insert(st.backpack, fruit)
	st.stats.harvest += 1
	if plant.m then
		st.stats.mutation += 1
		notify(player, "success", "Mutated fruit!", Config.Mutations[plant.m].name)
	end
	local pos = bedTopCFrame(st.plot, i).Position + Vector3.new(0, seed.height + 1, 0)
	float(player, pos, "+1 " .. (seed.icon or ""), rgb(255, 255, 255))
	playSound(st.plot.beds[i].hit, 1.3)
	if seed.regrow then
		st.plants[i] = { s = plant.s, p = 0, r = true, ripe = false }
	else
		st.plants[i] = nil
	end
	updateBed(st.plot, i)
	refreshStats(player)
	checkQuest(player)
end

local function onBedClicked(player, plot, i)
	local st = states[player]
	if not (st and st.loaded) then
		return
	end
	if plot.owner ~= player then
		if os.clock() - (st.lastWrong or 0) > 3 then
			st.lastWrong = os.clock()
			notify(player, "error", "This is not your garden!")
		end
		return
	end
	if os.clock() - (st.lastClick or 0) < 0.15 then
		return
	end
	st.lastClick = os.clock()
	if i > st.beds then
		notify(player, "info", "This bed is locked. Unlock it in the Garden menu.")
		OpenPanelEvent:FireClient(player, "garden")
		return
	end
	local plant = st.plants[i]
	if not plant then
		plantSeed(player, st, i)
	elseif plant.ripe then
		harvest(player, st, i)
	end
end

for _, plot in plots do
	plot.visuals = {}
	for i, bed in plot.beds do
		local ready = bed.label:Clone()
		ready.Text = "Ready!"
		ready.TextColor3 = rgb(255, 255, 120)
		ready.AutoLocalize = true
		ready.Visible = false
		ready.Position = UDim2.fromScale(0, -0.6)
		ready.Parent = bed.gui
		bed.ready = ready
		local locked = bed.label:Clone()
		locked.Text = "🔒 Locked"
		locked.AutoLocalize = true
		locked.Visible = false
		locked.Parent = bed.gui
		bed.locked = locked
		bed.label.AutoLocalize = false
		bed.click.MouseClick:Connect(function(player)
			onBedClicked(player, plot, i)
		end)
	end
end

---------------------------------------------------------------- growth loop

task.spawn(function()
	while true do
		task.wait(1)
		for _, plot in plots do
			local player = plot.owner
			local st = player and states[player]
			if not (st and st.loaded and libraryReady) then
				continue
			end
			local speed = growSpeed(st)
			for i, plant in st.plants do
				if not plant.ripe then
					local seed = Config.SeedsById[plant.s]
					local total = if plant.r then (seed.regrow or seed.grow) else seed.grow
					plant.p = math.min(1, plant.p + speed / total)
					if plant.p >= 1 then
						plant.ripe = true
						plant.m = if plant.shock then "Shocked" else rollMutation(st)
						plant.shock = nil
					end
				end
				updateBed(plot, i)
			end
			refreshStats(player)
		end
	end
end)

---------------------------------------------------------------- seed shop stock

local function rollStock()
	local stock = {}
	for _, seed in Config.Seeds do
		if math.random() <= seed.chance then
			stock[seed.id] = math.random(seed.stock[1], seed.stock[2])
		end
	end
	return stock
end

local globalStock = rollStock()
local function setRestockTime()
	workspace:SetAttribute("RestockAt", workspace:GetServerTimeNow() + Config.RestockEvery)
end
setRestockTime()
task.spawn(function()
	while true do
		task.wait(Config.RestockEvery)
		globalStock = rollStock()
		setRestockTime()
		for _, player in Players:GetPlayers() do
			local st = states[player]
			if st and st.loaded then
				st.stock = table.clone(globalStock)
				refreshStats(player)
			end
		end
		notifyAll("info", "The Seed Shop has new seeds!")
	end
end)

---------------------------------------------------------------- weather

local rain = Instance.new("Part")
rain.Name = "WeatherEmitter"
rain.Anchored = true
rain.CanCollide = false
rain.CanQuery = false
rain.CanTouch = false
rain.Transparency = 1
rain.Size = Vector3.new(700, 1, 700)
rain.CFrame = CFrame.new(0, 140, 0)
rain.Parent = workspace
local emitter = Instance.new("ParticleEmitter")
emitter.EmissionDirection = Enum.NormalId.Bottom
emitter.Enabled = false
emitter.Rate = 0
emitter.Parent = rain

local WEATHER_FX = {
	Rain = { color = rgb(170, 200, 255), size = 0.25, speed = 120, life = 1.4, rate = 4000, tint = rgb(190, 205, 230), bright = 1.6 },
	Thunder = { color = rgb(160, 180, 220), size = 0.3, speed = 150, life = 1.2, rate = 5000, tint = rgb(150, 160, 190), bright = 1.1 },
	Snow = { color = rgb(255, 255, 255), size = 0.6, speed = 18, life = 8, rate = 2500, tint = rgb(225, 235, 255), bright = 2.2 },
	Rainbow = { color = rgb(255, 180, 230), size = 0.5, speed = 10, life = 6, rate = 600, tint = rgb(255, 235, 250), bright = 2.8 },
	Stars = { color = rgb(200, 170, 255), size = 0.8, speed = 60, life = 3, rate = 400, tint = rgb(200, 190, 255), bright = 1.5 },
}

local function applyWeatherFx(id: string?)
	local fx = id and WEATHER_FX[id]
	local grade = Lighting:FindFirstChild("Grade")
	if fx then
		emitter.Color = ColorSequence.new(fx.color)
		emitter.Size = NumberSequence.new(fx.size)
		emitter.Speed = NumberRange.new(fx.speed)
		emitter.Lifetime = NumberRange.new(fx.life)
		emitter.Rate = fx.rate
		emitter.LightEmission = if id == "Stars" or id == "Rainbow" then 1 else 0.2
		emitter.Enabled = true
		if grade then
			TweenService:Create(grade, TweenInfo.new(3), { TintColor = fx.tint }):Play()
		end
		TweenService:Create(Lighting, TweenInfo.new(3), { Brightness = fx.bright, ClockTime = if id == "Stars" then 20 else 14 }):Play()
	else
		emitter.Enabled = false
		if grade then
			TweenService:Create(grade, TweenInfo.new(3), { TintColor = rgb(255, 255, 255) }):Play()
		end
		TweenService:Create(Lighting, TweenInfo.new(3), { Brightness = 2.6, ClockTime = 14 }):Play()
	end
end

local function lightningStrike()
	local candidates = {}
	for _, plot in plots do
		local st = plot.owner and states[plot.owner]
		if st and st.loaded then
			for i in st.plants do
				table.insert(candidates, { plot, st, i })
			end
		end
	end
	if #candidates == 0 then
		return
	end
	local c = candidates[math.random(#candidates)]
	local plot, st, i = c[1], c[2], c[3]
	local plant = st.plants[i]
	local top = bedTopCFrame(plot, i).Position
	local bolt = Instance.new("Part")
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.Material = M.Neon
	bolt.Color = rgb(255, 255, 160)
	bolt.Size = Vector3.new(0.6, 120, 0.6)
	bolt.CFrame = CFrame.new(top + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(math.random(-4, 4)))
	bolt.Parent = workspace
	Parts.light(bolt, rgb(255, 255, 200), 60, 8)
	Debris:AddItem(bolt, 0.25)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/Rocket shot.wav"
	s.Volume = 1
	s.Parent = bolt
	s:Play()
	if plant.ripe then
		plant.m = "Shocked"
	else
		plant.shock = true
	end
	updateBed(plot, i)
	if plot.owner then
		notify(plot.owner, "eruption", "Lightning struck your garden!", Config.Mutations.Shocked.name)
	end
end

local function startWeather(id: string?, summoner)
	if weather.def then
		return false
	end
	local def
	for _, w in Config.Weathers do
		if w.id == id then
			def = w
		end
	end
	def = def or Config.Weathers[math.random(#Config.Weathers)]
	weather.id = def.id
	weather.def = def
	workspace:SetAttribute("WeatherId", def.id)
	workspace:SetAttribute("WeatherEnds", workspace:GetServerTimeNow() + Config.WeatherLength)
	applyWeatherFx(def.id)
	notifyAll("eruption", def.text, if summoner then summoner.DisplayName else nil)
	task.spawn(function()
		local stop = os.clock() + Config.WeatherLength
		while os.clock() < stop do
			task.wait(if def.id == "Thunder" then 4 else 1)
			if def.id == "Thunder" then
				lightningStrike()
			end
		end
		weather.id, weather.def = nil, nil
		weather.nextAt = os.clock() + Config.WeatherEvery
		workspace:SetAttribute("WeatherId", "")
		workspace:SetAttribute("WeatherEnds", workspace:GetServerTimeNow() + Config.WeatherEvery)
		applyWeatherFx(nil)
		notifyAll("info", "The weather is calm again.")
	end)
	return true
end

workspace:SetAttribute("WeatherId", "")
workspace:SetAttribute("WeatherEnds", workspace:GetServerTimeNow() + Config.WeatherEvery)
task.spawn(function()
	while true do
		task.wait(1)
		if not weather.def and os.clock() >= weather.nextAt then
			startWeather(nil)
		end
	end
end)

---------------------------------------------------------------- selling

local function sellAll(player, st)
	if #st.backpack == 0 then
		notify(player, "error", "You have nothing to sell. Harvest some fruit first!")
		return
	end
	local total = 0
	for _, f in st.backpack do
		total += fruitValue(st, f)
	end
	local count = #st.backpack
	st.backpack = {}
	addCash(player, total)
	st.stats.sell += 1
	st.stats.earn += total
	notify(player, "success", "Fruit sold!", Format.money(total))
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		float(player, root.Position + Vector3.new(0, 4, 0), "+" .. Format.money(total), rgb(120, 255, 140))
		playSound(root, 1.4)
	end
	_ = count
	refreshStats(player)
	checkQuest(player)
end

refs.sellPrompt.Triggered:Connect(function(player)
	local st = states[player]
	if st and st.loaded then
		sellAll(player, st)
	end
end)
refs.seedPrompt.Triggered:Connect(function(player)
	OpenPanelEvent:FireClient(player, "seeds")
end)

---------------------------------------------------------------- pets

local function rollPet(st, egg)
	local weights, total = {}, 0
	for i, entry in egg.pets do
		local w = entry[2]
		local r = Config.Pets[entry[1]].rarity
		if st.passes.Lucky and (r == "Legendary" or r == "Mythic") then
			w *= 2
		end
		weights[i] = w
		total += w
	end
	local roll = math.random() * total
	for i, entry in egg.pets do
		roll -= weights[i]
		if roll <= 0 then
			return entry[1]
		end
	end
	return egg.pets[1][1]
end

local function equippedCount(st)
	local n = 0
	for _, p in st.pets do
		if p.eq then
			n += 1
		end
	end
	return n
end

local function hatch(player, eggId)
	local st = states[player]
	if not (st and st.loaded) then
		return
	end
	local egg
	for _, e in Config.Eggs do
		if e.id == eggId then
			egg = e
		end
	end
	if not egg or os.clock() - (st.lastHatch or 0) < 1.2 then
		return
	end
	if #st.pets >= Config.MaxPets then
		notify(player, "error", "Your pet inventory is full! Delete some pets first.")
		return
	end
	if st.cash < egg.price then
		notEnoughCoins(player, egg.name)
		return
	end
	st.lastHatch = os.clock()
	st.cash -= egg.price
	local petId = rollPet(st, egg)
	st.nextUid += 1
	local pet = { uid = st.nextUid, id = petId, eq = equippedCount(st) < petSlots(st) }
	table.insert(st.pets, pet)
	st.stats.hatch += 1
	HatchedEvent:FireClient(player, eggId, petId)
	refreshStats(player)
	checkQuest(player)
end

for eggId, egg in refs.eggs do
	egg.prompt.Triggered:Connect(function(player)
		hatch(player, eggId)
	end)
end

---------------------------------------------------------------- players

local function serialize(st)
	local plants = {}
	for i, p in st.plants do
		plants[tostring(i)] = { p.s, p.p, p.r, p.ripe, p.m }
	end
	local pets = {}
	for _, pet in st.pets do
		table.insert(pets, { pet.uid, pet.id, pet.eq })
	end
	return {
		v = 1,
		cash = st.cash,
		seeds = st.seeds,
		beds = st.beds,
		backpackLevel = st.backpackLevel,
		backpack = st.backpack,
		plants = plants,
		pets = pets,
		nextUid = st.nextUid,
		stats = st.stats,
		quest = st.quest,
		daily = st.daily,
		introSeen = st.introSeen,
		lastOnline = os.time(),
	}
end

local function savePlayer(player)
	local st = states[player]
	if st and st.loaded and st.canSave then
		Data.save(player.UserId, serialize(st))
	end
end

local function checkPasses(player, st)
	for _, pass in Config.GamePasses do
		local owned = false
		if pass.id > 0 then
			local ok, res = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			owned = ok and res == true
		end
		st.passes[pass.key] = owned
	end
end

local function today()
	return math.floor(os.time() / 86400)
end

local function refreshDaily(player)
	local st = states[player]
	local ready = st.daily.day ~= today()
	local streak = st.daily.streak
	if ready then
		streak = if st.daily.day == today() - 1 then streak + 1 else 1
	end
	player:SetAttribute("DailyReady", ready)
	player:SetAttribute("DailyStreak", ((streak - 1) % #Config.DailyRewards) + 1)
end

local function teleport(player, character)
	local st = states[player]
	if not (st and st.plot) then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root then
		task.wait(0.15)
		character:PivotTo(st.plot.cf * CFrame.new(0, 4, 32) * CFrame.Angles(0, math.pi, 0))
	end
end

local function onPlayerAdded(player)
	local st = {
		cash = Config.StartCash,
		seeds = table.clone(Config.StartSeeds),
		beds = Config.StartBeds,
		backpackLevel = 0,
		backpack = {},
		plants = {},
		pets = {},
		nextUid = 0,
		stats = { plant = 0, harvest = 0, sell = 0, buySeed = 0, hatch = 0, mutation = 0, earn = 0 },
		quest = { tut = 1, rep = 1, round = 0, start = 0 },
		daily = { day = 0, streak = 0 },
		introSeen = false,
		stock = table.clone(globalStock),
		selected = "carrot",
		passes = {},
		loaded = false,
		canSave = false,
	}
	states[player] = st
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = Instance.new("StringValue")
	coins.Name = "Coins"
	coins.Parent = ls
	local harvested = Instance.new("IntValue")
	harvested.Name = "Harvested"
	harvested.Parent = ls
	ls.Parent = player

	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			st.plot = plot
			plot.ownerName.Text = player.DisplayName
			plot.ownerStatus.Text = "Garden"
			player:SetAttribute("PlotIndex", plot.index)
			break
		end
	end
	player.CharacterAdded:Connect(function(c)
		teleport(player, c)
	end)
	if player.Character then
		task.spawn(teleport, player, player.Character)
	end

	checkPasses(player, st)
	local ok, saved = Data.load(player.UserId)
	if not player.Parent then
		return
	end
	st.canSave = ok
	local away = 0
	if ok and type(saved) == "table" then
		st.cash = tonumber(saved.cash) or st.cash
		if type(saved.seeds) == "table" then
			st.seeds = saved.seeds
		end
		st.beds = math.clamp(tonumber(saved.beds) or st.beds, Config.StartBeds, Config.BedCount)
		st.backpackLevel = tonumber(saved.backpackLevel) or 0
		st.backpack = type(saved.backpack) == "table" and saved.backpack or {}
		st.nextUid = tonumber(saved.nextUid) or 0
		st.introSeen = saved.introSeen == true
		for k, p in saved.plants or {} do
			local i = tonumber(k)
			if i and Config.SeedsById[p[1]] then
				st.plants[i] = { s = p[1], p = tonumber(p[2]) or 0, r = p[3] == true, ripe = p[4] == true, m = p[5] }
			end
		end
		for _, p in saved.pets or {} do
			if Config.Pets[p[2]] then
				table.insert(st.pets, { uid = p[1], id = p[2], eq = p[3] == true })
			end
		end
		if type(saved.stats) == "table" then
			for k in st.stats do
				st.stats[k] = tonumber(saved.stats[k]) or 0
			end
		end
		if type(saved.quest) == "table" then
			st.quest = saved.quest
		end
		if type(saved.daily) == "table" then
			st.daily = saved.daily
		end
		if saved.lastOnline then
			away = math.min(os.time() - saved.lastOnline, 12 * 3600)
		end
	end
	-- plants kept growing while the player was away
	if Config.OfflineGrowth and away > 0 then
		local speed = if st.passes.FastGrow then 1.5 else 1
		for _, plant in st.plants do
			if not plant.ripe then
				local seed = Config.SeedsById[plant.s]
				local total = if plant.r then (seed.regrow or seed.grow) else seed.grow
				plant.p = math.min(1, plant.p + away * speed / total)
				if plant.p >= 1 then
					plant.ripe = true
					plant.m = rollMutation(st)
				end
			end
		end
	end
	while not libraryReady do
		task.wait(0.25)
	end
	st.loaded = true
	if st.plot then
		updateAllBeds(st.plot)
	end
	refreshDaily(player)
	refreshStats(player)
	player:SetAttribute("IntroSeen", st.introSeen)
	if not ok then
		notify(player, "error", "Saving is unavailable right now.")
	end
	if away > 300 then
		notify(player, "success", "Welcome back! Your plants kept growing while you were away.")
	end
	checkQuest(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	savePlayer(player)
	local st = states[player]
	if st and st.plot then
		local plot = st.plot
		clearPlot(plot)
		plot.owner = nil
		plot.ownerName.Text = ""
		plot.ownerStatus.Text = "Empty Garden"
		updateAllBeds(plot)
	end
	states[player] = nil
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			savePlayer(player)
			pending -= 1
		end)
	end
	local t = os.clock()
	while pending > 0 and os.clock() - t < 25 do
		task.wait(0.2)
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.AutoSaveSeconds)
		for _, player in Players:GetPlayers() do
			task.spawn(savePlayer, player)
		end
	end
end)

---------------------------------------------------------------- client requests

local actions = {}

function actions.buySeed(player, st, id)
	local seed = Config.SeedsById[id]
	if not seed then
		return
	end
	if (st.stock[id] or 0) <= 0 then
		notify(player, "error", "Out of stock! Wait for the next restock.")
		return
	end
	if st.cash < seed.price then
		notEnoughCoins(player, seed.name)
		return
	end
	st.cash -= seed.price
	st.stock[id] -= 1
	st.seeds[id] = (st.seeds[id] or 0) + 1
	st.selected = id
	st.stats.buySeed += 1
	notify(player, "build", "Seed bought!", seed.name)
	refreshStats(player)
	checkQuest(player)
end

function actions.select(player, st, id)
	if Config.SeedsById[id] then
		st.selected = id
		player:SetAttribute("Selected", id)
	end
end

function actions.bed(player, st)
	local price = Config.BedPrices[st.beds - Config.StartBeds + 1]
	if not price or st.beds >= Config.BedCount then
		return
	end
	if st.cash < price then
		notEnoughCoins(player)
		return
	end
	st.cash -= price
	st.beds += 1
	notify(player, "build", "New garden bed unlocked!")
	updateAllBeds(st.plot)
	refreshStats(player)
	checkQuest(player)
end

function actions.backpack(player, st)
	local price = Config.BackpackPrices[st.backpackLevel + 1]
	if not price then
		return
	end
	if st.cash < price then
		notEnoughCoins(player)
		return
	end
	st.cash -= price
	st.backpackLevel += 1
	notify(player, "build", "Bigger backpack!")
	refreshStats(player)
end

function actions.sell(player, st)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local near = root and (root.Position - refs.marketAnchor.Position).Magnitude < 25
	if st.passes.SellAnywhere or near then
		sellAll(player, st)
	else
		notify(player, "info", "Go to the Market to sell, or get the Sell Anywhere pass!")
		OpenPanelEvent:FireClient(player, "shop")
	end
end

function actions.equip(player, st, uid)
	for _, pet in st.pets do
		if pet.uid == uid then
			if pet.eq then
				pet.eq = false
			elseif equippedCount(st) < petSlots(st) then
				pet.eq = true
			else
				notify(player, "error", "All pet slots are full!")
			end
		end
	end
	refreshStats(player)
end

function actions.equipBest(player, st)
	table.sort(st.pets, function(a, b)
		return Config.Pets[a.id].bonus > Config.Pets[b.id].bonus
	end)
	for i, pet in st.pets do
		pet.eq = i <= petSlots(st)
	end
	refreshStats(player)
end

function actions.delete(player, st, uid)
	for i, pet in st.pets do
		if pet.uid == uid then
			table.remove(st.pets, i)
			break
		end
	end
	refreshStats(player)
end

function actions.daily(player, st)
	if st.daily.day == today() then
		return
	end
	local streak = if st.daily.day == today() - 1 then st.daily.streak + 1 else 1
	st.daily = { day = today(), streak = streak }
	local reward = Config.DailyRewards[((streak - 1) % #Config.DailyRewards) + 1]
	addCash(player, reward.cash)
	st.seeds[reward.seed] = (st.seeds[reward.seed] or 0) + reward.seeds
	notify(player, "success", "Daily reward claimed!", Format.money(reward.cash))
	refreshDaily(player)
	refreshStats(player)
end

function actions.introDone(player, st)
	st.introSeen = true
	player:SetAttribute("IntroSeen", true)
end

function actions.hatch(player, _st, eggId)
	hatch(player, eggId)
end

RequestEvent.OnServerEvent:Connect(function(player, action, arg)
	local st = states[player]
	if not (st and st.loaded and st.plot) or type(action) ~= "string" then
		return
	end
	local fn = actions[action]
	if fn then
		fn(player, st, arg)
	end
end)

---------------------------------------------------------------- monetization

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local st = states[player]
	if not (purchased and st) then
		return
	end
	for _, pass in Config.GamePasses do
		if pass.id == passId then
			st.passes[pass.key] = true
			notify(player, "success", "Thank you for your purchase!", pass.name)
		end
	end
	refreshStats(player)
end)

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local st = player and states[player]
	if not (st and st.loaded) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, product in Config.Products do
		if product.id == info.ProductId then
			if product.kind == "restock" then
				st.stock = rollStock()
			elseif product.kind == "weather" then
				if not startWeather("Rainbow", player) then
					st.cash += 10000
				end
			elseif product.kind == "growall" then
				for _, plant in st.plants do
					plant.p = 1
				end
			elseif product.kind == "cash" then
				addCash(player, math.max(product.amount, st.stats.earn * 0.05))
			end
			notify(player, "success", "Thank you for your purchase!", product.name)
			refreshStats(player)
			task.spawn(savePlayer, player)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- music from the Creator Store audio library (fixed IDs from Config first)
task.spawn(function()
	local ids = {}
	for _, m in Config.Music do
		if m.id and m.id > 0 then
			table.insert(ids, m.id)
		end
	end
	for _, id in Library.music(Config.MusicSearch, 8) do
		table.insert(ids, id)
	end
	local list = {}
	for _, id in ids do
		table.insert(list, tostring(id))
	end
	workspace:SetAttribute("MusicIds", table.concat(list, ","))
	print("[Bloom] music tracks found:", #ids)
end)

print("[Bloom] Server ready")
