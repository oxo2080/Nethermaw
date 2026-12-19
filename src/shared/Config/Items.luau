--!strict
-- Definicje przedmiotów (04_Rzemioslo_i_Postac.md §2 i §5, 01_Swiat_i_Otchlan.md §7). To jedyne miejsce z liczbami przedmiotów.
-- Nazwy i opisy dla gracza: Config/Strings.Items. Ikony, modele w ręku i chwyty: Config/ItemArt (podmieniane bez ruszania tego pliku).
-- Liczby (sytość, leczenie, waga, szanse zatrucia) to WARTOŚCI STARTOWE do balansu — GDD nie podaje ich wprost.
--
-- Rodzaje: Weapon (zakładana broń), Tool (narzędzie rzemiosła; używane przy węzłach surowców, jeszcze bez systemu zbieractwa),
-- Food, Container (bukłak: ładunki wody), Material (surowiec rzemiosła).

export type FoodEffect = {
	hunger: number, -- ile punktów głodu (0–100) przywraca
	thirst: number?, -- ile punktów pragnienia przywraca
	heal: number?, -- HP; mnożone przez statystykę HealingReceived
	vomitChance: number?, -- szansa zatrucia (wymioty, 01 §7) przy zjedzeniu
}

export type Item = {
	id: string,
	kind: string,
	stack: number, -- maks. liczba w jednym stosie; unikalne przedmioty (unique) zawsze mają 1
	weight: number, -- waga jednej sztuki (jednostki umowne; limity: Config/Inventory)
	unique: boolean?, -- własny uid i pola per sztuka (trwałość, ładunki)
	weaponId: string?, -- klucz w Config/Combat.Weapons dla broni
	food: FoodEffect?,
	cooksInto: string?, -- po upieczeniu przy ognisku zamienia się w ten przedmiot
	charges: number?, -- maks. ładunków kontenera (bukłak)
	sip: FoodEffect?, -- efekt jednego łyku z kontenera
	durability: number?, -- maks. trwałość nowej sztuki (04 §5); utrata trwałości dojdzie z kuźnią i walką
}

local LIST: { Item } = {
	-- Start postaci (Appearance.StarterItems / Outfits)
	{
		id = "RustySword",
		kind = "Weapon",
		stack = 1,
		weight = 3,
		unique = true,
		weaponId = "RustySword",
		durability = 60,
	},
	{ id = "Pickaxe", kind = "Tool", stack = 1, weight = 4, unique = true, durability = 80 },
	{ id = "Sickle", kind = "Tool", stack = 1, weight = 2, unique = true, durability = 80 },
	{ id = "SmithHammer", kind = "Tool", stack = 1, weight = 4, unique = true, durability = 80 },
	{ id = "AlchemyChalk", kind = "Tool", stack = 1, weight = 0.5 },
	{
		id = "Waterskin",
		kind = "Container",
		stack = 1,
		weight = 1,
		unique = true,
		charges = 4,
		sip = { hunger = 0, thirst = 25 },
	},
	{ id = "DriedMeat", kind = "Food", stack = 10, weight = 0.5, food = { hunger = 20, heal = 0 } },

	-- Jedzenie (01 §7: surowe mięso daje mało i może zatruć, upieczone jest lepsze)
	{
		id = "RawMeat",
		kind = "Food",
		stack = 10,
		weight = 1,
		food = { hunger = 8, vomitChance = 0.35 },
		cooksInto = "CookedMeat",
	},
	{ id = "CookedMeat", kind = "Food", stack = 10, weight = 1, food = { hunger = 35, heal = 8 } },
	{ id = "Mushroom", kind = "Food", stack = 20, weight = 0.2, food = { hunger = 6, vomitChance = 0.1 } },

	-- Surowce (zbieractwo: 04 §3)
	{ id = "Brightleaf", kind = "Material", stack = 30, weight = 0.1 },
	{ id = "BeastBone", kind = "Material", stack = 20, weight = 0.5 },
}

local BY_ID: { [string]: Item } = {}
for _, item in LIST do
	assert(BY_ID[item.id] == nil, `Items: powtórzone id {item.id}`)
	BY_ID[item.id] = item
end

local Items = {
	List = table.freeze(LIST),
	ById = table.freeze(BY_ID),
}

-- Czy `id` to znany przedmiot (walidacja danych z zapisu i z remote'ów).
function Items.get(id: unknown): Item?
	return if typeof(id) == "string" then BY_ID[id] else nil
end

return table.freeze(Items)
