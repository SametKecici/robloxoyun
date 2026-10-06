-- DREAM CAR DEALERSHIP TYCOON - server entry point.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local World = require(script.Parent.World)
local Blueprints = require(script.Parent.Blueprints)
local Data = require(script.Parent.Data)

---------------------------------------------------------------- remotes

local remotes = Instance.new("Folder")
remotes.Name = "TycoonRemotes"
local NotifyEvent = Instance.new("RemoteEvent")
NotifyEvent.Name = "Notify"
NotifyEvent.Parent = remotes
local RebirthEvent = Instance.new("RemoteEvent")
RebirthEvent.Name = "Rebirth"
RebirthEvent.Parent = remotes
remotes.Parent = ReplicatedStorage

local plots = World.build()
print("[Tycoon] World built:", #plots, "plots")
local states = {} -- [Player] = state

local UPGRADERS = {}
for _, item in Config.Items do
	if item.kind == "upgrader" then
		table.insert(UPGRADERS, item)
	end
end

---------------------------------------------------------------- helpers

local function notify(player, kind: string, title: string, detail: string?)
	NotifyEvent:FireClient(player, kind, title, detail)
end

local function playSound(parent: Instance, pitch: number?)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.6
	s.PlaybackSpeed = pitch or 1
	s.Parent = parent
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

local function cashMultiplier(st): number
	local m = 1 + st.rebirths * Config.RebirthBonus
	if st.passes.DoubleCash then
		m *= 2
	end
	if st.passes.VIP then
		m *= 1.5
	end
	return m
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

local function speedFactor(st): number
	return if st.passes.FastProduction then 1.5 else 1
end

local function estimateIncome(st): number
	local passive, lines = 0, 0
	for _, item in Config.Items do
		if st.owned[item.id] then
			passive += item.income or 0
			if item.kind == "line" then
				lines += item.carValue / item.interval * speedFactor(st)
			end
		end
	end
	return (passive + lines * upgradeMultiplier(st)) * cashMultiplier(st)
end

local function ownedCount(st): number
	local n = 0
	for _ in st.owned do
		n += 1
	end
	return n
end

local function rebirthPrice(st): number
	return Config.RebirthBasePrice * (st.rebirths + 1)
end

local function refreshStats(player)
	local st = states[player]
	if not st then
		return
	end
	player:SetAttribute("Cash", st.cash)
	player:SetAttribute("Rebirths", st.rebirths)
	player:SetAttribute("Multiplier", cashMultiplier(st))
	player:SetAttribute("IncomePerSec", estimateIncome(st))
	player:SetAttribute("OwnedCount", ownedCount(st))
	player:SetAttribute("TotalItems", #Config.Items)
	player:SetAttribute("RebirthPrice", rebirthPrice(st))
	player:SetAttribute("Register", if st.plot then st.plot.register else 0)
	for key, owned in st.passes do
		player:SetAttribute("Pass_" .. key, owned)
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = Format.money(st.cash)
		ls.Rebirths.Value = st.rebirths
	end
end

local function addCash(player, amount: number)
	local st = states[player]
	if st then
		st.cash += amount
		player:SetAttribute("Cash", st.cash)
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			ls.Cash.Value = Format.money(st.cash)
		end
	end
end

local function updateRegister(plot)
	plot.refs.registerLabel.Text = Format.money(plot.register)
	if plot.owner then
		plot.owner:SetAttribute("Register", plot.register)
	end
end

-- Money produced by the plot goes to the register (or straight to the wallet with Auto Collect).
local function credit(plot, st, amount: number)
	if st.passes.AutoCollect then
		addCash(plot.owner, amount)
	else
		plot.register += amount
		updateRegister(plot)
	end
end

---------------------------------------------------------------- building

local function buildItem(plot, item, animate: boolean)
	local folder = Instance.new("Model")
	folder.Name = item.id
	local result = Blueprints.build(item.id, { cf = plot.cf, folder = folder }, item)
	if result and result.spinners then
		for _, s in result.spinners do
			table.insert(plot.spinners, s)
		end
	end
	if animate then
		local info = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				local target = d.Transparency
				local goalCf = d.CFrame
				d.Transparency = 1
				d.CFrame = goalCf * CFrame.new(0, 3, 0)
				TweenService:Create(d, info, { Transparency = target, CFrame = goalCf }):Play()
			end
		end
		-- spinners take over CFrame once the tween ends
		local spinners = {}
		for _, s in plot.spinners do
			if s.model:IsDescendantOf(folder) then
				s.paused = true
				table.insert(spinners, s)
			end
		end
		task.delay(0.75, function()
			for _, s in spinners do
				s.paused = false
			end
		end)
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
		if b then
			local show = st ~= nil and st.loaded and isUnlocked(st, item)
			b.model.Parent = if show then plot.buttonsFolder else nil
		end
	end
end

local tryBuy -- forward declaration

local function createButtons(plot)
	for index, item in Config.Items do
		local col, row = (index - 1) % 8, math.floor((index - 1) / 8)
		local x, z = -35 + col * 10, 36 + row * 8
		local model = Instance.new("Model")
		model.Name = "Button_" .. item.id
		local ctx = { cf = plot.cf, folder = model }
		Blueprints.part(ctx, Vector3.new(5, 0.4, 5), Vector3.new(x, 0.2, z), Color3.fromRGB(30, 30, 35), Enum.Material.Metal)
		local pad = Blueprints.part(ctx, Vector3.new(4, 0.3, 4), Vector3.new(x, 0.5, z), Color3.fromRGB(40, 230, 110), Enum.Material.Neon)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(190, 70)
		bb.StudsOffset = Vector3.new(0, 3.5, 0)
		bb.MaxDistance = 70
		bb.Parent = pad
		local name = Instance.new("TextLabel")
		name.Size = UDim2.fromScale(1, 0.55)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.GothamBlack
		name.TextScaled = true
		name.TextColor3 = Color3.new(1, 1, 1)
		name.TextStrokeTransparency = 0.2
		name.Text = item.name
		name.Parent = bb
		local price = name:Clone()
		price.Name = "Price"
		price.AutoLocalize = false
		price.Position = UDim2.fromScale(0, 0.55)
		price.Size = UDim2.fromScale(1, 0.45)
		price.TextColor3 = Color3.fromRGB(90, 255, 140)
		price.Text = Format.money(item.price)
		price.Parent = bb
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
	if not st or not st.loaded or not isUnlocked(st, item) then
		return
	end
	local now = os.clock()
	if now - (st.lastBuy or 0) < 0.3 then
		return
	end
	st.lastBuy = now
	if st.cash < item.price then
		if now - (st.lastPoor or 0) > 2 then
			st.lastPoor = now
			notify(player, "error", "Not enough cash!", item.name)
		end
		return
	end
	st.cash -= item.price
	st.owned[item.id] = true
	buildItem(st.plot, item, true)
	refreshButtons(st.plot)
	refreshStats(player)
	playSound(st.plot.refs.collectPad, 1.2)
	notify(player, "success", "New building unlocked!", item.name)
	if ownedCount(st) == #Config.Items then
		notify(player, "info", "Your dealership is complete! Rebirth for a permanent cash bonus.")
	end
end

local function clearPlot(plot)
	plot.itemsFolder:ClearAllChildren()
	plot.carsFolder:ClearAllChildren()
	plot.cars = {}
	plot.spinners = {}
	plot.timers = {}
	plot.register = 0
	updateRegister(plot)
end

for _, plot in plots do
	createButtons(plot)
	plot.refs.collectPad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player or player ~= plot.owner or plot.register <= 0 then
			return
		end
		local amount = plot.register
		plot.register = 0
		updateRegister(plot)
		addCash(player, amount)
		playSound(plot.refs.collectPad, 1.5)
		notify(player, "cash", "Cash collected!", Format.money(amount))
	end)
end

---------------------------------------------------------------- production

local function spawnCar(plot, item)
	if #plot.cars >= Config.MaxCarsPerPlot then
		return
	end
	local model = Blueprints.makeCar(item.style)
	local car = { model = model, x = Config.LineStartX, z = item.lane, value = item.carValue, passed = {} }
	model:PivotTo(plot.cf * CFrame.new(car.x, 0.6 + Config.CarGround, car.z))
	model.Parent = plot.carsFolder
	table.insert(plot.cars, car)
end

RunService.Heartbeat:Connect(function(dt)
	for _, plot in plots do
		local st = plot.owner and states[plot.owner]
		if not (st and st.loaded) then
			continue
		end
		local speed = speedFactor(st)
		for _, item in Config.Items do
			if item.kind == "line" and st.owned[item.id] then
				local t = (plot.timers[item.id] or 0) + dt * speed
				if t >= item.interval then
					t -= item.interval
					spawnCar(plot, item)
				end
				plot.timers[item.id] = t
			end
		end
		for i = #plot.cars, 1, -1 do
			local car = plot.cars[i]
			car.x += Config.ConveyorSpeed * dt
			for _, up in UPGRADERS do
				if not car.passed[up.id] and car.x >= up.x and st.owned[up.id] then
					car.passed[up.id] = true
					car.value *= up.multiplier
					Blueprints.applyUpgrade(car.model, up.effect)
				end
			end
			if car.x >= Config.SaleX then
				car.model:Destroy()
				table.remove(plot.cars, i)
				credit(plot, st, car.value * cashMultiplier(st))
			else
				car.model:PivotTo(plot.cf * CFrame.new(car.x, 0.6 + Config.CarGround, car.z))
			end
		end
		for _, s in plot.spinners do
			if not s.paused and s.model.Parent then
				s.angle += s.speed * dt
				s.model:PivotTo(s.cf * CFrame.Angles(0, s.angle, 0))
			end
		end
	end
end)

-- passive income from decorations + live stats + button colours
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
				if st.owned[item.id] and item.income then
					passive += item.income
				end
			end
			if passive > 0 then
				credit(plot, st, passive * cashMultiplier(st))
			end
			for id, b in plot.buttons do
				if b.model.Parent then
					local affordable = st.cash >= Config.ItemsById[id].price
					b.pad.Color = if affordable then Color3.fromRGB(40, 230, 110) else Color3.fromRGB(230, 60, 60)
				end
			end
			refreshStats(player)
		end
	end
end)

