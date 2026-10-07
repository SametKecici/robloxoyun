-- Bloom Valley map: a green island valley made with Terrain, a village in the
-- middle (Seed Shop, Market, Pet Shop) and six fenced gardens around it.
-- Buildings, trees and props come from the Creator Store (Library) with
-- hand-built fallbacks.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("BloomShared"):WaitForChild("Config"))
local Parts = require(script.Parent.Parts)
local Library = require(script.Parent.Library)

local World = {}

local M = Enum.Material
local rgb = Color3.fromRGB
local P = Parts.part
local terrain = workspace.Terrain
local rng = Random.new(2024)

local ISLAND_R = 330

local function polar(angleDeg: number, radius: number, y: number?): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.sin(a) * radius, y or 0, math.cos(a) * radius)
end
World.polar = polar

-- +Z of the returned CFrame points at the village
local function facingCenter(angleDeg: number, radius: number): CFrame
	local p = polar(angleDeg, radius)
	return CFrame.lookAt(p, p * 2)
end

---------------------------------------------------------------- lighting & sky

local function lighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.6
	Lighting.OutdoorAmbient = rgb(150, 150, 140)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "Atmosphere"
	atmosphere.Density = 0.28
	atmosphere.Haze = 1
	atmosphere.Color = rgb(200, 225, 255)
	atmosphere.Decay = rgb(110, 140, 190)
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 28
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.Saturation = 0.18
	cc.Contrast = 0.06
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.04
	rays.Parent = Lighting
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.6
	clouds.Parent = terrain
end

---------------------------------------------------------------- free-space test

local blocked = {}
local plotFrames = {}

local function block(pos: Vector3, r: number)
	table.insert(blocked, { Vector3.new(pos.X, 0, pos.Z), r })
end

local function isFree(pos: Vector3, clearance: number): boolean
	local flat = Vector3.new(pos.X, 0, pos.Z)
	local r = flat.Magnitude
	if r < 75 or r > ISLAND_R - 15 then
		return false
	end
	for _, cf in plotFrames do
		local lp = cf:PointToObjectSpace(flat)
		if math.abs(lp.X) < 48 + clearance and math.abs(lp.Z) < 48 + clearance then
			return false
		end
		if math.abs(lp.X) < 8 + clearance and lp.Z > 0 and lp.Z < 140 then
			return false -- road to the village
		end
	end
	for _, b in blocked do
		if (flat - b[1]).Magnitude < b[2] + clearance then
			return false
		end
	end
	return true
end

local function randomSpot(minR, maxR, clearance)
	for _ = 1, 40 do
		local p = polar(rng:NextNumber(0, 360), rng:NextNumber(minR, maxR))
		if isFree(p, clearance) then
			return p
		end
	end
	return nil
end

---------------------------------------------------------------- terrain

local function terrainBase()
	terrain:SetMaterialColor(M.Grass, rgb(106, 170, 70))
	terrain:SetMaterialColor(M.LeafyGrass, rgb(90, 160, 65))
	terrain:SetMaterialColor(M.Ground, rgb(125, 95, 65))
	terrain:SetMaterialColor(M.Sand, rgb(225, 205, 160))
	terrain:SetMaterialColor(M.Rock, rgb(130, 125, 120))
	terrain:SetMaterialColor(M.Cobblestone, rgb(150, 140, 125))
	terrain.WaterColor = rgb(40, 140, 170)
	terrain.WaterTransparency = 0.5
	terrain.WaterWaveSize = 0.2
	terrain.WaterReflectance = 0.5

	terrain:FillCylinder(CFrame.new(0, -14, 0), 16, 1200, M.Water)
	terrain:FillCylinder(CFrame.new(0, -8, 0), 14, ISLAND_R + 45, M.Sand)
	terrain:FillCylinder(CFrame.new(0, -6, 0), 12, ISLAND_R, M.Grass)
	-- meadow variety
	for _ = 1, 90 do
		local p = polar(rng:NextNumber(0, 360), rng:NextNumber(60, ISLAND_R - 20))
		terrain:FillCylinder(CFrame.new(p.X, -0.6, p.Z), 1.2, rng:NextNumber(8, 24), if rng:NextNumber() < 0.7 then M.LeafyGrass else M.Ground)
	end
	-- rolling hills around the valley, with gaps to the beaches
	for a = 0, 359, 5 do
		local gap = false
		for _, g in { 30, 150, 270 } do
			if math.abs(((a - g + 180) % 360) - 180) < 14 then
				gap = true
			end
		end
		if not gap then
			local p = polar(a + rng:NextNumber(-2, 2), rng:NextNumber(265, 300), rng:NextNumber(-10, 2))
			local s = rng:NextNumber(20, 36)
			terrain:FillBall(p, s, M.Grass)
			if rng:NextNumber() < 0.35 then
				terrain:FillBall(p + Vector3.new(rng:NextNumber(-8, 8), s * 0.55, rng:NextNumber(-8, 8)), s * 0.35, M.Rock)
			end
		end
	end
