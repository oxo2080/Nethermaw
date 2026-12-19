// Generuje src/shared/Config/FaceTextures.luau z v2_asset_ids.json (wynik uploadu, scalany przez merge_ids.js).
// Kolejność list = kolejność w Config/Looks (numery w zapisie) — tylko dopisywać na końcu.
const fs = require("fs");
const path = require("path");
const ids = JSON.parse(fs.readFileSync(path.join(__dirname, "v2_asset_ids.json"), "utf8"));
const need = (n) => { if (!ids[n]) throw new Error("brak ID: " + n); return ids[n]; };
const EYES = ["Classic", "Sharp", "Soft", "Sleepy", "Wide", "Narrow", "Droopy", "Cat", "Doll", "Fierce", "Hooded", "Tired", "Monolid", "Lashed",
	"Starry", "Feral", "Crosshair", "Halo", "Hollow", "Lunar", "Gem", "Sigil", "Fractured", "Bloom", "Hypno", "Madness", "Abyssal", "Fiend"];
const BROWS = ["Classic", "Neutral", "Angry", "Worried", "Thick", "Raised", "Arched", "Thin", "Furrowed", "Slanted", "Scarred", "Bushy", "Dots"];
const MOUTHS = ["Neutral", "Smile", "Smirk", "Frown", "Open", "Grit", "Grin", "Pout", "Fang", "Wavy", "Gasp", "Sneer", "Tight", "Cat"];
const NOSES = ["Dot", "Hook", "Line", "Button", "Bridge"];
const MARKS = ["EyeScar", "CheekScar", "CrossScar", "NoseScar", "ClawScars", "Stitches", "MouthScar", "Bandage", "Tear", "Mole", "WarPaint", "Fangs", "SealLines", "Dots", "Sigil", "Crescent", "AbyssCracks", "Freckles", "Blush", "Burn", "BrowScar", "LipScar", "JawScar", "SlashScars", "Whiskers", "Chevrons", "ThirdEye", "Star", "Heart", "Mask", "TearStreaks", "Bruise", "BeautyMark", "Rune", "AbyssVeins", "Trinity"];
const f = (n) => (n === "Classic" ? "UserFixed" : n); // Classic = szkic użytkownika
let o = `--!strict
-- Tekstury twarzy (Texture na paskach wokół głowy R6, ResampleMode Pixelated). Rysowane w 512, zapis 1024, przezroczyste tło.
-- WYGENEROWANE przez assets/faces/make_facetextures.js z assets/faces/v2_asset_ids.json — nie edytować ręcznie.
-- Warstwy: eyes (białka, kontury, odblask), irisL / irisR (szare — barwione Color3 kolorem oczu); male = zestaw męski, brows, nose, mouth, marks.

local function id(n: string): string
	return \`rbxassetid://{n}\`
end

return table.freeze({
	Eyes = table.freeze({
`;
// male = wersja męska (bez rzęs i kreski, płaska powieka) — CharacterLook wybiera ją dla płci Male
const set = (e, sfx) => `eyes = id("${need("eyes_" + f(e) + sfx)}"), irisL = id("${need("irisL_" + f(e) + sfx)}"), irisR = id("${need("irisR_" + f(e) + sfx)}")`;
for (const e of EYES) o += `\t\t${e} = { ${set(e, "")}, male = { ${set(e, "_M")} } },\n`;
o += `\t}),\n`;
for (const [name, list, pre] of [["Brows", BROWS, "brows_"], ["Noses", NOSES, "nose_"], ["Mouths", MOUTHS, "mouth_"], ["Marks", MARKS, "face_"]]) {
	o += `\t${name} = table.freeze({\n`;
	for (const n of list) o += `\t\t${n} = id("${need(pre + f(n))}"),\n`;
	o += `\t}),\n`;
}
o += `})\n`;
fs.writeFileSync(path.join(__dirname, "../../src/shared/Config/FaceTextures.luau"), o);
// formatowanie jak reszta src (stylua --check przed oddaniem kodu)
const out = path.join(__dirname, "../../src/shared/Config/FaceTextures.luau");
require("child_process").execFileSync(path.join(process.env.USERPROFILE || "", ".rokit/bin/stylua"), [out], { stdio: "inherit" });
console.log("FaceTextures.luau ok");
