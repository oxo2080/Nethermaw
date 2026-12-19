--!strict
-- Reguły ekwipunku jako czyste funkcje na danych postaci (inventory, hotbar, equipped, nextUid) — bez Roblox API,
-- więc da się je testować samotestem (InventoryRules.selfTest). Serwer (InventoryService) tylko je woła i wysyła wynik klientowi.
-- Stos stosowalny ma tylko id i count; przedmiot unikalny (Items.unique) ma uid i pola per sztuka (charges, water, durability).
-- Klucz stosu (do paska i zakładania): uid albo id.

local Inventory = require(script.Parent.Parent.Config.Inventory)
local Items = require(script.Parent.Parent.Config.Items)
local PlayerDataTypes = require(script.Parent.Parent.Types.PlayerData)

type ItemStack = PlayerDataTypes.ItemStack
export type Holder = {
	inventory: { ItemStack },
	hotbar: { [string]: string },
	equipped: { weapon: string?, armor: { [string]: string }, wand: string? },
	nextUid: number,
}

local InventoryRules = {}

function InventoryRules.keyOf(stack: ItemStack): string
	return stack.uid or stack.id
end

function InventoryRules.find(holder: Holder, key: string): (ItemStack?, number?)
	for index, stack in holder.inventory do
		if InventoryRules.keyOf(stack) == key then
			return stack, index
		end
	end
	return nil, nil
end

function InventoryRules.countOf(holder: Holder, id: string): number
	local total = 0
	for _, stack in holder.inventory do
		if stack.id == id then
			total += stack.count
		end
	end
	return total
end

function InventoryRules.weight(holder: Holder): number
	local total = 0
	for _, stack in holder.inventory do
		local item = Items.ById[stack.id]
		if item ~= nil then
			total += item.weight * stack.count
		end
	end
	return total
end

-- Mnożnik ruchu od ciężaru: 1 do SoftWeight, potem liniowo w dół do MinMoveMult przy MaxWeight.
function InventoryRules.moveMult(holder: Holder): number
	local w = InventoryRules.weight(holder)
	if w <= Inventory.SoftWeight then
		return 1
	end
	local t = math.clamp((w - Inventory.SoftWeight) / (Inventory.MaxWeight - Inventory.SoftWeight), 0, 1)
	return 1 - (1 - Inventory.MinMoveMult) * t
end

local function nextUid(holder: Holder): string
	local uid = tostring(holder.nextUid)
	holder.nextUid += 1
	return uid
end

-- Dodaje `count` sztuk; zwraca, ile faktycznie weszło (brak miejsca w stosach albo limit wagi ucina resztę).
function InventoryRules.add(holder: Holder, id: string, count: number): number
	local item = Items.get(id)
	if item == nil or count ~= count or count < 1 or count > 1000 then
		return 0
	end
	count = math.floor(count)
	local free = Inventory.MaxWeight - InventoryRules.weight(holder)
	if item.weight > 0 then
		count = math.min(count, math.max(0, math.floor((free + 1e-9) / item.weight)))
	end
	local added = 0
	if item.unique then
		while added < count and #holder.inventory < Inventory.Slots do
			table.insert(holder.inventory, {
				id = id,
				count = 1,
				uid = nextUid(holder),
				charges = item.charges,
				water = if item.charges ~= nil then "Clean" else nil,
				durability = item.durability,
			})
			added += 1
		end
		return added
	end
	for _, stack in holder.inventory do
		if added >= count then
			break
		end
		if stack.id == id and stack.count < item.stack then
			local take = math.min(item.stack - stack.count, count - added)
			stack.count += take
			added += take
		end
	end
	while added < count and #holder.inventory < Inventory.Slots do
		local take = math.min(item.stack, count - added)
		table.insert(holder.inventory, { id = id, count = take })
		added += take
	end
	return added
end

local function clearReferences(holder: Holder, key: string)
	for slot, value in holder.hotbar do
		if value == key and InventoryRules.find(holder, key) == nil then
			holder.hotbar[slot] = nil
		end
	end
	if holder.equipped.weapon == key and InventoryRules.find(holder, key) == nil then
		holder.equipped.weapon = nil
	end
end

