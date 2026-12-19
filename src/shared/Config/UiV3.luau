--!strict
-- Grafika UI V3 (paczka Nethermaw_V3/UI, wgrana 2026-12-19). GENEROWANE przez assets/v3/make_configs.js — nie edytować ręcznie.
-- Ramki 64×32 do 9-slice: marginesy 12 px, środek od (12,12) do (52,20). Fill_* mają 16×8, Icon_* 16×16, Sigil 32×32
-- (skalowanie tylko całkowite, PixelImage). Brand to malowana grafika (gładka, bez PixelImage). Zapas: Config/UiV2.
return table.freeze({
	Frame = {
		Default = "rbxassetid://112243466569474",
		Hover = "rbxassetid://117954590735148",
		Pressed = "rbxassetid://124449955141151",
		Selected = "rbxassetid://104070243955827",
		Disabled = "rbxassetid://86360163203423",
		Danger = "rbxassetid://84032640979108",
		Panel = "rbxassetid://86647951849971",
		Input = "rbxassetid://79150619950101",
	},
	FrameSize = Vector2.new(64, 32),
	SliceCenter = Rect.new(12, 12, 52, 20),
	-- Kolor środka ramki (tło przycisku/pola): pierwsza barwa z Palette.json; Panel ma alfa (ostatnie 2 znaki).
	FillColor = {
		Default = Color3.fromRGB(24, 23, 32),
		Hover = Color3.fromRGB(48, 40, 42),
		Pressed = Color3.fromRGB(10, 16, 22),
		Selected = Color3.fromRGB(17, 51, 49),
		Disabled = Color3.fromRGB(25, 24, 31),
		Danger = Color3.fromRGB(54, 21, 29),
		Panel = Color3.fromRGB(14, 14, 25),
		Input = Color3.fromRGB(10, 11, 19),
	},
	PanelAlpha = 0.063, -- przezroczystość tła panelu
	Fill = {
		Empty = "rbxassetid://110024980846305",
		HP = "rbxassetid://73892747873246",
		Hunger = "rbxassetid://122079393326175",
		Rhythm = "rbxassetid://139361974597262",
		Stamina = "rbxassetid://102143505016674",
		Thirst = "rbxassetid://133369670610623",
		XP = "rbxassetid://84723648651348",
	},
	FillSize = Vector2.new(16, 8),
	Icon = {
		Back = "rbxassetid://91298879361791",
		Bag = "rbxassetid://120175441158962",
		Camp = "rbxassetid://95268090070895",
		Check = "rbxassetid://111061676533941",
		Close = "rbxassetid://125069070235498",
		Eye = "rbxassetid://100602670552810",
		Flask = "rbxassetid://87931039205348",
		HP = "rbxassetid://80066896798292",
		Hunger = "rbxassetid://88594106502870",
		Leaf = "rbxassetid://118758339540206",
		Lock = "rbxassetid://120985413544065",
		Next = "rbxassetid://97604345853550",
		Rhythm = "rbxassetid://112554265817389",
		Stamina = "rbxassetid://110095994954071",
		Sword = "rbxassetid://76309373277079",
		Thirst = "rbxassetid://115297015673248",
		Whistle = "rbxassetid://139533977080798",
		XP = "rbxassetid://82162691180191",
	},
	IconSize = 16,
	Sigil = "rbxassetid://83547799666032",
	SigilSize = 32,
	Brand = {
		Background = "rbxassetid://86430307402001", -- 1672×941, ciemna lewa strona na logo i przyciski
		BackgroundSize = Vector2.new(1672, 941),
		Logo = "rbxassetid://135905857474475", -- 2172×724, przezroczyste tło
		LogoAspect = 3.0000,
	},
})