end

local function pond(center: Vector3, radius: number)
	terrain:FillCylinder(CFrame.new(center.X, -2.5, center.Z), 5, radius + 3, M.Sand)
	terrain:FillCylinder(CFrame.new(center.X, -2, center.Z), 4, radius, M.Water)
	terrain:FillCylinder(CFrame.new(center.X, 1, center.Z), 2, radius, M.Air)
	for i = 1, 8 do
		local a = i / 8 * 360
		terrain:FillBall(center + polar(a, radius + rng:NextNumber(1, 3), 0), rng:NextNumber(1.5, 3), M.Rock)
	end
	-- lily pads
	for _ = 1, 5 do
		local p = center + polar(rng:NextNumber(0, 360), rng:NextNumber(0, radius - 3), -0.35)
		local pad = Parts.cylinder({ cf = CFrame.new(), folder = World.decor }, 2.6, 0.1, p, rgb(70, 160, 60), M.Grass, { CanCollide = false })
		_ = pad
	end
	block(center, radius + 6)
end

local function roads()
	-- village plaza
	terrain:FillCylinder(CFrame.new(0, -0.5, 0), 1.2, 62, M.Cobblestone)
	terrain:FillCylinder(CFrame.new(0, -0.5, 0), 1.25, 30, M.Pavement)
	for _, cf in plotFrames do
		local gate = (cf * CFrame.new(0, 0, 44)).Position
		local plaza = Vector3.new(gate.X, 0, gate.Z).Unit * 58
		local mid = (gate + plaza) / 2
		local len = (gate - plaza).Magnitude
		terrain:FillBlock(CFrame.lookAt(Vector3.new(mid.X, -0.5, mid.Z), Vector3.new(plaza.X, -0.5, plaza.Z)), Vector3.new(9, 1.2, len + 4), M.Ground)
	end
end

---------------------------------------------------------------- fallbacks (hand-built)

