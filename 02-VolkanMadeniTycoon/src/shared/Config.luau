--[[
	VOLCANO MINE TYCOON - all game balance and content lives here.

	STORY: Mount Ember, the ancient volcano, has woken up. Its lava forges priceless
	gems. Build drills around it, mine lava rocks, survive eruptions, hatch fire
	pets and descend deeper into the volcano's heart.

	TRANSLATION: every player-facing sentence is a fixed English string. Numbers
	are always shown in separate labels, never glued into sentences, so Roblox
	Automatic Translation (and src/loc/Turkish.csv) can translate everything.

	MONETIZATION: replace every `id = 0` with your real Game Pass / Developer
	Product ID (Creator Dashboard > Monetization). id 0 = shown but not for sale.
]]

local Config = {}

Config.GameName = "Volcano Mine Tycoon"
Config.DataStoreName = "VolcanoMine_v1"
Config.AutoSaveSeconds = 90

Config.StartCash = 25
Config.BeltSpeed = 9
Config.BeltStartX = -44
Config.FurnaceX = 35
Config.MaxOresPerPlot = 70
Config.PlotRadius = 235 -- distance from the volcano to each plot centre
Config.HubRadius = 140 -- ring road with the Egg Altar, Portal and Blacksmith
Config.VolcanoHeight = 150
Config.OfflineMaxHours = 8
Config.OfflineRate = 0.25 -- 25% of normal income while offline

---------------------------------------------------------------- depths (rebirth)

Config.RebirthBasePrice = 1500000
Config.RebirthPriceGrowth = 1.7 -- price = base * growth ^ rebirths
Config.RebirthCashBonus = 0.5 -- +50% cash per descent

function Config.rebirthPrice(rebirths: number): number
	return math.floor(Config.RebirthBasePrice * Config.RebirthPriceGrowth ^ rebirths)
end

function Config.shardsForRebirth(rebirths: number): number
	return 3 + rebirths -- each descent pays more shards than the last
end

-- A new look for the whole plot on every descent.
Config.Depths = {
	{ name = "Lava Caves", ground = Color3.fromRGB(55, 40, 35), accent = Color3.fromRGB(255, 110, 30), ore = 1 },
	{ name = "Frozen Depths", ground = Color3.fromRGB(60, 75, 95), accent = Color3.fromRGB(90, 200, 255), ore = 1.5 },
	{ name = "Crystal Abyss", ground = Color3.fromRGB(45, 30, 70), accent = Color3.fromRGB(200, 90, 255), ore = 2 },
	{ name = "Dragon's Heart", ground = Color3.fromRGB(35, 20, 20), accent = Color3.fromRGB(255, 50, 60), ore = 3 },
}

