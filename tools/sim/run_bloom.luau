local sim = require("./sim")
local game = sim.game
local roblox = require("@lune/roblox")
sim.runScript(game:GetService("ServerScriptService").BloomServer.Main, false)
sim.step(2)
local player = sim.player
table.insert(sim.playerList, player)
sim.unwrap(player).Parent = game:GetService("Players")
local char = roblox.Instance.new("Model"); char.Name = "Tester"
local root = roblox.Instance.new("Part"); root.Name = "HumanoidRootPart"; root.CFrame = roblox.CFrame.new(0,5,0); root.Parent = char
local hum = roblox.Instance.new("Humanoid"); hum.Parent = char
char.PrimaryPart = root; char.WorldPivot = roblox.CFrame.new(); char.Parent = game:GetService("Workspace")
sim.ext(sim.unwrap(player)).fields.Character = sim.wrap(char)
sim.Players.PlayerAdded:Fire(player)
sim.step(30)
local client = game:GetService("StarterPlayer").StarterPlayerScripts.BloomClient
for _, n in { "HUD", "Pets", "Guide", "Seeds", "Music" } do sim.runScript(client[n], true) end
sim.step(3)
local function a(k) return player:GetAttribute(k) end
print("start cash", a("Cash"), "seeds", a("SeedsJson"), "quest", a("QuestTitle"))
local R = sim.wrap(game:GetService("ReplicatedStorage")).BloomRemotes.Request
local plot = sim.wrap(game:GetService("Workspace").Plots.Plot1)
local function clickBed(i) for _, c in plot["Bed"..i]:GetChildren() do if c.ClassName == "ClickDetector" then c.MouseClick:Fire(player) end end; sim.step(0.3) end
local market = nil
for _, d in sim.wrap(game:GetService("Workspace").Village):GetDescendants() do if d.ClassName == "ProximityPrompt" and d.ActionText == "Sell All" then market = d end end
for round = 1, 60 do
	for i = 1, 12 do clickBed(i) end -- plant / harvest
	market.Triggered:Fire(player)
	local stock = game:GetService("HttpService") and nil
	for _, id in { "carrot", "carrot", "strawberry", "corn", "tomato" } do R:FireServer("buySeed", id) end
	R:FireServer("bed")
	sim.step(20)
	if round % 10 == 0 then print("round", round, "cash", math.floor(a("Cash")), "beds", a("Beds"), "quest", a("QuestTitle"), a("QuestProgress"), a("QuestGoal"), "weather", game:GetService("Workspace"):GetAttribute("WeatherId")) end
end
for _, d in sim.wrap(game:GetService("Workspace").Village):GetDescendants() do if d.ClassName == "ProximityPrompt" and d.ActionText == "Buy Egg" then d.Triggered:Fire(player) end end
sim.step(3)
print("pets", a("PetsJson"))
R:FireServer("daily"); R:FireServer("backpack"); R:FireServer("sell")
sim.step(3)
print("ERRORS:", sim.errors())
