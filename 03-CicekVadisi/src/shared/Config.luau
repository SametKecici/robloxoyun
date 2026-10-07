--[[
	BLOOM VALLEY - all game balance and content.

	STORY: Bloom Valley was the most beautiful garden in the world until a long
	winter froze it. Now spring is back and the old gardener needs help: plant
	magic seeds, grow rare fruits, catch weather mutations and bring the valley
	back to life.

	TRANSLATION: player-facing sentences are fixed English strings. Numbers are
	always in separate labels, so auto-translation and src/loc/Turkish.csv work.

	LIBRARY: models are searched in the Roblox Creator Store while the game runs
	(see server/Library.luau). Turn on Game Settings > Security >
	"Allow Loading Third Party Assets". If a model can't load, a hand-built
	fallback is used, so the game always works.

	MONETIZATION: replace every `id = 0` with your Game Pass / Developer Product ID.
]]

local Config = {}

Config.GameName = "Bloom Valley"
Config.DataStoreName = "BloomValley_v1"
Config.AutoSaveSeconds = 90
Config.StartCash = 50
Config.StartSeeds = { carrot = 5 }
Config.PlotRadius = 160
Config.HubRadius = 0
Config.OfflineGrowth = true -- plants keep growing while the player is offline

---------------------------------------------------------------- seeds
-- grow: seconds until the first fruit. regrow: seconds for the next fruit (nil = harvest once).
-- value: base sell price of one fruit. height: studs when fully grown.
-- chance: how likely the seed is in stock after a restock. stock: {min, max}.
-- search: Creator Store search words, tried in order.
Config.Seeds = {
	{ id = "carrot", name = "Carrot", rarity = "Common", price = 10, grow = 20, value = 32, height = 3,
		chance = 1, stock = { 8, 20 }, color = Color3.fromRGB(255, 140, 40), icon = "🥕", search = { "carrot plant", "carrot" } },
	{ id = "strawberry", name = "Strawberry", rarity = "Common", price = 50, grow = 40, regrow = 20, value = 26, height = 3,
		chance = 1, stock = { 5, 15 }, color = Color3.fromRGB(230, 40, 60), icon = "🍓", search = { "strawberry plant", "strawberry bush" } },
	{ id = "corn", name = "Corn", rarity = "Uncommon", price = 160, grow = 60, regrow = 35, value = 65, height = 6,
		chance = 0.9, stock = { 3, 10 }, color = Color3.fromRGB(250, 210, 60), icon = "🌽", search = { "corn plant", "corn stalk" } },
	{ id = "tomato", name = "Tomato", rarity = "Uncommon", price = 450, grow = 90, regrow = 45, value = 120, height = 5,
		chance = 0.8, stock = { 2, 8 }, color = Color3.fromRGB(220, 50, 40), icon = "🍅", search = { "tomato plant" } },
	{ id = "pumpkin", name = "Pumpkin", rarity = "Rare", price = 1300, grow = 150, value = 1100, height = 3,
		chance = 0.6, stock = { 1, 5 }, color = Color3.fromRGB(255, 130, 20), icon = "🎃", search = { "pumpkin" } },
	{ id = "watermelon", name = "Watermelon", rarity = "Rare", price = 3200, grow = 200, value = 2800, height = 3,
		chance = 0.5, stock = { 1, 4 }, color = Color3.fromRGB(60, 170, 60), icon = "🍉", search = { "watermelon" } },
	{ id = "apple", name = "Apple Tree", rarity = "Rare", price = 9000, grow = 300, regrow = 90, value = 700, height = 14,
		chance = 0.45, stock = { 1, 3 }, color = Color3.fromRGB(220, 30, 40), icon = "🍎", search = { "apple tree" } },
	{ id = "sunflower", name = "Sunflower", rarity = "Epic", price = 18000, grow = 240, regrow = 120, value = 1800, height = 8,
		chance = 0.35, stock = { 1, 3 }, color = Color3.fromRGB(255, 210, 30), icon = "🌻", search = { "sunflower" } },
	{ id = "mango", name = "Mango Tree", rarity = "Epic", price = 45000, grow = 480, regrow = 150, value = 4500, height = 14,
		chance = 0.25, stock = { 1, 2 }, color = Color3.fromRGB(255, 170, 30), icon = "🥭", search = { "mango tree", "fruit tree" } },
	{ id = "cactus", name = "Desert Cactus", rarity = "Legendary", price = 110000, grow = 600, regrow = 200, value = 11000, height = 8,
		chance = 0.15, stock = { 1, 2 }, color = Color3.fromRGB(80, 170, 80), icon = "🌵", search = { "cactus" } },
	{ id = "mushroom", name = "Glow Mushroom", rarity = "Legendary", price = 300000, grow = 900, regrow = 300, value = 36000, height = 7,
		chance = 0.1, stock = { 1, 1 }, color = Color3.fromRGB(120, 200, 255), icon = "🍄", search = { "glowing mushroom", "mushroom" } },
	{ id = "dragonfruit", name = "Dragon Fruit", rarity = "Mythic", price = 1200000, grow = 1200, regrow = 400, value = 150000, height = 8,
		chance = 0.05, stock = { 1, 1 }, color = Color3.fromRGB(255, 60, 160), icon = "🐉", search = { "dragon fruit", "exotic plant" } },
}
Config.SeedsById = {}
for i, s in Config.Seeds do
	s.index = i
	Config.SeedsById[s.id] = s
