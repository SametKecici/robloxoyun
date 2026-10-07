-- The island, made with Roblox Terrain so everything is round and organic:
-- ocean, beaches, rolling ash hills, a real volcano cone with a glowing crater,
-- lava rivers that flow into lava lakes, paths, forests, crystals and ruins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("VolcanoShared"):WaitForChild("Config"))
local Blueprints = require(script.Parent.Blueprints)

local Landscape = {}

local M = Enum.Material
local rgb = Color3.fromRGB
local P = Blueprints.part
local terrain = workspace.Terrain
local rng = Random.new(1337)

local ISLAND_R = 430
local VOLCANO_R = 112
local H = Config.VolcanoHeight

local function polar(angleDeg: number, radius: number, y: number?): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.sin(a) * radius, y or 0, math.cos(a) * radius)
end

-- radius of the volcano cone at a height
local function coneRadius(y: number): number
	local t = math.clamp(y / H, 0, 1)
	return VOLCANO_R * (1 - t) ^ 1.35 + 16
end

---------------------------------------------------------------- free-space test for decorations

local blocked = {} -- { {pos, radius} }
local plotFrames = {}

local function block(pos: Vector3, radius: number)
	table.insert(blocked, { pos, radius })
end

local function isFree(pos: Vector3, clearance: number): boolean
	local flat = Vector3.new(pos.X, 0, pos.Z)
	local r = flat.Magnitude
	if r < VOLCANO_R + 20 or r > ISLAND_R - 10 then
		return false
	end
	if math.abs(r - Config.HubRadius) < 14 + clearance then
		return false
	end
	for _, cf in plotFrames do
		local lp = cf:PointToObjectSpace(flat)
		if math.abs(lp.X) < 58 + clearance and math.abs(lp.Z) < 58 + clearance then
			return false
		end
		-- radial road from the plot gate to the hub ring
		if math.abs(lp.X) < 9 + clearance and lp.Z > 0 then
			return false
		end
	end
	for _, b in blocked do
		if (flat - Vector3.new(b[1].X, 0, b[1].Z)).Magnitude < b[2] + clearance then
			return false
		end
	end
	return true
end

local function randomSpot(minR: number, maxR: number, clearance: number): Vector3?
	for _ = 1, 40 do
		local p = polar(rng:NextNumber(0, 360), rng:NextNumber(minR, maxR))
		if isFree(p, clearance) then
			return p
		end
	end
	return nil
end

---------------------------------------------------------------- terrain

local function materialColors()
	terrain:SetMaterialColor(M.Basalt, rgb(48, 42, 42))
	terrain:SetMaterialColor(M.Ground, rgb(78, 66, 60))
	terrain:SetMaterialColor(M.Rock, rgb(92, 84, 80))
	terrain:SetMaterialColor(M.Slate, rgb(70, 64, 66))
	terrain:SetMaterialColor(M.Sand, rgb(196, 170, 130))
	terrain:SetMaterialColor(M.Grass, rgb(96, 130, 60))
	terrain:SetMaterialColor(M.Cobblestone, rgb(110, 100, 95))
	terrain:SetMaterialColor(M.CrackedLava, rgb(255, 120, 40))
	terrain.WaterColor = rgb(30, 90, 110)
	terrain.WaterTransparency = 0.4
	terrain.WaterWaveSize = 0.25
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.6
end