-- Zabiera do `count` sztuk ze stosu o kluczu `key`; zwraca ile zabrano.
function InventoryRules.remove(holder: Holder, key: string, count: number): number
	local stack, index = InventoryRules.find(holder, key)
	if stack == nil or index == nil or count ~= count or count < 1 then
		return 0
	end
	local take = math.min(math.floor(count), stack.count)
	stack.count -= take
	if stack.count <= 0 then
		table.remove(holder.inventory, index)
	end
	clearReferences(holder, key)
	return take
end

-- Zabiera `count` sztuk danego id (z kilku stosów); zwraca ile zabrano. Dla receptur i zadań.
function InventoryRules.removeById(holder: Holder, id: string, count: number): number
	local left = count
	for i = #holder.inventory, 1, -1 do
		local stack = holder.inventory[i]
		if left <= 0 then
			break
		end
		if stack.id == id then
			left -= InventoryRules.remove(holder, InventoryRules.keyOf(stack), left)
		end
	end
	return count - left
end

-- Przesuwa stos z pozycji `from` na `to` (reszta się przesuwa). Zwraca, czy się udało.
function InventoryRules.move(holder: Holder, from: number, to: number): boolean
	local size = #holder.inventory
	if from ~= from or to ~= to or from % 1 ~= 0 or to % 1 ~= 0 or from < 1 or from > size or to < 1 or to > size then
		return false
	end
	local stack = table.remove(holder.inventory, from)
	if stack ~= nil then
		table.insert(holder.inventory, to, stack)
	end
	return true
end

-- Przypisuje stos do slotu paska (1–HotbarSlots); key = nil czyści slot. Jeden stos jest najwyżej w jednym slocie.
function InventoryRules.setHotbar(holder: Holder, slot: number, key: string?): boolean
	if slot ~= slot or slot % 1 ~= 0 or slot < 1 or slot > Inventory.HotbarSlots then
		return false
	end
	if key == nil then
		holder.hotbar[tostring(slot)] = nil
		return true
	end
	if InventoryRules.find(holder, key) == nil then
		return false
	end
	for other, value in holder.hotbar do
		if value == key then
			holder.hotbar[other] = nil
		end
	end
	holder.hotbar[tostring(slot)] = key
	return true
end

-- Lista HotbarSlots liczb: pozycja stosu w plecaku albo 0 (pusty slot). Tablica bez dziur — do wysłania klientowi.
function InventoryRules.hotbarList(holder: Holder): { number }
	local list = {}
	for slot = 1, Inventory.HotbarSlots do
		local key = holder.hotbar[tostring(slot)]
		local index = 0
		if key ~= nil then
			local _, found = InventoryRules.find(holder, key)
			index = found or 0
		end
		list[slot] = index
	end
	return list
end

local AUTO_ORDER = { "Weapon", "Container", "Food", "Tool" }

-- Wypełnia pusty pasek rozsądnymi domyślnymi (broń, bukłak, jedzenie, narzędzia); nie rusza już ustawionego.
function InventoryRules.autoHotbar(holder: Holder)
	if next(holder.hotbar) ~= nil then
		return
	end
	local slot = 1
	for _, kind in AUTO_ORDER do
		for _, stack in holder.inventory do
			local item = Items.ById[stack.id]
			if slot <= Inventory.HotbarSlots and item ~= nil and item.kind == kind then
				if InventoryRules.setHotbar(holder, slot, InventoryRules.keyOf(stack)) then
					slot += 1
				end
			end
		end
	end
end

-- Zakłada broń (klucz stosu) albo zdejmuje (nil). Tylko przedmioty rodzaju Weapon.
function InventoryRules.equipWeapon(holder: Holder, key: string?): boolean
	if key == nil then
		holder.equipped.weapon = nil
		return true
	end
	local stack = InventoryRules.find(holder, key)
	local item = if stack ~= nil then Items.ById[stack.id] else nil
	if item == nil or item.kind ~= "Weapon" then
		return false
	end
	holder.equipped.weapon = key
	return true
end

-- Klucz broni w Config/Combat.Weapons dla założonej broni (nil = pięści).
function InventoryRules.equippedWeaponId(holder: Holder): string?
	local key = holder.equipped.weapon
	local stack = if key ~= nil then InventoryRules.find(holder, key) else nil
	local item = if stack ~= nil then Items.ById[stack.id] else nil
	return if item ~= nil then item.weaponId else nil
end