local function fallbackTree(cf: CFrame, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Tree"
	local ctx = { cf = cf, folder = m }
	local h = rng:NextNumber(10, 16)
	Parts.cylinder(ctx, 1.6, h, Vector3.new(0, h / 2, 0), rgb(110, 80, 50), M.Wood)
	local leaf = rgb(70, 150 + rng:NextInteger(-20, 20), 60)
	for i = 1, 4 do
		local ball = P(ctx, Vector3.new(1, 1, 1) * rng:NextNumber(6, 9), Vector3.new(rng:NextNumber(-2.5, 2.5), h + rng:NextNumber(-1, 2.5), rng:NextNumber(-2.5, 2.5)), leaf, M.Grass)
		ball.Shape = Enum.PartType.Ball
		_ = i
	end
	m.Parent = parent
	return m
end

local function fallbackStall(cf: CFrame, parent: Instance, color: Color3)
	local m = Instance.new("Model")
	local ctx = { cf = cf, folder = m }
	P(ctx, Vector3.new(16, 3.5, 6), Vector3.new(0, 1.75, 2), rgb(150, 105, 65), M.WoodPlanks)
	for _, x in { -7.5, 7.5 } do
		for _, z in { -1, 5 } do
			P(ctx, Vector3.new(0.8, 10, 0.8), Vector3.new(x, 5, z), rgb(120, 85, 55), M.Wood)
		end
	end
	for i = 0, 5 do
		local stripe = if i % 2 == 0 then color else rgb(250, 250, 245)
		P(ctx, Vector3.new(16 / 6, 0.4, 9), CFrame.new(-8 + 16 / 12 + i * 16 / 6, 10.4, 2) * CFrame.Angles(math.rad(-12), 0, 0), stripe, M.Fabric)
	end
	m.Parent = parent
	return m
end

local function fallbackWindmill(cf: CFrame, parent: Instance)
	local m = Instance.new("Model")
	local ctx = { cf = cf, folder = m }
	Parts.cylinder(ctx, 12, 22, Vector3.new(0, 11, 0), rgb(235, 225, 205), M.Plaster)
	local roof = P(ctx, Vector3.new(14, 6, 14), Vector3.new(0, 25, 0), rgb(170, 70, 50), M.Slate)
	roof.Shape = Enum.PartType.Ball
	for i = 0, 3 do
		P(ctx, Vector3.new(2, 16, 0.4), CFrame.new(0, 20, 7) * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 8, 0), rgb(240, 240, 235), M.WoodPlanks)
	end
	m.Parent = parent
	return m
end