local function island()
	terrain:FillCylinder(CFrame.new(0, -14, 0), 16, 1400, M.Water)
	terrain:FillCylinder(CFrame.new(0, -8, 0), 14, ISLAND_R + 55, M.Sand)
	terrain:FillCylinder(CFrame.new(0, -5, 0), 10, ISLAND_R + 20, M.Sand)
	terrain:FillCylinder(CFrame.new(0, -6, 0), 12, ISLAND_R, M.Basalt)
	-- ground variety: ash, slate and old cooled lava patches
	local patchMaterials = { M.Ground, M.Ground, M.Slate, M.Rock, M.Mud }
	for _ = 1, 120 do
		local p = polar(rng:NextNumber(0, 360), rng:NextNumber(VOLCANO_R, ISLAND_R - 25))
		terrain:FillCylinder(CFrame.new(p.X, -0.6, p.Z), 1.2, rng:NextNumber(8, 26), patchMaterials[rng:NextInteger(1, #patchMaterials)])
	end
	-- green edges near the beach
	for _ = 1, 50 do
		local p = polar(rng:NextNumber(0, 360), rng:NextNumber(ISLAND_R - 40, ISLAND_R - 5))
		terrain:FillCylinder(CFrame.new(p.X, -0.6, p.Z), 1.2, rng:NextNumber(10, 22), M.Grass)
	end
end

local function hills()
	-- a ring of rolling ash hills that frames the island, with 4 gaps to the beaches
	for a = 0, 359, 4 do
		local gap = false
		for _, g in { 45, 135, 225, 315 } do
			if math.abs(((a - g + 180) % 360) - 180) < 12 then
				gap = true
			end
		end
		if not gap then
			local r = rng:NextNumber(355, 395)
			local size = rng:NextNumber(22, 42)
			local p = polar(a + rng:NextNumber(-2, 2), r, rng:NextNumber(-8, 6))
			terrain:FillBall(p, size, if rng:NextNumber() < 0.6 then M.Rock else M.Basalt)
			if rng:NextNumber() < 0.4 then
				terrain:FillBall(p + Vector3.new(0, size * 0.6, 0), size * 0.55, M.Slate)
			end
		end
	end
end

local function volcano()
	-- the cone: stacked discs that shrink with height
	for y = 0, H, 3 do
		local t = y / H
		local mat = if t < 0.25 then M.Basalt elseif t < 0.75 then M.Rock else M.Basalt
		terrain:FillCylinder(CFrame.new(0, y + 1.5, 0), 3.4, coneRadius(y), mat)
	end
	-- ridges and bumps so it doesn't look like a perfect cone
	for _ = 1, 170 do
		local y = H * rng:NextNumber() ^ 1.3
		local p = polar(rng:NextNumber(0, 360), coneRadius(y) * 0.96, y)
		terrain:FillBall(p, rng:NextNumber(5, 15), if rng:NextNumber() < 0.5 then M.Rock elseif rng:NextNumber() < 0.5 then M.Slate else M.Basalt)
	end
	-- crater: hollow top, lava floor
	terrain:FillCylinder(CFrame.new(0, H - 3, 0), 16, 24, M.Air)
	terrain:FillCylinder(CFrame.new(0, H - 12, 0), 4, 24, M.CrackedLava)
	local crater = Blueprints.cylinder({ cf = CFrame.new(), folder = Landscape.folder }, 46, 1, Vector3.new(0, H - 9.5, 0), rgb(255, 110, 30), M.Neon)
	crater.Name = "Crater"
	crater.CanCollide = false
	Blueprints.light(crater, rgb(255, 110, 30), 60, 6)
	local lava = Instance.new("ParticleEmitter")
	lava.Name = "Lava"
	lava.Color = ColorSequence.new(rgb(255, 230, 90), rgb(255, 60, 20))
	lava.LightEmission = 1
	lava.Size = NumberSequence.new(3.5, 0.5)
	lava.Lifetime = NumberRange.new(1.5, 2.8)
	lava.Speed = NumberRange.new(25, 40)
	lava.SpreadAngle = Vector2.new(25, 25)
	lava.Acceleration = Vector3.new(0, -30, 0)
	lava.Rate = 10
	lava.EmissionDirection = Enum.NormalId.Right
	lava.Parent = crater
	local smoke = Blueprints.smoke(crater, 8)
	smoke.EmissionDirection = Enum.NormalId.Right
	smoke.Size = NumberSequence.new(12, 30)
	smoke.Speed = NumberRange.new(12, 18)
	smoke.Lifetime = NumberRange.new(7, 11)
	return { crater = crater, lava = lava, smoke = smoke, top = H }
end

-- A lava river from the crater rim down the slope and across the ground to a lake.
local function lavaRiver(angle: number, lakeRadius: number)
	local points = {}
	local wiggle = rng:NextNumber(0, 100)
	for y = H - 14, 0, -4 do
		local a = angle + math.sin(y / 18 + wiggle) * 4
		table.insert(points, polar(a, coneRadius(y) - 1, y + 0.5))
	end
	for r = coneRadius(0), lakeRadius, 6 do
		local a = angle + math.sin(r / 25 + wiggle) * 3
		table.insert(points, polar(a, r, -0.2))
	end
	for i, p in points do
		terrain:FillBall(p, 4.5, M.CrackedLava)
		local nextP = points[i + 1]
		if nextP then
			local mid = (p + nextP) / 2
			local len = (nextP - p).Magnitude
			local glow = P({ cf = CFrame.new(), folder = Landscape.folder }, Vector3.new(3, 0.6, len + 1), CFrame.lookAt(mid, nextP), rgb(255, 120, 30), M.Neon, { CanCollide = false })
			if i % 6 == 0 then
				Blueprints.light(glow, rgb(255, 110, 30), 18, 1.5)
			end
		end
	end
	-- wooden bridge where the river crosses the ring road
	local bridgeAt = polar(angle, Config.HubRadius, 0.8)
	local bridge = P({ cf = CFrame.new(), folder = Landscape.folder }, Vector3.new(14, 0.8, 16), CFrame.lookAt(bridgeAt, Vector3.new(0, 0.8, 0)), rgb(110, 75, 45), M.WoodPlanks)
	for _, side in { -1, 1 } do
		P({ cf = bridge.CFrame, folder = Landscape.folder }, Vector3.new(0.6, 1.6, 16), Vector3.new(side * 6.7, 1.2, 0), rgb(90, 60, 35), M.Wood)
	end
end

local function lavaLake(center: Vector3, radius: number)
	terrain:FillCylinder(CFrame.new(center.X, -1.5, center.Z), 3, radius + 4, M.Basalt)
	terrain:FillCylinder(CFrame.new(center.X, -1.2, center.Z), 2.6, radius, M.CrackedLava)
	local pool = Blueprints.cylinder({ cf = CFrame.new(), folder = Landscape.folder }, radius * 2 - 2, 0.4, Vector3.new(center.X, -0.4, center.Z), rgb(255, 100, 25), M.Neon, { CanCollide = false })
	Blueprints.light(pool, rgb(255, 100, 25), 40, 2.5)
	-- geyser that bubbles up
	local spout = P({ cf = CFrame.new(), folder = Landscape.folder }, Vector3.new(2, 2, 2), Vector3.new(center.X, 0, center.Z), rgb(255, 160, 40), M.Neon, { Transparency = 1, CanCollide = false })
	local g = Instance.new("ParticleEmitter")
	g.Color = ColorSequence.new(rgb(255, 220, 90), rgb(255, 70, 20))
	g.LightEmission = 1
	g.Size = NumberSequence.new(1.6, 0.3)
	g.Lifetime = NumberRange.new(1.2, 1.8)
	g.Speed = NumberRange.new(22, 32)
	g.SpreadAngle = Vector2.new(8, 8)
	g.Acceleration = Vector3.new(0, -40, 0)
	g.Rate = 25
	g.Parent = spout
	-- rocks around the rim
	for i = 1, 9 do
		local a = i / 9 * 360 + rng:NextNumber(-12, 12)
		local d = radius + rng:NextNumber(2, 6)
		terrain:FillBall(center + polar(a, d, 0.5), rng:NextNumber(2.5, 5), M.Basalt)
	end
	block(center, radius + 8)
end

---------------------------------------------------------------- decorations

local function folderCtx()
	return { cf = CFrame.new(), folder = Landscape.decor }
end

local function deadTree(pos: Vector3)
	local ctx = folderCtx()
	local h = rng:NextNumber(9, 16)
	local lean = CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 6.28), rng:NextNumber(-0.15, 0.15))
	local base = CFrame.new(pos) * lean
	local trunk = P(ctx, Vector3.new(h, 1.4, 1.4), base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 32, 30), M.Wood)
	trunk.Shape = Enum.PartType.Cylinder
	for i = 1, 3 do
		local y = h * (0.45 + i * 0.15)
		local len = rng:NextNumber(3, 6)
		local branch = P(ctx, Vector3.new(len, 0.6, 0.6),
			base * CFrame.new(0, y, 0) * CFrame.Angles(0, i * 2.1, math.rad(rng:NextNumber(25, 55))) * CFrame.new(len / 2, 0, 0),
			rgb(40, 32, 30), M.Wood)
		branch.Shape = Enum.PartType.Cylinder
		if rng:NextNumber() < 0.5 then
			local ember = P(ctx, Vector3.new(0.6, 0.6, 0.6), branch.CFrame * CFrame.new(len / 2, 0, 0), rgb(255, 120, 40), M.Neon, { CanCollide = false })
			ember.Shape = Enum.PartType.Ball
		end
	end
	terrain:FillBall(pos - Vector3.new(0, 1, 0), 2.5, M.Ground)