function Config.depthFor(rebirths: number)
	return Config.Depths[math.min(rebirths + 1, #Config.Depths)]
end

-- Permanent upgrades bought with Ember Shards (earned by descending).
Config.ShardUpgrades = {
	{ key = "RichVeins", icon = "💎", max = 10, per = 0.1,
		name = "Rich Veins", description = "Every ore is worth 10% more per level." },
	{ key = "FastDrills", icon = "⚙️", max = 10, per = 0.06,
		name = "Fast Drills", description = "All drills work 6% faster per level." },
	{ key = "HeadStart", icon = "🚀", max = 4, per = 1,
		name = "Head Start", description = "Start every descent with much more cash." },
	{ key = "StrongArms", icon = "💪", max = 8, per = 0.25,
		name = "Strong Arms", description = "Your pickaxe hits 25% harder per level." },
	{ key = "GemFinder", icon = "🔮", max = 5, per = 0.05,
		name = "Gem Finder", description = "Find gems 5% more often when mining." },
	{ key = "SwiftFeet", icon = "👟", max = 5, per = 2,
		name = "Swift Feet", description = "Walk faster around the volcano." },
}

function Config.shardUpgradeCost(level: number): number
	return 1 + level * 2
end

function Config.startCash(headStartLevel: number): number
	return Config.StartCash * 10 ^ headStartLevel
end

---------------------------------------------------------------- pickaxes (mining)

Config.RockHealth = 12
Config.RockRespawn = 6
Config.BaseGemChance = 0.2

Config.Pickaxes = {
	{ name = "Stone Pickaxe", price = 0, damage = 1, color = Color3.fromRGB(130, 130, 130) },
	{ name = "Iron Pickaxe", price = 400, damage = 2, color = Color3.fromRGB(200, 200, 210) },
	{ name = "Golden Pickaxe", price = 5000, damage = 4, color = Color3.fromRGB(255, 200, 40) },
	{ name = "Diamond Pickaxe", price = 60000, damage = 8, color = Color3.fromRGB(90, 230, 255) },
	{ name = "Obsidian Pickaxe", price = 700000, damage = 16, color = Color3.fromRGB(90, 40, 140) },
	{ name = "Dragon Pickaxe", price = 9000000, damage = 32, color = Color3.fromRGB(255, 60, 40) },
}

---------------------------------------------------------------- eruption event

Config.EruptionEvery = 300 -- seconds between eruptions
Config.EruptionWarning = 20
Config.EruptionLength = 35
Config.EruptionBoost = 2 -- production multiplier while erupting
Config.BombDamage = 25
Config.CoreGems = 3

---------------------------------------------------------------- buildings

-- kind: "belt" | "drill" (drops ore on a belt) | "upgrader" (multiplies ore) | "decor" (passive income)
-- Belts: A at z=-36, B at z=-18 (plot-local). Drills sit behind their belt.
Config.Items = {
	{ id = "beltA", name = "Lava Conveyor", price = 15, kind = "belt", belt = "A",
		hint = "Carries ore into the furnace." },
	{ id = "vent", name = "Magma Vent", price = 30, kind = "drill", belt = "A", x = -40, value = 4, interval = 2,
		color = Color3.fromRGB(120, 110, 105), requires = "beltA", hint = "Spits out basalt ore." },
	{ id = "camp", name = "Miner's Camp", price = 60, kind = "decor", income = 1, requires = "beltA",
		hint = "Your home base. Earns a little cash." },
	{ id = "copper", name = "Copper Drill", price = 150, kind = "drill", belt = "A", x = -32, value = 10, interval = 2,
		color = Color3.fromRGB(220, 120, 60), requires = "vent", hint = "Drills copper ore." },
	{ id = "crusher", name = "Rock Crusher", price = 400, kind = "upgrader", x = 0, multiplier = 1.3, effect = "crush",
		color = Color3.fromRGB(160, 160, 170), requires = "vent", hint = "Ore passing through is worth 30% more." },
	{ id = "iron", name = "Iron Forge", price = 900, kind = "drill", belt = "A", x = -24, value = 25, interval = 2.2,
		color = Color3.fromRGB(190, 195, 205), requires = "copper", hint = "Forges heavy iron ore." },
	{ id = "lamps", name = "Lava Lamps", price = 1500, kind = "decor", income = 6, requires = "camp",
		hint = "Lights up your mine." },
	{ id = "smelter", name = "Smelter", price = 3000, kind = "upgrader", x = 8, multiplier = 1.5, effect = "smelt",
		color = Color3.fromRGB(255, 140, 30), requires = "crusher", hint = "Melts ore into glowing bars. x1.5 value." },
	{ id = "gold", name = "Gold Geyser", price = 6000, kind = "drill", belt = "A", x = -16, value = 70, interval = 2.5,
		color = Color3.fromRGB(255, 200, 40), requires = "iron", hint = "Erupts with gold nuggets." },
	{ id = "beltB", name = "Deep Conveyor", price = 10000, kind = "belt", belt = "B", requires = "gold",
		hint = "A second conveyor for deep-earth drills." },
	{ id = "silos", name = "Ore Silos", price = 15000, kind = "decor", income = 25, requires = "lamps",
		hint = "Stores ore and earns steady cash." },
	{ id = "ruby", name = "Ruby Furnace", price = 22000, kind = "drill", belt = "B", x = -40, value = 180, interval = 2.6,
		color = Color3.fromRGB(230, 30, 60), requires = "beltB", hint = "Bakes red rubies." },
	{ id = "crystalizer", name = "Crystalizer", price = 40000, kind = "upgrader", x = 16, multiplier = 1.75, effect = "crystal",
		color = Color3.fromRGB(90, 220, 255), requires = "smelter", hint = "Turns ore into crystals. x1.75 value." },
	{ id = "sapphire", name = "Sapphire Spire", price = 65000, kind = "drill", belt = "B", x = -32, value = 400, interval = 2.8,
		color = Color3.fromRGB(40, 90, 255), requires = "ruby", hint = "Grows deep blue sapphires." },
	{ id = "garden", name = "Crystal Garden", price = 100000, kind = "decor", income = 120, requires = "silos",
		hint = "Beautiful crystals that earn cash." },
	{ id = "emerald", name = "Emerald Engine", price = 150000, kind = "drill", belt = "B", x = -24, value = 900, interval = 3,
		color = Color3.fromRGB(40, 210, 100), requires = "sapphire", hint = "A machine that prints emeralds." },
	{ id = "fountain", name = "Lava Fountain", price = 230000, kind = "decor", income = 300, requires = "garden",
		hint = "A glowing fountain of pure lava." },
	{ id = "dragonForge", name = "Dragon Forge", price = 350000, kind = "upgrader", x = 24, multiplier = 2, effect = "dragon",
		color = Color3.fromRGB(255, 50, 50), requires = "crystalizer", hint = "Dragon fire doubles ore value!" },
	{ id = "diamond", name = "Diamond Core Drill", price = 500000, kind = "drill", belt = "B", x = -16, value = 2500, interval = 3.2,
		color = Color3.fromRGB(220, 250, 255), requires = "emerald", hint = "Drills the diamond core of the volcano." },
	{ id = "titan", name = "Magma Titan Statue", price = 800000, kind = "decor", income = 1000, requires = "fountain",
		hint = "A giant guardian. The ultimate flex." },
}

Config.ItemsById = {}
for index, item in Config.Items do
	item.index = index
	Config.ItemsById[item.id] = item
end

---------------------------------------------------------------- pets

Config.Rarities = {
	Common = { color = Color3.fromRGB(200, 200, 200), order = 1 },
	Uncommon = { color = Color3.fromRGB(80, 220, 110), order = 2 },
	Rare = { color = Color3.fromRGB(70, 150, 255), order = 3 },
	Legendary = { color = Color3.fromRGB(255, 190, 40), order = 4 },
	Mythic = { color = Color3.fromRGB(255, 60, 200), order = 5 },
}

-- shape: slime | bat | fox | golem | owl | wolf | yeti | dragon | phoenix
Config.Pets = {
	lavaSlime = { name = "Lava Slime", rarity = "Common", bonus = 0.1, shape = "slime", color = Color3.fromRGB(255, 110, 30) },
	ashBat = { name = "Ash Bat", rarity = "Uncommon", bonus = 0.25, shape = "bat", color = Color3.fromRGB(80, 75, 80) },
	fireFox = { name = "Fire Fox", rarity = "Rare", bonus = 0.5, shape = "fox", color = Color3.fromRGB(255, 80, 20) },
	magmaGolem = { name = "Magma Golem", rarity = "Legendary", bonus = 1.5, shape = "golem", color = Color3.fromRGB(60, 40, 35) },
	icePup = { name = "Ice Pup", rarity = "Common", bonus = 0.6, shape = "fox", color = Color3.fromRGB(180, 230, 255) },
	snowOwl = { name = "Snow Owl", rarity = "Uncommon", bonus = 1, shape = "owl", color = Color3.fromRGB(245, 245, 255) },
	frostWolf = { name = "Frost Wolf", rarity = "Rare", bonus = 2, shape = "wolf", color = Color3.fromRGB(110, 170, 230) },
	yetiKing = { name = "Yeti King", rarity = "Legendary", bonus = 5, shape = "yeti", color = Color3.fromRGB(230, 240, 255) },
	babyDragon = { name = "Baby Dragon", rarity = "Common", bonus = 3, shape = "dragon", color = Color3.fromRGB(80, 200, 90) },
	phoenix = { name = "Phoenix", rarity = "Rare", bonus = 7, shape = "phoenix", color = Color3.fromRGB(255, 140, 20) },
	lavaWyrm = { name = "Lava Wyrm", rarity = "Legendary", bonus = 12, shape = "dragon", color = Color3.fromRGB(255, 60, 30) },
	ancientDragon = { name = "Ancient Dragon", rarity = "Mythic", bonus = 30, shape = "dragon", color = Color3.fromRGB(40, 20, 60) },
}

Config.Eggs = {
	{ id = "ember", name = "Ember Egg", price = 50, color = Color3.fromRGB(255, 120, 40),
		pets = { { "lavaSlime", 60 }, { "ashBat", 30 }, { "fireFox", 9 }, { "magmaGolem", 1 } } },
	{ id = "frost", name = "Frost Egg", price = 300, color = Color3.fromRGB(120, 210, 255),
		pets = { { "icePup", 60 }, { "snowOwl", 30 }, { "frostWolf", 9 }, { "yetiKing", 1 } } },
	{ id = "dragon", name = "Dragon Egg", price = 1500, color = Color3.fromRGB(150, 40, 200),
		pets = { { "babyDragon", 70 }, { "phoenix", 24 }, { "lavaWyrm", 5.5 }, { "ancientDragon", 0.5 } } },
}

Config.PetSlots = 3
Config.MaxPets = 60

---------------------------------------------------------------- daily rewards

Config.DailyRewards = {
	{ cash = 500, gems = 10 },
	{ cash = 2000, gems = 20 },
	{ cash = 5000, gems = 30 },
	{ cash = 15000, gems = 50 },
	{ cash = 40000, gems = 75 },
	{ cash = 100000, gems = 100 },
	{ cash = 300000, gems = 250 },
}

---------------------------------------------------------------- quests
-- type: buy (item id) | collect | mine | hatch | cores | owned | rebirth
-- target tells the guide arrow where to point.
Config.TutorialQuests = {
	{ type = "buy", item = "beltA", goal = 1, target = "button", title = "Build the Lava Conveyor",
		text = "Open the Build menu on the right and press Buy.", cash = 20 },
	{ type = "buy", item = "vent", goal = 1, target = "button", title = "Build a Magma Vent",
		text = "Vents drop ore onto your conveyor.", cash = 30 },
	{ type = "collect", goal = 1, target = "pad", title = "Collect your cash",
		text = "Ore is sold in the furnace. Step on the vault pad to collect.", cash = 50 },
	{ type = "mine", goal = 5, target = "rock", title = "Mine lava rocks",
		text = "Click the glowing rocks to mine them. Rocks drop cash and gems!", gems = 50 },
	{ type = "hatch", goal = 1, target = "egg", title = "Hatch your first pet",
		text = "Go to the Egg Altar next to the volcano. Pets boost your cash!", cash = 200 },
	{ type = "buy", item = "crusher", goal = 1, target = "button", title = "Build the Rock Crusher",
		text = "Upgraders make every ore worth more.", cash = 300 },
	{ type = "owned", goal = 8, target = "button", title = "Grow your mine",
		text = "Keep buying from the Build menu. Every building unlocks the next one.", gems = 25 },
	{ type = "cores", goal = 3, target = "volcano", title = "Survive an eruption",
		text = "When the volcano erupts, grab the glowing magma cores. Avoid falling lava!", gems = 40 },
	{ type = "owned", goal = 20, target = "button", title = "Finish your mine",
		text = "Build all 20 buildings in this depth.", gems = 100 },
	{ type = "rebirth", goal = 1, target = "portal", title = "Descend deeper",
		text = "Use the Descent Portal to reach a new depth with a permanent bonus.", gems = 150 },
}

-- After the tutorial, these repeat forever with growing goals.
Config.RepeatQuests = {
	{ type = "mine", goal = 25, target = "rock", title = "Rock breaker", text = "Mine lava rocks on your plot.", gems = 30 },
	{ type = "collect", goal = 10, target = "pad", title = "Cash collector", text = "Collect cash from your vault.", gems = 25 },
	{ type = "hatch", goal = 3, target = "egg", title = "Pet collector", text = "Hatch pets at the Egg Altar.", gems = 40 },
	{ type = "cores", goal = 5, target = "volcano", title = "Core hunter", text = "Collect magma cores during eruptions.", gems = 50 },
}

---------------------------------------------------------------- shop

Config.GamePasses = {
	{ key = "DoubleCash", id = 0, icon = "💰", name = "2x Cash", description = "Double money from everything, forever!" },
	{ key = "AutoCollect", id = 0, icon = "🤖", name = "Auto Collect", description = "Cash goes straight to your wallet." },
	{ key = "LavaShield", id = 0, icon = "🛡️", name = "Lava Shield", description = "Immune to lava bombs and double magma core rewards." },
	{ key = "LuckyHatch", id = 0, icon = "🍀", name = "Lucky Hatch", description = "Triple chance to hatch Legendary and Mythic pets." },
	{ key = "PetSlots", id = 0, icon = "🐾", name = "+2 Pet Slots", description = "Equip 5 pets at the same time." },
	{ key = "VIP", id = 0, icon = "👑", name = "VIP Miner", description = "+50% cash, +50% gems and a golden VIP title." },
}

Config.Products = {
	{ key = "Gems100", id = 0, icon = "💎", kind = "gems", amount = 100, name = "Pouch of Gems", description = "Get 100 gems." },
	{ key = "Gems600", id = 0, icon = "💎", kind = "gems", amount = 600, name = "Chest of Gems", description = "Get 600 gems." },
	{ key = "Gems2500", id = 0, icon = "💎", kind = "gems", amount = 2500, name = "Vault of Gems", description = "Get 2500 gems." },
	{ key = "CashHour", id = 0, icon = "💵", kind = "cash", seconds = 3600, minimum = 5000, name = "Cash Crate", description = "Get 1 hour of income instantly." },
	{ key = "Eruption", id = 0, icon = "🌋", kind = "eruption", name = "Summon Eruption", description = "Make the volcano erupt right now for the whole server!" },
}

---------------------------------------------------------------- sound
-- Sound effects use sounds that ship with every Roblox client.
-- MUSIC: open Toolbox > Creator Store > Audio, search e.g. "epic adventure",
-- right click a track > Copy Asset ID and paste it below (0 = skipped).
Config.Sounds = {
	Click = "rbxasset://sounds/clickfast.wav",
	Buy = "rbxasset://sounds/electronicpingshort.wav",
	Cash = "rbxasset://sounds/electronicpingshort.wav",
	Quest = "rbxasset://sounds/electronicpingshort.wav",
	Error = "rbxasset://sounds/clickfast.wav",
	Hatch = "rbxasset://sounds/unsheath.wav",
	Reveal = "rbxasset://sounds/electronicpingshort.wav",
	Eruption = "rbxasset://sounds/Rocket whoosh.wav",
	Descend = "rbxasset://sounds/Rocket shot.wav",
	Mine = "rbxasset://sounds/swordslash.wav",
}

Config.Music = {
	{ id = 0, volume = 0.35 }, -- calm exploring track
	{ id = 0, volume = 0.35 },
	{ id = 0, volume = 0.35 },
}
Config.EruptionMusic = { id = 0, volume = 0.5 } -- plays during eruptions

---------------------------------------------------------------- Creator Store models (optional)
-- Paste free Creator Store model IDs here (Toolbox > right click > Copy Asset ID)
-- and turn on Game Settings > Security > "Allow Loading Third Party Assets".
-- Scripts inside loaded models never run, so they are safe. id 0 = skipped.
-- angle/radius place the model around the volcano; scale resizes it.
Config.LibraryModels = {
	{ id = 0, angle = 30, radius = 255, scale = 1 },
	{ id = 0, angle = 150, radius = 255, scale = 1 },
	{ id = 0, angle = 270, radius = 255, scale = 1 },
}

return Config
