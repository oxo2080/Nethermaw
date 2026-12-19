--!strict
-- Jedyny bootstrap klienta (CLAUDE.md §4). Ładuje moduły z Controllers: najpierw init(), potem start().

local Controllers = script.Parent:WaitForChild("Controllers")

local loaded: { [string]: any } = {}
for _, child in Controllers:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for _, controller in loaded do
	if typeof(controller.init) == "function" then
		controller.init()
	end
end

for _, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(controller.start)
	end
end

print("[Nethermaw] client started")
