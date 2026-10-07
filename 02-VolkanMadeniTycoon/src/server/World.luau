-- Builds the island: lighting, the volcano, the hub (Egg Altar, Descent Portal,
-- Blacksmith) and the six empty plots arranged in a ring.
local Lighting = game:GetService("Lighting")
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("VolcanoShared"):WaitForChild("Config"))
local Blueprints = require(script.Parent.Blueprints)

local World = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local P = Blueprints.part

local function polar(angleDeg: number, radius: number, y: number?): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.sin(a) * radius, y or 0, math.cos(a) * radius)
end
World.polar = polar

-- CFrame at a ring position whose +Z points at the volcano.
local function facingVolcano(angleDeg: number, radius: number): CFrame
	local p = polar(angleDeg, radius)
	return CFrame.lookAt(p, p * 2)
end

local function setupLighting()
	Lighting.ClockTime = 17.6
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = rgb(120, 90, 80)
	Lighting.Ambient = rgb(40, 30, 30)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.35
	atmosphere.Haze = 2
	atmosphere.Glare = 0.4
	atmosphere.Color = rgb(255, 150, 100)
	atmosphere.Decay = rgb(120, 50, 40)
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.8
	bloom.Size = 32
	bloom.Threshold = 1.4
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.2
	cc.Contrast = 0.08
	cc.TintColor = rgb(255, 240, 230)
	cc.Parent = Lighting
end

local function buildVolcano(ctx)
	local layers = 10
	for i = 0, layers - 1 do
		local d = 150 - i * 13
		local shade = 45 + i * 3
		Blueprints.cylinder(ctx, d, 11, Vector3.new(0, i * 11 + 5.5, 0), rgb(shade, shade - 8, shade - 10), M.Basalt)
	end
	local topY = layers * 11
	local crater = Blueprints.cylinder(ctx, 26, 1, Vector3.new(0, topY + 0.2, 0), rgb(255, 110, 30), M.Neon)
	crater.Name = "Crater"
	Blueprints.light(crater, rgb(255, 110, 30), 60, 5)
	local fireEmitter = Instance.new("ParticleEmitter")
	fireEmitter.Name = "Lava"
	fireEmitter.Color = ColorSequence.new(rgb(255, 220, 80), rgb(255, 60, 20))
	fireEmitter.LightEmission = 1
	fireEmitter.Size = NumberSequence.new(3, 0.5)
	fireEmitter.Lifetime = NumberRange.new(1.5, 2.5)
	fireEmitter.Speed = NumberRange.new(20, 30)
	fireEmitter.SpreadAngle = Vector2.new(20, 20)
	fireEmitter.Acceleration = Vector3.new(0, -25, 0)
	fireEmitter.Rate = 8
	fireEmitter.EmissionDirection = Enum.NormalId.Right -- cylinder is rotated: +X local points up
	fireEmitter.Parent = crater
	local smoke = Blueprints.smoke(crater, 6)
	smoke.EmissionDirection = Enum.NormalId.Right
	smoke.Size = NumberSequence.new(8, 20)
	smoke.Speed = NumberRange.new(10, 14)
	smoke.Lifetime = NumberRange.new(6, 9)
	-- lava rivers down the slopes
	for angle = 20, 340, 80 do
		local bottom = polar(angle, 76, 0)
		local top = polar(angle, 12, topY)
		local mid = (bottom + top) / 2
		local len = (top - bottom).Magnitude
		local flow = P(ctx, Vector3.new(4, 1, len), CFrame.lookAt(mid, top) * CFrame.new(0, 0.8, 0), rgb(255, 100, 25), M.Neon, { CanCollide = false })
		Blueprints.light(flow, rgb(255, 100, 25), 24, 1)
	end
	return { crater = crater, lava = fireEmitter, smoke = smoke, top = topY }
end

local function ringPath(ctx, radius: number, width: number)
	local segments = 36
	for i = 0, segments - 1 do
		local a = i / segments * 360
		local p = polar(a, radius, 0.03)
		local len = 2 * math.pi * radius / segments + 0.6
		P(ctx, Vector3.new(len, 0.1, width), CFrame.lookAt(p, Vector3.new(0, 0.03, 0)), rgb(85, 80, 78), M.Cobblestone)
	end
end

