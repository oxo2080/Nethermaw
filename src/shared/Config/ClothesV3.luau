--!strict
-- Ubrania V3 (paczka Nethermaw_V3): 4 stany zniszczenia na zestaw (0 = nowe, 1–3 = brud, pęknięty szew, ubytki z nitkami).
-- Stan 0 to dotychczasowe ID z V2 (pikselowo identyczne), stany 1–3 to nowe szablony. GENEROWANE przez assets/v3/make_configs.js.
-- Zapas: Config/ClothesV2 (to samo API).
local ClothesV3 = {}

ClothesV3.Sets = {
	Recruit = {
		shirt = {
			"rbxassetid://121884577531124",
			"rbxassetid://127815458804004",
			"rbxassetid://107821658523873",
			"rbxassetid://132108017338185",
		},
		pants = {
			"rbxassetid://73089164987035",
			"rbxassetid://109117052402434",
			"rbxassetid://81440170311693",
			"rbxassetid://102616135407060",
		},
	},
	Gatherer = {
		shirt = {
			"rbxassetid://124123307512355",
			"rbxassetid://140187067643283",
			"rbxassetid://129044519114542",
			"rbxassetid://83922229224949",
		},
		pants = {
			"rbxassetid://127185625139419",
			"rbxassetid://86675212897150",
			"rbxassetid://108962846374975",
			"rbxassetid://124906571713055",
		},
	},
	Smith = {
		shirt = {
			"rbxassetid://75668252534783",
			"rbxassetid://72002713242790",
			"rbxassetid://139145265677510",
			"rbxassetid://132104732054761",
		},
		pants = {
			"rbxassetid://82848722088164",
			"rbxassetid://115444379837575",
			"rbxassetid://86837922388384",
			"rbxassetid://83048717387419",
		},
	},
	Alchemist = {
		shirt = {
			"rbxassetid://103736289234843",
			"rbxassetid://89853451890709",
			"rbxassetid://137144668184769",
			"rbxassetid://107418097789664",
		},
		pants = {
			"rbxassetid://137233743660626",
			"rbxassetid://130673265329332",
			"rbxassetid://132513144513351",
			"rbxassetid://137044718364347",
		},
	},
} :: { [string]: { shirt: { string }, pants: { string } } }

-- stan 0..3 -> indeks 1..4
function ClothesV3.shirt(outfitId: string, state: number): string?
	local set = ClothesV3.Sets[outfitId]
	return set and set.shirt[math.clamp(math.floor(state), 0, 3) + 1]
end

function ClothesV3.pants(outfitId: string, state: number): string?
	local set = ClothesV3.Sets[outfitId]
	return set and set.pants[math.clamp(math.floor(state), 0, 3) + 1]
end

return ClothesV3
