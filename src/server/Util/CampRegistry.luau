--!strict
-- Rejestr obozowisk w świecie: CampService dopisuje tu każde obozowisko z tagiem, SlotService czyta punkt odrodzenia (spawnCamp).
-- Osobny moduł, żeby SlotService nie wymagał CampService (cykl zależności).

local CampRegistry = {}

local anchors: { [string]: { BasePart } } = {}

function CampRegistry.add(campId: string, anchor: BasePart)
	local list = anchors[campId] or {}
	anchors[campId] = list
	table.insert(list, anchor)
end

-- Miejsce odrodzenia przy obozowisku: część „Spawn” w modelu, jeśli jest, inaczej kilka studów przed kotwicą. nil = brak obozowiska.
function CampRegistry.spawnCFrame(campId: string?): CFrame?
	local list = if campId ~= nil then anchors[campId] else nil
	if list == nil then
		return nil
	end
	for _, anchor in list do
		if anchor.Parent ~= nil then
			local marker = anchor.Parent:FindFirstChild("Spawn")
			if marker ~= nil and marker:IsA("BasePart") then
				return marker.CFrame + Vector3.new(0, 3, 0)
			end
			return anchor.CFrame * CFrame.new(0, 3, 7)
		end
	end
	return nil
end

-- Czy pozycja jest w promieniu obozowiska (dowolnego).
function CampRegistry.isNear(position: Vector3, radius: number): boolean
	for _, list in anchors do
		for _, anchor in list do
			if anchor.Parent ~= nil and (anchor.Position - position).Magnitude <= radius then
				return true
			end
		end
	end
	return false
end

return CampRegistry