end

Config.RestockEvery = 300 -- seconds; the seed shop gets new stock for everyone

---------------------------------------------------------------- garden

Config.BedCount = 12
Config.StartBeds = 4
-- price of bed number 5, 6, 7 ...
Config.BedPrices = { 200, 1000, 4000, 12000, 35000, 100000, 300000, 900000 }
Config.BackpackStart = 25
Config.BackpackStep = 25
Config.BackpackPrices = { 500, 5000, 50000, 400000, 3000000 }

---------------------------------------------------------------- mutations

Config.Mutations = {
	Golden = { mult = 5, chance = 0.01, color = Color3.fromRGB(255, 205, 40), name = "Golden" },
	Rainbow = { mult = 25, chance = 0.001, color = Color3.fromRGB(255, 80, 200), name = "Rainbow" },
	Wet = { mult = 2, color = Color3.fromRGB(80, 170, 255), name = "Wet" },
	Frozen = { mult = 4, color = Color3.fromRGB(170, 230, 255), name = "Frozen" },
	Shocked = { mult = 10, color = Color3.fromRGB(255, 255, 120), name = "Shocked" },
	Starry = { mult = 8, color = Color3.fromRGB(190, 140, 255), name = "Starry" },
}

---------------------------------------------------------------- weather

Config.WeatherEvery = 300
Config.WeatherLength = 75
Config.Weathers = {
	{ id = "Rain", name = "Rain", icon = "🌧️", growth = 2, mutation = "Wet", chance = 0.25,
		text = "It's raining! Plants grow twice as fast and fruits can become Wet." },
	{ id = "Thunder", name = "Thunderstorm", icon = "⛈️", growth = 1.5, mutation = "Shocked", chance = 0.08,
		text = "Thunderstorm! Lightning can strike plants and make them Shocked." },
	{ id = "Snow", name = "Snowfall", icon = "❄️", growth = 1, mutation = "Frozen", chance = 0.15,
		text = "Snow is falling! Fruits can become Frozen." },
	{ id = "Rainbow", name = "Rainbow", icon = "🌈", growth = 1.5, mutation = "Rainbow", chance = 0.01,
		text = "A rainbow appears! Rainbow fruits are 10 times more likely." },
	{ id = "Stars", name = "Starfall", icon = "🌠", growth = 1.25, mutation = "Starry", chance = 0.12,
		text = "Stars are falling! Fruits can become Starry." },
}

---------------------------------------------------------------- pets
-- bonus type: grow (plants grow faster), sell (fruits sell for more), luck (more mutations)
Config.Rarities = {
	Common = { color = Color3.fromRGB(200, 200, 200), order = 1 },
	Uncommon = { color = Color3.fromRGB(80, 220, 110), order = 2 },
	Rare = { color = Color3.fromRGB(70, 150, 255), order = 3 },
	Epic = { color = Color3.fromRGB(170, 90, 255), order = 4 },
	Legendary = { color = Color3.fromRGB(255, 190, 40), order = 5 },
	Mythic = { color = Color3.fromRGB(255, 60, 200), order = 6 },
}

