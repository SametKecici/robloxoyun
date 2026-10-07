-- Builds cute pet models out of parts. Used by the client (following pets,
-- hatch animation and inventory previews). The pet faces -Z.
local Config = require(script.Parent.Config)

local PetModels = {}

local rgb = Color3.fromRGB
local M = Enum.Material

local function newPart(model, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

local function darker(c: Color3, f: number): Color3
	return Color3.new(c.R * f, c.G * f, c.B * f)
end

function PetModels.build(petId: string): Model
	local def = Config.Pets[petId] or Config.Pets.lavaSlime
	local model = Instance.new("Model")
	model.Name = petId
	local c = def.color
	local shape = def.shape
	local body
	local eyeZ, eyeY, eyeX = -0.95, 0.25, 0.4

	if shape == "slime" then
		body = newPart(model, Vector3.new(2.2, 2.2, 2.2), CFrame.new(), c, M.Glass, Enum.PartType.Ball)
		body.Transparency = 0.1
		newPart(model, Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, -0.1, 0), rgb(255, 230, 120), M.Neon, Enum.PartType.Ball)
		eyeZ = -1.0
	elseif shape == "bat" or shape == "owl" or shape == "phoenix" then
		body = newPart(model, Vector3.new(1.9, 1.9, 1.9), CFrame.new(), c, M.SmoothPlastic, Enum.PartType.Ball)
		local wingColor = if shape == "phoenix" then rgb(255, 210, 60) else darker(c, 0.75)
		local wingMat = if shape == "phoenix" then M.Neon else M.SmoothPlastic
		for _, side in { -1, 1 } do
			newPart(model, Vector3.new(1.8, 0.15, 1.1), CFrame.new(side * 1.5, 0.3, 0.1) * CFrame.Angles(0, 0, side * math.rad(-25)), wingColor, wingMat)
		end
		if shape == "bat" then
			for _, side in { -1, 1 } do
				newPart(model, Vector3.new(0.35, 0.6, 0.2), CFrame.new(side * 0.5, 1.05, -0.1), darker(c, 0.7))
			end
		else
			newPart(model, Vector3.new(0.3, 0.3, 0.4), CFrame.new(0, 0, -1.0), rgb(255, 170, 40))
		end
		if shape == "phoenix" then
			newPart(model, Vector3.new(0.5, 0.15, 1.8), CFrame.new(0, 0.2, 1.4) * CFrame.Angles(math.rad(-20), 0, 0), rgb(255, 80, 20), M.Neon)
		end
	elseif shape == "fox" or shape == "wolf" then
		local s = if shape == "wolf" then 1.2 else 1
		body = newPart(model, Vector3.new(1.8, 1.6, 1.8) * s, CFrame.new(), c)
		for _, side in { -1, 1 } do
			newPart(model, Vector3.new(0.45, 0.7, 0.25) * s, CFrame.new(side * 0.55 * s, 1.1 * s, -0.3 * s), c)
		end
		newPart(model, Vector3.new(0.5, 0.5, 1.4) * s, CFrame.new(0, 0.1, 1.4 * s) * CFrame.Angles(math.rad(30), 0, 0), darker(c, 1.1))
		newPart(model, Vector3.new(0.8, 0.5, 0.4) * s, CFrame.new(0, -0.3 * s, -1.05 * s), rgb(250, 245, 240))
		eyeZ = -0.92 * s
		eyeY = 0.3 * s
	elseif shape == "golem" or shape == "yeti" then
		body = newPart(model, Vector3.new(2.3, 2.3, 2), CFrame.new(), c, if shape == "golem" then M.Slate else M.SmoothPlastic)
		for _, side in { -1, 1 } do
			newPart(model, Vector3.new(0.7, 1.5, 0.7), CFrame.new(side * 1.5, -0.2, 0), darker(c, 0.85))
		end
		if shape == "golem" then
			newPart(model, Vector3.new(2.32, 0.15, 2.02), CFrame.new(0, -0.3, 0), rgb(255, 120, 20), M.Neon)
			newPart(model, Vector3.new(0.15, 2.32, 2.02), CFrame.new(0.3, 0, 0), rgb(255, 120, 20), M.Neon)
		else
			for _, side in { -1, 1 } do
				newPart(model, Vector3.new(0.3, 0.8, 0.3), CFrame.new(side * 0.8, 1.4, 0) * CFrame.Angles(0, 0, side * math.rad(-30)), rgb(200, 180, 140))
			end
		end
		eyeZ = -1.02
	else -- dragon
		body = newPart(model, Vector3.new(1.9, 1.7, 2.2), CFrame.new(), c)
		for _, side in { -1, 1 } do
			newPart(model, Vector3.new(2, 0.15, 1.3), CFrame.new(side * 1.7, 0.6, 0.2) * CFrame.Angles(0, 0, side * math.rad(-30)), darker(c, 0.7))
			newPart(model, Vector3.new(0.25, 0.7, 0.25), CFrame.new(side * 0.5, 1.1, 0.3) * CFrame.Angles(math.rad(-20), 0, 0), rgb(240, 230, 200))
		end
		newPart(model, Vector3.new(0.5, 0.5, 1.6), CFrame.new(0, -0.2, 1.6) * CFrame.Angles(math.rad(20), 0, 0), c)
		newPart(model, Vector3.new(1.2, 0.3, 0.2), CFrame.new(0, -0.45, -1.1), rgb(255, 120, 30), M.Neon)
		eyeZ = -1.12
	end

	body.Name = "Body"
	model.PrimaryPart = body
	for _, side in { -1, 1 } do
		newPart(model, Vector3.new(0.55, 0.55, 0.55), CFrame.new(side * eyeX, eyeY, eyeZ), rgb(255, 255, 255), M.SmoothPlastic, Enum.PartType.Ball)
		newPart(model, Vector3.new(0.3, 0.3, 0.3), CFrame.new(side * eyeX, eyeY, eyeZ - 0.18), rgb(20, 20, 25), M.SmoothPlastic, Enum.PartType.Ball)
	end

	local rarity = Config.Rarities[def.rarity]
	if rarity and rarity.order >= 4 then
		local glow = Instance.new("PointLight")
		glow.Color = rarity.color
		glow.Range = 8
		glow.Brightness = 2
		glow.Parent = body
	end
	if def.rarity == "Mythic" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rarity.color
		sparkles.Parent = body
	end
	return model
end

return PetModels