local function eggAltar(ctx, angle: number)
	local cf = facingVolcano(angle, 102) * CFrame.Angles(0, math.pi, 0) -- faces away from the volcano
	local sub = { cf = cf, folder = ctx.folder }
	Blueprints.cylinder(sub, 30, 1, Vector3.new(0, 0.5, 0), rgb(60, 50, 55), M.Marble)
	Blueprints.cylinder(sub, 30.6, 0.3, Vector3.new(0, 0.2, 0), rgb(200, 90, 255), M.Neon)
	local back = P(sub, Vector3.new(28, 12, 2), Vector3.new(0, 7, -9), rgb(45, 35, 50), M.Slate)
	Blueprints.sign(P(sub, Vector3.new(20, 3.5, 0.3), Vector3.new(0, 10.5, -7.9), rgb(25, 20, 30), M.Metal), Enum.NormalId.Back, "EGG ALTAR", rgb(255, 200, 60))
	_ = back
	local eggs = {}
	for i, egg in Config.Eggs do
		local x = (i - 2) * 8
		Blueprints.cylinder(sub, 5, 3, Vector3.new(x, 2.5, 0), rgb(40, 35, 45), M.Marble)
		local ring = Blueprints.cylinder(sub, 5.4, 0.3, Vector3.new(x, 4, 0), egg.color, M.Neon)
		Blueprints.light(ring, egg.color, 12, 2)
		local e = P(sub, Vector3.new(3.4, 4.4, 3.4), Vector3.new(x, 6.3, 0), egg.color, M.SmoothPlastic)
		e.Name = "Egg_" .. egg.id
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = e
		local bb = Blueprints.billboard(e, UDim2.fromOffset(170, 66), Vector3.new(0, 4.2, 0), 60)
		Blueprints.textLabel(bb, egg.name, rgb(255, 255, 255), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.55))
		local price = Blueprints.textLabel(bb, "💎 " .. egg.price, rgb(120, 230, 255), UDim2.fromScale(0, 0.55), UDim2.fromScale(1, 0.45))
		price.AutoLocalize = false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Hatch"
		prompt.ObjectText = egg.name
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = e
		eggs[egg.id] = { part = e, prompt = prompt }
	end
	local anchor = P(sub, Vector3.new(1, 1, 1), Vector3.new(0, 1, 6), rgb(0, 0, 0), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	anchor.Name = "EggAltarAnchor"
	return eggs, anchor
end

local function portal(ctx, angle: number)
	local cf = facingVolcano(angle, 102) * CFrame.Angles(0, math.pi, 0)
	local sub = { cf = cf, folder = ctx.folder }
	Blueprints.cylinder(sub, 22, 1, Vector3.new(0, 0.5, 0), rgb(40, 30, 45), M.Slate)
	local pieces = 20
	local radius = 8
	for i = 0, pieces - 1 do
		local a = i / pieces * math.pi * 2
		local pos = Vector3.new(math.cos(a) * radius, 10 + math.sin(a) * radius, 0)
		P(sub, Vector3.new(2.8, 2.8, 2), CFrame.new(pos) * CFrame.Angles(0, 0, a), rgb(50, 40, 60), M.Slate)
	end
	local disc = P(sub, Vector3.new(0.5, 15, 15), CFrame.new(0, 10, 0) * CFrame.Angles(0, math.pi / 2, 0), rgb(180, 70, 255), M.Neon, { Transparency = 0.25, CanCollide = false })
	disc.Shape = Enum.PartType.Cylinder
	Blueprints.light(disc, rgb(180, 70, 255), 30, 3)
	local swirl = Instance.new("ParticleEmitter")
	swirl.Color = ColorSequence.new(rgb(255, 120, 255), rgb(90, 40, 200))
	swirl.LightEmission = 1
	swirl.Size = NumberSequence.new(1.2, 0)
	swirl.Lifetime = NumberRange.new(1, 2)
	swirl.Speed = NumberRange.new(2, 4)
	swirl.Rate = 40
	swirl.RotSpeed = NumberRange.new(90, 180)
	swirl.Parent = disc
	Blueprints.sign(P(sub, Vector3.new(16, 3, 0.3), Vector3.new(0, 21, 0), rgb(25, 20, 30), M.Metal), Enum.NormalId.Back, "DESCENT PORTAL", rgb(220, 150, 255))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Descend"
	prompt.ObjectText = "Descent Portal"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	local base = P(sub, Vector3.new(4, 1, 4), Vector3.new(0, 1.5, 3), rgb(0, 0, 0), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	base.Name = "PortalAnchor"
	prompt.Parent = base
	return prompt, base
end

local function blacksmith(ctx, angle: number)
	local cf = facingVolcano(angle, 102) * CFrame.Angles(0, math.pi, 0)
	local sub = { cf = cf, folder = ctx.folder }
	P(sub, Vector3.new(20, 1, 14), Vector3.new(0, 0.5, 0), rgb(70, 60, 55), M.Cobblestone)
	for _, x in { -9, 9 } do
		for _, z in { -6, 6 } do
			P(sub, Vector3.new(1.2, 10, 1.2), Vector3.new(x, 5.5, z), rgb(90, 60, 40), M.Wood)
		end
	end
	P(sub, Vector3.new(22, 1, 16), CFrame.new(0, 11, 0) * CFrame.Angles(math.rad(8), 0, 0), rgb(120, 50, 40), M.Slate)
	local forge = P(sub, Vector3.new(6, 4, 4), Vector3.new(-5, 3, -4), rgb(60, 55, 55), M.Brick)
	local coals = P(sub, Vector3.new(4, 0.4, 2.5), Vector3.new(-5, 5.2, -4), rgb(255, 100, 20), M.Neon)
	Blueprints.fire(coals, 3)
	Blueprints.light(coals, rgb(255, 120, 40), 16, 2)
	_ = forge
	-- anvil
	P(sub, Vector3.new(2, 2, 1.5), Vector3.new(3, 2, 0), rgb(50, 50, 55), M.Metal)
	P(sub, Vector3.new(4, 1, 2), Vector3.new(3, 3.5, 0), rgb(70, 70, 80), M.Metal)
	Blueprints.sign(P(sub, Vector3.new(14, 2.6, 0.3), Vector3.new(0, 9, 7), rgb(25, 20, 20), M.Wood), Enum.NormalId.Back, "BLACKSMITH", rgb(255, 200, 120))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Upgrade Pickaxe"
	prompt.ObjectText = "Blacksmith"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	local anchor = P(sub, Vector3.new(2, 2, 2), Vector3.new(3, 3, 3), rgb(0, 0, 0), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	anchor.Name = "BlacksmithAnchor"
	prompt.Parent = anchor
	return prompt, anchor
end

local function loadLibraryModels(folder)
	for _, entry in Config.LibraryModels do
		if entry.id and entry.id > 0 then
			task.spawn(function()
				local ok, model = pcall(function()
					return AssetService:LoadAssetAsync(entry.id)
				end)
				if not ok or not model then
					warn("[Volcano] Could not load library model", entry.id, "- enable 'Allow Loading Third Party Assets' in Game Settings > Security.", model)
					return
				end
				local target = model
				if model:IsA("Model") then
					local only = model:GetChildren()
					if #only == 1 and only[1]:IsA("Model") then
						target = only[1]
					end
					if entry.scale and entry.scale ~= 1 then
						target:ScaleTo(entry.scale)
					end
					local size = target:GetExtentsSize()
					target:PivotTo(CFrame.new(polar(entry.angle, entry.radius, size.Y / 2)))
				end
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
					end
				end
				model.Parent = folder
			end)
		end
	end
end

function World.build()
	setupLighting()
	local map = Instance.new("Folder")
	map.Name = "Island"
	map.Parent = workspace
	local ctx = { cf = CFrame.new(), folder = map }

	Blueprints.cylinder(ctx, 640, 2, Vector3.new(0, -1.5, 0), rgb(50, 42, 40), M.Basalt)
	ringPath(ctx, 102, 12)
	for _, a in { 90, 210, 330 } do
		local pool = Blueprints.cylinder(ctx, 26, 0.3, polar(a, 145, -0.35), rgb(255, 100, 25), M.Neon)
		Blueprints.light(pool, rgb(255, 100, 25), 30, 2)
	end
	local volcano = buildVolcano(ctx)

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(polar(0, 102, 0.5))
	spawn.Material = M.Neon
	spawn.Color = rgb(255, 150, 40)
	spawn.Neutral = true
	spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = map

	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = workspace
	local hubCtx = { cf = CFrame.new(), folder = hub }
	local eggs, eggAnchor = eggAltar(hubCtx, 30)
	local portalPrompt, portalAnchor = portal(hubCtx, 150)
	local smithPrompt, smithAnchor = blacksmith(hubCtx, 270)

	local library = Instance.new("Folder")
	library.Name = "LibraryModels"
	library.Parent = workspace
	loadLibraryModels(library)

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace
	local plots = {}
	for index = 1, 6 do
		local angle = (index - 1) * 60
		local cf = facingVolcano(angle, Config.PlotRadius)
		local model = Instance.new("Model")
		model.Name = "Plot" .. index
		model.Parent = plotsFolder
		local base = Instance.new("Model")
		base.Name = "Base"
		base.Parent = model
		local depth = Config.Depths[1]
		local refs = Blueprints.buildBase({ cf = cf, folder = base, depth = depth })
		local function folder(name)
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = model
			return f
		end
		plots[index] = {
			index = index,
			cf = cf,
			model = model,
			base = base,
			itemsFolder = folder("Items"),
			buttonsFolder = folder("Buttons"),
			oresFolder = folder("Ores"),
			rocksFolder = folder("Rocks"),
			refs = refs,
			owner = nil,
			vault = 0,
			timers = {},
			ores = {},
			buttons = {},
			rocks = {},
		}
	end

	return {
		plots = plots,
		volcano = volcano,
		eggs = eggs,
		eggAnchor = eggAnchor,
		portalPrompt = portalPrompt,
		portalAnchor = portalAnchor,
		smithPrompt = smithPrompt,
		smithAnchor = smithAnchor,
	}
end

return World
