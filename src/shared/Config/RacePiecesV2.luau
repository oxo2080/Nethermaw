--!strict
-- WYGENEROWANE z Modele/Nethermaw_V2/Traits/Traits.json (15 części, w tym Hat po skróceniu) i Modele/Przymiarki_R6/Przymiarki.json (9 szyi) — nie edytować ręcznie.
-- Zastępuje wpisy Config/RacePieces o tych samych nazwach; reszta zostaje ze starej paczki. Środek i rozmiar w studach względem punktu zaczepienia.
-- Szablony MeshPart: ReplicatedStorage/Assets/RacePiecesV2/<nazwa>. ID wgranych modeli: assets/v2/asset_ids.json.
export type Piece = { attachment: string, center: Vector3, size: Vector3 }

return table.freeze({
	["01_Hat_Diadem"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.2364, -0.0865),
		size = Vector3.new(2.5456, 1.418, 1.6759),
	},
	["01_Neck_Luski"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.4402, -0.0482),
		size = Vector3.new(3.4761, 1.8799, 1.7178),
	},
	["01_WaistBack_Ogon"] = {
		attachment = "WaistBackAttachment",
		center = Vector3.new(-1.409, 0.8883, 0.6472),
		size = Vector3.new(3.4426, 3.9991, 1.724),
	},
	["02_Hat_Czulki"] = {
		attachment = "HatAttachment",
		center = Vector3.new(-0.0047, 0.7987, -0.2158),
		size = Vector3.new(3.6832, 1.343, 1.3226),
	},
	["02_Neck_Gorget"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.3398, -0.0809),
		size = Vector3.new(3.6618, 1.5058, 1.6524),
	},
	["03_BodyBack_Skrzydla"] = {
		attachment = "BodyBackAttachment",
		center = Vector3.new(-0.0008, 0.132, 0.5473),
		size = Vector3.new(7.0065, 2.234, 1.1758),
	},
	["03_Hat_Pioropusze"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.0672, 0.0689),
		size = Vector3.new(3.0902, 1.8975, 0.9982),
	},
	["03_Neck_Kryza"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.3498, -0.0253),
		size = Vector3.new(2.4707, 1.0845, 1.7631),
	},
	["03_WaistBack_Sterowki"] = {
		attachment = "WaistBackAttachment",
		center = Vector3.new(0, -0.3446, 0.708),
		size = Vector3.new(2.5542, 1.5997, 1.3961),
	},
	["04_Hat_Zuwaczki"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.8597, -0.2058),
		size = Vector3.new(3.1177, 1.5704, 1.3918),
	},
	["04_Neck_Karapaks"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.1849, -0.1454),
		size = Vector3.new(3.0846, 1.2322, 1.8418),
	},
	["05_BodyBack_Skrzydla"] = {
		attachment = "BodyBackAttachment",
		center = Vector3.new(0, -0.0794, 0.6297),
		size = Vector3.new(6.9739, 4.358, 1.3246),
	},
	["05_Hat_Pioropusze"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, -0.2123, 0.0678),
		size = Vector3.new(3.068, 1.3387, 0.996),
	},
	["05_Neck_Kryza"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.3548, -0.0253),
		size = Vector3.new(2.5088, 1.0745, 1.7631),
	},
	["05_WaistBack_Sterowki"] = {
		attachment = "WaistBackAttachment",
		center = Vector3.new(0, -0.5574, 0.7786),
		size = Vector3.new(3.3966, 2.0252, 1.5861),
	},
	["06_BodyBack_Skrzydla_lunuli"] = {
		attachment = "BodyBackAttachment",
		center = Vector3.new(0, -0.7361, 0.8255),
		size = Vector3.new(6.3552, 3.366, 1.5663),
	},
	["06_Hat_Pierzaste_czulki"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.8024, -0.1944),
		size = Vector3.new(3.0073, 1.4948, 1.2797),
	},
	["06_Neck_Puch"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.5959, -0.0662),
		size = Vector3.new(2.6383, 1.7538, 1.9342),
	},
	["07_Hat_Korona_Tkacza"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.2312, -0.0844),
		size = Vector3.new(2.4692, 1.9724, 1.685),
	},
	["07_Neck_Obroza"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0.0001, -0.6137, -0.0872),
		size = Vector3.new(2.4134, 1.6373, 1.6801),
	},
	["08_Hat_Zuwaczki"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 1.1877, -0.2058),
		size = Vector3.new(2.3591, 2.3764, 1.3918),
	},
	["08_Neck_Karapaks"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.2805, -0.1321),
		size = Vector3.new(3.4624, 1.1234, 1.8152),
	},
	["09_Hat_Czulki"] = {
		attachment = "HatAttachment",
		center = Vector3.new(0, 0.7424, -0.2158),
		size = Vector3.new(3.1176, 1.3804, 1.3226),
	},
	["09_Neck_Gorget"] = {
		attachment = "NeckAttachment",
		center = Vector3.new(0, -0.3207, -0.0813),
		size = Vector3.new(3.7611, 1.5442, 1.6531),
	},
})