---------------------------------------------------------------- players

local function serialize(st)
	local owned = {}
	for id in st.owned do
		table.insert(owned, id)
	end
	return {
		cash = st.cash + (if st.plot then st.plot.register else 0),
		rebirths = st.rebirths,
		owned = owned,
		totalEarned = st.totalEarned,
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
	local bb = Instance.new("BillboardGui")
	bb.Name = "VipTitle"
	bb.Size = UDim2.fromOffset(120, 30)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 80
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.Text = "👑 VIP"
	l.TextColor3 = Color3.fromRGB(255, 205, 50)
	l.TextStrokeTransparency = 0.2
	l.Parent = bb
	bb.Parent = head
end

local function checkPasses(player, st)
	for _, pass in Config.GamePasses do
		local owned = false
		if pass.id > 0 then
			local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			owned = ok and result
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
		task.wait(0.1)
		character:PivotTo(st.plot.cf * CFrame.new(0, 4, 40))
	end
end

local function onPlayerAdded(player)
	local st = {
		cash = Config.StartCash,
		rebirths = 0,
		owned = {},
		passes = {},
		totalEarned = 0,
		loaded = false,
		canSave = false,
	}
	states[player] = st

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Value = Format.money(st.cash)
	cash.Parent = ls
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = ls
	ls.Parent = player

	for _, plot in plots do
		if plot.owner == nil then
			plot.owner = player
			st.plot = plot
			plot.refs.ownerName.Text = player.DisplayName
			plot.refs.ownerStatus.Text = "Car Dealership"
			break
		end
	end
	if not st.plot then
		warn("[Tycoon] No free plot. Set Max Players to 6 in Game Settings.")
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
	if ok and type(saved) == "table" then
		st.cash = tonumber(saved.cash) or Config.StartCash
		st.rebirths = tonumber(saved.rebirths) or 0
		st.totalEarned = tonumber(saved.totalEarned) or 0
		for _, id in saved.owned or {} do
			if Config.ItemsById[id] then
				st.owned[id] = true
			end
		end
	end
	if st.plot then
		for _, item in Config.Items do
			if st.owned[item.id] then
				buildItem(st.plot, item, false)
			end
		end
	end
	st.loaded = true
	if st.plot then
		refreshButtons(st.plot)
	end
	refreshStats(player)
	if player.Character then
		addVipTitle(player, player.Character)
	end
	notify(player, "info", "Welcome to your dealership!", if not ok then "Saving is unavailable right now." else nil)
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
		plot.refs.ownerStatus.Text = "Available Dealership"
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

---------------------------------------------------------------- rebirth

RebirthEvent.OnServerEvent:Connect(function(player)
	local st = states[player]
	if not (st and st.loaded and st.plot) then
		return
	end
	local price = rebirthPrice(st)
	if st.cash < price then
		notify(player, "error", "Not enough cash to rebirth!", Format.money(price))
		return
	end
	st.rebirths += 1
	st.cash = Config.StartCash
	st.owned = {}
	clearPlot(st.plot)
	refreshButtons(st.plot)
	refreshStats(player)
	playSound(st.plot.refs.collectPad, 0.8)
	notify(player, "success", "Rebirth complete! Your cash bonus increased.", "x" .. tostring(cashMultiplier(st)))
	task.spawn(savePlayer, player)
end)

---------------------------------------------------------------- monetization

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	local st = states[player]
	if not st then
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
			local amount = math.max(product.minimum, estimateIncome(st) * product.seconds)
			addCash(player, amount)
			notify(player, "cash", "Thank you for your purchase!", Format.money(amount))
			task.spawn(savePlayer, player)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

print("[Tycoon] Server ready")
