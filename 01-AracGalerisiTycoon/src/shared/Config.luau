--[[
	DREAM CAR DEALERSHIP TYCOON - Config

	STORY: Your grandpa left you his rusty old garage. Build assembly lines, wash,
	paint and tune the cars, open a luxury showroom and become the biggest car
	dealer in town!

	All player-facing text is plain English with no string concatenation, so
	Roblox Automatic Translation can capture and translate every sentence.

	MONETIZATION: put your real Game Pass / Developer Product IDs below
	(Creator Dashboard > your experience > Monetization). An id of 0 means
	"not configured yet": the shop shows the item but does not open a prompt.
]]

local Config = {}

Config.GameName = "Dream Car Dealership Tycoon"
Config.DataStoreName = "DreamCarDealership_v1"
Config.AutoSaveSeconds = 90

Config.StartCash = 50
Config.ConveyorSpeed = 8 -- studs per second
Config.LineStartX = -41
Config.SaleX = 21
Config.MaxCarsPerPlot = 45
Config.CarGround = 1.1 -- distance from car pivot to the bottom of its wheels

Config.RebirthBasePrice = 1000000 -- multiplied by (rebirths + 1)
Config.RebirthBonus = 0.5 -- +50% cash per rebirth

Config.GamePasses = {
	{ key = "DoubleCash", id = 0, icon = "💰", price = "199",
		name = "2x Cash", description = "Earn double money from everything, forever!" },
	{ key = "AutoCollect", id = 0, icon = "🤖", price = "149",
		name = "Auto Collect", description = "Money goes straight to your wallet. No more walking to the register!" },
	{ key = "FastProduction", id = 0, icon = "⚡", price = "249",
		name = "Turbo Factory", description = "All assembly lines build cars 50% faster." },
	{ key = "VIP", id = 0, icon = "👑", price = "399",
		name = "VIP Dealer", description = "Get +50% cash and a golden VIP title above your head." },
}

Config.Products = {
	{ key = "CashSmall", id = 0, icon = "💵", seconds = 600, minimum = 500,
		name = "Small Cash Bag", description = "Instantly get 10 minutes of income." },
	{ key = "CashMedium", id = 0, icon = "💰", seconds = 3600, minimum = 5000,
		name = "Cash Briefcase", description = "Instantly get 1 hour of income." },
	{ key = "CashLarge", id = 0, icon = "🏦", seconds = 6 * 3600, minimum = 50000,
		name = "Bank Vault", description = "Instantly get 6 hours of income." },
}

-- kind: "line" (spawns cars), "upgrader" (multiplies car value), "decor" (passive income)
-- Lane z positions for lines: -40, -32, -24, -16, -8 (local plot space)
Config.Items = {
	{ id = "line1", name = "Classic Car Line", price = 25, kind = "line",
		lane = -40, carValue = 5, interval = 2, style = "classic", color = Color3.fromRGB(70, 130, 220) },
	{ id = "showroomFloor", name = "Marble Showroom Floor", price = 100, kind = "decor", income = 2 },
	{ id = "wash", name = "Car Wash", price = 250, kind = "upgrader", requires = "line1",
		x = -25, multiplier = 1.25, effect = "wash", color = Color3.fromRGB(60, 190, 255) },
	{ id = "line2", name = "Family Sedan Line", price = 600, kind = "line", requires = "showroomFloor",
		lane = -32, carValue = 15, interval = 2.5, style = "sedan", color = Color3.fromRGB(90, 200, 120) },
	{ id = "showroomWalls", name = "Glass Showroom Walls", price = 1200, kind = "decor", income = 6, requires = "showroomFloor" },
	{ id = "paint", name = "Paint Shop", price = 2500, kind = "upgrader", requires = "wash",
		x = -10, multiplier = 1.5, effect = "paint", color = Color3.fromRGB(255, 90, 200) },
	{ id = "line3", name = "Sports Car Line", price = 5000, kind = "line", requires = "line2",
		lane = -24, carValue = 60, interval = 3, style = "sport", color = Color3.fromRGB(240, 70, 70) },
	{ id = "neonSign", name = "Neon Sign", price = 8000, kind = "decor", income = 20, requires = "showroomWalls" },
	{ id = "tuning", name = "Tuning Garage", price = 15000, kind = "upgrader", requires = "paint",
		x = 5, multiplier = 1.75, effect = "tune", color = Color3.fromRGB(255, 160, 40) },
	{ id = "glassRoof", name = "Glass Roof", price = 25000, kind = "decor", income = 40, requires = "neonSign" },
	{ id = "line4", name = "Supercar Line", price = 40000, kind = "line", requires = "line3",
		lane = -16, carValue = 250, interval = 3.5, style = "super", color = Color3.fromRGB(160, 90, 255) },
	{ id = "turntable", name = "Rotating Display", price = 65000, kind = "decor", income = 80, requires = "glassRoof" },
	{ id = "landscaping", name = "Palm Garden", price = 100000, kind = "decor", income = 150, requires = "turntable" },
	{ id = "vipLounge", name = "VIP Lounge", price = 160000, kind = "decor", income = 250, requires = "landscaping" },
	{ id = "helipad", name = "Rooftop Helipad", price = 250000, kind = "decor", income = 400, requires = "vipLounge" },
	{ id = "line5", name = "Golden Hypercar Line", price = 400000, kind = "line", requires = "line4",
		lane = -8, carValue = 1200, interval = 4, style = "hyper", color = Color3.fromRGB(255, 200, 40) },
}

Config.ItemsById = {}
for index, item in Config.Items do
	item.index = index
	Config.ItemsById[item.id] = item
end

-- Short tips shown at the bottom of the screen (static strings = translatable).
Config.Tips = {
	First = "Step on the green button to build your first assembly line!",
	Collect = "Cars earn money at the Sales Bay. Collect it on the green pad next to the register!",
	Grow = "Keep buying buttons to grow your dealership!",
	Rebirth = "Your dealership is complete! Rebirth for a permanent cash bonus.",
	AutoCollect = "Auto Collect is active. Your money flows straight to your wallet!",
}

return Config