-- Zjada jedną sztukę jedzenia; zwraca jego efekt albo nil, gdy to nie jedzenie.
function InventoryRules.eat(holder: Holder, key: string): Items.FoodEffect?
	local stack = InventoryRules.find(holder, key)
	local item = if stack ~= nil then Items.ById[stack.id] else nil
	if stack == nil or item == nil or item.food == nil then
		return nil
	end
	InventoryRules.remove(holder, key, 1)
	return item.food
end

-- Łyk z kontenera: zabiera ładunek; zwraca efekt łyku i rodzaj wody ("Clean" | "Dirty") albo nil (pusty albo nie kontener).
function InventoryRules.sip(holder: Holder, key: string): (Items.FoodEffect?, string?)
	local stack = InventoryRules.find(holder, key)
	local item = if stack ~= nil then Items.ById[stack.id] else nil
	if stack == nil or item == nil or item.sip == nil or (stack.charges or 0) < 1 then
		return nil, nil
	end
	stack.charges = (stack.charges or 0) - 1
	return item.sip, stack.water or "Clean"
end

-- Napełnia pierwszy kontener wody (najmniej pełny); woda skażona miesza się w skażoną. Zwraca, czy coś dolano.
function InventoryRules.fill(holder: Holder, water: string): boolean
	local target: ItemStack? = nil
	for _, stack in holder.inventory do
		local item = Items.ById[stack.id]
		if item ~= nil and item.charges ~= nil and (stack.charges or 0) < item.charges then
			if target == nil or (stack.charges or 0) < (target.charges or 0) then
				target = stack
			end
		end
	end
	if target == nil then
		return false
	end
	local item = Items.ById[target.id] :: Items.Item
	if (target.charges or 0) > 0 and target.water == "Dirty" then
		water = "Dirty"
	end
	target.charges = item.charges
	target.water = water
	return true
end

-- Gotowanie wody: skażona → czysta we wszystkich kontenerach. Zwraca liczbę przegotowanych.
function InventoryRules.boilWater(holder: Holder): number
	local boiled = 0
	for _, stack in holder.inventory do
		if stack.water == "Dirty" and (stack.charges or 0) > 0 then
			stack.water = "Clean"
			boiled += 1
		end
	end
	return boiled
end

-- Pieczenie: przedmioty z cooksInto zamieniają się w upieczone (stosy się scalają, pasek podąża za nowym id). Zwraca liczbę sztuk.
function InventoryRules.cook(holder: Holder): number
	local cooked = 0
	local renamed: { [string]: string } = {}
	for _, stack in holder.inventory do
		local item = Items.ById[stack.id]
		if item ~= nil and item.cooksInto ~= nil then
			renamed[stack.id] = item.cooksInto
			cooked += stack.count
			stack.id = item.cooksInto
		end
	end
	if cooked == 0 then
		return 0
	end
	-- scalenie stosów tego samego id z poszanowaniem limitu stosu
	local merged: { ItemStack } = {}
	for _, stack in holder.inventory do
		local item = Items.ById[stack.id]
		local placed = false
		if item ~= nil and not item.unique then
			for _, other in merged do
				if other.id == stack.id and other.count < item.stack then
					local take = math.min(item.stack - other.count, stack.count)
					other.count += take
					stack.count -= take
					if stack.count <= 0 then
						placed = true
						break
					end
				end
			end
		end
		if not placed then
			table.insert(merged, stack)
		end
	end
	table.clear(holder.inventory)
	for i, stack in merged do
		holder.inventory[i] = stack
	end
	for slot, key in holder.hotbar do
		if renamed[key] ~= nil then
			holder.hotbar[slot] = renamed[key]
		end
	end
	return cooked
end

