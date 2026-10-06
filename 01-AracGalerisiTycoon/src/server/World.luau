-- Builds the map (lighting, ground, road, lobby) and the six empty plots.
local Lighting = game:GetService("Lighting")
local Blueprints = require(script.Parent.Blueprints)

local World = {}

local rgb = Color3.fromRGB

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.OutdoorAmbient = rgb(140, 140, 150)
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.25
	atmosphere.Haze = 1
	atmosphere.Color = rgb(200, 220, 255)
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Contrast = 0.05
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.05
	rays.Parent = Lighting
end

local function buildMap(folder)
	local ctx = { cf = CFrame.new(), folder = folder }
	local P = Blueprints.part
	P(ctx, Vector3.new(800, 2, 600), Vector3.new(0, -1.5, 0), rgb(80, 160, 75), Enum.Material.Grass)
	P(ctx, Vector3.new(400, 1, 50), Vector3.new(0, -0.48, 0), rgb(45, 45, 50), Enum.Material.Asphalt)
	for x = -190, 190, 12 do
		P(ctx, Vector3.new(6, 0.05, 0.6), Vector3.new(x, 0.03, 0), rgb(255, 255, 255), Enum.Material.SmoothPlastic)
	end
	for _, z in { -24, 24 } do
		P(ctx, Vector3.new(400, 0.4, 2), Vector3.new(0, 0.2, z), rgb(200, 200, 205), Enum.Material.Concrete)
	end
	-- lobby spawn with welcome sign
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, 0.5, 0)
	spawn.Color = rgb(255, 200, 40)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Neutral = true
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = folder
	local post = P(ctx, Vector3.new(30, 7, 1), Vector3.new(0, 14, 0), rgb(20, 20, 25), Enum.Material.Metal)
	Blueprints.sign(post, Enum.NormalId.Front, "DREAM CAR DEALERSHIP TYCOON", rgb(255, 200, 40))
	Blueprints.sign(post, Enum.NormalId.Back, "DREAM CAR DEALERSHIP TYCOON", rgb(255, 200, 40))
	for _, x in { -14, 14 } do
		P(ctx, Vector3.new(1, 10.5, 1), Vector3.new(x, 5.25, 0), rgb(20, 20, 25), Enum.Material.Metal)
	end
end

-- Returns a list of plot tables used by the server.
function World.build()
	setupLighting()
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	buildMap(map)

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace

	local frames = {}
	for _, x in { -110, 0, 110 } do
		table.insert(frames, CFrame.new(x, 0, -75)) -- faces +Z (the road)
		table.insert(frames, CFrame.new(x, 0, 75) * CFrame.Angles(0, math.pi, 0))
	end

	local plots = {}
	for index, cf in frames do
		local model = Instance.new("Model")
		model.Name = "Plot" .. index
		model.Parent = plotsFolder
		local base = Instance.new("Model")
		base.Name = "Base"
		base.Parent = model
		local refs = Blueprints.buildBase({ cf = cf, folder = base })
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
			itemsFolder = folder("Items"),
			buttonsFolder = folder("Buttons"),
			carsFolder = folder("Cars"),
			refs = refs,
			owner = nil,
			register = 0,
			timers = {},
			cars = {},
			spinners = {},
			buttons = {},
		}
	end
	return plots
end

return World