local function flowers(center: Vector3, count: number)
	local colors = { rgb(255, 90, 120), rgb(255, 220, 60), rgb(180, 110, 255), rgb(255, 255, 255), rgb(255, 140, 60) }
	for _ = 1, count do
		local p = center + Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6))
		local ctx = { cf = CFrame.new(), folder = World.decor }
		P(ctx, Vector3.new(0.2, 1.2, 0.2), p + Vector3.new(0, 0.6, 0), rgb(70, 140, 50), M.Grass, { CanCollide = false })
		local f = P(ctx, Vector3.new(0.8, 0.8, 0.8), p + Vector3.new(0, 1.3, 0), colors[rng:NextInteger(1, #colors)], M.SmoothPlastic, { CanCollide = false })
		f.Shape = Enum.PartType.Ball
	end
end

---------------------------------------------------------------- village

local function village(folder)
	-- fountain (library or built)
	Library.place("Fountain", { "fountain" }, { height = 9, maxWidth = 16, collide = true }, CFrame.new(0, 0, 0), folder, function(cf, parent)
		local m = Instance.new("Model")
		local ctx = { cf = cf, folder = m }
		Parts.cylinder(ctx, 16, 2, Vector3.new(0, 1, 0), rgb(200, 195, 185), M.Marble)
		Parts.cylinder(ctx, 14.4, 0.4, Vector3.new(0, 1.9, 0), rgb(80, 170, 220), M.Glass, { Transparency = 0.3 })
		Parts.cylinder(ctx, 2.4, 6, Vector3.new(0, 4, 0), rgb(200, 195, 185), M.Marble)
		Parts.cylinder(ctx, 7, 0.8, Vector3.new(0, 7, 0), rgb(200, 195, 185), M.Marble)
		m.Parent = parent
		return m
	end)
	local refs = {}

	local function station(name: string, angle: number, searches, color: Color3, title: string)
		local pos = polar(angle, 44)
		local cf = CFrame.lookAt(pos, Vector3.zero) -- -Z faces the fountain
		Library.place(name, searches, { height = 13, maxWidth = 20, collide = true }, cf, folder, function(c, parent)
			return fallbackStall(c, parent, color)
		end)
		-- sign + interaction point in front of it
		local front = cf * CFrame.new(0, 0, -9)
		local post = P({ cf = front, folder = folder }, Vector3.new(0.6, 9, 0.6), Vector3.new(-7, 4.5, 0), rgb(110, 80, 50), M.Wood)
		local board = P({ cf = front, folder = folder }, Vector3.new(12, 2.6, 0.4), Vector3.new(-1.5, 9.5, 0), rgb(110, 80, 50), M.WoodPlanks)
		Parts.sign(board, Enum.NormalId.Back, title, rgb(255, 245, 220))
		Parts.sign(board, Enum.NormalId.Front, title, rgb(255, 245, 220))
		_ = post
		local anchor = P({ cf = front, folder = folder }, Vector3.new(6, 1, 6), Vector3.new(0, 0.5, 0), color, M.Neon, { Transparency = 0.6, CanCollide = false })
		anchor.Name = name .. "Anchor"
		Parts.cylinder({ cf = front, folder = folder }, 7, 0.15, Vector3.new(0, 0.1, 0), color, M.Neon)
		block(cf.Position, 14)
		return anchor, front
	end

	local marketAnchor = station("Market", 0, { "market stall", "fruit stand" }, rgb(240, 80, 70), "MARKET")
	local sell = Instance.new("ProximityPrompt")
	sell.ActionText = "Sell All"
	sell.ObjectText = "Market"
	sell.HoldDuration = 0.2
	sell.MaxActivationDistance = 14
	sell.RequiresLineOfSight = false
	sell.Parent = marketAnchor
	refs.sellPrompt = sell
	refs.marketAnchor = marketAnchor

	local seedAnchor = station("SeedShop", 120, { "seed shop", "garden shop", "shop stall" }, rgb(90, 190, 90), "SEED SHOP")
	local seedPrompt = Instance.new("ProximityPrompt")
	seedPrompt.ActionText = "Open"
	seedPrompt.ObjectText = "Seed Shop"
	seedPrompt.MaxActivationDistance = 14
	seedPrompt.RequiresLineOfSight = false
	seedPrompt.Parent = seedAnchor
	refs.seedPrompt = seedPrompt

	local petAnchor, petFront = station("PetShop", 240, { "pet shop", "barn" }, rgb(255, 170, 60), "PET SHOP")
	refs.petAnchor = petAnchor
	refs.eggs = {}
	for i, egg in Config.Eggs do
		local pos = petFront * CFrame.new((i - 2) * 6, 0, -5)
		local ctx = { cf = pos, folder = folder }
		Parts.cylinder(ctx, 4, 2.4, Vector3.new(0, 1.2, 0), rgb(240, 230, 210), M.Marble)
		local e = P(ctx, Vector3.new(3, 4, 3), Vector3.new(0, 4.4, 0), egg.color, M.SmoothPlastic)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = e
		local bb = Parts.billboard(e, UDim2.fromOffset(170, 60), Vector3.new(0, 3.8, 0), 50)
		Parts.textLabel(bb, egg.name, rgb(255, 255, 255), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.55))
		local price = Parts.textLabel(bb, "$" .. egg.price, rgb(120, 255, 140), UDim2.fromScale(0, 0.55), UDim2.fromScale(1, 0.45))
		price.AutoLocalize = false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Buy Egg"
		prompt.ObjectText = egg.name
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = e
		refs.eggs[egg.id] = { part = e, prompt = prompt }
	end

	-- windmill landmark and benches/lamps around the plaza
	Library.place("Windmill", { "windmill" }, { height = 30, maxWidth = 22, collide = true }, CFrame.new(polar(300, 48)), folder, fallbackWindmill)
	block(polar(300, 48), 16)
	for i = 0, 7 do
		local a = i * 45 + 22.5
		local p = polar(a, 33)
		Library.place("Lamp", { "street lamp", "lamp post" }, { height = 9, maxWidth = 3 }, CFrame.lookAt(p, Vector3.zero), folder, function(cf, parent)
			local m = Instance.new("Model")
			local ctx = { cf = cf, folder = m }
			Parts.cylinder(ctx, 0.5, 8, Vector3.new(0, 4, 0), rgb(40, 40, 45), M.Metal)
			local bulb = P(ctx, Vector3.new(1.4, 1.4, 1.4), Vector3.new(0, 8.4, 0), rgb(255, 235, 180), M.Neon)
			bulb.Shape = Enum.PartType.Ball
			Parts.light(bulb, rgb(255, 230, 170), 16, 1)
			m.Parent = parent
			return m
		end)
	end
	return refs
end

---------------------------------------------------------------- plots

local BED_SIZE = 10
World.BED_POSITIONS = {}
for row = 0, 2 do
	for col = 0, 3 do
		table.insert(World.BED_POSITIONS, Vector3.new(-21 + col * 14, 0, -18 + row * 14))
	end
end

local function buildPlot(index: number, cf: CFrame, folder)
	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model.Parent = folder
	local ctx = { cf = cf, folder = model }
	-- grass pad and fence
	P(ctx, Vector3.new(92, 4, 92), Vector3.new(0, -1.92, 0), rgb(110, 175, 75), M.Grass)
	local fenceColor = rgb(235, 225, 205)
	local function fenceLine(a: Vector3, b: Vector3)
		local dir = b - a
		local n = math.floor(dir.Magnitude / 4)
		for i = 0, n do
			local p = a + dir * (i / n)
			P(ctx, Vector3.new(0.6, 3.2, 0.6), p + Vector3.new(0, 1.6, 0), fenceColor, M.WoodPlanks)
		end
		for _, y in { 1.2, 2.5 } do
			P(ctx, Vector3.new(0.3, 0.4, dir.Magnitude), CFrame.lookAt((a + b) / 2 + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0)), fenceColor, M.WoodPlanks)
		end
	end
	fenceLine(Vector3.new(-44, 0, -44), Vector3.new(44, 0, -44))
	fenceLine(Vector3.new(-44, 0, -44), Vector3.new(-44, 0, 44))
	fenceLine(Vector3.new(44, 0, -44), Vector3.new(44, 0, 44))
	fenceLine(Vector3.new(-44, 0, 44), Vector3.new(-8, 0, 44))
	fenceLine(Vector3.new(8, 0, 44), Vector3.new(44, 0, 44))
	-- gate sign with the owner's name
	for _, x in { -8, 8 } do
		P(ctx, Vector3.new(1, 9, 1), Vector3.new(x, 4.5, 44), rgb(130, 95, 60), M.Wood)
	end
	local board = P(ctx, Vector3.new(17, 3.2, 0.5), Vector3.new(0, 9, 44), rgb(130, 95, 60), M.WoodPlanks)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local ownerName = Parts.textLabel(gui, "", rgb(255, 245, 210), UDim2.fromScale(0.03, 0.05), UDim2.fromScale(0.94, 0.55))
	ownerName.AutoLocalize = false
	local status = Parts.textLabel(gui, "Empty Garden", rgb(255, 255, 255), UDim2.fromScale(0.03, 0.6), UDim2.fromScale(0.94, 0.35))

	-- shed at the back (library or built)
	Library.place("Shed", { "garden shed", "small cabin" }, { height = 12, maxWidth = 16, collide = true }, cf * CFrame.new(28, 0, -34) * CFrame.Angles(0, math.pi, 0), model, function(c, parent)
		local m = Instance.new("Model")
		local s = { cf = c, folder = m }
		P(s, Vector3.new(12, 8, 10), Vector3.new(0, 4, 0), rgb(170, 110, 70), M.WoodPlanks)
		P(s, Vector3.new(13, 1, 6.4), CFrame.new(0, 9.6, -2.6) * CFrame.Angles(math.rad(-30), 0, 0), rgb(160, 60, 50), M.Slate)
		P(s, Vector3.new(13, 1, 6.4), CFrame.new(0, 9.6, 2.6) * CFrame.Angles(math.rad(30), 0, 0), rgb(160, 60, 50), M.Slate)
		P(s, Vector3.new(3.5, 6, 0.3), Vector3.new(0, 3, -5.1), rgb(110, 70, 45), M.Wood)
		m.Parent = parent
		return m
	end)

	-- garden beds
	local beds = {}
	for i, pos in World.BED_POSITIONS do
		local bctx = { cf = cf * CFrame.new(pos), folder = model }
		for _, side in { { Vector3.new(0, 0.8, -BED_SIZE / 2), Vector3.new(BED_SIZE + 1, 1.6, 1) }, { Vector3.new(0, 0.8, BED_SIZE / 2), Vector3.new(BED_SIZE + 1, 1.6, 1) },
			{ Vector3.new(-BED_SIZE / 2, 0.8, 0), Vector3.new(1, 1.6, BED_SIZE) }, { Vector3.new(BED_SIZE / 2, 0.8, 0), Vector3.new(1, 1.6, BED_SIZE) } } do
			P(bctx, side[2], side[1], rgb(140, 100, 60), M.WoodPlanks)
		end
		local soil = P(bctx, Vector3.new(BED_SIZE - 0.5, 1.3, BED_SIZE - 0.5), Vector3.new(0, 0.6, 0), rgb(95, 65, 45), M.Ground)
		soil.Name = "Soil" .. i
		local hit = P(bctx, Vector3.new(BED_SIZE, 8, BED_SIZE), Vector3.new(0, 4, 0), rgb(255, 255, 255), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
		hit.Name = "Bed" .. i
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 40
		click.Parent = hit
		local bb = Parts.billboard(hit, UDim2.fromOffset(150, 46), Vector3.new(0, 3, 0), 60)
		local label = Parts.textLabel(bb, "", rgb(255, 255, 255), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
		beds[i] = { soil = soil, hit = hit, click = click, label = label, gui = bb }
	end

	-- flowers along the fence
	for _ = 1, 4 do
		flowers((cf * CFrame.new(rng:NextNumber(-36, 36), 0, 38)).Position, 6)
	end
	return {
		index = index,
		cf = cf,
		model = model,
		beds = beds,
		plantsFolder = (function()
			local f = Instance.new("Folder")
			f.Name = "Plants"
			f.Parent = model
			return f
		end)(),
		ownerName = ownerName,
		ownerStatus = status,
		owner = nil,
	}
end

---------------------------------------------------------------- public

function World.build()
	lighting()
	local map = Instance.new("Folder")
	map.Name = "Valley"
	map.Parent = workspace
	World.decor = Instance.new("Folder")
	World.decor.Name = "Decor"
	World.decor.Parent = map
	for i = 1, 6 do
		plotFrames[i] = facingCenter((i - 1) * 60 + 30, Config.PlotRadius)
	end
	terrainBase()
	for _, cf in plotFrames do
		-- no terrain grass under the garden: its grass blades poke through parts and hide the beds
		terrain:FillBlock(cf * CFrame.new(0, 2, 0), Vector3.new(100, 12, 100), M.Air)
		terrain:FillBlock(cf * CFrame.new(0, -6, 0), Vector3.new(96, 8, 96), M.Ground)
	end
	roads()
	for _, a in { 0, 120, 240 } do
		pond(polar(a, Config.PlotRadius + rng:NextNumber(-10, 20)), rng:NextNumber(12, 18))
	end
	block(Vector3.zero, 70)

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 0.2, 22)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = map

	local villageFolder = Instance.new("Folder")
	villageFolder.Name = "Village"
	villageFolder.Parent = workspace
	local refs = village(villageFolder)

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace
	local plots = {}
	for i, cf in plotFrames do
		plots[i] = buildPlot(i, cf, plotsFolder)
	end

	-- trees and flowers everywhere else (library trees with fallbacks)
	task.spawn(function()
		local spots = {}
		for _ = 1, 70 do
			local p = randomSpot(80, ISLAND_R - 25, 6)
			if p then
				block(p, 6)
				table.insert(spots, p)
			end
		end
		for i, p in spots do
			local kind = if i % 3 == 0 then "Tree2" else "Tree"
			local searches = if kind == "Tree" then { "oak tree", "tree" } else { "pine tree", "birch tree" }
			Library.place(kind, searches, { height = rng:NextNumber(14, 22), maxWidth = 16, collide = true },
				CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), World.decor, fallbackTree)
		end
		for _ = 1, 30 do
			local p = randomSpot(70, ISLAND_R - 20, 3)
			if p then
				flowers(p, 8)
			end
		end
		for _ = 1, 25 do
			local p = randomSpot(70, ISLAND_R - 20, 3)
			if p then
				terrain:FillBall(p, rng:NextNumber(2, 4), M.Rock)
			end
		end
	end)
	return { plots = plots, refs = refs }
end

return World
