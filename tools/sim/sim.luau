-- Mini Roblox simulator on top of Lune: real instances (property validation)
-- plus fake signals, attributes, services and a virtual-time task scheduler.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")

local placePath = process.args[1]
local game = roblox.deserializePlace(fs.readFile(placePath))

---------------------------------------------------------------- scheduler
local now = 0
local queue = {}
local errors = 0
local function resume(th, ...)
	local ok, err = coroutine.resume(th, ...)
	if not ok then
		errors += 1
		print("ERROR:", err, debug.traceback(th))
	end
end
local function schedule(t, th, ...)
	table.insert(queue, { t = t, th = th, args = table.pack(...) })
end
local task = {
	wait = function(t)
		t = t or 0.03
		schedule(now + t, coroutine.running())
		coroutine.yield()
		return t
	end,
	spawn = function(fn, ...)
		local th = if type(fn) == "thread" then fn else coroutine.create(fn)
		resume(th, ...)
		return th
	end,
	delay = function(t, fn, ...)
		local th = coroutine.create(fn)
		schedule(now + t, th, ...)
		return th
	end,
	defer = function(fn, ...)
		local th = coroutine.create(fn)
		schedule(now, th, ...)
		return th
	end,
}
task.cancel = function() end

---------------------------------------------------------------- signals
local function Signal(name)
	local s = { name = name, fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		local c = { Connected = true }
		function c.Disconnect()
			c.Connected = false
			for i, f in self.fns do
				if f == fn then
					table.remove(self.fns, i)
				end
			end
		end
		return c
	end
	function s:Once(fn)
		local c
		c = self:Connect(function(...)
			c.Disconnect()
			fn(...)
		end)
		return c
	end
	function s:Wait()
		local th = coroutine.running()
		self:Once(function(...)
			schedule(now, th, ...)
		end)
		return coroutine.yield()
	end
	function s:Fire(...)
		for _, fn in table.clone(self.fns) do
			task.spawn(fn, ...)
		end
	end
	return s
end

---------------------------------------------------------------- instance proxies
local EVENTS = {
	Activated = true, MouseButton1Down = true, MouseButton1Up = true, MouseButton1Click = true, MouseLeave = true, MouseEnter = true,
	Touched = true, Changed = true, MouseClick = true, Triggered = true, MouseClick = true, AttributeChanged = true,
	OnClientEvent = true, OnServerEvent = true, Completed = true, CharacterAdded = true, Ended = true,
	PlayerAdded = true, PlayerRemoving = true, Heartbeat = true, RenderStepped = true, Stepped = true,
	PromptGamePassPurchaseFinished = true, ChildAdded = true, DescendantAdded = true, Died = true,
}
local wrap, unwrap
local real = {} -- proxy -> instance
local proxies = {} -- sid -> proxy
local extra = {} -- instance -> { attrs, signals, fields }

local sidCounter = 0
local function sid(inst)
	local id = inst:GetAttribute("__sid")
	if not id then
		sidCounter += 1
		id = sidCounter
		inst:SetAttribute("__sid", id)
	end
	return id
end
local function ext(inst)
	local k = sid(inst)
	local e = extra[k]
	if not e then
		e = { attrs = {}, signals = {}, attrSignals = {}, propSignals = {}, fields = {} }
		extra[k] = e
	end
	return e
end

local function unwrapAll(...)
	local t = table.pack(...)
	for i = 1, t.n do
		t[i] = unwrap(t[i])
	end
	return table.unpack(t, 1, t.n)
end
local function wrapAll(...)
	local t = table.pack(...)
	for i = 1, t.n do
		if type(t[i]) == "table" and not real[t[i]] then
			local list = {}
			for j, x in t[i] do
				list[j] = wrap(x)
			end
			t[i] = list
		else
			t[i] = wrap(t[i])
		end
	end
	return table.unpack(t, 1, t.n)
end

local customMethods = {}
local fake = {} -- fake objects (players, services) are plain tables

function unwrap(v)
	if type(v) == "table" and real[v] then
		return real[v]
	end
	return v
end

local mt = {}
function wrap(v)
	if typeof(v) ~= "Instance" then
		return v
	end
	local k = sid(v)
	local p = proxies[k]
	if not p then
		p = setmetatable({}, mt)
		real[p] = v
		proxies[k] = p
	end
	return p
end

mt.__index = function(p, k)
	local inst = real[p]
	local e = ext(inst)
	if e.fields[k] ~= nil then
		return e.fields[k]
	end
	if EVENTS[k] then
		e.signals[k] = e.signals[k] or Signal(k)
		return e.signals[k]
	end
	if customMethods[k] then
		return customMethods[k]
	end
	if k == "Position" and inst:IsA("BasePart") then
		local ok, cf = pcall(function() return inst.CFrame end)
		return if ok then cf.Position else roblox.Vector3.new()
	end
	local v = inst[k]
	if type(v) == "function" then
		return function(_, ...)
			return wrapAll(v(inst, unwrapAll(...)))
		end
	end
	return wrap(v)
end
mt.__newindex = function(p, k, v)
	local inst = real[p]
	if k == "Position" and inst:IsA("BasePart") then
		local ok, cf = pcall(function() return inst.CFrame end)
		cf = if ok then cf else roblox.CFrame.new()
		inst.CFrame = cf - cf.Position + v
		return
	end
	local ok, err = pcall(function()
		inst[k] = unwrap(v)
	end)
	if not ok then
		-- allow assigning Instance-typed properties that lune doesn't know (Adornee, CurrentCamera...)
		if k == "Adornee" or k == "CurrentCamera" or k == "Attachment0" or k == "Attachment1" or k == "PrimaryPart" then
			ext(inst).fields[k] = v
			return
		end
		error(err, 2)
	end
	local e = ext(inst)
	if e.propSignals[k] then
		e.propSignals[k]:Fire()
	end
end
mt.__tostring = function(p)
	return tostring(real[p])
end
mt.__eq = function(a, b)
	return unwrap(a) == unwrap(b)
end

customMethods.SetAttribute = function(p, k, v)
	local e = ext(unwrap(p))
	e.attrs[k] = v
	if e.signals.AttributeChanged then
		e.signals.AttributeChanged:Fire(k)
	end
	if e.attrSignals[k] then
		e.attrSignals[k]:Fire()
	end
end
customMethods.GetAttribute = function(p, k)
	return ext(unwrap(p)).attrs[k]
end
customMethods.GetAttributeChangedSignal = function(p, k)
	local e = ext(unwrap(p))
	e.attrSignals[k] = e.attrSignals[k] or Signal(k)
	return e.attrSignals[k]
end
customMethods.GetPropertyChangedSignal = function(p, k)
	local e = ext(unwrap(p))
	e.propSignals[k] = e.propSignals[k] or Signal(k)
	return e.propSignals[k]
end
customMethods.WaitForChild = function(p, name)
	local inst = unwrap(p)
	for _ = 1, 100 do
		local c = inst:FindFirstChild(name)
		if c then
			return wrap(c)
		end
		task.wait(0.1)
	end
	print("WARN: infinite WaitForChild", inst:GetFullName(), name)
	return nil
end
customMethods.PivotTo = function(p, cf)
	local inst = unwrap(p)
	local pp = ext(inst).fields.PrimaryPart
	if not pp and inst:IsA("Model") then
		local ok, v = pcall(function() return inst.PrimaryPart end)
		if ok and v then pp = v end
	end
	local pivot
	if inst:IsA("BasePart") then
		inst.CFrame = cf
		return
	elseif pp then
		pivot = unwrap(pp).CFrame
	else
		local ok, v = pcall(function() return inst.WorldPivot end)
		pivot = if ok then v else roblox.CFrame.new()
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * pivot:ToObjectSpace(d.CFrame)
		end
	end
	if inst:IsA("Model") and not pp then
		inst.WorldPivot = cf
	end
end
customMethods.GetPivot = function(p)
	return unwrap(p).WorldPivot
end
customMethods.Clone = function(p)
	local c = unwrap(p):Clone()
	c:SetAttribute("__sid", nil)
	for _, d in c:GetDescendants() do
		d:SetAttribute("__sid", nil)
	end
	return wrap(c)
end
customMethods.TakeDamage = function() end
customMethods.GetScale = function() return 1 end
customMethods.GetBoundingBox = function(p) return roblox.CFrame.new(), roblox.Vector3.new(4, 4, 4) end
for _, n in { "FillBall", "FillBlock", "FillCylinder", "FillWedge", "SetMaterialColor", "PlayLocalSound", "SetCoreGuiEnabled" } do
	customMethods[n] = function() end
end
customMethods.Play = function() end
customMethods.Stop = function() end
customMethods.Emit = function() end
customMethods.ScaleTo = function() end
customMethods.Destroy = function(p)
	local inst = unwrap(p)
	inst.Parent = nil
end
customMethods.FireServer = function(p, ...)
	local e = ext(unwrap(p))
	e.signals.OnServerEvent = e.signals.OnServerEvent or Signal("OnServerEvent")
	e.signals.OnServerEvent:Fire(fake.localPlayer, ...)
end
customMethods.FireClient = function(p, _plr, ...)
	local e = ext(unwrap(p))
	e.signals.OnClientEvent = e.signals.OnClientEvent or Signal("OnClientEvent")
	e.signals.OnClientEvent:Fire(...)
end
customMethods.FireAllClients = function(p, ...)
	customMethods.FireClient(p, nil, ...)
end
customMethods.WorldToViewportPoint = function()
	return roblox.Vector3.new(100, 100, 5), true
end
customMethods.GetServerTimeNow = function()
	return now
end
customMethods.GetExtentsSize = function()
	return roblox.Vector3.new(4, 4, 4)
end

---------------------------------------------------------------- environment

local Instance = {
	new = function(className, parent)
		local inst = roblox.Instance.new(className)
		if parent then
			inst.Parent = unwrap(parent)
		end
		return wrap(inst)
	end,
}

local services = {}
local function fakeService(name, tbl)
	services[name] = tbl
	return tbl
end

local RunService = fakeService("RunService", { Heartbeat = Signal("Heartbeat"), RenderStepped = Signal("RenderStepped"), Stepped = Signal("Stepped") })
function RunService:IsStudio()
	return true
end
fakeService("TweenService", {
	Create = function(_, obj, _info, goals)
		local tw = { Completed = Signal("Completed") }
		function tw.Play()
			for k, v in goals do
				obj[k] = v
			end
			task.delay(0.01, function()
				tw.Completed:Fire()
			end)
		end
		function tw.Cancel() end
		return tw
	end,
})
fakeService("Debris", { AddItem = function() end })
fakeService("HttpService", {
	JSONEncode = function(_, v)
		return serde.encode("json", v)
	end,
	JSONDecode = function(_, s)
		return serde.decode("json", s)
	end,
})
fakeService("DataStoreService", {
	GetDataStore = function()
		error("DataStore is not available in the simulator")
	end,
})
fakeService("AssetService", { LoadAssetAsync = function() error("no assets") end, SearchAudioAsync = function() error("no audio") end })
fakeService("InsertService", { GetFreeModelsAsync = function() error("no store") end })
local Market = fakeService("MarketplaceService", {
	PromptGamePassPurchaseFinished = Signal("p"),
	UserOwnsGamePassAsync = function()
		return false
	end,
	PromptGamePassPurchase = function() end,
	PromptProductPurchase = function() end,
})
_ = Market

-- fake player
local playerGui = wrap(roblox.Instance.new("Folder"))
playerGui.Name = "PlayerGui"
local playerInst = wrap(roblox.Instance.new("Folder"))
playerInst.Name = "SimPlayer"
local pe = ext(real[playerInst])
pe.fields.UserId = 1
pe.fields.DisplayName = "Tester"
pe.fields.CharacterAdded = Signal("CharacterAdded")
pe.fields.Character = nil
playerGui.Parent = playerInst
fake.localPlayer = playerInst

local Players = fakeService("Players", {
	PlayerAdded = Signal("PlayerAdded"),
	PlayerRemoving = Signal("PlayerRemoving"),
	LocalPlayer = playerInst,
})
local playerList = {}
function Players:GetPlayers()
	return playerList
end
function Players:GetPlayerFromCharacter(char)
	for _, p in playerList do
		if p.Character == char then
			return p
		end
	end
	return nil
end
function Players:GetPlayerByUserId()
	return playerList[1]
end

local gameProxy = setmetatable({}, {
	__index = function(_, k)
		if k == "GetService" then
			return function(_, name)
				if services[name] then
					return services[name]
				end
				return wrap(game:GetService(name))
			end
		elseif k == "BindToClose" then
			return function() end
		end
		local v = game[k]
		if type(v) == "function" then
			return function(_, ...)
				return wrapAll(v(game, unwrapAll(...)))
			end
		end
		return wrap(v)
	end,
})
local workspace = wrap(game:GetService("Workspace"))
local cam = Instance.new("Camera")
cam.Parent = workspace
ext(real[workspace]).fields.CurrentCamera = cam
ext(real[cam]).fields.ViewportSize = roblox.Vector2.new(1300, 820)
pcall(function()
	cam.CFrame = roblox.CFrame.new(0, 10, 10)
end)

local modules = {}
local function makeEnv(scr, isClient)
	local env = {}
	for k, v in roblox do
		env[k] = v
	end
	env.Instance = Instance
	env.TweenInfo = { new = function() return {} end }
	env.Random = { new = function(seed)
		local x = seed or 1
		local function nxt() x = (x * 1103515245 + 12345) % 2147483648; return x / 2147483648 end
		return {
			NextNumber = function(_, a, b) a = a or 0; b = b or 1; return a + (b - a) * nxt() end,
			NextInteger = function(_, a, b) return math.floor(a + (b - a + 1) * nxt()) end,
		}
	end }
	env.game = gameProxy
	env.workspace = workspace
	env.script = scr
	env.task = task
	env.print = print
	env.warn = function(...)
		print("WARN:", ...)
	end
	env.typeof = function(v)
		if type(v) == "table" and real[v] then
			return "Instance"
		end
		return typeof(v)
	end
	env.os = { clock = function() return now end, time = function() return 1800000000 + math.floor(now) end, date = os.date }
	env.require = function(m)
		local inst = unwrap(m)
		if modules[sid(inst)] == nil then
			local fn = luau.load(inst.Source, { debugName = inst:GetFullName(), environment = makeEnv(m, isClient) })
			modules[sid(inst)] = fn()
		end
		return modules[sid(inst)]
	end
	return setmetatable(env, { __index = _G })
end

local function runScript(inst, isClient)
	local fn = luau.load(inst.Source, { debugName = inst:GetFullName(), environment = makeEnv(wrap(inst), isClient) })
	task.spawn(fn)
end

local function step(seconds, dt)
	dt = dt or 0.1
	local target = now + seconds
	while now < target do
		now += dt
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		while queue[1] and queue[1].t <= now do
			local item = table.remove(queue, 1)
			resume(item.th, table.unpack(item.args, 1, item.args.n))
		end
		RunService.Heartbeat:Fire(dt)
		RunService.RenderStepped:Fire(dt)
	end
end

return {
	game = game, wrap = wrap, unwrap = unwrap, runScript = runScript, step = step, ext = ext,
	Players = Players, playerList = playerList, player = playerInst, Signal = Signal,
	errors = function() return errors end, Instance = Instance, workspace = workspace,
}
