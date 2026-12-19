--!strict
-- WYGENEROWANE z Modele/Dopasowanie_R6/Fit.json (poprawione GLB Codexa: pióropusze 03/05 i wąsy 04/08) — nie edytować ręcznie.
-- Siatki dopasowane przez Codexa do głowy R6: środek i rozmiar w studach względem HatAttachment, dodatkowe przesunięcie Y = 0.
-- Dla tych szablonów NIE działają HatFitV4 ani BaldFitV3 (jedna metoda na szablon, Dokumentacja/22_Mocowania_R6.md).
-- Szablony MeshPart: ReplicatedStorage/Assets/RacePiecesFit/<nazwa> (po wgraniu GLB z Modele/Dopasowanie_R6/GLB — wymaga zgody właściciela).
-- Dopóki szablonu nie ma, CharacterLook używa dotychczasowych modeli (V2 / stara paczka), więc zapisy i wygląd się nie psują.
export type Piece = { attachment: string, center: Vector3, size: Vector3 }

return table.freeze({
	["03_Hat_Pioropusze"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.0945, 0.097),
		size = Vector3.new(3.0902, 1.8428, 0.9173),
	},
	["04_Hat_Wasy"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, -0.4137, -0.346),
		size = Vector3.new(4.3374, 0.7237, 0.4519),
	},
	["05_Hat_Pioropusze"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, -0.229, 0.0859),
		size = Vector3.new(3.068, 1.1992, 0.8996),
	},
	["08_Hat_Wasy"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, -0.3884, -0.3329),
		size = Vector3.new(4.756, 1.1716, 0.4261),
	},
})
