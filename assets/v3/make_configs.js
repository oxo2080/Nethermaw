// Generuje src/shared/Config/UiV3.luau i ClothesV3.luau z assets/v3/asset_ids.json (+ stan 0 ubrań z assets/v2).
// Uruchom: node assets/v3/make_configs.js   (Palette z Modele/Nethermaw_V3/UI/Palette.json)
const fs = require("fs");
const v3 = JSON.parse(fs.readFileSync("assets/v3/asset_ids.json", "utf8"));
const v2 = JSON.parse(fs.readFileSync("assets/v2/asset_ids.json", "utf8"));
const pal = JSON.parse(fs.readFileSync("Modele/Nethermaw_V3/UI/Palette.json", "utf8"));
const rb = (id) => `"rbxassetid://${id}"`;
const color = (hex) => `Color3.fromRGB(${parseInt(hex.slice(0, 2), 16)}, ${parseInt(hex.slice(2, 4), 16)}, ${parseInt(hex.slice(4, 6), 16)})`;

const FRAMES = ["Default", "Hover", "Pressed", "Selected", "Disabled", "Danger", "Panel", "Input"];
const FILLS = ["Empty", "HP", "Hunger", "Rhythm", "Stamina", "Thirst", "XP"];
const ICONS = Object.keys(v3.ui).filter((k) => k.startsWith("Icon_")).map((k) => k.slice(5)).sort();

let ui = `--!strict
-- Grafika UI V3 (paczka Nethermaw_V3/UI, wgrana 2026-12-19). GENEROWANE przez assets/v3/make_configs.js — nie edytować ręcznie.
-- Ramki 64×32 do 9-slice: marginesy 12 px, środek od (12,12) do (52,20). Fill_* mają 16×8, Icon_* 16×16, Sigil 32×32
-- (skalowanie tylko całkowite, PixelImage). Brand to malowana grafika (gładka, bez PixelImage). Zapas: Config/UiV2.
return table.freeze({
	Frame = {
${FRAMES.map((k) => `\t\t${k} = ${rb(v3.ui[k])},`).join("\n")}
	},
	FrameSize = Vector2.new(64, 32),
	SliceCenter = Rect.new(12, 12, 52, 20),
	-- Kolor środka ramki (tło przycisku/pola): pierwsza barwa z Palette.json; Panel ma alfa (ostatnie 2 znaki).
	FillColor = {
${FRAMES.map((k) => `\t\t${k} = ${color(pal[k][0])},`).join("\n")}
	},
	PanelAlpha = ${(1 - parseInt(pal.Panel[0].slice(6, 8), 16) / 255).toFixed(3)}, -- przezroczystość tła panelu
	Fill = {
${FILLS.map((k) => `\t\t${k} = ${rb(v3.ui["Fill_" + k])},`).join("\n")}
	},
	FillSize = Vector2.new(16, 8),
	Icon = {
${ICONS.map((k) => `\t\t${k} = ${rb(v3.ui["Icon_" + k])},`).join("\n")}
	},
	IconSize = 16,
	Sigil = ${rb(v3.ui.Sigil)},
	SigilSize = 32,
	Brand = {
		Background = ${rb(v3.brand.Brink)}, -- 1672×941, ciemna lewa strona na logo i przyciski
		BackgroundSize = Vector2.new(1672, 941),
		Logo = ${rb(v3.brand.Nethermaw)}, -- 2172×724, przezroczyste tło
		LogoAspect = ${(2172 / 724).toFixed(4)},
	},
})
`;
fs.writeFileSync("src/shared/Config/UiV3.luau", ui);

const sets = {};
for (const name of ["Recruit", "Gatherer", "Smith", "Alchemist"]) {
	sets[name] = {};
	for (const kind of ["shirt", "pants"]) {
		const zero = v2.clothes[name][kind][0]; // stan 0 jest pikselowo identyczny z V2 (verify.cjs) — zostaje stare ID
		sets[name][kind] = [zero, ...v3.clothes[name][kind]];
		if (sets[name][kind].length !== 4) throw new Error(name + kind);
	}
}
let cl = `--!strict
-- Ubrania V3 (paczka Nethermaw_V3): 4 stany zniszczenia na zestaw (0 = nowe, 1–3 = brud, pęknięty szew, ubytki z nitkami).
-- Stan 0 to dotychczasowe ID z V2 (pikselowo identyczne), stany 1–3 to nowe szablony. GENEROWANE przez assets/v3/make_configs.js.
-- Zapas: Config/ClothesV2 (to samo API).
local ClothesV3 = {}

ClothesV3.Sets = {
${Object.entries(sets).map(([n, s]) => `\t${n} = {\n\t\tshirt = {\n${s.shirt.map((i) => `\t\t\t${rb(i)},`).join("\n")}\n\t\t},\n\t\tpants = {\n${s.pants.map((i) => `\t\t\t${rb(i)},`).join("\n")}\n\t\t},\n\t},`).join("\n")}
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
`;
fs.writeFileSync("src/shared/Config/ClothesV3.luau", cl);
const bald = JSON.parse(fs.readFileSync("Modele/Nethermaw_V3/Bald.json", "utf8"));
const names = Object.keys(bald).sort();
fs.writeFileSync("src/shared/Config/BaldFitV3.luau", `--!strict
-- Przesunięcia pionowe (study) nasad czułków i diademów na GŁOWIE BEZ WŁOSÓW. WYGENEROWANE z Modele/Nethermaw_V3/Bald.json przez assets/v3/make_configs.js.
-- To próbne wartości policzone z odległości wierzchołków od przybliżonej głowy; stosować tylko, gdy obie warstwy włosów są puste,
-- dodać do środka z Config/RacePiecesV2 JEDEN raz i nie zmieniać rozmiaru. Pióropusze 03 i 05 pominięto (przesunięcie pionowe nie daje wiarygodnego mocowania).
return table.freeze({
${names.map((n) => `\t["${n}"] = ${bald[n].offsetY},`).join("\n")}
})
`);
console.log("ok", ICONS.join(","));
