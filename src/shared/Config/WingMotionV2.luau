--!strict
-- WYGENEROWANE z Modele/Nethermaw_V2/Motion/*.glb (węzły Left/Right, klip Fold_Open, 24 kl./s) — nie edytować ręcznie.
-- Skrzydła ruchome: trzy części (Left/Right/Root) łączone Motor6D z tułowiem; oś zawiasu pionowa (Y), zawias przy wewnętrznej krawędzi.
-- Szablony: ReplicatedStorage/Assets/WingsV2/<zestaw>/{Left,Right,Root} (atrybut Offset = środek części względem punktu zaczepienia, w metrach, po obrocie importu).
-- Metry -> study: Scale. Left obraca się o +Angle wokół Y, Right o −Angle (kierunek zgodny z GLB: Left = +32° przy zawiniętych skrzydłach).
return table.freeze({
	Scale = 1 / 0.28,
	FoldAngle = 32, -- stopnie w pozycji zawiniętej
	FPS = 24,
	-- Ułamek zawinięcia (0 = rozpostarte jak statyczny model, 1 = zawinięte) na klatkach 1..12 klipu
	FoldCurve = { 0, 0.02329, 0.08715, 0.18257, 0.30053, 0.43201, 0.56799, 0.69947, 0.81743, 0.91285, 0.97671, 1 },
	-- Rozwinięcie: klatki 23..44 klipu (1 -> −0,16 -> 0,09 -> 0)
	OpenCurve = {
		1,
		0.95032,
		0.81934,
		0.63416,
		0.42188,
		0.20959,
		0.02441,
		-0.10657,
		-0.15625,
		-0.13773,
		-0.09144,
		-0.03125,
		0.02894,
		0.07523,
		0.09375,
		0.08856,
		0.07516,
		0.05685,
		0.0369,
		0.01859,
		0.00519,
		0,
	},
	Sets = {
		["03_BodyBack_Skrzydla"] = { hinge = Vector3.new(0.0868, 0.09185, -0.04798) },
		["05_BodyBack_Skrzydla"] = { hinge = Vector3.new(0.08495, 0.15596, -0.05055) },
		["06_BodyBack_Skrzydla_lunuli"] = { hinge = Vector3.new(0.05722, 0.15143, -0.052) },
	},
})
