--!strict
-- Ubrania V2 (paczka Nethermaw_V2): 4 stany zniszczenia na zestaw (0 = nowe, 1–3 = coraz bardziej podarte).
-- GENEROWANE z assets/v2/asset_ids.json — nie edytuj ręcznie.
local ClothesV2 = {}

ClothesV2.Sets = {
	Gatherer = {
		shirt = {
			"rbxassetid://124123307512355",
			"rbxassetid://123329634324439",
			"rbxassetid://89621073662724",
			"rbxassetid://122028608857623",
		},
		pants = {
			"rbxassetid://127185625139419",
			"rbxassetid://94364347233829",
			"rbxassetid://91691849248678",
			"rbxassetid://110542503368469",
		},
	},
	Smith = {
		shirt = {
			"rbxassetid://75668252534783",
			"rbxassetid://110187708466825",
			"rbxassetid://129800605063140",
			"rbxassetid://94196513363970",
		},
		pants = {
			"rbxassetid://82848722088164",
			"rbxassetid://101494712735553",
			"rbxassetid://119030960179898",
			"rbxassetid://112674683048261",
		},
	},
	Alchemist = {
		shirt = {
			"rbxassetid://103736289234843",
			"rbxassetid://110276361374554",
			"rbxassetid://134600979124355",
			"rbxassetid://108777044178162",
		},
		pants = {
			"rbxassetid://137233743660626",
			"rbxassetid://76552958007689",
			"rbxassetid://87096696112111",
			"rbxassetid://108395927276777",
		},
	},
	Recruit = {
		shirt = {
			"rbxassetid://121884577531124",
			"rbxassetid://104931756306432",
			"rbxassetid://104728478753858",
			"rbxassetid://140477324490170",
		},
		pants = {
			"rbxassetid://73089164987035",
			"rbxassetid://83765654666084",
			"rbxassetid://137714461702731",
			"rbxassetid://98268567789260",
		},
	},
} :: { [string]: { shirt: { string }, pants: { string } } }

-- stan 0..3 -> indeks 1..4
function ClothesV2.shirt(outfitId: string, state: number): string?
	local set = ClothesV2.Sets[outfitId]
	return set and set.shirt[math.clamp(math.floor(state), 0, 3) + 1]
end

function ClothesV2.pants(outfitId: string, state: number): string?
	local set = ClothesV2.Sets[outfitId]
	return set and set.pants[math.clamp(math.floor(state), 0, 3) + 1]
end

return ClothesV2