end

local function palm(pos: Vector3)
	local ctx = folderCtx()
	local segments = 5
	local cf = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local bend = rng:NextNumber(0.08, 0.16)
	for _ = 1, segments do
		local seg = P(ctx, Vector3.new(3.4, 1.3, 1.3), cf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(130, 95, 60), M.Wood)
		seg.Shape = Enum.PartType.Cylinder
		cf = cf * CFrame.new(0, 3.2, 0) * CFrame.Angles(bend, 0, 0)
	end
	for i = 1, 7 do
		local leaf = P(ctx, Vector3.new(1.6, 0.25, 7), cf * CFrame.Angles(0, i / 7 * 6.28, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -3.3),
			rgb(70, 150, 60), M.Grass, { CanCollide = false })
		_ = leaf
	end
	local coconut = P(ctx, Vector3.new(1, 1, 1), cf * CFrame.new(0.5, -0.6, 0), rgb(90, 60, 30), M.Wood)
	coconut.Shape = Enum.PartType.Ball
end

local CRYSTAL_COLORS = { rgb(90, 220, 255), rgb(200, 90, 255), rgb(255, 90, 160), rgb(255, 170, 40) }

local function crystalCluster(pos: Vector3, color: Color3?)
	local ctx = folderCtx()
	local c = color or CRYSTAL_COLORS[rng:NextInteger(1, #CRYSTAL_COLORS)]
	terrain:FillBall(pos - Vector3.new(0, 1.5, 0), 3.5, M.Slate)
	for i = 1, rng:NextInteger(3, 6) do
		local h = rng:NextNumber(3, 9)
		local tilt = CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5))
		local crystal = P(ctx, Vector3.new(1.2, h, 1.2), CFrame.new(pos) * tilt * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, math.rad(45), 0), c, M.Glass,
			{ Transparency = 0.1, Reflectance = 0.25 })
		if i == 1 then
			Blueprints.light(crystal, c, 14, 1.6)
		end
	end
