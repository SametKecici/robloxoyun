-- VOLCANO MINE TYCOON - server entry point.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("VolcanoShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local World = require(script.Parent.World)
local Blueprints = require(script.Parent.Blueprints)
local Data = require(script.Parent.Data)

---------------------------------------------------------------- remotes

local remotes = Instance.new("Folder")
remotes.Name = "VolcanoRemotes"
local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local NotifyEvent = remote("Notify") -- kind, title, detail
local RequestEvent = remote("Request") -- action, arg
local HatchedEvent = remote("Hatched") -- eggId, petId
local OpenPanelEvent = remote("OpenPanel") -- panel name
local DescendedEvent = remote("Descended") -- depth index
local OfflineEvent = remote("Offline") -- amount, seconds
local FloatEvent = remote("Float") -- worldPosition, text, color
remotes.Parent = ReplicatedStorage

local world = World.build()
local plots = world.plots
local states = {}
print("[Volcano] World built with", #plots, "plots")

local UPGRADERS = {}
for _, item in Config.Items do
	if item.kind == "upgrader" then
		table.insert(UPGRADERS, item)
	end
end

local eruption = { state = "calm", nextAt = os.clock() + Config.EruptionEvery, endsAt = 0 }

---------------------------------------------------------------- helpers

local function notify(player, kind: string, title: string, detail: string?)
	NotifyEvent:FireClient(player, kind, title, detail)
end

local function notifyAll(kind: string, title: string, detail: string?)
	NotifyEvent:FireAllClients(kind, title, detail)
end

local function float(player, position: Vector3, text: string, color: Color3)
	FloatEvent:FireClient(player, position, text, color)
end

local function playSound(parent: Instance, pitch: number?)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.5
	s.PlaybackSpeed = pitch or 1
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 2)
end

local function level(st, key: string): number
	return st.upgrades[key] or 0
end

local function petSlots(st): number
	return Config.PetSlots + (if st.passes.PetSlots then 2 else 0)
end

local function petBonus(st): number
	local bonus = 0
	for _, pet in st.pets do
		if pet.eq then
			local def = Config.Pets[pet.id]
			if def then
				bonus += def.bonus
			end
		end
	end
	return bonus
end

local function cashMultiplier(st): number
	local m = 1 + st.rebirths * Config.RebirthCashBonus
	m *= 1 + petBonus(st)
	if st.passes.DoubleCash then
		m *= 2
	end
	if st.passes.VIP then
		m *= 1.5
	end
	return m
end

local function gemMultiplier(st): number
	return if st.passes.VIP then 1.5 else 1
end

local function oreMultiplier(st): number
	return Config.depthFor(st.rebirths).ore * (1 + level(st, "RichVeins") * 0.1)
end

local function upgradeMultiplier(st): number
	local m = 1
	for _, up in UPGRADERS do
		if st.owned[up.id] then
			m *= up.multiplier
		end
	end
	return m
end

local function drillSpeed(st): number
	local s = 1 + level(st, "FastDrills") * 0.06
	if eruption.state == "erupting" then
		s *= Config.EruptionBoost
	end
	return s
end

local function estimateIncome(st): number
	local passive, ore = 0, 0
	local speed = 1 + level(st, "FastDrills") * 0.06
	for _, item in Config.Items do
		if st.owned[item.id] then
			passive += item.income or 0
			if item.kind == "drill" then
				ore += item.value / item.interval * speed
			end
		end
	end
	return (passive + ore * oreMultiplier(st) * upgradeMultiplier(st)) * cashMultiplier(st)
end

local function ownedCount(st): number
	local n = 0
	for _ in st.owned do
		n += 1
	end
	return n
end

local function addCash(player, amount: number)
	local st = states[player]
	if not st then
		return
	end
	st.cash += amount
	if amount > 0 then
		st.totalEarned += amount
	end
	player:SetAttribute("Cash", st.cash)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = Format.money(st.cash)
	end
end

local function addGems(player, amount: number)
	local st = states[player]
	if st then
		st.gems += amount
		player:SetAttribute("Gems", st.gems)
	end
end

---------------------------------------------------------------- quests

local checkQuest -- forward

local function questDef(st)
	local q = st.quest
	if q.tut <= #Config.TutorialQuests then
		local def = Config.TutorialQuests[q.tut]
		return def, def.goal, def.cash or 0, def.gems or 0
	end
	local def = Config.RepeatQuests[((q.rep - 1) % #Config.RepeatQuests) + 1]
	local scale = 1 + q.round * 0.5
	return def, math.floor(def.goal * scale), 0, math.floor((def.gems or 0) * scale)
end

local function questValue(st, def): number
	local t = def.type
	if t == "buy" then
		return if st.owned[def.item] then 1 else 0
	elseif t == "owned" then
		return ownedCount(st)
	elseif t == "rebirth" then
		return st.rebirths
	else
		return st.stats[t] or 0
	end
end

local function isRelative(def): boolean
	return def.type ~= "buy" and def.type ~= "owned"
end

local function questProgress(st): (number, number)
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
	local def, goal, cash, gems = questDef(st)
	local progress = questProgress(st)
	player:SetAttribute("QuestTitle", def.title)
	player:SetAttribute("QuestText", def.text)
	player:SetAttribute("QuestProgress", progress)
	player:SetAttribute("QuestGoal", goal)
	player:SetAttribute("QuestTarget", def.target)
	player:SetAttribute("QuestItem", def.item or "")
	player:SetAttribute("QuestCash", cash)
	player:SetAttribute("QuestGems", gems)
	player:SetAttribute("QuestTutorial", st.quest.tut <= #Config.TutorialQuests)
end

function checkQuest(player)
	local st = states[player]
	if not (st and st.loaded) then
		return
	end
	for _ = 1, 5 do -- several quests may complete at once
		local def, goal, cash, gems = questDef(st)
		local progress = questProgress(st)
		if progress < goal then
			break
		end
		if cash > 0 then
			addCash(player, cash)
		end
		if gems > 0 then
			addGems(player, gems)
		end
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
	local depthIndex = math.min(st.rebirths + 1, #Config.Depths)
	player:SetAttribute("Cash", st.cash)
	player:SetAttribute("Gems", st.gems)
	player:SetAttribute("Shards", st.shards)
	player:SetAttribute("Rebirths", st.rebirths)
	player:SetAttribute("Depth", depthIndex)
	player:SetAttribute("Multiplier", cashMultiplier(st))
	player:SetAttribute("IncomePerSec", estimateIncome(st))
	player:SetAttribute("OwnedCount", ownedCount(st))
	player:SetAttribute("TotalItems", #Config.Items)
	player:SetAttribute("RebirthPrice", Config.rebirthPrice(st.rebirths))
	player:SetAttribute("ShardReward", Config.shardsForRebirth(st.rebirths))
	player:SetAttribute("Vault", if st.plot then st.plot.vault else 0)
	player:SetAttribute("Pickaxe", st.pickaxe)
	player:SetAttribute("PetSlots", petSlots(st))
	player:SetAttribute("UpgradesJson", HttpService:JSONEncode(st.upgrades))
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
		ls.Cash.Value = Format.money(st.cash)
		ls.Depth.Value = depthIndex
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 16 + level(st, "SwiftFeet") * 2
	end
	publishQuest(player)
end

local function updateVault(plot)
	plot.refs.vaultLabel.Text = Format.money(plot.vault)
	if plot.owner then
		plot.owner:SetAttribute("Vault", plot.vault)
	end
end

local function credit(plot, st, amount: number)
	if st.passes.AutoCollect then
		addCash(plot.owner, amount)
	else
		plot.vault += amount
		updateVault(plot)
	end
	plot.sold = (plot.sold or 0) + amount
end

---------------------------------------------------------------- building

local function buildItem(plot, st, item, animate: boolean)
	local folder = Instance.new("Model")
	folder.Name = item.id
	Blueprints.build(item.id, { cf = plot.cf, folder = folder, depth = Config.depthFor(st.rebirths) }, item)
	if animate then
		local info = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				local goalCf, goalT = d.CFrame, d.Transparency
				d.CFrame = goalCf * CFrame.new(0, -4, 0)
				d.Transparency = 1
				TweenService:Create(d, info, { CFrame = goalCf, Transparency = goalT }):Play()
			end
		end
	end
	folder.Parent = plot.itemsFolder
end

local function isUnlocked(st, item): boolean
	return not st.owned[item.id] and (item.requires == nil or st.owned[item.requires] == true)
end

local function refreshButtons(plot)
	local st = plot.owner and states[plot.owner]
	for _, item in Config.Items do
		local b = plot.buttons[item.id]
		local show = st ~= nil and st.loaded and isUnlocked(st, item)
		b.model.Parent = if show then plot.buttonsFolder else nil
	end
end

local tryBuy -- forward

local function createButtons(plot)
	for index, item in Config.Items do
		local col, row = (index - 1) % 10, math.floor((index - 1) / 10)
		local x, z = -38.25 + col * 8.5, 36 + row * 8
		local model = Instance.new("Model")
		model.Name = "Button_" .. item.id
		local ctx = { cf = plot.cf, folder = model }
		Blueprints.part(ctx, Vector3.new(5.6, 0.4, 5.6), Vector3.new(x, 0.2, z), Color3.fromRGB(30, 28, 32), Enum.Material.Metal)
		local pad = Blueprints.part(ctx, Vector3.new(4.6, 0.35, 4.6), Vector3.new(x, 0.5, z), Color3.fromRGB(40, 230, 110), Enum.Material.Neon)
		pad.Name = "Pad"
		local bb = Blueprints.billboard(pad, UDim2.fromOffset(200, 110), Vector3.new(0, 4.6, 0), 55)
		Blueprints.textLabel(bb, item.name, Color3.new(1, 1, 1), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.38))
		local price = Blueprints.textLabel(bb, Format.money(item.price), Color3.fromRGB(90, 255, 140), UDim2.fromScale(0, 0.38), UDim2.fromScale(1, 0.32))
		price.AutoLocalize = false
		local hint = Blueprints.textLabel(bb, item.hint or "", Color3.fromRGB(255, 220, 170), UDim2.fromScale(0, 0.72), UDim2.fromScale(1, 0.28))
		hint.Font = Enum.Font.GothamMedium
		hint.TextWrapped = true
		pad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player and player == plot.owner then
				tryBuy(player, item)
			end
		end)
		plot.buttons[item.id] = { model = model, pad = pad, price = price }
	end
end

function tryBuy(player, item)
	local st = states[player]
	if not (st and st.loaded and isUnlocked(st, item)) then
		return
	end
	local now = os.clock()
	if now - (st.lastBuy or 0) < 0.3 then
		return
	end
	st.lastBuy = now
	if st.cash < item.price then
		if now - (st.lastPoor or 0) > 2.5 then
			st.lastPoor = now
			notify(player, "error", "Not enough cash!", item.name)
		end
		return
	end
	st.cash -= item.price
	st.owned[item.id] = true
	buildItem(st.plot, st, item, true)
	refreshButtons(st.plot)
	refreshStats(player)
	playSound(st.plot.refs.collectPad, 1.2)
	notify(player, "build", "New building!", item.name)
	checkQuest(player)
end

---------------------------------------------------------------- rocks (mining)

local function respawnRock(rock)
	for _, p in rock.parts do
		p.Transparency = 0
		p.CanCollide = true
	end
	for _, c in rock.clicks do
		c.MaxActivationDistance = 16
	end
	rock.hp = Config.RockHealth
	rock.broken = false
	rock.bar.Enabled = false
	rock.fill.Size = UDim2.fromScale(1, 1)
end

local function hitRock(player, plot, rock)
	if rock.broken then
		return
	end
	if player ~= plot.owner then
		local st = states[player]
		if st and os.clock() - (st.lastWrongRock or 0) > 3 then
			st.lastWrongRock = os.clock()
			notify(player, "error", "This is not your mine!")
		end
		return
	end
	local st = states[player]
	if not (st and st.loaded) then
		return
	end
	local now = os.clock()
	if now - (st.lastHit or 0) < 0.18 then
		return
	end
	st.lastHit = now
	local damage = Config.Pickaxes[st.pickaxe].damage * (1 + level(st, "StrongArms") * 0.25)
	rock.hp -= damage
	rock.bar.Enabled = true
	rock.fill.Size = UDim2.fromScale(math.max(rock.hp, 0) / Config.RockHealth, 1)
	rock.emitter:Emit(6)
	playSound(rock.main, 0.6 + math.random() * 0.3)
	if rock.hp > 0 then
		return
	end
	rock.broken = true
	rock.emitter:Emit(25)
	for _, p in rock.parts do
		p.Transparency = 1
		p.CanCollide = false
	end
	for _, c in rock.clicks do
		c.MaxActivationDistance = 0
	end
	rock.bar.Enabled = false
	local cash = math.max(15, estimateIncome(st) * 4) * (1 + st.rebirths * 0.1)
	addCash(player, cash)
	float(player, rock.main.Position + Vector3.new(0, 4, 0), "+" .. Format.money(cash), Color3.fromRGB(90, 255, 140))
	local gemChance = Config.BaseGemChance + level(st, "GemFinder") * 0.05
	if math.random() < gemChance then
		local gems = math.ceil(math.random(1, 3) * gemMultiplier(st))
		addGems(player, gems)
		float(player, rock.main.Position + Vector3.new(0, 7, 0), "+" .. gems .. " 💎", Color3.fromRGB(120, 230, 255))
	end
	st.stats.mine += 1
	checkQuest(player)
	task.delay(Config.RockRespawn, respawnRock, rock)
end

local function createRocks(plot)
	for _, spot in Blueprints.ROCK_SPOTS do
		local rock = Blueprints.makeRock({ cf = plot.cf, folder = plot.rocksFolder, depth = Config.Depths[1] }, spot)
		rock.hp = Config.RockHealth
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 140, 40), Color3.fromRGB(80, 70, 70))
		emitter.LightEmission = 0.6
		emitter.Size = NumberSequence.new(0.6, 0)
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(10, 18)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Acceleration = Vector3.new(0, -40, 0)
		emitter.Rate = 0
		emitter.Parent = rock.main
		rock.emitter = emitter
		for _, c in rock.clicks do
			c.MouseClick:Connect(function(player)
				hitRock(player, plot, rock)
			end)
		end
		table.insert(plot.rocks, rock)
	end
end

---------------------------------------------------------------- plot lifecycle

local function clearPlot(plot)
	plot.itemsFolder:ClearAllChildren()
	plot.oresFolder:ClearAllChildren()
	plot.ores = {}
	plot.timers = {}
	plot.vault = 0
	updateVault(plot)
end

for _, plot in plots do
	createButtons(plot)
	createRocks(plot)
	plot.refs.collectPad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player or player ~= plot.owner or plot.vault < 1 then
			return
		end
		local st = states[player]
		local amount = plot.vault
		plot.vault = 0
		updateVault(plot)
		addCash(player, amount)
		st.stats.collect += 1
		playSound(plot.refs.collectPad, 1.5)
		float(player, plot.refs.collectPad.Position + Vector3.new(0, 4, 0), "+" .. Format.money(amount), Color3.fromRGB(90, 255, 140))
		checkQuest(player)
	end)
end

---------------------------------------------------------------- production loop

local function spawnOre(plot, st, item)
	if #plot.ores >= Config.MaxOresPerPlot then
		return
	end
	local part = Blueprints.makeOre(item)
	local z = Blueprints.BELT_Z[item.belt]
	local ore = {
		part = part,
		x = item.x,
		z = z,
		age = 0,
		value = item.value * oreMultiplier(st),
		passed = {},
		spin = math.random() * math.pi,
	}
	part.CFrame = plot.cf * CFrame.new(ore.x, 5, z)
	part.Parent = plot.oresFolder
	table.insert(plot.ores, ore)
end

RunService.Heartbeat:Connect(function(dt)
	for _, plot in plots do
		local st = plot.owner and states[plot.owner]
		if not (st and st.loaded) then
			continue
		end
		local speed = drillSpeed(st)
		for _, item in Config.Items do
			if item.kind == "drill" and st.owned[item.id] and st.owned["belt" .. item.belt] then
				local t = (plot.timers[item.id] or 0) + dt * speed
				if t >= item.interval then
					t -= item.interval
					spawnOre(plot, st, item)
				end
				plot.timers[item.id] = t
			end
		end
		for i = #plot.ores, 1, -1 do
			local ore = plot.ores[i]
			ore.age += dt
			local restY = 0.8 + ore.part.Size.Y / 2
			local y = if ore.age < 0.35 then 5 - (5 - restY) * (ore.age / 0.35) ^ 2 else restY
			if ore.age >= 0.35 then
				ore.x += Config.BeltSpeed * dt
			end
			for _, up in UPGRADERS do
				if not ore.passed[up.id] and ore.x >= up.x and st.owned[up.id] then
					ore.passed[up.id] = true
					ore.value *= up.multiplier
					Blueprints.upgradeOre(ore.part, up.effect)
				end
			end
			if ore.x >= Config.FurnaceX then
				ore.part:Destroy()
				table.remove(plot.ores, i)
				credit(plot, st, ore.value * cashMultiplier(st))
			else
				ore.part.CFrame = plot.cf * CFrame.new(ore.x, y, ore.z) * CFrame.Angles(0, ore.spin, 0)
			end
		end
	end
end)

-- passive income, floating furnace text, button colours, stats
task.spawn(function()
	while true do
		task.wait(1)
		for _, plot in plots do
			local player = plot.owner
			local st = player and states[player]
			if not (st and st.loaded) then
				continue
			end
			local passive = 0
			for _, item in Config.Items do
				if item.income and st.owned[item.id] then
					passive += item.income
				end
			end
			if passive > 0 then
				credit(plot, st, passive * cashMultiplier(st))
			end
			if (plot.sold or 0) > 0 then
				float(player, plot.refs.furnaceMouth.Position + Vector3.new(0, 6, 0), "+" .. Format.money(plot.sold), Color3.fromRGB(255, 200, 80))
				plot.sold = 0
			end
			for id, b in plot.buttons do
				if b.model.Parent then
					local ok = st.cash >= Config.ItemsById[id].price
					b.pad.Color = if ok then Color3.fromRGB(40, 230, 110) else Color3.fromRGB(230, 60, 60)
					b.price.TextColor3 = if ok then Color3.fromRGB(90, 255, 140) else Color3.fromRGB(255, 120, 120)
				end
			end
			refreshStats(player)
		end
	end
end)

---------------------------------------------------------------- eruption

local volcano = world.volcano
local eruptionFolder = Instance.new("Folder")
eruptionFolder.Name = "Eruption"
eruptionFolder.Parent = workspace

local function setEruptionState(state: string, endsIn: number)
	eruption.state = state
	eruption.endsAt = os.clock() + endsIn
	workspace:SetAttribute("EruptionState", state)
	workspace:SetAttribute("EruptionEnds", workspace:GetServerTimeNow() + endsIn)
end

local function spawnCore(position: Vector3)
	local core = Instance.new("Part")
	core.Name = "MagmaCore"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(2.2, 2.2, 2.2)
	core.Material = Enum.Material.Neon
	core.Color = Color3.fromRGB(255, 150, 30)
	core.Anchored = true
	core.CanCollide = false
	core.Position = position + Vector3.new(0, 2, 0)
	Blueprints.light(core, Color3.fromRGB(255, 120, 30), 12, 3)
	local s = Instance.new("Sparkles")
	s.SparkleColor = Color3.fromRGB(255, 200, 60)
	s.Parent = core
	local taken = false
	core.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local st = player and states[player]
		if taken or not (st and st.loaded) then
			return
		end
		taken = true
		local mult = (if st.passes.LavaShield then 2 else 1) * gemMultiplier(st)
		local gems = math.ceil(Config.CoreGems * mult)
		local cash = math.max(50, estimateIncome(st) * 8) * mult
		addGems(player, gems)
		addCash(player, cash)
		st.stats.cores += 1
		float(player, core.Position + Vector3.new(0, 3, 0), "+" .. gems .. " 💎", Color3.fromRGB(120, 230, 255))
		playSound(core, 1.8)
		core:Destroy()
		checkQuest(player)
	end)
	TweenService:Create(core, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = core.Position + Vector3.new(0, 1, 0) }):Play()
	core.Parent = eruptionFolder
	Debris:AddItem(core, 30)
