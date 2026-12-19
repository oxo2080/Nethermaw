--!strict
-- Lista serwerów i prośba o zmianę (Dokumentacja/21_Interfejs_i_Serwery.md): ten sam widok w menu wyprawy i na ekranie wyboru postaci.
-- Klient tylko pyta (GetServers) i prosi (ChangeServer po ID); o celu, walce i wyniku teleportu decyduje serwer.
-- Błąd (też późny) zostawia postać, listę i filtr na miejscu, a przycisk przy nieudanym serwerze zmienia się w Retry.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Theme = require(script.Parent.Theme)

local SV = Strings.Servers

export type Picker = {
	frame: Frame,
	load: () -> (), -- pobierz listę (przy wejściu do widoku i po Refresh)
	isBusy: () -> boolean, -- trwa zapytanie albo transfer: Back i zamknięcie wstrzymane
	setLocked: (reason: string?) -> (), -- blokada z góry (np. walka): przyciski Join wyłączone, powód w statusie
}

local ServerPicker = {}

function ServerPicker.new(parent: GuiObject, position: UDim2, size: UDim2, onBack: () -> ()): Picker
	local frame = Instance.new("Frame")
	frame.Name = "Servers"
	frame.BackgroundTransparency = 1
	frame.Position = position
	frame.Size = size
	frame.Visible = false
	frame.Parent = parent
	Theme.verticalList(frame, 0.03)

	local heading = Theme.label(Theme.spaced(SV.Title), UDim2.fromScale(1, 0.1), { heading = true, maxTextSize = 20 })
	heading.LayoutOrder = 1
	heading.Parent = frame

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 0.46)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 4
	list.LayoutOrder = 2
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 4)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list
	list.Parent = frame

	local status = Theme.label(SV.Note, UDim2.fromScale(1, 0.1), { color = Theme.Colors.Muted, maxTextSize = 14 })
	status.Name = "Status"
	status.LayoutOrder = 3
	status.Parent = frame

	local actions = Instance.new("Frame")
	actions.BackgroundTransparency = 1
	actions.Size = UDim2.fromScale(1, 0.14)
	actions.LayoutOrder = 4
	local actionsLayout = Instance.new("UIListLayout")
	actionsLayout.FillDirection = Enum.FillDirection.Horizontal
	actionsLayout.Padding = UDim.new(0.03, 0)
	actionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	actionsLayout.Parent = actions
	actions.Parent = frame

	local busy = false
	local lock: string? = nil
	local failedId: string? = nil
	local openOnly = false
	local servers: { any } = {}
	local render: () -> ()

	local function setStatus(text: string, isError: boolean?)
		status.Text = text
		status.TextColor3 = if isError then Theme.Colors.Accent else Theme.Colors.Muted
	end

	local function load()
		if busy then
			return
		end
		busy = true
		setStatus(SV.Loading)
		local ok, result = pcall(function()
			return Remotes.getFunction(Remotes.Names.GetServers):InvokeServer()
		end)
		busy = false
		if ok and typeof(result) == "table" and typeof(result.servers) == "table" then
			servers = result.servers
			render()
			if result.ok then
				setStatus(if lock ~= nil then lock else SV.Note, lock ~= nil)
			else
				setStatus(if typeof(result.message) == "string" then result.message else SV.ListFailed, true)
			end
		else
			servers = {}
			render()
			setStatus(SV.ListFailed, true)
		end
	end

	local function join(id: string)
		if busy or lock ~= nil then
			return
		end
		busy = true
		failedId = nil
		setStatus(SV.Started)
		local ok, result = pcall(function()
			return Remotes.getFunction(Remotes.Names.ChangeServer):InvokeServer(id)
		end)
		if ok and typeof(result) == "table" and result.ok then
			return -- transfer ruszył; ten klient zaraz zniknie, blokada zostaje do końca
		end
		busy = false
		failedId = id
		local message = if ok
				and typeof(result) == "table"
				and typeof(result.message) == "string"
			then result.message
			else SV.Failed
		render()
		setStatus(message, true) -- postać, miejsce, lista i filtr zostają; przycisk przy tym serwerze to Retry
	end

	render = function()
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local shown = 0
		for index, entry in servers do
			if openOnly and entry.full and not entry.current then
				continue
			end
			shown += 1
			local row = Instance.new("Frame")
			row.BackgroundTransparency = 1
			row.Size = UDim2.new(1, 0, 0, 40)
			row.LayoutOrder = index
			local rowLayout = Instance.new("UIListLayout")
			rowLayout.FillDirection = Enum.FillDirection.Horizontal
			rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			rowLayout.Padding = UDim.new(0.02, 0)
			rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
			rowLayout.Parent = row
			local name = Theme.label(string.format(SV.Row, index), UDim2.fromScale(0.3, 0.8), { maxTextSize = 18 })
			name.LayoutOrder = 1
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Parent = row
			local players = Theme.label(
				string.format(SV.Players, entry.players, entry.max),
				UDim2.fromScale(0.2, 0.8),
				{ color = Theme.Colors.Muted, maxTextSize = 18 }
			)
			players.LayoutOrder = 2
			players.Parent = row
			local blocked = entry.current or entry.full or lock ~= nil
			local label = if entry.current
				then SV.Current
				elseif entry.full then SV.Full
				elseif entry.id == failedId then SV.Retry
				else SV.Join
			local button = Theme.button(label, UDim2.fromScale(0.44, 0.9), function()
				join(entry.id)
			end)
			button.LayoutOrder = 3
			Theme.setEnabled(button, not blocked)
			button.Parent = row
			row.Parent = list
		end
		if shown == 0 then
			setStatus(SV.Empty)
		end
	end

	local back = Theme.button(SV.Back, UDim2.fromScale(0.31, 1), function()
		if not busy then
			onBack()
		end
	end)
	back.LayoutOrder = 1
	back.Parent = actions
	local refresh = Theme.button(SV.Refresh, UDim2.fromScale(0.31, 1), load)
	refresh.LayoutOrder = 2
	refresh.Parent = actions
	local filter
	filter = Theme.button(SV.OpenOnly, UDim2.fromScale(0.31, 1), function()
		openOnly = not openOnly
		Theme.setSelected(filter, openOnly)
		render()
	end)
	filter.LayoutOrder = 3
	filter.Parent = actions

	return {
		frame = frame,
		load = load,
		isBusy = function()
			return busy
		end,
		setLocked = function(reason: string?)
			if lock == reason then
				return
			end
			lock = reason
			render()
			if reason ~= nil then
				setStatus(reason, true)
			elseif not busy then
				setStatus(SV.Note)
			end
		end,
	}
end

return ServerPicker