end

local function boulder(pos: Vector3)
	local s = rng:NextNumber(3, 8)
	terrain:FillBall(pos + Vector3.new(0, s * 0.3, 0), s, if rng:NextNumber() < 0.5 then M.Rock else M.Basalt)
	if rng:NextNumber() < 0.5 then
		terrain:FillBall(pos + Vector3.new(s * 0.7, 0, s * 0.3), s * 0.6, M.Slate)
	end
end

local function torch(pos: Vector3)
	local ctx = folderCtx()
	local pole = P(ctx, Vector3.new(6, 0.8, 0.8), CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 45, 35), M.Wood)
	pole.Shape = Enum.PartType.Cylinder
	local bowl = Blueprints.cylinder(ctx, 1.8, 0.8, pos + Vector3.new(0, 6.2, 0), rgb(50, 50, 55), M.Metal)
	local flame = P(ctx, Vector3.new(1, 1, 1), pos + Vector3.new(0, 6.9, 0), rgb(255, 140, 40), M.Neon, { CanCollide = false, Transparency = 0.3 })
	flame.Shape = Enum.PartType.Ball
	Blueprints.fire(flame, 2.5)
	Blueprints.light(flame, rgb(255, 140, 60), 18, 1.5)
	_ = bowl
end

local function ruins(center: Vector3)
	local ctx = folderCtx()
	for i = 1, 8 do
		local a = i / 8 * 360
		local p = center + polar(a, 16, 0)
		local h = if i % 3 == 0 then rng:NextNumber(3, 6) else rng:NextNumber(9, 16)
		Blueprints.cylinder(ctx, 3, h, p + Vector3.new(0, h / 2, 0), rgb(120, 105, 95), M.Limestone)
		if h > 8 then
			Blueprints.cylinder(ctx, 3.8, 1, p + Vector3.new(0, h + 0.5, 0), rgb(130, 115, 105), M.Limestone)
		end
	end
	-- fallen pillar
	local fallen = P(ctx, Vector3.new(12, 3, 3), CFrame.new(center + Vector3.new(4, 1.4, -3)) * CFrame.Angles(0, 0.7, 0), rgb(120, 105, 95), M.Limestone)
	fallen.Shape = Enum.PartType.Cylinder
	-- glowing rune altar
	Blueprints.cylinder(ctx, 8, 1.4, center + Vector3.new(0, 0.7, 0), rgb(90, 80, 75), M.Limestone)
	local rune = Blueprints.cylinder(ctx, 5, 0.2, center + Vector3.new(0, 1.5, 0), rgb(255, 130, 40), M.Neon)
	Blueprints.light(rune, rgb(255, 130, 40), 20, 2)
	block(center, 22)