end

local function bombTarget(): Vector3
	local owned = {}
	for _, plot in plots do
		if plot.owner then
			table.insert(owned, plot)
		end
	end
	if #owned > 0 and math.random() < 0.75 then
		local plot = owned[math.random(#owned)]
		return (plot.cf * CFrame.new(math.random(-44, 44), 0, math.random(-5, 46))).Position
	end
	return World.polar(math.random(0, 359), math.random(90, 125), 0)
end

local function dropBomb()
	local target = bombTarget()
	local warning = Instance.new("Part")
	warning.Anchored = true
	warning.CanCollide = false
	warning.CanQuery = false
	warning.Shape = Enum.PartType.Cylinder
	warning.Size = Vector3.new(0.2, 12, 12)
	warning.CFrame = CFrame.new(target + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	warning.Material = Enum.Material.Neon
	warning.Color = Color3.fromRGB(255, 40, 40)
	warning.Transparency = 0.5
	warning.Parent = eruptionFolder
	local bomb = Instance.new("Part")
	bomb.Anchored = true
	bomb.CanCollide = false
	bomb.CanQuery = false
	bomb.Shape = Enum.PartType.Ball
	bomb.Size = Vector3.new(4, 4, 4)
	bomb.Material = Enum.Material.Neon
	bomb.Color = Color3.fromRGB(255, 90, 20)
	bomb.Position = Vector3.new(0, volcano.top + 5, 0)
	Blueprints.fire(bomb, 8)
	bomb.Parent = eruptionFolder
	local flight = 1.8
	local start = bomb.Position
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = math.min((os.clock() - t0) / flight, 1)
		local flat = start:Lerp(target, a)
		bomb.Position = flat + Vector3.new(0, math.sin(a * math.pi) * 60 + (1 - a) * 0, 0)
		if a >= 1 then
			conn:Disconnect()
			bomb:Destroy()
			warning:Destroy()
			local boom = Instance.new("Explosion")
			boom.Position = target
			boom.BlastRadius = 8
			boom.BlastPressure = 0
			boom.DestroyJointRadiusPercent = 0
			boom.ExplosionType = Enum.ExplosionType.NoCraters
			boom.Parent = workspace
			for _, player in Players:GetPlayers() do
				local st = states[player]
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if root and hum and st and (root.Position - target).Magnitude < 9 then
					if st.passes.LavaShield then
						notify(player, "info", "Your Lava Shield protected you!")
					else
						hum:TakeDamage(Config.BombDamage)
						local away = (root.Position - target) * Vector3.new(1, 0, 1)
						away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
						root.AssemblyLinearVelocity = away * 60 + Vector3.new(0, 45, 0)
					end
				end
			end
			spawnCore(target)
		end
	end)
end

local function startEruption(summoner: Player?)
	if eruption.state ~= "calm" then
		return false
	end
	local warningTime = if summoner then 8 else Config.EruptionWarning
	setEruptionState("warning", warningTime)
	notifyAll("eruption", "The volcano is about to erupt!", if summoner then summoner.DisplayName else nil)
	task.delay(warningTime, function()
		setEruptionState("erupting", Config.EruptionLength)
		volcano.lava.Rate = 120
		volcano.smoke.Rate = 30
		notifyAll("eruption", "ERUPTION! Production is doubled. Grab the magma cores!")
		local stop = os.clock() + Config.EruptionLength
		while os.clock() < stop do
			dropBomb()
			task.wait(0.3)
		end
		volcano.lava.Rate = 8
		volcano.smoke.Rate = 6
		setEruptionState("calm", Config.EruptionEvery)
		eruption.nextAt = os.clock() + Config.EruptionEvery
		notifyAll("info", "The eruption is over. The volcano is calm again.")
	end)
	return true
end

setEruptionState("calm", Config.EruptionEvery)
task.spawn(function()
	while true do
		task.wait(1)
		if eruption.state == "calm" and os.clock() >= eruption.nextAt then
			startEruption(nil)
		end
	end
end)

---------------------------------------------------------------- pets

local function rollPet(st, egg): string
	local total = 0
	local weights = {}
	for i, entry in egg.pets do
		local w = entry[2]
		local rarity = Config.Pets[entry[1]].rarity
		if st.passes.LuckyHatch and (rarity == "Legendary" or rarity == "Mythic") then
			w *= 3
		end
		weights[i] = w
		total += w
	end
	local r = math.random() * total
	for i, entry in egg.pets do
		r -= weights[i]
		if r <= 0 then
			return entry[1]
		end
	end
	return egg.pets[1][1]
end

local function equippedCount(st): number
	local n = 0
	for _, pet in st.pets do
		if pet.eq then
			n += 1
		end
	end
	return n
end

local function equipBest(st)
	table.sort(st.pets, function(a, b)
		return Config.Pets[a.id].bonus > Config.Pets[b.id].bonus
	end)
	local slots = petSlots(st)
	for i, pet in st.pets do
		pet.eq = i <= slots
	end
end

local function hatch(player, eggId: string)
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
	if not egg then
		return
	end
	if os.clock() - (st.lastHatch or 0) < 1.2 then
		return
	end
	if #st.pets >= Config.MaxPets then
		notify(player, "error", "Your pet inventory is full! Delete some pets first.")
		return
	end
	if st.gems < egg.price then
		notify(player, "error", "Not enough gems!", egg.name)
		OpenPanelEvent:FireClient(player, "shop")
		return
	end
	st.lastHatch = os.clock()
	st.gems -= egg.price
	local petId = rollPet(st, egg)
	st.nextUid += 1
	local pet = { uid = st.nextUid, id = petId, eq = false }
	table.insert(st.pets, pet)
	if equippedCount(st) < petSlots(st) then
		pet.eq = true
	end
	st.stats.hatch += 1
	HatchedEvent:FireClient(player, eggId, petId)
	refreshStats(player)
	checkQuest(player)
end

for eggId, egg in world.eggs do
	egg.prompt.Triggered:Connect(function(player)
		hatch(player, eggId)
	end)
end

world.portalPrompt.Triggered:Connect(function(player)
	OpenPanelEvent:FireClient(player, "descend")
end)
world.smithPrompt.Triggered:Connect(function(player)
	OpenPanelEvent:FireClient(player, "pickaxe")
end)

---------------------------------------------------------------- players

local function serialize(st)
	local owned = {}
	for id in st.owned do
		table.insert(owned, id)
	end
	local pets = {}
	for _, pet in st.pets do
		table.insert(pets, { pet.uid, pet.id, pet.eq })
	end
	return {
		v = 1,
		cash = st.cash + (if st.plot then st.plot.vault else 0),
		gems = st.gems,
		shards = st.shards,
		rebirths = st.rebirths,
		owned = owned,
		upgrades = st.upgrades,
		pickaxe = st.pickaxe,
		pets = pets,
		nextUid = st.nextUid,
		stats = st.stats,
		quest = st.quest,
		daily = st.daily,
		introSeen = st.introSeen,
		totalEarned = st.totalEarned,
		lastOnline = os.time(),
	}
end

local function savePlayer(player)
	local st = states[player]
	if st and st.loaded and st.canSave then
		Data.save(player.UserId, serialize(st))
	end
end

local function addVipTitle(player, character)
	local st = states[player]
	if not (st and st.passes.VIP) then
		return
	end
	local head = character:WaitForChild("Head", 5)
	if not head or head:FindFirstChild("VipTitle") then
		return
	end
	local bb = Blueprints.billboard(head, UDim2.fromOffset(130, 32), Vector3.new(0, 2.6, 0), 80)
	bb.Name = "VipTitle"
	Blueprints.textLabel(bb, "👑 VIP", Color3.fromRGB(255, 205, 50), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1)).AutoLocalize = false
end

local function checkPasses(player, st)
	for _, pass in Config.GamePasses do
		local owned = false
		if pass.id > 0 then
			local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			owned = ok and result == true
		end
		st.passes[pass.key] = owned
	end
end

local function teleportToPlot(player, character)
	local st = states[player]
	if not (st and st.plot) then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root then
		task.wait(0.15)
		character:PivotTo(st.plot.cf * CFrame.new(0, 4, 30))
	end
	refreshStats(player)
end

local function today(): number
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

local function onPlayerAdded(player)
	local st = {
		cash = Config.StartCash,
		gems = 0,
		shards = 0,
		rebirths = 0,
		owned = {},
		upgrades = {},
		pickaxe = 1,
		pets = {},
		nextUid = 0,
		stats = { mine = 0, collect = 0, hatch = 0, cores = 0 },
		quest = { tut = 1, rep = 1, round = 0, start = 0 },
		daily = { day = 0, streak = 0 },
		introSeen = false,
		totalEarned = 0,
		passes = {},
		loaded = false,
		canSave = false,
	}
	states[player] = st

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cashValue = Instance.new("StringValue")
	cashValue.Name = "Cash"
	cashValue.Value = Format.money(st.cash)
	cashValue.Parent = ls
	local depthValue = Instance.new("IntValue")
	depthValue.Name = "Depth"
	depthValue.Value = 1
	depthValue.Parent = ls
	ls.Parent = player

	for _, plot in plots do
		if plot.owner == nil then
			plot.owner = player
			st.plot = plot
			plot.refs.ownerName.Text = player.DisplayName
			plot.refs.ownerStatus.Text = "Volcano Mine"
			player:SetAttribute("PlotIndex", plot.index)
			break
		end
	end
	if not st.plot then
		warn("[Volcano] No free plot. Set Max Players to 6.")
	end

	player.CharacterAdded:Connect(function(character)
		teleportToPlot(player, character)
		addVipTitle(player, character)
	end)
	if player.Character then
		task.spawn(teleportToPlot, player, player.Character)
	end

	checkPasses(player, st)
	local ok, saved = Data.load(player.UserId)
	if not player.Parent then
		return
	end
	st.canSave = ok
	local offlineSeconds = 0
	if ok and type(saved) == "table" then
		st.cash = tonumber(saved.cash) or st.cash
		st.gems = tonumber(saved.gems) or 0
		st.shards = tonumber(saved.shards) or 0
		st.rebirths = tonumber(saved.rebirths) or 0
		st.pickaxe = math.clamp(tonumber(saved.pickaxe) or 1, 1, #Config.Pickaxes)
		st.nextUid = tonumber(saved.nextUid) or 0
		st.introSeen = saved.introSeen == true
		st.totalEarned = tonumber(saved.totalEarned) or 0
		for _, id in saved.owned or {} do
			if Config.ItemsById[id] then
				st.owned[id] = true
			end
		end
		for key, lvl in saved.upgrades or {} do
			st.upgrades[key] = lvl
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
			offlineSeconds = math.min(os.time() - saved.lastOnline, Config.OfflineMaxHours * 3600)
		end
	end
	if st.plot then
		Blueprints.applyDepth(st.plot.model, st.plot.refs.ground, Config.depthFor(st.rebirths))
		for _, item in Config.Items do
			if st.owned[item.id] then
				buildItem(st.plot, st, item, false)
			end
		end
	end
	st.loaded = true
	if st.plot then
		refreshButtons(st.plot)
	end
	refreshDaily(player)
	refreshStats(player)
	player:SetAttribute("IntroSeen", st.introSeen)
	if player.Character then
		addVipTitle(player, player.Character)
	end
	if offlineSeconds > 120 then
		local amount = estimateIncome(st) * offlineSeconds * Config.OfflineRate
		if amount >= 1 then
			addCash(player, amount)
			OfflineEvent:FireClient(player, amount, offlineSeconds)
		end
	end
	if not ok then
		notify(player, "error", "Saving is unavailable right now.")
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
		plot.refs.ownerName.Text = ""
		plot.refs.ownerStatus.Text = "Free Mine"
		Blueprints.applyDepth(plot.model, plot.refs.ground, Config.Depths[1])
		refreshButtons(plot)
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
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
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

function actions.rebirth(player, st)
	local price = Config.rebirthPrice(st.rebirths)
	if st.cash < price then
		notify(player, "error", "You need more cash to descend!", Format.money(price))
		return
	end
	st.shards += Config.shardsForRebirth(st.rebirths)
	st.rebirths += 1
	st.cash = Config.startCash(level(st, "HeadStart"))
	st.owned = {}
	clearPlot(st.plot)
	Blueprints.applyDepth(st.plot.model, st.plot.refs.ground, Config.depthFor(st.rebirths))
	refreshButtons(st.plot)
	refreshStats(player)
	DescendedEvent:FireClient(player, math.min(st.rebirths + 1, #Config.Depths))
	if player.Character then
		player.Character:PivotTo(st.plot.cf * CFrame.new(0, 4, 30))
	end
	checkQuest(player)
	task.spawn(savePlayer, player)
end

function actions.shard(player, st, key)
	local def
	for _, u in Config.ShardUpgrades do
		if u.key == key then
			def = u
		end
	end
	if not def then
		return
	end
	local lvl = level(st, key)
	if lvl >= def.max then
		return
	end
	local cost = Config.shardUpgradeCost(lvl)
	if st.shards < cost then
		notify(player, "error", "Not enough Ember Shards!")
		return
	end
	st.shards -= cost
	st.upgrades[key] = lvl + 1
	notify(player, "success", "Upgrade bought!", def.name)
	refreshStats(player)
end

function actions.pickaxe(player, st)
	local nextLevel = st.pickaxe + 1
	local def = Config.Pickaxes[nextLevel]
	if not def then
		return
	end
	if st.cash < def.price then
		notify(player, "error", "Not enough cash!", def.name)
		return
	end
	st.cash -= def.price
	st.pickaxe = nextLevel
	notify(player, "success", "New pickaxe!", def.name)
	refreshStats(player)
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
	equipBest(st)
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
	local cash = reward.cash * (1 + st.rebirths)
	addCash(player, cash)
	addGems(player, reward.gems)
	notify(player, "success", "Daily reward claimed!", Format.money(cash))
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
			if pass.key == "VIP" and player.Character then
				addVipTitle(player, player.Character)
			end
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
			if product.kind == "gems" then
				addGems(player, product.amount)
				notify(player, "success", "Thank you for your purchase!", product.name)
			elseif product.kind == "cash" then
				local amount = math.max(product.minimum, estimateIncome(st) * product.seconds)
				addCash(player, amount)
				notify(player, "success", "Thank you for your purchase!", Format.money(amount))
			elseif product.kind == "eruption" then
				if not startEruption(player) then
					-- already erupting: make it a gem gift instead so nothing is lost
					addGems(player, 100)
					notify(player, "info", "An eruption is already happening! You got 100 gems instead.")
				end
			end
			refreshStats(player)
			task.spawn(savePlayer, player)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

print("[Volcano] Server ready")
