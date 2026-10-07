--[[
	Library: uses the Roblox Creator Store while the game is running.

	Models: InsertService:GetFreeModelsAsync(search) finds free models and
	AssetService:LoadAssetAsync(id) loads them. Roblox disables every script in
	models loaded this way, and this module also deletes any script it finds,
	so library models are always safe. Requires Game Settings > Security >
	"Allow Loading Third Party Assets".

	Music: AssetService:SearchAudioAsync() finds music tracks.

	Every function returns nil when nothing could be loaded, so callers always
	have a hand-built fallback.
]]
local InsertService = game:GetService("InsertService")
local AssetService = game:GetService("AssetService")

local Library = {}

local cache = {} -- key -> Model template | false
local loading = {} -- key -> true while a search runs

local function searchModels(words: string): { number }
	local ok, pages = pcall(function()
		return InsertService:GetFreeModelsAsync(words, 0)
	end)
	if not ok or type(pages) ~= "table" or not pages[1] then
		return {}
	end
	local ids = {}
	for _, r in pages[1].Results or {} do
		if r.AssetId then
			table.insert(ids, r.AssetId)
		end
	end
	return ids
end

local function loadModel(id: number): Model?
	local ok, loaded = pcall(function()
		return AssetService:LoadAssetAsync(id)
	end)
	if not ok or not loaded then
		return nil
	end
	-- remove anything that could run code
	for _, d in loaded:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("PackageLink") then
			d:Destroy()
		end
	end
	local model = loaded
	local children = loaded:GetChildren()
	if #children == 1 and children[1]:IsA("Model") then
		model = children[1]
		model.Parent = nil
	end
	if not model:IsA("Model") then
		local wrapper = Instance.new("Model")
		for _, c in children do
			c.Parent = wrapper
		end
		model = wrapper
	end
	return model
end

local function countParts(model: Instance): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- Scales a model so its height is `height` studs and moves its pivot to the
-- bottom-centre of its bounding box.
local function normalize(model: Model, height: number, maxWidth: number?)
	local _, size = model:GetBoundingBox()
	if size.Y < 0.05 then
		return false
	end
	local s = height / size.Y
	if maxWidth then
		local w = math.max(size.X, size.Z)
		if w * s > maxWidth then
			s = maxWidth / w
		end
	end
	model:ScaleTo(model:GetScale() * s)
	local cf, newSize = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, newSize.Y / 2, 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return true
end

--[[
	Library.model(key, searches, opts) -> Model template (clone it before use) or nil.
	opts: height, maxWidth, maxParts (default 400), collide (default false)
]]
function Library.model(key: string, searches: { string }, opts)
	opts = opts or {}
	while loading[key] do
		task.wait(0.2)
	end
	if cache[key] ~= nil then
		return cache[key] or nil
	end
	loading[key] = true
	local result = nil
	-- 1) models installed in Studio with ServerStorage.LibraryInstaller
	local installed = game:GetService("ServerStorage"):FindFirstChild("BloomLibrary")
	local saved = installed and installed:FindFirstChild(key)
	if saved then
		local model = saved:Clone()
		if not model:IsA("Model") then
			local wrapper = Instance.new("Model")
			model.Parent = wrapper
			model = wrapper
		end
		if normalize(model, opts.height or 5, opts.maxWidth) then
			result = model
		end
	end
	-- 2) search the Creator Store while the game runs
	for _, words in (if result then {} else searches) do
		for i, id in searchModels(words) do
			if i > 6 then
				break
			end
			local model = loadModel(id)
			if model then
				local parts = countParts(model)
				if parts >= 1 and parts <= (opts.maxParts or 3000) and normalize(model, opts.height or 5, opts.maxWidth) then
					if not opts.collide then
						for _, d in model:GetDescendants() do
							if d:IsA("BasePart") then
								d.CanCollide = false
								d.CanTouch = false
							end
						end
					end
					model.Name = key
					result = model
					break
				end
				model:Destroy()
			end
		end
		if result then
			break
		end
	end
	cache[key] = result or false
	loading[key] = nil
	if result then
		print("[Library] loaded", key)
	else
		warn("[Library] no model for", key, "- using the built-in version. Run require(game.ServerStorage.LibraryInstaller)() in the Command Bar.")
	end
	return result
end

-- Places a clone of a library model at `cf` (bottom-centre) or calls fallback(cf).
function Library.place(key: string, searches: { string }, opts, cf: CFrame, parent: Instance, fallback)
	local template = Library.model(key, searches, opts)
	if template then
		local m = template:Clone()
		m:PivotTo(cf)
		m.Parent = parent
		return m, true
	end
	if fallback then
		return fallback(cf, parent), false
	end
	return nil, false
end

-- Finds music track IDs for the given search words.
function Library.music(searches: { string }, maxTracks: number): { number }
	local ids = {}
	for _, words in searches do
		local ok, pages = pcall(function()
			local params = Instance.new("AudioSearchParams")
			params.SearchKeyword = words
			pcall(function()
				params.MinDuration = 60
			end)
			return AssetService:SearchAudioAsync(params)
		end)
		if ok and pages then
			local okPage, page = pcall(function()
				return pages:GetCurrentPage()
			end)
			if okPage then
				for _, item in page do
					local isMusic = item.AudioType == nil or tostring(item.AudioType):find("Music") ~= nil
					if item.Id and isMusic then
						table.insert(ids, item.Id)
					end
					if #ids >= maxTracks then
						return ids
					end
				end
			end
		end
	end
	return ids
end

return Library
