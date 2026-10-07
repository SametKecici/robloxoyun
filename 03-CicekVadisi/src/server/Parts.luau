-- Small helpers for building things out of parts (used for fallbacks and details).
local Parts = {}
local M = Enum.Material
local rgb = Color3.fromRGB
_ = M
_ = rgb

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
Parts.part = part

-- Vertical cylinder (Roblox cylinders run along X, so rotate them upright).
local function cylinder(ctx, diameter: number, height: number, pos: Vector3, color, material, extra)
	local p = part(ctx, Vector3.new(height, diameter, diameter), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, material, extra)
	p.Shape = Enum.PartType.Cylinder
	return p
end
Parts.cylinder = cylinder


function Parts.sign(p: BasePart, face: Enum.NormalId, text: string, textColor: Color3)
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
local sign = Parts.sign
_ = sign

function Parts.billboard(adornee: Instance, size: UDim2, offset: Vector3, maxDistance: number)
	local bb = Instance.new("BillboardGui")
	bb.Size = size
	bb.StudsOffset = offset
	bb.MaxDistance = maxDistance
	bb.LightInfluence = 0
	bb.Parent = adornee
	return bb
end

function Parts.textLabel(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2)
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
Parts.light = light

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
Parts.fire = fire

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
Parts.smoke = smoke


return Parts
