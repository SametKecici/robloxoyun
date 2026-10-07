-- Every building, ore and rock, built from parts in plot-local space.
-- Plot layout (+Z faces the volcano):
--   z -45..-10 : two conveyors (A z=-36, B z=-18) flowing +X into the furnace at x=35
--   z  -8..30  : camp, decorations, lava rocks (left side)
--   z  36..44  : open yard; vault + collect pad at x=45 (buildings are bought from the UI)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("VolcanoShared"):WaitForChild("Config"))

local Blueprints = {}

local M = Enum.Material
local rgb = Color3.fromRGB
local C = {
	white = rgb(240, 240, 240),
	dark = rgb(30, 28, 32),
	rock = rgb(55, 50, 50),
	metal = rgb(120, 120, 130),
	wood = rgb(110, 75, 45),
	lava = rgb(255, 110, 30),
}

Blueprints.BELT_Z = { A = -36, B = -18 }
Blueprints.ROCK_SPOTS = {
	Vector3.new(-42, 0, 8), Vector3.new(-42, 0, 20), Vector3.new(-33, 0, 14), Vector3.new(-33, 0, 27),
}

local function part(ctx, size: Vector3, pos, color: Color3, material, extra)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = ctx.cf * (if typeof(pos) == "CFrame" then pos else CFrame.new(pos))
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if extra then
		for k, v in extra do
			(p :: any)[k] = v
		end
	end
	p.Parent = ctx.folder
	return p
end
Blueprints.part = part

-- Vertical cylinder (Roblox cylinders run along X, so rotate them upright).
local function cylinder(ctx, diameter: number, height: number, pos: Vector3, color, material, extra)
	local p = part(ctx, Vector3.new(height, diameter, diameter), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, material, extra)
	p.Shape = Enum.PartType.Cylinder
	return p
end
Blueprints.cylinder = cylinder

-- Accent parts glow in the colour of the current depth and get recoloured on descent.
local function accent(ctx, size, pos, extra)
	local p = part(ctx, size, pos, ctx.depth.accent, M.Neon, extra)
	p:SetAttribute("Accent", true)
	return p
end

