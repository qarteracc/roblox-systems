--!strict
-- Loads and saves each player's coins and pets.
-- A save is locked to one server at a time, so nobody can copy coins or pets by switching servers fast.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LOCK_TIME = 90 -- if a server crashes, its locks run out after this many seconds
local SAVE_EVERY = 30 -- each save also renews the lock, so keep this well under LOCK_TIME
local STORE_NAME = if RunService:IsStudio() then "PetShopTest" else "PetShop" -- testing never touches real saves

export type Data = { Coins: number, Pets: { [string]: boolean }, Equipped: string? }

local PlayerData = {}

local sessions: { [Player]: { Data: Data, LockId: string } } = {}
local savesRunning = 0

-- Changes a player's save. `change` gets the old save and returns the new one, or nil to leave it alone.
local function update(player: Player, change: (any) -> any): boolean
	local worked, problem = pcall(function()
		DataStoreService:GetDataStore(STORE_NAME):UpdateAsync(`User_{player.UserId}`, function(old)
			return change(old), { player.UserId }
		end)
	end)
	if not worked then
		warn(`Save problem for {player.Name}: {problem}`)
	end
	return worked
end

function PlayerData.get(player: Player): Data?
	local session = sessions[player]
	return if session then session.Data else nil
end

function PlayerData.load(player: Player): Data?
	local lockId = HttpService:GenerateGUID(false)
	local saved: any = nil

	for attempt = 1, 6 do
		local worked = update(player, function(old)
			saved = old or {}
			if saved.LockId and saved.LockId ~= lockId and os.time() < saved.LockedUntil then
				saved = nil -- another server is still using it
				return nil
			end
			saved.LockId = lockId
			saved.LockedUntil = os.time() + LOCK_TIME
			return saved
		end)
		if worked and saved then
			break
		end
		saved = nil
		task.wait(attempt)
	end

	-- Never start from zero after a failed load, or the next save would erase everything.
	if not saved then
		player:Kick("Your save didn't load. Nothing was lost, please join again.")
		return nil
	end

	local data = { Coins = saved.Coins or 0, Pets = saved.Pets or {}, Equipped = saved.Equipped }
	sessions[player] = { Data = data, LockId = lockId }
	if not player:IsDescendantOf(Players) then
		PlayerData.leave(player) -- they left while it was loading
	end
	return data
end

local function save(player: Player, session: { Data: Data, LockId: string }, unlock: boolean): boolean
	local stillOurs = true
	local worked = update(player, function(old)
		stillOurs = old ~= nil and old.LockId == session.LockId
		if not stillOurs then
			return nil
		end
		return {
			Coins = session.Data.Coins,
			Pets = session.Data.Pets,
			Equipped = session.Data.Equipped,
			LockId = if unlock then nil else session.LockId,
			LockedUntil = os.time() + LOCK_TIME,
		}
	end)
	if not stillOurs and sessions[player] == session then
		sessions[player] = nil
		player:Kick("Your save was opened in another server.")
	end
	return worked
end

function PlayerData.leave(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	savesRunning += 1
	for attempt = 1, 4 do
		if save(player, session, true) then
			break
		end
		task.wait(attempt)
	end
	savesRunning -= 1
end

task.spawn(function()
	while task.wait(SAVE_EVERY) do
		for player, session in sessions do
			task.spawn(save, player, session, false)
		end
	end
end)

-- When the server shuts down, wait until everyone is saved.
game:BindToClose(function()
	for player in sessions do
		task.spawn(PlayerData.leave, player)
	end
	while savesRunning > 0 do
		task.wait()
	end
end)

return PlayerData
