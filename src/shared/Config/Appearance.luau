--!strict
-- Opcje wyglądu i ubrań startowych (04_Rzemioslo_i_Postac.md §1). Klient wysyła numery z tych list, serwer je sprawdza.
-- Kształty fryzur, twarzy, oczu i ust, cechy ras i barwy wariantów: Config/Looks (budowane w Util/CharacterLook).

return table.freeze({
	Genders = table.freeze({ "Female", "Male" }),

	SkinTones = table.freeze({
		Color3.fromRGB(255, 224, 196),
		Color3.fromRGB(241, 194, 160),
		Color3.fromRGB(224, 172, 135),
		Color3.fromRGB(198, 145, 105),
		Color3.fromRGB(167, 114, 79),
		Color3.fromRGB(135, 88, 60),
		Color3.fromRGB(101, 66, 45),
		Color3.fromRGB(72, 48, 34),
		Color3.fromRGB(176, 186, 190), -- popielata (Głębianie)
		Color3.fromRGB(150, 172, 150), -- zielonkawa
	}),

	HairColors = table.freeze({
		Color3.fromRGB(20, 18, 18),
		Color3.fromRGB(62, 40, 26),
		Color3.fromRGB(110, 70, 40),
		Color3.fromRGB(170, 120, 70),
		Color3.fromRGB(220, 190, 130),
		Color3.fromRGB(235, 235, 230),
		Color3.fromRGB(140, 140, 145),
		Color3.fromRGB(150, 40, 35),
		Color3.fromRGB(90, 40, 120),
		Color3.fromRGB(40, 70, 120),
		Color3.fromRGB(50, 110, 80),
		Color3.fromRGB(60, 180, 170),
	}),

	-- Kolor kurtki (Coat; Modele/Living_R6, 2026-12-19): mnożnik Shirt.Color3 na teksturze stroju. 0 / nil w zapisie = bez zmiany.
	-- Kolejność jak w kreatorze od Codexa: Sea, Mulberry, Slate, Moss, Rust, Ink.
	CoatTints = table.freeze({
		Color3.fromRGB(190, 242, 255),
		Color3.fromRGB(255, 184, 230),
		Color3.fromRGB(217, 224, 255),
		Color3.fromRGB(204, 255, 199),
		Color3.fromRGB(255, 199, 166),
		Color3.fromRGB(158, 158, 189),
	}),

	EyeColors = table.freeze({
		Color3.fromRGB(70, 45, 30),
		Color3.fromRGB(120, 80, 40),
		Color3.fromRGB(60, 110, 60),
		Color3.fromRGB(60, 100, 160),
		Color3.fromRGB(120, 120, 130),
		Color3.fromRGB(170, 40, 40),
		Color3.fromRGB(130, 60, 170),
		Color3.fromRGB(60, 190, 180),
	}),

	-- Ubrania startowe: kosmetyka + przedmiot startowy. Każda postać dostaje też StarterItems.
	Outfits = table.freeze({
		{ id = "Recruit", items = { { id = "RustySword", count = 1 } } },
		{ id = "Gatherer", items = { { id = "Pickaxe", count = 1 }, { id = "Sickle", count = 1 } } },
		{ id = "Smith", items = { { id = "SmithHammer", count = 1 } } },
		{ id = "Alchemist", items = { { id = "AlchemyChalk", count = 1 } } },
	}),

	StarterItems = table.freeze({
		{ id = "Waterskin", count = 1 },
		{ id = "DriedMeat", count = 3 },
	}),
})
