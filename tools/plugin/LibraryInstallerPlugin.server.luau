-- Library Installer plugin: one button that fills ServerStorage.BloomLibrary
-- with Creator Store models (scripts removed). Then save the place.
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BUILDINGS = {
	Fountain = { "fountain" },
	Market = { "market stall", "fruit stand" },
	SeedShop = { "seed shop", "garden shop", "shop stall" },
	PetShop = { "pet shop", "barn" },
	Windmill = { "windmill" },
	Lamp = { "street lamp", "lamp post" },
	Shed = { "garden shed", "small cabin" },
	Tree = { "oak tree", "tree" },
	Tree2 = { "pine tree", "birch tree" },
}

local function search(words)
	local ok, pages = pcall(function()
		return InsertService:GetFreeModelsAsync(words, 0)
	end)
	if not ok then
		ok, pages = pcall(function()
			return (InsertService :: any):GetFreeModels(words, 0)
		end)
	end
	if not ok or type(pages) ~= "table" or not pages[1] then
		warn("[Installer] SEARCH FAILED for", words, pages)
		return {}
	end
	local ids = {}
	for _, r in pages[1].Results or {} do
		table.insert(ids, r.AssetId)
	end
	print("[Installer] search", words, "->", #ids, "results")
	return ids
end

local function insert(id)
	local ok, objects = pcall(function()
		return game:GetObjects("rbxassetid://" .. id)
	end)
	if not ok or not objects or not objects[1] then
		warn("[Installer]   could not insert", id, objects)
		return nil
	end
	local model = Instance.new("Model")
	for _, o in objects do
		o.Parent = model
	end
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("PackageLink") then
			d:Destroy()
		end
	end
	local parts = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	if parts == 0 or parts > 3000 then
		warn("[Installer]   skipped", id, "parts:", parts)
		model:Destroy()
		return nil
	end
	return model
end

local function install()
	local folder = ServerStorage:FindFirstChild("BloomLibrary") or Instance.new("Folder")
	folder.Name = "BloomLibrary"
	folder.Parent = ServerStorage
	local jobs = {}
	for key, words in BUILDINGS do
		jobs[key] = words
	end
	local Config = require(ReplicatedStorage:WaitForChild("BloomShared"):WaitForChild("Config"))
	for _, seed in Config.Seeds do
		jobs["Plant_" .. seed.id] = seed.search
	end
	local done, failed = 0, {}
	for key, searches in jobs do
		if not folder:FindFirstChild(key) then
			local model
			for _, words in searches do
				for i, id in search(words) do
					if i > 10 then
						break
					end
					model = insert(id)
					if model then
						break
					end
				end
				if model then
					break
				end
			end
			if model then
				model.Name = key
				model.Parent = folder
				done += 1
				print("[Installer] added", key)
			else
				table.insert(failed, key)
			end
		end
	end
	print(("[Installer] finished: %d models added. Failed: %s. Now press Ctrl+S to save the place."):format(done, table.concat(failed, ", ")))
end


local toolbar = plugin:CreateToolbar("Bloom Valley")
local button = toolbar:CreateButton("Install Library", "Download Creator Store models for the game", "rbxassetid://4458901886")
button.ClickableWhenViewportHidden = true
button.Click:Connect(function()
	print("[Installer] starting, please wait...")
	local ok, err = pcall(install)
	if not ok then
		warn("[Installer] error:", err)
	end
	button:SetActive(false)
end)
