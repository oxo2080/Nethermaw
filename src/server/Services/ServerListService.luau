--!strict
-- Lista serwerów i zmiana serwera (Dokumentacja/21_Interfejs_i_Serwery.md, etap 6).
-- Klient widzi tylko skrót listy i prosi o zmianę po ID; serwer sam sprawdza cel (rejestr), walkę, limit i wynik TeleportAsync.
-- Nie obiecujemy pingu ani regionu — lista nie ma takich danych. Błąd (także późny, TeleportInitFailed) zostawia gracza tu, z postacią.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local ServersConfig = require(ReplicatedStorage.Shared.Config.Servers)
local LeaveGuard = require(script.Parent.Parent.Util.LeaveGuard)
local SlotService = require(script.Parent.SlotService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local Errors = Strings.Servers

export type Entry = { id: string, players: number, max: number, current: boolean, full: boolean }
type ActionResult = { ok: boolean, message: string?, servers: { Entry }? }

local ServerListService = {}

local map: MemoryStoreSortedMap? = nil
local attempting: { [Player]: number } = {} -- czas rozpoczęcia próby (os.clock)
local lastAttempt: { [Player]: number } = {}

local function ownId(): string
	-- W Studio JobId jest pusty; własny wpis i tak pokazujemy, ale nie da się do niego teleportować.
	return if game.JobId ~= "" then game.JobId else "studio"
end

local function entryFor(id: string, players: number, max: number): Entry
	return {
		id = id,
		players = players,
		max = max,
		current = id == ownId(),
		full = players >= math.max(1, math.floor(max * ServersConfig.FullAt)),
	}
end

local function publish()
	local sorted = map
	if sorted == nil or game.JobId == "" then
		return
	end
	local ok, err = pcall(function()
		sorted:SetAsync(
			game.JobId,
			{ players = #Players:GetPlayers(), max = Players.MaxPlayers },
			ServersConfig.TtlSeconds
		)
	end)
	if not ok then
		warn(`[ServerList] publish failed: {err}`)
	end
end

local function fail(message: string): ActionResult
	return { ok = false, message = message }
end

-- Lista: własny serwer zawsze pierwszy, potem pozostałe z rejestru (do ListSize).
local function onGetServers(player: Player): ActionResult
	if not RateLimit.allow(player, "ServerList", 0.5, 3) then
		return fail(Strings.Errors.TooFast)
	end
	local list: { Entry } = { entryFor(ownId(), #Players:GetPlayers(), Players.MaxPlayers) }
	local sorted = map
	if sorted ~= nil then
		local ok, items = pcall(function()
			return sorted:GetRangeAsync(Enum.SortDirection.Ascending, ServersConfig.ListSize)
		end)
		if not ok then
			return { ok = false, message = Errors.ListFailed, servers = list }
		end
		for _, item in items do
			local value = item.value
			if
				item.key ~= ownId()
				and typeof(value) == "table"
				and typeof(value.players) == "number"
				and typeof(value.max) == "number"
			then
				table.insert(list, entryFor(item.key, value.players, value.max))
			end
		end
	end
	-- Tylko w Studio: dwa wpisy próbne do sprawdzenia widoku listy i ścieżki błędu (ChangeServer odrzuci je jako niedostępne).
	if RunService:IsStudio() then
		table.insert(list, entryFor("studio-test-open", 3, Players.MaxPlayers))
		table.insert(list, entryFor("studio-test-full", Players.MaxPlayers, Players.MaxPlayers))
	end
	return { ok = true, servers = list }
end

local function onChangeServer(player: Player, target: unknown): ActionResult
	if not RateLimit.allow(player, "ServerChange", 0.5, 2) then
		return fail(Strings.Errors.TooFast)
	end
	if typeof(target) ~= "string" or #target == 0 or #target > 80 then
		return fail(Errors.Unavailable)
	end
	local now = os.clock()
	local started = attempting[player]
	if started ~= nil and now - started < ServersConfig.AttemptTimeout then
		return fail(Errors.Busy)
	end
	if lastAttempt[player] ~= nil and now - lastAttempt[player] < ServersConfig.ChangeCooldown then
		return fail(Strings.Errors.TooFast)
	end
	-- Z menu (bez postaci w świecie) wolno zawsze; z gry — tak samo jak powrót do menu: poza walką i w bezpiecznym miejscu.
	if SlotService.getActiveCharacter(player) ~= nil then
		local blocked = LeaveGuard.message(player)
		if blocked ~= nil then
			return fail(blocked)
		end
	end
	if target == ownId() or game.JobId == "" then
		return fail(Errors.Unavailable)
	end
	local sorted = map
	if sorted == nil then
		return fail(Errors.Unavailable)
	end
	-- Cel sprawdzamy w rejestrze (nie ufamy klientowi): musi istnieć i nie być pełny.
	local ok, value = pcall(function()
		return sorted:GetAsync(target)
	end)
	if not ok or typeof(value) ~= "table" or typeof(value.players) ~= "number" or typeof(value.max) ~= "number" then
		return fail(Errors.Unavailable)
	end
	if entryFor(target, value.players, value.max).full then
		return fail(Errors.TargetFull)
	end
	attempting[player] = now
	lastAttempt[player] = now
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = target
	local teleported, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	options:Destroy()
	if not teleported then
		attempting[player] = nil
		warn(`[ServerList] teleport {player.Name} failed: {err}`)
		return fail(Errors.Failed)
	end
	-- TeleportAsync wrócił bez błędu: transfer ruszył. Późne niepowodzenie zgłosi TeleportInitFailed.
	return { ok = true, message = Errors.Started }
end

function ServerListService.init()
	Remotes.getFunction(Remotes.Names.GetServers).OnServerInvoke = onGetServers :: any
	Remotes.getFunction(Remotes.Names.ChangeServer).OnServerInvoke = onChangeServer :: any
end

function ServerListService.start()
	local ok, store = pcall(function()
		return MemoryStoreService:GetSortedMap(ServersConfig.MapName)
	end)
	if ok then
		map = store
	else
		warn(`[ServerList] MemoryStore unavailable: {store}`)
	end
	TeleportService.TeleportInitFailed:Connect(function(player, _result, message)
		attempting[player] = nil
		warn(`[ServerList] TeleportInitFailed {player.Name}: {message}`)
		require(script.Parent.Parent.Util.Notice).send(player, Errors.Failed)
	end)
	Players.PlayerRemoving:Connect(function(player)
		attempting[player] = nil
		lastAttempt[player] = nil
	end)
	publish()
	task.spawn(function()
		while true do
			task.wait(ServersConfig.PublishSeconds)
			publish()
		end
	end)
	game:BindToClose(function()
		local sorted = map
		if sorted ~= nil and game.JobId ~= "" then
			pcall(function()
				sorted:RemoveAsync(game.JobId)
			end)
		end
	end)
end

return ServerListService