end

local function scatter(count: number, minR: number, maxR: number, clearance: number, fn)
	for _ = 1, count do
		local p = randomSpot(minR, maxR, clearance)
		if p then
			fn(p)
			block(p, clearance)
		end
	end
end

---------------------------------------------------------------- roads

local function roads()
	-- ring road around the volcano
	local segs = 48
	for i = 0, segs - 1 do
		local a = i / segs * 360
		local p = polar(a, Config.HubRadius, -0.5)
		terrain:FillBlock(CFrame.lookAt(p, Vector3.new(0, -0.5, 0)), Vector3.new(2 * math.pi * Config.HubRadius / segs + 2, 1.2, 14), M.Cobblestone)
	end
	-- a road from every plot gate to the ring, lined with torches
	for _, cf in plotFrames do
		local gate = (cf * CFrame.new(0, 0, 50)).Position
		local ring = Vector3.new(gate.X, 0, gate.Z).Unit * (Config.HubRadius + 6)
		local mid = (gate + ring) / 2
		local len = (gate - ring).Magnitude
		terrain:FillBlock(CFrame.lookAt(Vector3.new(mid.X, -0.5, mid.Z), Vector3.new(ring.X, -0.5, ring.Z)), Vector3.new(10, 1.2, len + 4), M.Cobblestone)
		local dir = (ring - gate).Unit
		local side = dir:Cross(Vector3.yAxis)
		for d = 6, len - 4, 14 do
			for _, s in { -1, 1 } do
				torch(gate + dir * d + side * s * 7)
			end
		end
	end
end

---------------------------------------------------------------- public

-- plotCFrames: CFrame of each plot (local +Z faces the volcano)
function Landscape.build(parent: Instance, plotCFrames: { CFrame })
	Landscape.folder = Instance.new("Folder")
	Landscape.folder.Name = "Landscape"
	Landscape.folder.Parent = parent
	Landscape.decor = Instance.new("Folder")
	Landscape.decor.Name = "Decor"
	Landscape.decor.Parent = Landscape.folder
	plotFrames = plotCFrames

	materialColors()
	island()
	hills()
	-- flat basalt pads under each plot
	for _, cf in plotFrames do
		terrain:FillBlock(cf * CFrame.new(0, -3.1, 0), Vector3.new(108, 6, 108), M.Basalt)
		terrain:FillBlock(cf * CFrame.new(0, 3, 0), Vector3.new(104, 6, 104), M.Air)
	end
	local volcanoRefs = volcano()
	-- hub structures and lakes
	for _, a in { 30, 150, 270 } do
		block(polar(a, Config.HubRadius), 26)
	end
	local lakeAngles = { 90, 210, 330 }
	for _, a in lakeAngles do
		lavaRiver(a, Config.PlotRadius - 12)
		lavaLake(polar(a, Config.PlotRadius + 5), 24)
	end
	roads()
	-- landmarks between the plots on the other side of the hub buildings
	ruins(polar(30, Config.PlotRadius + 20))
	for i = 1, 7 do
		crystalCluster(polar(150 + rng:NextNumber(-10, 10), Config.PlotRadius + rng:NextNumber(-10, 40)), CRYSTAL_COLORS[(i % 4) + 1])
	end
	block(polar(150, Config.PlotRadius + 15), 30)
	for _ = 1, 8 do
		deadTree(polar(270 + rng:NextNumber(-9, 9), Config.PlotRadius + rng:NextNumber(-15, 45)))
	end
	block(polar(270, Config.PlotRadius + 15), 30)

	-- fill the rest of the island
	scatter(70, VOLCANO_R + 20, 340, 5, deadTree)
	scatter(45, VOLCANO_R + 20, 350, 4, boulder)
	scatter(25, VOLCANO_R + 30, 340, 6, crystalCluster)
	for _ = 1, 40 do
		local p = polar(rng:NextNumber(0, 360), rng:NextNumber(ISLAND_R - 20, ISLAND_R + 10), -1)
		palm(p)
	end
	return volcanoRefs
end

Landscape.polar = polar
return Landscape
