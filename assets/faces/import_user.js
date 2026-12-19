// Import ręcznie rysowanych warstw twarzy: assets/faces/user512/<warstwa>_<Nazwa>.png (512×512, przezroczyste tło)
// → assets/faces/v2/ (1024, powiększenie ×2 najbliższym sąsiadem). facegen.js tych plików nie nadpisuje.
// Użycie: node assets/faces/import_user.js  → wypisuje pliki do wgrania; potem upload, merge_ids.js, make_facetextures.js.
// Najpierw sprawdza wszystko; przy błędzie nic nie zapisuje.
const fs = require("fs");
const path = require("path");
const { readPng, writePng } = require("./png");

const N = 512;
const MARGIN = 88; // boki głowy R6 są zaokrąglone — przy krawędzi tekstura się „łamie”
const SRC = path.join(__dirname, "user512");
const OUT = path.join(__dirname, "v2");
const ids = JSON.parse(fs.readFileSync(path.join(__dirname, "v2_asset_ids.json"), "utf8"));
const NAME = /^(eyes|irisL|irisR|brows|nose|mouth|face)_([A-Za-z0-9]+)\.png$/;

const files = fs.existsSync(SRC) ? fs.readdirSync(SRC).filter((f) => f.toLowerCase().endsWith(".png")) : [];
const errors = [], warnings = [], ready = [];
for (const file of files) {
	const m = NAME.exec(file);
	if (!m) { errors.push(`${file}: zła nazwa — ma być <eyes|irisL|irisR|brows|nose|mouth|face>_<Nazwa>.png`); continue; }
	const [, kind, name] = m;
	const { width, height, rgba } = readPng(path.join(SRC, file));
	if (width !== N || height !== N) { errors.push(`${file}: ${width}×${height}, ma być ${N}×${N}`); continue; }
	let transparent = false, inMargin = false, colorful = false;
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		const o = (y * N + x) * 4, a = rgba[o + 3];
		if (a < 255) transparent = true;
		if (!a) continue;
		if (x < MARGIN || x >= N - MARGIN) inMargin = true;
		if (Math.max(Math.abs(rgba[o] - rgba[o + 1]), Math.abs(rgba[o + 1] - rgba[o + 2])) > 24) colorful = true;
	}
	if (!transparent) errors.push(`${file}: brak przezroczystego tła (ukryj warstwy _SKORA/_PODKLAD przy eksporcie)`);
	if (inMargin && kind !== "mouth" && kind !== "nose") errors.push(`${file}: rysunek wchodzi w boczny margines ${MARGIN} px (czerwone pasy w szablonie)`);
	if (colorful && kind.startsWith("iris")) warnings.push(`${file}: tęczówka ma kolor — gra ją barwi, rysuj w odcieniach szarości`);
	if (kind === "eyes") for (const k of ["irisL", "irisR"]) if (!files.includes(`${k}_${name}.png`)) warnings.push(`${file}: brak ${k}_${name}.png — zostanie stara tęczówka z generatora`);
	const outName = `${kind}_${name === "Classic" ? "UserFixed" : name}`; // Classic = pierwsza pozycja listy (dawny szkic)
	if (!ids[outName]) warnings.push(`${file}: nowa nazwa „${name}” — trzeba ją dopisać do Config/Looks, Strings i make_facetextures.js`);
	ready.push({ outName, rgba });
}
for (const w of warnings) console.warn("UWAGA  " + w);
if (errors.length) {
	for (const e of errors) console.error("BŁĄD   " + e);
	console.error(`Nic nie zapisano (${errors.length} błędów).`);
	process.exit(1);
}
for (const { outName, rgba } of ready) {
	const big = Buffer.alloc(N * N * 16);
	for (let y = 0; y < N * 2; y++) for (let x = 0; x < N * 2; x++) rgba.copy(big, (y * N * 2 + x) * 4, ((y >> 1) * N + (x >> 1)) * 4, ((y >> 1) * N + (x >> 1)) * 4 + 4);
	writePng(path.join(OUT, outName + ".png"), N * 2, N * 2, big);
	console.log("ok     v2/" + outName + ".png");
}
console.log(`${ready.length} plików gotowych do wgrania.`);
