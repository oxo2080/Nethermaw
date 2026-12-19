--!strict
-- Oprawa graficzna przedmiotów — jedyny plik, który zmienia się, gdy kolega dostarczy ikony i modele (Config/Items zostaje bez zmian).
-- Brak wpisu = grafika zastępcza: w UI skrót nazwy w ramce, w ręku postaci nic.
-- Wymagania co do plików: Dokumentacja/13_Wymagania_dla_Codexa.md.
--
--   Icons[id]  = "rbxassetid://…"  ikona 32×32 (Pixelated, przezroczyste tło) — hotbar i ekwipunek
--   Models[id] = "NazwaModelu"      szablon w ReplicatedStorage/Assets/Items/<NazwaModelu> (Model albo MeshPart), model broni/narzędzia w ręku
--   Grips[id]  = CFrame             położenie modelu względem RightGripAttachment prawej ręki R6 (domyślnie: bez przesunięcia)

local Icons: { [string]: string } = {}
local Models: { [string]: string } = {}
local Grips: { [string]: CFrame } = {}

return table.freeze({
	Icons = Icons,
	Models = Models,
	Grips = Grips,
})
