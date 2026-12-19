--!strict
-- Jedyny bootstrap serwera (CLAUDE.md §4). Ładuje wszystkie moduły z Services:
-- najpierw init() każdego, potem start() każdego — dzięki temu serwisy mogą się nawzajem znaleźć w init.

local Services = script.Parent:WaitForChild("Services")

local loaded: { [string]: any } = {}
for _, child in Services:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for _, service in loaded do
	if typeof(service.init) == "function" then
		service.init()
	end
end

for _, service in loaded do
	if typeof(service.start) == "function" then
		task.spawn(service.start)
	end
end

print("[Nethermaw] server started")