-- Naprawia dane z zapisu: wyrzuca nieznane przedmioty i śmieci, przycina stosy, nadaje brakujące uid, czyści odwołania.
-- Wołane raz przy wejściu do gry (config mógł się zmienić od zapisu).
function InventoryRules.sanitize(holder: Holder)
	if typeof(holder.nextUid) ~= "number" or holder.nextUid ~= holder.nextUid or holder.nextUid < 1 then
		holder.nextUid = 1
	end
	local clean: { ItemStack } = {}
	local seen: { [string]: boolean } = {}
	for _, stack in holder.inventory do
		local item = if typeof(stack) == "table" then Items.get(stack.id) else nil
		if item ~= nil and #clean < Inventory.Slots then
			local count = if typeof(stack.count) == "number" and stack.count == stack.count
				then math.floor(stack.count)
				else 0
			count = math.clamp(count, 0, if item.unique then 1 else item.stack)
			if count >= 1 then
				stack.count = count
				if item.unique then
					if typeof(stack.uid) ~= "string" or seen[stack.uid] then
						stack.uid = nextUid(holder)
					end
					seen[stack.uid] = true
					if item.charges ~= nil then
						stack.charges = math.clamp(math.floor(stack.charges or 0), 0, item.charges)
						stack.water = if stack.water == "Dirty" then "Dirty" else "Clean"
					end
				else
					stack.uid = nil
				end
				table.insert(clean, stack)
			end
		end
	end
	table.clear(holder.inventory)
	for i, stack in clean do
		holder.inventory[i] = stack
	end
	for slot, key in holder.hotbar do
		local slotNumber = tonumber(slot)
		if
			slotNumber == nil
			or slotNumber % 1 ~= 0
			or slotNumber < 1
			or slotNumber > Inventory.HotbarSlots
			or typeof(key) ~= "string"
			or InventoryRules.find(holder, key) == nil
		then
			holder.hotbar[slot] = nil
		end
	end
	local weaponKey = holder.equipped.weapon
	if weaponKey ~= nil and not InventoryRules.equipWeapon(holder, weaponKey) then
		holder.equipped.weapon = nil
	end
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function InventoryRules.selfTest(): number
	local failures = 0
	local function check(name: string, ok: boolean)
		if not ok then
			failures += 1
			warn(`[InventoryRules] {name}`)
		end
	end
	local function fresh(): Holder
		return { inventory = {}, hotbar = {}, equipped = { armor = {} }, nextUid = 1 }
	end

	local h = fresh()
	check(
		"stos: 12 mięsa = 10 + 2",
		InventoryRules.add(h, "DriedMeat", 12) == 12 and #h.inventory == 2 and h.inventory[2].count == 2
	)
	check("dolewa do niepełnego stosu", InventoryRules.add(h, "DriedMeat", 3) == 3 and h.inventory[2].count == 5)
	check("nieznany przedmiot", InventoryRules.add(h, "Nope", 1) == 0)
	check("NaN i zero", InventoryRules.add(h, "DriedMeat", 0 / 0) == 0 and InventoryRules.add(h, "DriedMeat", 0) == 0)

	h = fresh()
	InventoryRules.add(h, "RustySword", 1)
	InventoryRules.add(h, "Waterskin", 1)
	InventoryRules.add(h, "DriedMeat", 3)
	local sword = h.inventory[1]
	check("unikalny ma uid", sword.uid == "1" and h.inventory[2].uid == "2" and h.nextUid == 3)
	check("bukłak pełny i czysty", h.inventory[2].charges == 4 and h.inventory[2].water == "Clean")
	InventoryRules.autoHotbar(h)
	check(
		"autoHotbar: broń, bukłak, mięso",
		h.hotbar["1"] == "1" and h.hotbar["2"] == "2" and h.hotbar["3"] == "DriedMeat"
	)
	check(
		"setHotbar przenosi stos",
		InventoryRules.setHotbar(h, 5, "DriedMeat") and h.hotbar["3"] == nil and h.hotbar["5"] == "DriedMeat"
	)
	check(
		"setHotbar: zły slot i zły klucz",
		not InventoryRules.setHotbar(h, 7, "1") and not InventoryRules.setHotbar(h, 1, "zzz")
	)
	check("hotbarList", table.concat(InventoryRules.hotbarList(h), ",") == "1,2,0,0,3,0")
	check(
		"zakładanie broni",
		InventoryRules.equipWeapon(h, "1") and InventoryRules.equippedWeaponId(h) == "RustySword"
	)
	check("nie broń nie zakłada się", not InventoryRules.equipWeapon(h, "DriedMeat"))
	InventoryRules.move(h, 3, 1)
	check("move zmienia kolejność, pasek trzyma klucze", h.inventory[1].id == "DriedMeat" and h.hotbar["1"] == "1")
	check("move: zły indeks", not InventoryRules.move(h, 0, 1) and not InventoryRules.move(h, 1, 9))
	check(
		"usunięcie broni czyści pasek i założenie",
		InventoryRules.remove(h, "1", 1) == 1 and h.hotbar["1"] == nil and h.equipped.weapon == nil
	)

	-- jedzenie, picie
	local effect = InventoryRules.eat(h, "DriedMeat")
	check(
		"zjedzenie zabiera sztukę",
		effect ~= nil and effect.hunger == 20 and InventoryRules.countOf(h, "DriedMeat") == 2
	)
	check("bukłaka się nie je", InventoryRules.eat(h, "2") == nil)
	local sip, water = InventoryRules.sip(h, "2")
	check("łyk: ładunek i woda", sip ~= nil and sip.thirst == 25 and water == "Clean" and h.inventory[2].charges == 3)
	for _ = 1, 3 do
		InventoryRules.sip(h, "2")
	end
	check("pusty bukłak nie daje łyka", InventoryRules.sip(h, "2") == nil)
	check(
		"napełnianie",
		InventoryRules.fill(h, "Dirty") and h.inventory[2].charges == 4 and h.inventory[2].water == "Dirty"
	)
	check("pełny bukłak nie przyjmuje", not InventoryRules.fill(h, "Clean"))
	check("gotowanie wody", InventoryRules.boilWater(h) == 1 and h.inventory[2].water == "Clean")
	InventoryRules.sip(h, "2")
	check("dolewa czystej do czystej", InventoryRules.fill(h, "Clean") and h.inventory[2].water == "Clean")
	h.inventory[2].water = "Dirty"
	h.inventory[2].charges = 1
	InventoryRules.fill(h, "Clean")
	check("skażona + czysta = skażona", h.inventory[2].water == "Dirty")

	-- pieczenie
	h = fresh()
	InventoryRules.add(h, "RawMeat", 4)
	InventoryRules.add(h, "CookedMeat", 8)
	InventoryRules.setHotbar(h, 2, "RawMeat")
	check("pieczenie liczy sztuki", InventoryRules.cook(h) == 4)
	check(
		"po upieczeniu scalone 10 + 2",
		InventoryRules.countOf(h, "CookedMeat") == 12 and #h.inventory == 2 and h.inventory[1].count == 10
	)
	check("pasek podąża za nowym id", h.hotbar["2"] == "CookedMeat")
	check("nic do upieczenia", InventoryRules.cook(h) == 0)

	-- pojemność i waga
	h = fresh()
	for _ = 1, Inventory.Slots + 3 do
		InventoryRules.add(h, "Pickaxe", 1)
	end
	check("limit slotów", #h.inventory <= Inventory.Slots)
	h = fresh()
	check("limit wagi ucina", InventoryRules.add(h, "BeastBone", 200) == math.floor(Inventory.MaxWeight / 0.5))
	check(
		"waga i ruch przy limicie",
		math.abs(InventoryRules.weight(h) - Inventory.MaxWeight) < 1e-6
			and math.abs(InventoryRules.moveMult(h) - Inventory.MinMoveMult) < 1e-6
	)
	h = fresh()
	InventoryRules.add(h, "DriedMeat", 5)
	check("lekki ekwipunek nie spowalnia", InventoryRules.moveMult(h) == 1)

	-- removeById
	h = fresh()
	InventoryRules.add(h, "DriedMeat", 15)
	check(
		"removeById z kilku stosów",
		InventoryRules.removeById(h, "DriedMeat", 12) == 12 and InventoryRules.countOf(h, "DriedMeat") == 3
	)

	-- sanitize
	h = fresh()
	h.inventory = {
		{ id = "DriedMeat", count = 999 },
		{ id = "Nope", count = 1 },
		{ id = "RustySword", count = 5, uid = "7" },
		{ id = "Waterskin", count = 1, uid = "7", charges = 99, water = "x" },
		{ id = "Brightleaf", count = -1 },
	}
	h.hotbar = { ["1"] = "7", ["9"] = "DriedMeat", ["2"] = "ghost" }
	h.equipped.weapon = "ghost"
	InventoryRules.sanitize(h)
	check("sanitize: stos przycięty, nieznane i ujemne wyrzucone", #h.inventory == 3 and h.inventory[1].count == 10)
	check(
		"sanitize: duplikat uid dostał nowy, bukłak przycięty",
		h.inventory[2].count == 1
			and h.inventory[3].uid ~= "7"
			and h.inventory[3].charges == 4
			and h.inventory[3].water == "Clean"
	)
	check(
		"sanitize: pasek i broń bez duchów",
		h.hotbar["9"] == nil and h.hotbar["2"] == nil and h.equipped.weapon == nil
	)
	return failures
end

return InventoryRules
