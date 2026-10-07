-- Background music (playlist + eruption track) with a mute button.
-- Track IDs live in Config.Music / Config.EruptionMusic.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("BloomShared"):WaitForChild("Config"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local T = Kit.Theme
local make = Kit.make
local _player = Players.LocalPlayer

local tracks = {}
-- the server searches the Creator Store audio library and shares the IDs
local started = os.clock()
while (Workspace:GetAttribute("MusicIds") == nil) and os.clock() - started < 20 do
	task.wait(0.5)
end
for id in string.gmatch(Workspace:GetAttribute("MusicIds") or "", "[^,]+") do
	table.insert(tracks, { id = tonumber(id), volume = 0.3 })
end

local music = make("Sound", { Name = "Music", Volume = 0, Looped = false }, SoundService)
local eruptionMusic = make("Sound", { Name = "EruptionMusic", Volume = 0, Looped = true }, SoundService)
if Config.EruptionMusic.id > 0 then
	eruptionMusic.SoundId = "rbxassetid://" .. Config.EruptionMusic.id
end

local muted = false
local index = math.random(1, math.max(#tracks, 1))

local function fade(sound: Sound, volume: number)
	TweenService:Create(sound, TweenInfo.new(1.5), { Volume = if muted then 0 else volume }):Play()
end

local function playNext()
	if #tracks == 0 then
		return
	end
	index = (index % #tracks) + 1
	local t = tracks[index]
	music.SoundId = "rbxassetid://" .. t.id
	music.Volume = 0
	music:Play()
	fade(music, t.volume or 0.35)
	-- skip tracks that this game is not allowed to play
	local trackIndex = index
	task.delay(6, function()
		if index == trackIndex and not music.IsLoaded and #tracks > 1 then
			playNext()
		end
	end)
end
music.Ended:Connect(playNext)
playNext()

local function onEruption()
	local erupting = Workspace:GetAttribute("EruptionState") == "erupting"
	if Config.EruptionMusic.id <= 0 then
		return
	end
	if erupting then
		eruptionMusic:Play()
		fade(eruptionMusic, Config.EruptionMusic.volume)
		fade(music, 0)
	else
		fade(eruptionMusic, 0)
		local t = tracks[index]
		if t then
			fade(music, t.volume or 0.35)
		end
	end
end
Workspace:GetAttributeChangedSignal("EruptionState"):Connect(onEruption)

-- mute button (top right)
local button = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.fromOffset(52, 52),
	BackgroundColor3 = T.bg,
	Text = "🔊",
	AutoLocalize = false,
	TextScaled = true,
}, Kit.Gui)
Kit.corner(button, 26)
Kit.stroke(button, T.lava, 3)
button.Activated:Connect(function()
	muted = not muted
	Kit.muted = muted
	button.Text = if muted then "🔇" else "🔊"
	local t = tracks[index]
	fade(music, if t then t.volume or 0.35 else 0)
	if Workspace:GetAttribute("EruptionState") == "erupting" then
		fade(eruptionMusic, Config.EruptionMusic.volume)
	end
	Kit.sfx("Click")
end)
