-- Thin DataStore wrapper with retries. If loading fails, saving is disabled for
-- that player so a temporary outage never wipes progress.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("VolcanoShared"):WaitForChild("Config"))

local Data = {}

local okStore, store = pcall(function()
	return DataStoreService:GetDataStore(Config.DataStoreName)
end)
if not okStore then
	warn("[Tycoon] DataStore unavailable (publish the game and enable Studio API access). Progress will not save.")
	store = nil
end

local function retry(fn)
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn("[Tycoon] DataStore attempt", attempt, "failed:", result)
		task.wait(attempt)
	end
	return false, nil
end

function Data.load(userId: number)
	if not store then
		return false, nil
	end
	return retry(function()
		return store:GetAsync("u_" .. userId)
	end)
end

function Data.save(userId: number, data)
	if not store then
		return false
	end
	local ok = retry(function()
		store:SetAsync("u_" .. userId, data)
	end)
	return ok
end

return Data