Config.Pets = {
	bunny = { name = "Bunny", rarity = "Common", bonus = 0.1, type = "grow", shape = "fox", color = Color3.fromRGB(240, 235, 230) },
	chick = { name = "Chick", rarity = "Common", bonus = 0.1, type = "sell", shape = "owl", color = Color3.fromRGB(255, 220, 80) },
	frog = { name = "Frog", rarity = "Uncommon", bonus = 0.15, type = "luck", shape = "slime", color = Color3.fromRGB(90, 200, 80) },
	goldenBee = { name = "Golden Bee", rarity = "Legendary", bonus = 0.6, type = "sell", shape = "bat", color = Color3.fromRGB(255, 200, 40) },
	fox = { name = "Fox", rarity = "Uncommon", bonus = 0.3, type = "grow", shape = "fox", color = Color3.fromRGB(255, 120, 40) },
	owl = { name = "Wise Owl", rarity = "Rare", bonus = 0.35, type = "luck", shape = "owl", color = Color3.fromRGB(150, 110, 80) },
	wolf = { name = "Moon Wolf", rarity = "Epic", bonus = 0.6, type = "sell", shape = "wolf", color = Color3.fromRGB(120, 130, 170) },
	golem = { name = "Moss Golem", rarity = "Legendary", bonus = 1, type = "grow", shape = "golem", color = Color3.fromRGB(90, 120, 70) },
	phoenix = { name = "Phoenix", rarity = "Epic", bonus = 1, type = "luck", shape = "phoenix", color = Color3.fromRGB(255, 120, 30) },
	dragon = { name = "Garden Dragon", rarity = "Legendary", bonus = 2, type = "sell", shape = "dragon", color = Color3.fromRGB(70, 190, 90) },
	unicorn = { name = "Rainbow Dragon", rarity = "Mythic", bonus = 5, type = "sell", shape = "dragon", color = Color3.fromRGB(255, 120, 220) },
}

Config.Eggs = {
	{ id = "farm", name = "Farm Egg", price = 1500, color = Color3.fromRGB(255, 240, 200),
		pets = { { "bunny", 50 }, { "chick", 35 }, { "frog", 13 }, { "goldenBee", 2 } } },
	{ id = "forest", name = "Forest Egg", price = 150000, color = Color3.fromRGB(90, 180, 90),
		pets = { { "fox", 50 }, { "owl", 35 }, { "wolf", 13 }, { "golem", 2 } } },
	{ id = "sky", name = "Sky Egg", price = 5000000, color = Color3.fromRGB(150, 200, 255),
		pets = { { "phoenix", 70 }, { "dragon", 27 }, { "unicorn", 3 } } },
}
Config.PetSlots = 3
Config.MaxPets = 60

---------------------------------------------------------------- daily rewards

Config.DailyRewards = {
	{ cash = 200, seed = "strawberry", seeds = 3 },
	{ cash = 1000, seed = "corn", seeds = 3 },
	{ cash = 3000, seed = "tomato", seeds = 3 },
	{ cash = 8000, seed = "pumpkin", seeds = 2 },
	{ cash = 20000, seed = "apple", seeds = 1 },
	{ cash = 60000, seed = "sunflower", seeds = 1 },
	{ cash = 150000, seed = "mango", seeds = 1 },
}

