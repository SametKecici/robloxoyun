-- Builds every purchasable structure out of parts, in plot-local coordinates.
-- Plot layout (local space, +Z faces the road):
--   z -45..-3 : factory + conveyor lanes (cars drive toward +X into the Sales Bay at x=22)
--   z   2..30 : showroom
--   z  36..44 : purchase buttons, register + collect pad at x=45
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Config"))

local Blueprints = {}

local M = Enum.Material
local rgb = Color3.fromRGB
local C = {
	white = rgb(245, 245, 245),
	dark = rgb(35, 37, 45),
	metal = rgb(150, 155, 165),
	glass = rgb(170, 220, 255),
	gold = rgb(255, 200, 50),
	brick = rgb(150, 85, 65),
	wood = rgb(120, 80, 50),
	leaf = rgb(60, 160, 70),
	red = rgb(200, 30, 45),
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

local function cylinder(ctx, diameter: number, height: number, pos: Vector3, color, material, extra)
	local p = part(ctx, Vector3.new(height, diameter, diameter), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, material, extra)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Blueprints.sign(p: BasePart, face: Enum.NormalId, text: string, textColor: Color3, bgColor: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = if bgColor then 0 else 1
	label.BackgroundColor3 = bgColor or Color3.new()
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = textColor
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = label
	return label
end
local sign = Blueprints.sign

local function light(p: BasePart, color: Color3, range: number, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1.5
	l.Parent = p
end

---------------------------------------------------------------- cars

local CAR_STYLES = {
	classic = { bodyH = 1.2, cabin = Vector3.new(2.6, 1.1, 2.3), spoiler = false },
	sedan = { bodyH = 1.1, cabin = Vector3.new(3.0, 1.0, 2.3), spoiler = false },
	sport = { bodyH = 1.0, cabin = Vector3.new(2.2, 0.8, 2.2), spoiler = true },
	super = { bodyH = 0.9, cabin = Vector3.new(2.0, 0.7, 2.2), spoiler = true },
	hyper = { bodyH = 0.9, cabin = Vector3.new(2.0, 0.65, 2.2), spoiler = true },
}

local PAINTS = {
	rgb(230, 40, 50), rgb(30, 120, 230), rgb(250, 250, 250), rgb(20, 20, 25),
	rgb(255, 200, 30), rgb(40, 190, 90), rgb(255, 120, 20), rgb(170, 60, 230),
}

-- Returns a Model whose pivot is the body centre. Wheels touch the ground Config.CarGround below it.
function Blueprints.makeCar(style: string, color: Color3?): Model
	local s = CAR_STYLES[style] or CAR_STYLES.classic
	local model = Instance.new("Model")
	model.Name = "Car"
	model:SetAttribute("Style", style)
	local function cp(size, cf, col, mat, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = true
		p.Size = size
		p.CFrame = cf
		p.Color = col
		p.Material = mat or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end
	local bodyColor = color or PAINTS[math.random(#PAINTS)]
	if style == "hyper" then
		bodyColor = C.gold
	end
	local body = cp(Vector3.new(5, s.bodyH, 2.6), CFrame.new(), bodyColor)
	body.Name = "Body"
	body.Reflectance = if style == "hyper" then 0.35 else 0.1
	model.PrimaryPart = body
	local top = s.bodyH / 2
	cp(s.cabin, CFrame.new(-0.3, top + s.cabin.Y / 2, 0), rgb(35, 45, 65), M.Glass, nil).Transparency = 0.15
	local wheelY = -(Config.CarGround - 0.6)
	for _, x in { -1.6, 1.6 } do
		for _, z in { -1.25, 1.25 } do
			cp(Vector3.new(0.6, 1.2, 1.2), CFrame.new(x, wheelY, z) * CFrame.Angles(0, math.pi / 2, 0), rgb(25, 25, 25), M.SmoothPlastic, Enum.PartType.Cylinder)
			cp(Vector3.new(0.62, 0.6, 0.6), CFrame.new(x, wheelY, z) * CFrame.Angles(0, math.pi / 2, 0), C.metal, M.Metal, Enum.PartType.Cylinder)
		end
	end
	for _, z in { -0.85, 0.85 } do
		cp(Vector3.new(0.1, 0.3, 0.6), CFrame.new(2.5, 0.1, z), rgb(255, 250, 220), M.Neon)
		cp(Vector3.new(0.1, 0.25, 0.6), CFrame.new(-2.5, 0.1, z), rgb(255, 30, 30), M.Neon)
	end
	if s.spoiler then
		cp(Vector3.new(0.5, 0.12, 2.6), CFrame.new(-2.3, top + 0.55, 0), rgb(20, 20, 20))
		for _, z in { -0.9, 0.9 } do
			cp(Vector3.new(0.2, 0.5, 0.15), CFrame.new(-2.3, top + 0.25, z), rgb(20, 20, 20))
		end
	end
	return model
end

-- Visual change when a car passes an upgrader.
function Blueprints.applyUpgrade(car: Model, effect: string)
	local body = car.PrimaryPart
	if not body then
		return
	end
	if effect == "wash" then
		body.Reflectance = math.max(body.Reflectance, 0.3)
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rgb(160, 230, 255)
		sparkles.Parent = body
	elseif effect == "paint" then
		if car:GetAttribute("Style") ~= "hyper" then
			body.Color = PAINTS[math.random(#PAINTS)]
		end
	elseif effect == "tune" then
		local glow = Instance.new("Part")
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanTouch = false
		glow.CanQuery = false
		glow.Size = Vector3.new(4.6, 0.1, 2.4)
		glow.CFrame = body.CFrame * CFrame.new(0, -body.Size.Y / 2 - 0.1, 0)
		glow.Material = M.Neon
		glow.Color = PAINTS[math.random(#PAINTS)]
		glow.Parent = car
	end
end

local function displayCar(ctx, style, color, pos: Vector3, yaw: number)
	local car = Blueprints.makeCar(style, color)
	car:PivotTo(ctx.cf * CFrame.new(pos + Vector3.new(0, Config.CarGround, 0)) * CFrame.Angles(0, math.rad(yaw), 0))
	car.Parent = ctx.folder
	return car
end

---------------------------------------------------------------- base plot (always there)

function Blueprints.buildBase(ctx)
	-- grass + curbs
	part(ctx, Vector3.new(100, 1, 100), Vector3.new(0, -0.45, 0), rgb(85, 165, 80), M.Grass)
	for _, z in { -50, 50 } do
		part(ctx, Vector3.new(100, 0.6, 0.6), Vector3.new(0, 0.3, z), rgb(220, 220, 220), M.Concrete)
	end
	for _, x in { -50, 50 } do
		part(ctx, Vector3.new(0.6, 0.6, 100), Vector3.new(x, 0.3, 0), rgb(220, 220, 220), M.Concrete)
	end
	-- concrete yard under the factory lanes
	part(ctx, Vector3.new(98, 0.1, 46), Vector3.new(0, 0.05, -24), rgb(120, 120, 125), M.Concrete)
	-- factory wall
	part(ctx, Vector3.new(1, 16, 48), Vector3.new(-49.5, 8, -24), rgb(90, 95, 110), M.CorrugatedSteel)
	sign(part(ctx, Vector3.new(0.2, 4, 24), Vector3.new(-48.9, 13, -24), C.dark), Enum.NormalId.Front, "FACTORY", C.gold)

	-- Grandpa's garage (starting building)
	part(ctx, Vector3.new(18, 0.3, 18), Vector3.new(36, 0.15, -33), rgb(110, 110, 110), M.Concrete)
	part(ctx, Vector3.new(18, 10, 1), Vector3.new(36, 5, -41.5), C.brick, M.Brick)
	part(ctx, Vector3.new(1, 10, 18), Vector3.new(44.5, 5, -33), C.brick, M.Brick)
	part(ctx, Vector3.new(1, 10, 18), Vector3.new(27.5, 5, -33), C.brick, M.Brick)
	part(ctx, Vector3.new(19, 1, 19), Vector3.new(36, 10.5, -33), rgb(70, 50, 40), M.WoodPlanks)
	local gs = part(ctx, Vector3.new(16, 2.5, 0.4), Vector3.new(36, 8.5, -24), C.wood, M.Wood)
	sign(gs, Enum.NormalId.Back, "GRANDPA'S GARAGE", rgb(255, 230, 180))
	displayCar(ctx, "classic", rgb(140, 90, 60), Vector3.new(36, 0.3, -33), 90)
	part(ctx, Vector3.new(3, 2, 1.5), Vector3.new(41, 1.3, -39), C.red, M.Metal)

	-- register + collect pad
	local register = part(ctx, Vector3.new(4, 4, 3), Vector3.new(45, 2, 30), C.dark, M.Metal)
	part(ctx, Vector3.new(3.2, 1.6, 0.1), Vector3.new(45, 2.8, 31.55), rgb(50, 255, 120), M.Neon)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 90)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.MaxDistance = 120
	bb.Parent = register
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.4)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.TextColor3 = C.white
	title.TextStrokeTransparency = 0.3
	title.Text = "REGISTER"
	title.Parent = bb
	local amount = title:Clone()
	amount.Name = "Amount"
	amount.Position = UDim2.fromScale(0, 0.4)
	amount.Size = UDim2.fromScale(1, 0.6)
	amount.TextColor3 = rgb(90, 255, 140)
	amount.Text = "$0"
	amount.AutoLocalize = false
	amount.Parent = bb

	local pad = part(ctx, Vector3.new(6, 0.4, 6), Vector3.new(45, 0.25, 40), rgb(40, 230, 110), M.Neon)
	pad.Name = "CollectPad"
	local pb = Instance.new("BillboardGui")
	pb.Size = UDim2.fromOffset(160, 40)
	pb.StudsOffset = Vector3.new(0, 2.5, 0)
	pb.MaxDistance = 80
	pb.Parent = pad
	local pl = title:Clone()
	pl.Size = UDim2.fromScale(1, 1)
	pl.Text = "COLLECT CASH"
	pl.TextColor3 = rgb(90, 255, 140)
	pl.Parent = pb

	-- owner gate sign at the front
	for _, x in { -9, 9 } do
		part(ctx, Vector3.new(1, 11, 1), Vector3.new(x, 5.5, 49), C.dark, M.Metal)
	end
	local board = part(ctx, Vector3.new(19, 3.5, 0.6), Vector3.new(0, 9.5, 49), C.dark, M.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local ownerName = Instance.new("TextLabel")
	ownerName.Size = UDim2.fromScale(1, 0.6)
	ownerName.BackgroundTransparency = 1
	ownerName.Font = Enum.Font.GothamBlack
	ownerName.TextScaled = true
	ownerName.TextColor3 = C.gold
	ownerName.AutoLocalize = false
	ownerName.Text = ""
	ownerName.Parent = gui
	local status = ownerName:Clone()
	status.Name = "Status"
	status.AutoLocalize = true
	status.Position = UDim2.fromScale(0, 0.6)
	status.Size = UDim2.fromScale(1, 0.4)
	status.TextColor3 = C.white
	status.Text = "Available Dealership"
	status.Parent = gui

	return {
		registerLabel = amount,
		collectPad = pad,
		ownerName = ownerName,
		ownerStatus = status,
	}
end

---------------------------------------------------------------- items

local builders = {}

local function salesBay(ctx)
	for _, z in { -45, -3 } do
		part(ctx, Vector3.new(3, 12, 3), Vector3.new(22, 6, z), C.white, M.Marble)
	end
	local beam = part(ctx, Vector3.new(3, 3, 45), Vector3.new(22, 13.5, -24), C.dark, M.Metal)
	sign(beam, Enum.NormalId.Left, "SALES BAY", rgb(90, 255, 140))
	sign(beam, Enum.NormalId.Right, "SALES BAY", rgb(90, 255, 140))
	-- dark "portal" the cars drive into
	part(ctx, Vector3.new(1, 12, 42), Vector3.new(23.5, 6, -24), rgb(15, 15, 20), M.SmoothPlastic, { CanCollide = false })
	part(ctx, Vector3.new(0.3, 0.3, 42), Vector3.new(22.9, 11.9, -24), rgb(90, 255, 140), M.Neon)
end

local function line(ctx, item)
	local z = item.lane
	part(ctx, Vector3.new(63, 0.6, 5), Vector3.new(-10, 0.3, z), rgb(40, 42, 48), M.DiamondPlate)
	for _, dz in { -2.7, 2.7 } do
		part(ctx, Vector3.new(63, 1, 0.4), Vector3.new(-10, 0.5, z + dz), C.metal, M.Metal)
	end
	for x = -38, 18, 7 do
		part(ctx, Vector3.new(1.2, 0.05, 3), Vector3.new(x, 0.62, z), item.color, M.Neon)
	end
	-- dropper machine
	part(ctx, Vector3.new(8, 9, 7), Vector3.new(-45, 4.5, z), item.color, M.Metal)
	part(ctx, Vector3.new(0.3, 4, 4.6), Vector3.new(-40.9, 2.4, z), rgb(10, 10, 12), M.SmoothPlastic)
	local lamp = part(ctx, Vector3.new(8.2, 0.5, 7.2), Vector3.new(-45, 9.2, z), rgb(255, 255, 255), M.Neon)
	light(lamp, item.color, 14)
	local label = part(ctx, Vector3.new(0.2, 2.5, 6), Vector3.new(-40.85, 7, z), C.dark)
	sign(label, Enum.NormalId.Back, item.name, C.white)
	sign(label, Enum.NormalId.Front, item.name, C.white)
	if item.id == "line1" then
		salesBay(ctx)
	end
end
for _, id in { "line1", "line2", "line3", "line4", "line5" } do
	builders[id] = line
end

local function arch(ctx, item, title: string)
	local x = item.x
	for _, z in { -45, -3 } do
		part(ctx, Vector3.new(2, 10, 2), Vector3.new(x, 5, z), C.white, M.SmoothPlastic)
	end
	local beam = part(ctx, Vector3.new(3, 2.5, 44), Vector3.new(x, 11.2, -24), C.dark, M.Metal)
	sign(beam, Enum.NormalId.Left, title, item.color)
	sign(beam, Enum.NormalId.Right, title, item.color)
	local strip = part(ctx, Vector3.new(0.6, 0.6, 42), Vector3.new(x, 9.6, -24), item.color, M.Neon)
	light(strip, item.color, 16)
	return strip
end

builders.wash = function(ctx, item)
	local strip = arch(ctx, item, "CAR WASH  x1.25")
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Color = ColorSequence.new(rgb(200, 240, 255))
	bubbles.Size = NumberSequence.new(0.6, 0)
	bubbles.Rate = 30
	bubbles.Lifetime = NumberRange.new(1, 1.6)
	bubbles.Speed = NumberRange.new(3, 6)
	bubbles.EmissionDirection = Enum.NormalId.Bottom
	bubbles.Parent = strip
	-- spinning brushes
	for _, z in { -40, -32, -24, -16, -8 } do
		for _, dz in { -2.2, 2.2 } do
			cylinder(ctx, 1.2, 4, Vector3.new(item.x, 2.4, z + dz), rgb(60, 150, 255), M.Fabric, { CanCollide = false })
		end
	end
end

builders.paint = function(ctx, item)
	arch(ctx, item, "PAINT SHOP  x1.5")
	local colors = { rgb(255, 60, 60), rgb(255, 210, 40), rgb(60, 200, 255), rgb(170, 70, 255) }
	for i, col in colors do
		part(ctx, Vector3.new(0.4, 8, 1.5), Vector3.new(item.x - 1.2, 5, -45 + i * 8.4), col, M.Neon, { CanCollide = false, Transparency = 0.3 })
	end
end

builders.tuning = function(ctx, item)
	local strip = arch(ctx, item, "TUNING  x1.75")
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(rgb(255, 180, 60))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.25, 0)
	sparks.Rate = 40
	sparks.Lifetime = NumberRange.new(0.4, 0.8)
	sparks.Speed = NumberRange.new(8, 14)
	sparks.SpreadAngle = Vector2.new(60, 60)
	sparks.EmissionDirection = Enum.NormalId.Bottom
	sparks.Parent = strip
	-- tool racks
	for _, z in { -46.5, -1.5 } do
		part(ctx, Vector3.new(6, 4, 1), Vector3.new(item.x, 2, z), C.red, M.Metal)
	end
end

builders.showroomFloor = function(ctx)
	part(ctx, Vector3.new(80, 0.4, 28), Vector3.new(0, 0.2, 16), C.white, M.Marble)
	for _, z in { 2.1, 29.9 } do
		part(ctx, Vector3.new(80, 0.1, 0.3), Vector3.new(0, 0.42, z), rgb(80, 200, 255), M.Neon)
	end
	-- red carpet from the door
	part(ctx, Vector3.new(6, 0.05, 14), Vector3.new(0, 0.42, 23), C.red, M.Fabric)
	for _, x in { -22, 22 } do
		cylinder(ctx, 10, 1, Vector3.new(x, 0.9, 16), rgb(30, 30, 35), M.Metal)
		cylinder(ctx, 10.4, 0.2, Vector3.new(x, 0.5, 16), rgb(80, 200, 255), M.Neon)
	end
	displayCar(ctx, "sedan", rgb(30, 120, 230), Vector3.new(-22, 1.4, 16), 30)
	displayCar(ctx, "sport", rgb(230, 40, 50), Vector3.new(22, 1.4, 16), -30)
end

builders.showroomWalls = function(ctx)
	local glassProps = { Transparency = 0.55 }
	part(ctx, Vector3.new(80, 14, 0.6), Vector3.new(0, 7.4, 2.3), C.glass, M.Glass, glassProps)
	for _, x in { -39.7, 39.7 } do
		part(ctx, Vector3.new(0.6, 14, 28), Vector3.new(x, 7.4, 16), C.glass, M.Glass, glassProps)
	end
	for _, x in { -24, 24 } do
		part(ctx, Vector3.new(32, 14, 0.6), Vector3.new(x, 7.4, 29.7), C.glass, M.Glass, glassProps)
	end
	part(ctx, Vector3.new(16, 4, 0.6), Vector3.new(0, 12.4, 29.7), C.glass, M.Glass, glassProps)
	for _, x in { -40, -24, -8, 8, 24, 40 } do
		part(ctx, Vector3.new(1.2, 14.4, 1.2), Vector3.new(x, 7.4, 29.7), C.white)
	end
	for _, x in { -40, 40 } do
		part(ctx, Vector3.new(1.2, 14.4, 1.2), Vector3.new(x, 7.4, 2.3), C.white)
	end
	part(ctx, Vector3.new(81, 0.8, 0.8), Vector3.new(0, 14.6, 29.7), C.white)
	part(ctx, Vector3.new(81, 0.8, 0.8), Vector3.new(0, 14.6, 2.3), C.white)
end

builders.neonSign = function(ctx)
	local board = part(ctx, Vector3.new(32, 5, 1), Vector3.new(0, 17.6, 30), rgb(15, 15, 20), M.Metal)
	sign(board, Enum.NormalId.Back, "DREAM CARS", rgb(255, 80, 200))
	for _, y in { 15.1, 20.1 } do
		part(ctx, Vector3.new(32, 0.3, 0.3), Vector3.new(0, y, 30.6), rgb(80, 220, 255), M.Neon)
	end
	for _, x in { -16, 16 } do
		local s = part(ctx, Vector3.new(0.3, 5.3, 0.3), Vector3.new(x, 17.6, 30.6), rgb(80, 220, 255), M.Neon)
		light(s, rgb(255, 80, 200), 20, 2)
	end
end

builders.glassRoof = function(ctx)
	part(ctx, Vector3.new(80, 0.8, 28), Vector3.new(0, 15.2, 16), C.glass, M.Glass, { Transparency = 0.6 })
	for _, x in { -30, -10, 10, 30 } do
		local l = part(ctx, Vector3.new(10, 0.2, 1), Vector3.new(x, 14.7, 16), C.white, M.Neon)
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Range = 18
		spot.Angle = 90
		spot.Brightness = 2
		spot.Parent = l
	end
end

builders.turntable = function(ctx)
	cylinder(ctx, 13, 0.2, Vector3.new(0, 0.5, 16), rgb(255, 200, 40), M.Neon)
	local spin = Instance.new("Model")
	spin.Name = "Turntable"
	spin.Parent = ctx.folder
	local sub = { cf = ctx.cf, folder = spin }
	cylinder(sub, 12, 0.8, Vector3.new(0, 0.8, 16), rgb(25, 25, 30), M.Metal)
	displayCar(sub, "super", rgb(170, 60, 230), Vector3.new(0, 1.2, 16), 0)
	local center = ctx.cf * CFrame.new(0, 0.8, 16)
	spin.WorldPivot = center
	return { spinners = { { model = spin, cf = center, speed = 0.6, angle = 0 } } }
end

builders.landscaping = function(ctx)
	for _, x in { -46, 46 } do
		for _, z in { -36, -16, 4, 24 } do
			if not (x > 0 and z < -20) then -- keep the garage clear
				part(ctx, Vector3.new(1.2, 11, 1.2), Vector3.new(x, 5.5, z), C.wood, M.Wood)
				for i = 0, 4 do
					local a = math.rad(i * 72)
					part(ctx, Vector3.new(7, 0.4, 2), CFrame.new(x, 11, z) * CFrame.Angles(0, a, math.rad(-15)) * CFrame.new(3, 0, 0), C.leaf, M.Grass, { CanCollide = false })
				end
			end
		end
	end
	for _, x in { -30, 30 } do
		part(ctx, Vector3.new(30, 0.6, 2.4), Vector3.new(x, 0.3, 48), rgb(90, 60, 40), M.Ground)
		for i = -13, 13, 2.5 do
			local flower = part(ctx, Vector3.new(0.9, 0.9, 0.9), Vector3.new(x + i, 0.9, 48), PAINTS[math.random(#PAINTS)], M.SmoothPlastic)
			flower.Shape = Enum.PartType.Ball
		end
	end
	for _, x in { -12, 12 } do
		part(ctx, Vector3.new(0.5, 8, 0.5), Vector3.new(x, 4, 46), C.dark, M.Metal)
		local bulb = part(ctx, Vector3.new(1.2, 1.2, 1.2), Vector3.new(x, 8.4, 46), rgb(255, 240, 200), M.Neon)
		light(bulb, rgb(255, 230, 180), 20, 2)
	end
end

builders.vipLounge = function(ctx)
	part(ctx, Vector3.new(9, 0.06, 9), Vector3.new(34.5, 0.43, 8), rgb(120, 20, 40), M.Fabric)
	for _, z in { 4.5, 11.5 } do
		part(ctx, Vector3.new(6, 1.2, 2), Vector3.new(34.5, 1, z), rgb(30, 30, 35), M.Fabric)
		part(ctx, Vector3.new(6, 1.6, 0.6), Vector3.new(34.5, 2, z + (if z < 8 then -1 else 1)), rgb(30, 30, 35), M.Fabric)
	end
	cylinder(ctx, 3, 0.3, Vector3.new(34.5, 1.4, 8), C.gold, M.Glass)
	part(ctx, Vector3.new(0.4, 1, 0.4), Vector3.new(34.5, 0.9, 8), C.gold, M.Metal)
	for _, x in { 30, 39 } do
		part(ctx, Vector3.new(0.3, 2.5, 0.3), Vector3.new(x, 1.6, 12.8), C.gold, M.Metal)
	end
	local s = part(ctx, Vector3.new(7, 1.6, 0.2), Vector3.new(34.5, 5, 3), C.dark, M.Metal)
	sign(s, Enum.NormalId.Back, "VIP LOUNGE", C.gold)
	light(s, C.gold, 12)
end

builders.helipad = function(ctx)
	local cx, cz, y = -20, 16, 15.6
	cylinder(ctx, 14, 0.4, Vector3.new(cx, y + 0.2, cz), rgb(50, 50, 55), M.Concrete)
	cylinder(ctx, 14.4, 0.2, Vector3.new(cx, y + 0.05, cz), rgb(255, 200, 40), M.Neon)
	part(ctx, Vector3.new(0.8, 0.05, 5), Vector3.new(cx - 1.5, y + 0.42, cz), C.white, M.Neon)
	part(ctx, Vector3.new(0.8, 0.05, 5), Vector3.new(cx + 1.5, y + 0.42, cz), C.white, M.Neon)
	part(ctx, Vector3.new(3, 0.05, 0.8), Vector3.new(cx, y + 0.42, cz), C.white, M.Neon)
	-- helicopter
	local hy = y + 0.4
	part(ctx, Vector3.new(6, 2.6, 3), Vector3.new(cx + 6, hy + 1.8, cz), C.red, M.SmoothPlastic)
	part(ctx, Vector3.new(1.5, 1.8, 2.6), Vector3.new(cx + 9.5, hy + 2, cz), rgb(35, 45, 65), M.Glass)
	part(ctx, Vector3.new(6, 0.8, 0.8), Vector3.new(cx + 1, hy + 2.4, cz), C.red, M.SmoothPlastic)
	part(ctx, Vector3.new(0.3, 2, 0.3), Vector3.new(cx - 1.8, hy + 3, cz), C.dark)
	for _, z in { -1.2, 1.2 } do
		part(ctx, Vector3.new(6, 0.3, 0.3), Vector3.new(cx + 6, hy + 0.15, cz + z), C.dark, M.Metal)
	end
	local rotor = Instance.new("Model")
	rotor.Name = "Rotor"
	rotor.Parent = ctx.folder
	local sub = { cf = ctx.cf, folder = rotor }
	part(sub, Vector3.new(14, 0.2, 0.7), Vector3.new(cx + 6, hy + 3.6, cz), C.dark, M.Metal, { CanCollide = false })
	part(sub, Vector3.new(0.7, 0.2, 14), Vector3.new(cx + 6, hy + 3.6, cz), C.dark, M.Metal, { CanCollide = false })
	local center = ctx.cf * CFrame.new(cx + 6, hy + 3.6, cz)
	rotor.WorldPivot = center
	return { spinners = { { model = rotor, cf = center, speed = 8, angle = 0 } } }
end

function Blueprints.build(id: string, ctx, item)
	local fn = builders[id]
	if fn then
		local ok, result = pcall(fn, ctx, item)
		if not ok then
			warn("[Tycoon] Failed to build", id, result)
			return nil
		end
		return result
	end
	warn("No blueprint for", id)
	return nil
end

return Blueprints
