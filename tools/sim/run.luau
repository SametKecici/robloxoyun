local sim = require("./sim")
local game = sim.game
local roblox = require("@lune/roblox")
local srv = game:GetService("ServerScriptService").VolcanoServer
sim.runScript(srv.Main, false)
sim.step(1)
local player = sim.player
table.insert(sim.playerList, player)
sim.unwrap(player).Parent = game:GetService("Players")
-- character
local char = roblox.Instance.new("Model"); char.Name = "Tester"
local root = roblox.Instance.new("Part"); root.Name = "HumanoidRootPart"; root.CFrame = roblox.CFrame.new(0,5,0); root.Parent = char
local head = roblox.Instance.new("Part"); head.Name = "Head"; head.Parent = char
local hum = roblox.Instance.new("Humanoid"); hum.Parent = char
char.PrimaryPart = root
char.WorldPivot = roblox.CFrame.new()
char.Parent = game:GetService("Workspace")
local charP = sim.wrap(char)
sim.ext(sim.unwrap(player)).fields.Character = charP
sim.Players.PlayerAdded:Fire(player)
sim.step(2)
local client = game:GetService("StarterPlayer").StarterPlayerScripts.VolcanoClient
for _, name in { "HUD", "Pets", "Guide", "Build", "Music" } do sim.runScript(client[name], true) end
sim.step(2)
local function attr(k) return player:GetAttribute(k) end
print("cash", attr("Cash"), "quest", attr("QuestTitle"), "intro", attr("IntroSeen"))
local plot = sim.wrap(game:GetService("Workspace").Plots.Plot1)
local function touch(part) part.Touched:Fire(sim.wrap(root)) end
local function buyAll()
	for id in string.gmatch(player:GetAttribute("Unlocked") or "", "[^,]+") do
		sim.wrap(game:GetService("ReplicatedStorage")).VolcanoRemotes.Request:FireServer("buy", id); sim.step(0.4)
	end
end
local remote = sim.wrap(game:GetService("ReplicatedStorage")).VolcanoRemotes
remote.Request:FireServer("introDone")
local t0 = 0
for round = 1, 400 do
	if attr("OwnedCount") == 20 and attr("Cash") >= attr("RebirthPrice") then print("READY at round", round, "min", round*0.4) break end
	if round % 15 == 0 then print("min", round*0.4, "owned", attr("OwnedCount"), "cash", math.floor(attr("Cash")), "inc", math.floor(attr("IncomePerSec"))) end
	buyAll()
	touch(plot.Base.CollectPad)
	for _, r in plot.Rocks:GetChildren() do for i = 1, 6 do for _, c in r.Rock:GetChildren() do if c.ClassName == "ClickDetector" then c.MouseClick:Fire(player) end end; sim.step(0.2) end end
	sim.step(15)
end
local rk = plot.Rocks:GetChildren()[1]; print("rock children", #rk.Rock:GetChildren(), rk.Rock:GetChildren()[1] and rk.Rock:GetChildren()[1].ClassName)
print("after build: cash", attr("Cash"), "owned", attr("OwnedCount"), "gems", attr("Gems"), "income", attr("IncomePerSec"), "quest", attr("QuestTitle"), attr("QuestProgress"), attr("QuestGoal"))
local hub = sim.wrap(game:GetService("Workspace").Hub)
for _, d in hub:GetDescendants() do if d.ClassName == "ProximityPrompt" then d.Triggered:Fire(player) end end
sim.step(3)
print("pets", attr("PetsJson"), "equipped", attr("Equipped"))
remote.Request:FireServer("equipBest"); remote.Request:FireServer("pickaxe"); remote.Request:FireServer("daily")
sim.step(400)
print("eruption", "cash", attr("Cash"), "gems", attr("Gems"))
remote.Request:FireServer("rebirth")
sim.step(2)
print("rebirths", attr("Rebirths"), "shards", attr("Shards"), "depth", attr("Depth"), "owned", attr("OwnedCount"))
remote.Request:FireServer("shard", "RichVeins")
sim.step(2)
print("ERRORS:", sim.errors())
