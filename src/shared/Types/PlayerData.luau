--!strict
-- Typy danych gracza (schemat: 04_Rzemioslo_i_Postac.md §2). Wspólne dla serwera i klienta
-- (klient będzie potrzebował ich np. do kart slotów w menu).

export type LimbState = string -- "flesh" | "lost" | "implant:<id>"

export type Appearance = {
	gender: string, -- "Female" | "Male"
	hair: number,
	hairColor: number,
	hairCustom: number?, -- własny kolor 0xRRGGBB (od 2026-12-15)
	coat: number?, -- kolor kurtki (Appearance.CoatTints); nil / 0 = bez zmiany (od 2026-12-19)
	hair2: number?, -- druga fryzura nałożona na pierwszą (od 2026-12-16; brak / 0 = bez)
	traitParts: { number }?, -- akcesoria linii (Config/RaceSets): numer opcji w każdym miejscu; nil = pierwsze opcje (od 2026-12-19)
	headParts: { number }?, -- głowa 3D (Looks.headFor): numer opcji w każdym slocie TraitMeshes.Heads[id].slots; nil u ras z ludzką twarzą
	face: number, -- znak 1
	mark2: number?, -- znak 2 (od 2026-12-15; brak = 1)
	eyes: number,
	eyeColor: number,
	eyeCustom: number?, -- własny kolor 0xRRGGBB (od 2026-12-15)
	brows: number?, -- od 2026-12-15; brak = 1
	nose: number?, -- od 2026-12-15; brak = 1
	mouth: number,
	skinTone: number,
	outfit: string, -- "Recruit" | "Gatherer" | "Smith" | "Alchemist"
}

-- Stos w plecaku. Stosowalne przedmioty: tylko id i count; unikalne (Items.unique): uid, count = 1 i pola per sztuka.
export type ItemStack = {
	id: string,
	count: number,
	uid: string?,
	charges: number?, -- bukłak: ile łyków wody
	water: string?, -- bukłak: "Clean" | "Dirty"
	durability: number?,
}

export type Character = {
	name: string,
	createdAt: number,
	playTime: number,
	race: string?,
	raceLine: string?,
	raceVariant: string?,
	burdens: { string },
	ascensionPath: { id: string, stage: number }?,
	grafts: { string },
	appearance: Appearance,
	stats: { maxHP: number, maxEssence: number, maxStamina: number },
	hunger: number,
	thirst: number,
	whistle: string,
	limbs: { [string]: LimbState },
	sacrifices: { string },
	marks: { string },
	permanentBuffs: { string },
	knownCircles: { string },
	inventory: { ItemStack }, -- dense lista stosów (Util/InventoryRules); kolejność = kolejność w plecaku
	hotbar: { [string]: string }, -- "1".."6" → klucz stosu (uid przedmiotu unikalnego albo id stosowalnego)
	nextUid: number, -- licznik uid przedmiotów unikalnych tej postaci
	equipped: { weapon: string?, armor: { [string]: string }, wand: string? }, -- weapon = klucz stosu
	currency: number,
	skills: { [string]: number },
	level: number,
	xp: number,
	skillPoints: number,
	skillTree: { [string]: boolean },
	spellMastery: { [string]: number },
	runePresets: { [string]: { string } },
	deepestLayer: number,
	spawnCamp: string,
	-- skumulowana utracona część maks. HP od ostatniego odpoczynku/śmierci (podarcie ubrań, Config/Tear); nil = 0
	tearDamage: number?,
}

-- Sloty mają klucze tekstowe "1".."6": tablica z dziurami (pusty slot 2, zajęty 3) nie zapisze się w DataStore.
export type Account = {
	version: number,
	slotsUnlocked: number,
	variantSpins: number,
	variantDrafts: { [string]: string },
	redeemedCodes: { [string]: boolean },
	processedReceipts: { [string]: boolean },
	settings: { [string]: any },
	slots: { [string]: Character },
}

-- Co klient dostaje do menu: skrót każdego slotu, bez pełnych danych postaci.
export type SlotSummary = {
	index: number,
	state: string, -- "filled" (puste sloty nie są wysyłane)
	name: string?,
	race: string?,
	raceLine: string?,
	raceVariant: string?,
	appearance: Appearance?, -- do ekranu Customize
	burdens: { string }?,
	level: number?,
	whistle: string?,
	deepestLayer: number?,
	playTime: number?,
}

export type AccountSummary = {
	slots: { SlotSummary },
	slotsUnlocked: number,
	variantSpins: number,
}

-- Odpowiedź serwera na akcje drzewka umiejętności (UnlockSkill, GetSkillTree).
export type SkillResult = {
	ok: boolean,
	message: string?,
	skillPoints: number?,
	unlocked: { string }?, -- id odblokowanych węzłów
}

-- Odpowiedź serwera na akcję z menu.
export type ActionResult = {
	ok: boolean,
	message: string?,
	account: AccountSummary?,
	created: SlotSummary?, -- nowa / zmieniona postać
	variant: string?, -- wariant-szkic z kreatora (DraftVariant)
}

return nil