function Blueprints.sign(p: BasePart, face: Enum.NormalId, text: string, textColor: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = textColor
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = label
	return label
end
local sign = Blueprints.sign

function Blueprints.billboard(adornee: Instance, size: UDim2, offset: Vector3, maxDistance: number)
	local bb = Instance.new("BillboardGui")
	bb.Size = size
	bb.StudsOffset = offset
	bb.MaxDistance = maxDistance
	bb.LightInfluence = 0
	bb.Parent = adornee
	return bb
end

function Blueprints.textLabel(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.25
	l.Text = text
	l.Parent = parent
	return l
end

local function light(p: Instance, color: Color3, range: number, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1.5
	l.Parent = p
	return l
end
Blueprints.light = light

local function fire(p: Instance, size: number, color: Color3?)
	local f = Instance.new("Fire")
	f.Size = size
	f.Heat = size * 1.5
	if color then
		f.Color = color
		f.SecondaryColor = Color3.new(1, 0.9, 0.4)
	end
	f.Parent = p
	return f
end
Blueprints.fire = fire

local function smoke(p: Instance, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(rgb(60, 55, 55), rgb(120, 115, 115))
	e.Size = NumberSequence.new(2, 6)
	e.Transparency = NumberSequence.new(0.3, 1)
	e.Lifetime = NumberRange.new(3, 5)
	e.Rate = rate
	e.Speed = NumberRange.new(4, 7)
	e.SpreadAngle = Vector2.new(15, 15)
	e.Parent = p
	return e
end
Blueprints.smoke = smoke

---------------------------------------------------------------- base plot

function Blueprints.buildBase(ctx)
	local refs = {}
	refs.ground = part(ctx, Vector3.new(100, 1, 100), Vector3.new(0, -0.45, 0), ctx.depth.ground, M.Basalt)
	-- glowing border
	for _, z in { -50, 50 } do
		accent(ctx, Vector3.new(100, 0.3, 0.6), Vector3.new(0, 0.15, z))
	end
	for _, x in { -50, 50 } do
		accent(ctx, Vector3.new(0.6, 0.3, 100), Vector3.new(x, 0.15, 0))
	end
	-- stone path from the gate to the buttons and the mine
	part(ctx, Vector3.new(8, 0.1, 60), Vector3.new(0, 0.06, 20), rgb(90, 85, 85), M.Cobblestone)
	part(ctx, Vector3.new(96, 0.1, 6), Vector3.new(0, 0.06, -6), rgb(90, 85, 85), M.Cobblestone)

	-- furnace (sells the ore)
	part(ctx, Vector3.new(12, 14, 34), Vector3.new(42, 7, -27), rgb(45, 40, 40), M.Brick)
	local mouth = accent(ctx, Vector3.new(0.4, 6, 30), Vector3.new(35.8, 3.2, -27))
	light(mouth, C.lava, 20, 3)
	local furnaceSign = part(ctx, Vector3.new(0.4, 3, 18), Vector3.new(35.8, 10.5, -27), C.dark, M.Metal)
	sign(furnaceSign, Enum.NormalId.Front, "FURNACE", C.lava)
	for _, z in { -38, -16 } do
		local chimney = cylinder(ctx, 4, 10, Vector3.new(43, 19, z), rgb(60, 55, 55), M.Brick)
		smoke(chimney, 3)
	end
	refs.furnaceMouth = mouth

	-- vault (stored cash) + collect pad
	local vault = part(ctx, Vector3.new(5, 6, 4), Vector3.new(45, 3, 30), rgb(40, 40, 45), M.DiamondPlate)
	accent(ctx, Vector3.new(4, 0.4, 0.2), Vector3.new(45, 5.2, 32.05))
	local bb = Blueprints.billboard(vault, UDim2.fromOffset(240, 100), Vector3.new(0, 5.5, 0), 140)
	Blueprints.textLabel(bb, "VAULT", rgb(255, 255, 255), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.38))
	local amount = Blueprints.textLabel(bb, "$0", rgb(90, 255, 140), UDim2.fromScale(0, 0.38), UDim2.fromScale(1, 0.62))
	amount.AutoLocalize = false
	refs.vaultLabel = amount

	local pad = part(ctx, Vector3.new(7, 0.4, 7), Vector3.new(45, 0.25, 40), rgb(40, 230, 110), M.Neon)
	pad.Name = "CollectPad"
	local pb = Blueprints.billboard(pad, UDim2.fromOffset(180, 44), Vector3.new(0, 3, 0), 90)
	Blueprints.textLabel(pb, "COLLECT CASH", rgb(90, 255, 140), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
	refs.collectPad = pad

	-- gate with owner name (faces the volcano)
	for _, x in { -10, 10 } do
		part(ctx, Vector3.new(2, 12, 2), Vector3.new(x, 6, 49), C.rock, M.Basalt)
		local torch = accent(ctx, Vector3.new(1.2, 1.2, 1.2), Vector3.new(x, 12.6, 49))
		fire(torch, 3)
	end
	local board = part(ctx, Vector3.new(22, 4, 0.6), Vector3.new(0, 10, 49), C.dark, M.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local owner = Blueprints.textLabel(gui, "", rgb(255, 200, 60), UDim2.fromScale(0.03, 0.05), UDim2.fromScale(0.94, 0.55))
	owner.AutoLocalize = false
	local status = Blueprints.textLabel(gui, "Free Mine", rgb(255, 255, 255), UDim2.fromScale(0.03, 0.6), UDim2.fromScale(0.94, 0.35))
	refs.ownerName = owner
	refs.ownerStatus = status
	return refs
end

-- Recolour everything that follows the depth theme.
function Blueprints.applyDepth(plotModel: Instance, groundPart: BasePart, depth)
	groundPart.Color = depth.ground
	for _, d in plotModel:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Accent") then
			d.Color = depth.accent
		end
	end
end

---------------------------------------------------------------- rocks (manual mining)

function Blueprints.makeRock(ctx, pos: Vector3)
	local model = Instance.new("Model")
	model.Name = "LavaRock"
	model.Parent = ctx.folder
	local sub = { cf = ctx.cf, folder = model, depth = ctx.depth }
	local yaw = math.random() * math.pi * 2
	local main = part(sub, Vector3.new(5.6, 5.6, 5.6), CFrame.new(pos + Vector3.new(0, 2, 0)), C.rock, M.Slate)
	main.Shape = Enum.PartType.Ball
	main.Name = "Rock"
	local top = part(sub, Vector3.new(3.8, 3.8, 3.8), CFrame.new(pos + Vector3.new(math.cos(yaw) * 1.4, 4, math.sin(yaw) * 1.4)), C.rock, M.Slate)
	top.Shape = Enum.PartType.Ball
	local side = part(sub, Vector3.new(2.6, 2.6, 2.6), CFrame.new(pos + Vector3.new(-math.cos(yaw) * 2.8, 1, -math.sin(yaw) * 2.8)), C.rock, M.Slate)
	side.Shape = Enum.PartType.Ball
	local veins = {
		accent(sub, Vector3.new(5.7, 0.35, 0.5), CFrame.new(pos + Vector3.new(0, 2.4, 0)) * CFrame.Angles(0.3, yaw, 0.5)),
		accent(sub, Vector3.new(0.5, 0.35, 5.7), CFrame.new(pos + Vector3.new(0, 2.8, 0)) * CFrame.Angles(0.4, yaw + 1, -0.3)),
	}
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 16
	click.Parent = main
	local click2 = click:Clone()
	click2.Parent = top

	local bb = Blueprints.billboard(main, UDim2.fromOffset(110, 16), Vector3.new(0, 5, 0), 40)
	bb.Enabled = false
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = rgb(25, 20, 20)
	back.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = C.lava
	fill.Parent = back
	corner:Clone().Parent = fill

	return {
		model = model,
		parts = { main, top, side, veins[1], veins[2] },
		clicks = { click, click2 },
		bar = bb,
		fill = fill,
		main = main,
	}
end

---------------------------------------------------------------- ore

local ORE_SHAPES = { vent = "rock", copper = "rock", iron = "bar", gold = "nugget", ruby = "gem", sapphire = "gem", emerald = "gem", diamond = "gem" }

function Blueprints.makeOre(item): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Color = item.color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local shape = ORE_SHAPES[item.id] or "rock"
	if shape == "rock" then
		p.Size = Vector3.new(1.3, 1.1, 1.3)
		p.Material = M.Slate
	elseif shape == "bar" then
		p.Size = Vector3.new(1.6, 0.7, 0.9)
		p.Material = M.Metal
	elseif shape == "nugget" then
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(1.3, 1.3, 1.3)
		p.Material = M.Metal
		p.Reflectance = 0.3
	else
		p.Size = Vector3.new(1.1, 1.1, 1.1)
		p.Material = M.Glass
		p.Transparency = 0.15
		p.Reflectance = 0.2
	end
	return p
end

function Blueprints.upgradeOre(ore: BasePart, effect: string)
	if effect == "crush" then
		ore.Size = ore.Size * 0.85
	elseif effect == "smelt" then
		ore.Material = M.Neon
	elseif effect == "crystal" then
		ore.Material = M.Glass
		ore.Transparency = 0.1
		ore.Reflectance = 0.4
		local s = Instance.new("Sparkles")
		s.SparkleColor = ore.Color
		s.Parent = ore
	elseif effect == "dragon" then
		fire(ore, 1.5, rgb(255, 80, 20))
	end
end

---------------------------------------------------------------- buildings

local builders = {}

local function beltBuilder(ctx, item)
	local z = Blueprints.BELT_Z[item.belt]
	part(ctx, Vector3.new(79, 0.8, 5), Vector3.new(-4.5, 0.4, z), rgb(35, 33, 36), M.DiamondPlate)
	for _, dz in { -2.7, 2.7 } do
		part(ctx, Vector3.new(79, 1.3, 0.4), Vector3.new(-4.5, 0.65, z + dz), C.metal, M.Metal)
	end
	for x = -40, 32, 6 do
		accent(ctx, Vector3.new(1.4, 0.05, 2.8), Vector3.new(x, 0.82, z))
	end
end
builders.beltA = beltBuilder
builders.beltB = beltBuilder

local function drillBuilder(ctx, item)
	local bz = Blueprints.BELT_Z[item.belt]
	local x, z = item.x, bz - 6.5
	local base = part(ctx, Vector3.new(6, 6, 6), Vector3.new(x, 3, z), item.color, M.Metal)
	part(ctx, Vector3.new(6.4, 0.6, 6.4), Vector3.new(x, 6.3, z), C.dark, M.Metal)
	local core = cylinder(ctx, 3.6, 3, Vector3.new(x, 8.1, z), item.color, if item.id == "vent" then M.Basalt else M.Metal)
	accent(ctx, Vector3.new(6.1, 0.4, 6.1), Vector3.new(x, 1.2, z))
	-- chute that hangs over the belt
	part(ctx, Vector3.new(2.6, 1, 6), Vector3.new(x, 5.5, z + 4), C.dark, M.Metal)
	accent(ctx, Vector3.new(2, 0.2, 2), Vector3.new(x, 4.95, bz))
	if item.id == "vent" or item.id == "gold" then
		fire(core, 4, if item.id == "gold" then rgb(255, 200, 40) else nil)
	else
		smoke(core, 1)
	end
	local s = part(ctx, Vector3.new(5.6, 1.6, 0.2), Vector3.new(x, 3.6, z + 3.05), C.dark)
	sign(s, Enum.NormalId.Back, item.name, rgb(255, 255, 255))
	_ = base
end
for _, item in Config.Items do
	if item.kind == "drill" then
		builders[item.id] = drillBuilder
	end
end

local UPGRADER_TITLES = { crush = "CRUSHER  x1.3", smelt = "SMELTER  x1.5", crystal = "CRYSTALIZER  x1.75", dragon = "DRAGON FORGE  x2" }

local function upgraderBuilder(ctx, item)
	local x = item.x
	for _, z in { -42, -12 } do
		part(ctx, Vector3.new(2.5, 11, 2.5), Vector3.new(x, 5.5, z), rgb(50, 45, 45), M.Basalt)
	end
	local beam = part(ctx, Vector3.new(3, 3, 33), Vector3.new(x, 12, -27), C.dark, M.Metal)
	sign(beam, Enum.NormalId.Left, UPGRADER_TITLES[item.effect], item.color)
	sign(beam, Enum.NormalId.Right, UPGRADER_TITLES[item.effect], item.color)
	for _, bz in { -36, -18 } do
		local curtain = part(ctx, Vector3.new(0.4, 6, 5), Vector3.new(x, 4.2, bz), item.color, M.Neon, { Transparency = 0.55, CanCollide = false })
		if item.effect == "dragon" then
			fire(curtain, 5, rgb(255, 60, 20))
		elseif item.effect == "smelt" then
			fire(curtain, 3)
		elseif item.effect == "crystal" then
			local s = Instance.new("Sparkles")
			s.SparkleColor = item.color
			s.Parent = curtain
		else
			smoke(curtain, 2)
		end
	end
	light(beam, item.color, 18, 2)
	if item.effect == "dragon" then
		-- dragon head on top
		part(ctx, Vector3.new(4, 3, 5), Vector3.new(x, 15, -27), rgb(150, 20, 20), M.Slate)
		part(ctx, Vector3.new(3, 1.6, 3), Vector3.new(x, 14.6, -30.5), rgb(150, 20, 20), M.Slate)
		for _, dx in { -1, 1 } do
			part(ctx, Vector3.new(0.5, 2.4, 0.5), CFrame.new(x + dx, 17, -26) * CFrame.Angles(math.rad(-25), 0, 0), rgb(240, 230, 200))
			part(ctx, Vector3.new(0.6, 0.6, 0.2), Vector3.new(x + dx * 0.9, 15.6, -29.55), rgb(255, 220, 40), M.Neon)
		end
	end
end
for _, item in Config.Items do
	if item.kind == "upgrader" then
		builders[item.id] = upgraderBuilder
	end
end

builders.camp = function(ctx)
	local cx, cz = -15, 2
	-- tent made of two leaning walls
	for _, side in { -1, 1 } do
		part(ctx, Vector3.new(0.4, 7.5, 9), CFrame.new(cx + side * 2.6, 3.3, cz) * CFrame.Angles(0, 0, side * math.rad(35)), rgb(200, 120, 60), M.Fabric)
	end
	part(ctx, Vector3.new(7, 5.5, 0.3), Vector3.new(cx, 2.6, cz + 4.4), rgb(160, 90, 45), M.Fabric)
	-- campfire
	local pit = cylinder(ctx, 3, 0.6, Vector3.new(cx + 7, 0.3, cz + 3), rgb(70, 65, 65), M.Cobblestone)
	local flame = part(ctx, Vector3.new(1, 1, 1), Vector3.new(cx + 7, 1, cz + 3), C.lava, M.Neon, { Transparency = 0.4, CanCollide = false })
	fire(flame, 4)
	light(flame, C.lava, 16, 2)
	_ = pit
	for i, off in { Vector3.new(-6, 0, -3), Vector3.new(-6, 0, 0), Vector3.new(-6, 2, -1.5) } do
		part(ctx, Vector3.new(2, 2, 2), Vector3.new(cx, 1, cz) + off, C.wood, M.WoodPlanks)
		_ = i
	end
	local s = part(ctx, Vector3.new(8, 1.6, 0.3), Vector3.new(cx, 6.6, cz + 4.6), C.wood, M.Wood)
	sign(s, Enum.NormalId.Back, "MINER'S CAMP", rgb(255, 230, 180))
end

builders.lamps = function(ctx)
	local spots = {}
	for _, z in { 4, 14, 24 } do
		table.insert(spots, Vector3.new(-6, 0, z))
		table.insert(spots, Vector3.new(6, 0, z))
	end
	for _, z in { -46, -2, 20 } do
		table.insert(spots, Vector3.new(-47, 0, z))
		table.insert(spots, Vector3.new(47, 0, z))
	end
	for _, p in spots do
		part(ctx, Vector3.new(0.6, 7, 0.6), p + Vector3.new(0, 3.5, 0), C.dark, M.Metal)
		local bulb = part(ctx, Vector3.new(1.6, 2.4, 1.6), p + Vector3.new(0, 7.8, 0), C.lava, M.Neon)
		bulb.Shape = Enum.PartType.Ball
		bulb:SetAttribute("Accent", true)
		bulb.Color = ctx.depth.accent
		light(bulb, C.lava, 18, 1.6)
	end
end

builders.silos = function(ctx)
	for i, x in { 14, 20, 26 } do
		local h = 12 + i * 2
		cylinder(ctx, 5, h, Vector3.new(x, h / 2, -2 + (i % 2) * 2), C.metal, M.CorrodedMetal)
		cylinder(ctx, 5.3, 0.5, Vector3.new(x, h * 0.7, -2 + (i % 2) * 2), ctx.depth.accent, M.Neon):SetAttribute("Accent", true)
		local cap = part(ctx, Vector3.new(5.2, 5.2, 5.2), Vector3.new(x, h, -2 + (i % 2) * 2), C.metal, M.Metal)
		cap.Shape = Enum.PartType.Ball
	end
	local s = part(ctx, Vector3.new(12, 2, 0.3), Vector3.new(20, 4, 2.2), C.dark, M.Metal)
	sign(s, Enum.NormalId.Back, "ORE SILOS", rgb(255, 255, 255))
end

builders.garden = function(ctx)
	local colors = { rgb(90, 220, 255), rgb(200, 90, 255), rgb(255, 90, 160), rgb(90, 255, 160) }
	local rng = Random.new(7)
	for i = 1, 14 do
		local px = -22 + rng:NextNumber(-6, 6)
		local pz = 22 + rng:NextNumber(-5, 5)
		local h = rng:NextNumber(3, 8)
		local crystal = part(ctx, Vector3.new(1.4, h, 1.4),
			CFrame.new(px, h / 2 - 0.3, pz) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)),
			colors[(i % #colors) + 1], M.Glass, { Transparency = 0.15, Reflectance = 0.3 })
		if i % 3 == 0 then
			light(crystal, crystal.Color, 10, 1)
		end
	end
	cylinder(ctx, 16, 0.3, Vector3.new(-22, 0.15, 22), rgb(40, 30, 55), M.Slate)
end

builders.fountain = function(ctx)
	local cx, cz = 15, 22
	cylinder(ctx, 12, 1.6, Vector3.new(cx, 0.8, cz), rgb(60, 55, 55), M.Cobblestone)
	local pool = cylinder(ctx, 10.6, 0.2, Vector3.new(cx, 1.55, cz), C.lava, M.Neon)
	light(pool, C.lava, 20, 2)
	cylinder(ctx, 2, 6, Vector3.new(cx, 4, cz), rgb(60, 55, 55), M.Basalt)
	cylinder(ctx, 5, 0.6, Vector3.new(cx, 7, cz), rgb(60, 55, 55), M.Basalt)
	local top = part(ctx, Vector3.new(1.5, 1.5, 1.5), Vector3.new(cx, 8, cz), C.lava, M.Neon)
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(rgb(255, 200, 60), rgb(255, 60, 20))
	spray.LightEmission = 1
	spray.Size = NumberSequence.new(0.6, 0.2)
	spray.Lifetime = NumberRange.new(1, 1.4)
	spray.Speed = NumberRange.new(12, 16)
	spray.SpreadAngle = Vector2.new(25, 25)
	spray.Acceleration = Vector3.new(0, -30, 0)
	spray.Rate = 60
	spray.Parent = top
end

builders.titan = function(ctx)
	local cx, cz = 33, 8
	local stone = rgb(45, 35, 35)
	part(ctx, Vector3.new(10, 2, 8), Vector3.new(cx, 1, cz), rgb(70, 65, 65), M.Cobblestone)
	for _, dx in { -2.2, 2.2 } do
		part(ctx, Vector3.new(3, 9, 3), Vector3.new(cx + dx, 6.5, cz), stone, M.Slate)
	end
	part(ctx, Vector3.new(9, 9, 5), Vector3.new(cx, 15.5, cz), stone, M.Slate)
	accent(ctx, Vector3.new(9.1, 0.5, 5.1), Vector3.new(cx, 13, cz))
	accent(ctx, Vector3.new(1, 9.1, 5.1), Vector3.new(cx, 15.5, cz))
	for _, dx in { -6, 6 } do
		part(ctx, Vector3.new(3, 9, 3), CFrame.new(cx + dx, 15, cz) * CFrame.Angles(0, 0, math.rad(dx > 0 and -12 or 12)), stone, M.Slate)
	end
	part(ctx, Vector3.new(5, 5, 4.5), Vector3.new(cx, 22.5, cz), stone, M.Slate)
	for _, dx in { -1.2, 1.2 } do
		local eye = accent(ctx, Vector3.new(1, 0.8, 0.2), Vector3.new(cx + dx, 23, cz + 2.3))
		light(eye, C.lava, 12, 3)
	end
	local s = part(ctx, Vector3.new(9, 1.4, 0.3), Vector3.new(cx, 1.2, cz + 4.1), C.dark, M.Metal)
	sign(s, Enum.NormalId.Back, "MAGMA TITAN", rgb(255, 200, 60))
end

function Blueprints.build(id: string, ctx, item)
	local fn = builders[id]
	if not fn then
		warn("[Volcano] No blueprint for", id)
		return
	end
	local ok, err = pcall(fn, ctx, item)
	if not ok then
		warn("[Volcano] Failed to build", id, err)
	end
end

return Blueprints