---------------------------------------------------------------- quests
-- type: buySeed | plant | harvest | sell | beds | hatch | mutation | earn
-- target: seedshop (UI) | bed | ripe | market | garden (UI) | egg | none
Config.TutorialQuests = {
	{ type = "plant", goal = 1, target = "bed", title = "Plant your first seed",
		text = "Pick the carrot seed at the bottom of the screen, then click an empty garden bed.", cash = 20 },
	{ type = "harvest", goal = 1, target = "ripe", title = "Harvest a carrot",
		text = "When the plant glows and says Ready, click it to harvest.", cash = 30 },
	{ type = "sell", goal = 1, target = "market", title = "Sell your fruit",
		text = "Take your fruit to the Market in the village and sell it.", cash = 50 },
	{ type = "buySeed", goal = 3, target = "seedshop", title = "Buy new seeds",
		text = "Open the Seed Shop on the right and buy 3 seeds. Stock refreshes every few minutes!", cash = 100 },
	{ type = "plant", goal = 4, target = "bed", title = "Fill your garden",
		text = "Plant 4 more seeds in your garden beds.", cash = 150 },
	{ type = "beds", goal = 5, target = "garden", title = "Grow your garden",
		text = "Open the Garden menu and unlock a new bed.", cash = 300 },
	{ type = "harvest", goal = 25, target = "ripe", title = "Busy farmer",
		text = "Harvest 25 fruits. Trees and bushes give fruit again and again!", cash = 800 },
	{ type = "hatch", goal = 1, target = "egg", title = "Get a pet",
		text = "Buy an egg at the Pet Shop. Pets help your garden grow!", cash = 1500 },
	{ type = "mutation", goal = 1, target = "ripe", title = "Find a mutation",
		text = "Weather can change your fruits. Harvest a Wet, Frozen, Golden or other mutated fruit.", cash = 5000 },
	{ type = "earn", goal = 1000000, target = "market", title = "Garden millionaire",
		text = "Earn one million coins from selling fruit.", cash = 50000 },
}

Config.RepeatQuests = {
	{ type = "harvest", goal = 50, target = "ripe", title = "Harvest time", text = "Harvest fruits from your garden.", cash = 1 },
	{ type = "sell", goal = 10, target = "market", title = "Market day", text = "Sell fruit at the Market.", cash = 1 },
	{ type = "plant", goal = 20, target = "bed", title = "Green thumb", text = "Plant seeds in your garden.", cash = 1 },
	{ type = "mutation", goal = 3, target = "ripe", title = "Mutation hunter", text = "Harvest mutated fruits.", cash = 1 },
}

---------------------------------------------------------------- shop

Config.GamePasses = {
	{ key = "DoubleCash", id = 0, icon = "💰", name = "2x Coins", description = "Every fruit sells for double, forever!" },
	{ key = "SellAnywhere", id = 0, icon = "📱", name = "Sell Anywhere", description = "Sell your fruit from anywhere with one button." },
	{ key = "FastGrow", id = 0, icon = "⚡", name = "Super Fertilizer", description = "All your plants grow 50% faster." },
	{ key = "Lucky", id = 0, icon = "🍀", name = "Lucky Gardener", description = "Double chance for every mutation." },
	{ key = "BigBackpack", id = 0, icon = "🎒", name = "Giant Backpack", description = "Carry 100 more fruits." },
	{ key = "PetSlots", id = 0, icon = "🐾", name = "+2 Pet Slots", description = "Equip 5 pets at the same time." },
}

Config.Products = {
	{ key = "Restock", id = 0, icon = "🔄", kind = "restock", name = "Instant Restock", description = "Refill the Seed Shop right now, just for you." },
	{ key = "Weather", id = 0, icon = "🌈", kind = "weather", name = "Summon Rainbow", description = "Start a Rainbow weather event for the whole server!" },
	{ key = "GrowAll", id = 0, icon = "🌱", kind = "growall", name = "Grow Everything", description = "Make every plant in your garden ready to harvest." },
	{ key = "Coins", id = 0, icon = "💵", kind = "cash", amount = 25000, name = "Bag of Coins", description = "Get coins based on your garden." },
	{ key = "CoinsBig", id = 0, icon = "💰", kind = "cash", amount = 250000, name = "Chest of Coins", description = "Get lots of coins right now." },
	{ key = "CoinsHuge", id = 0, icon = "🏦", kind = "cash", amount = 3000000, name = "Vault of Coins", description = "Get a huge pile of coins." },
}

---------------------------------------------------------------- sound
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
-- Music is searched in the Creator Store audio library when the server starts.
-- You can also paste fixed track IDs here (they are used first).
Config.MusicSearch = { "relaxing farm", "happy acoustic", "peaceful garden", "calm adventure" }
Config.Music = {}
Config.EruptionMusic = { id = 0, volume = 0.5 }

return Config
