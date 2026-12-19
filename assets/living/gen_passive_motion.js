// Generuje src/shared/Config/PassiveMotion.luau z Modele/Living_R6 (Motion.json + manifest.json).
// Uruchom: node assets/living/gen_passive_motion.js
// Ścieżki ruchu to lokalne delty (translacja w studach + kwaternion) węzłów dekoracji względem ich pivota; ten skrypt
//  - zostawia tylko ścieżki, do których są przypisane elementy z gry (mapowanie BINDINGS niżej),
//  - zmniejsza próbkowanie 24 kl./s → co 3 klatki (49 próbek na cykl 6 s; ostatnia = pierwsza),
//  - zapisuje tylko kanały, które się zmieniają (qw liczy gra z części wektorowej),
//  - dla elementów, które w grze są jedną siatką obu stron (np. kolce na obu skrzydłach), tworzy ścieżkę symetryczną
//    (średnia translacji Y/Z i obrotu wokół X z lewej i prawej strony — składowe antysymetryczne się znoszą).
// Nie edytuje modeli. Pivoty węzłów pochodzą z manifest.json (układ rig.js: środek tułowia w początku, przód −Z, study).
const fs = require("fs");
const path = require("path");
const root = path.join(__dirname, "..", "..");
const pack = path.join(root, "Modele", "Living_R6");
const manifest = JSON.parse(fs.readFileSync(path.join(pack, "manifest.json"), "utf8"));
const motion = JSON.parse(fs.readFileSync(path.join(pack, "Motion.json"), "utf8"));

const STEP = 3; // co 3 klatki
const EPS = 0.0004;
const HEAD_CENTER = [0, 1.5, 0]; // środek części Head w układzie rig (tułów w początku)

const nodes = {};
for (const e of manifest) for (const [name, parent, p] of e.pivots) if (!nodes[name]) nodes[name] = { parent, p };

// Ścieżka węzła z dowolnego pliku, który go ma (ta sama nazwa = ta sama ścieżka w obrębie linii; bierzemy pierwszy plik z węzłem)
function trackOf(node, line) {
	for (const e of manifest) {
		if (line && e.line !== line) continue;
		const b = motion.bindings[e.file];
		if (b && b[node] !== undefined) return motion.tracks[b[node]];
	}
	throw new Error("brak ścieżki węzła " + node);
}

const tracks = [];
const trackKeys = new Map();
function addTrack(frames) {
	const sampled = [];
	for (let i = 0; i < frames.length; i += STEP) sampled.push(frames[i]);
	const chans = ["dx", "dy", "dz", "qx", "qy", "qz"];
	const out = {};
	let any = false;
	chans.forEach((c, k) => {
		const col = sampled.map((f) => f[k]);
		const lo = Math.min(...col), hi = Math.max(...col);
		if (hi - lo > EPS || Math.abs(lo) > EPS) { out[c] = col.map((x) => +x.toFixed(5)); if (hi - lo > EPS) any = true; }
	});
	if (!any) return -1;
	const key = JSON.stringify(out);
	if (!trackKeys.has(key)) { trackKeys.set(key, tracks.length); tracks.push(out); }
	return trackKeys.get(key) + 1; // indeks Luau od 1
}
function symTrack(a, b) {
	const f = a.map((fa, i) => {
		const fb = b[i];
		return [0, (fa[1] + fb[1]) / 2, (fa[2] + fb[2]) / 2, (fa[3] + fb[3]) / 2, 0, 0, 1, 1, 1, 1];
	});
	return addTrack(f);
}

const bindings = {};
function partLocal(parent, p) {
	return parent === "Head" ? p.map((v, i) => v - HEAD_CENTER[i]) : p;
}
function one(key, node, opts = {}) {
	const n = nodes[node];
	const t = addTrack(trackOf(node, opts.line));
	if (t < 0) return;
	bindings[key] = { part: n.parent, pivot: partLocal(n.parent, n.p), track: t, rot: opts.rot, pos: opts.pos };
}
function sym(key, left, right, opts = {}) {
	const a = nodes[left], b = nodes[right];
	const t = symTrack(trackOf(left, opts.line), trackOf(right, opts.line));
	if (t < 0) return;
	const p = a.p.map((v, i) => (v + b.p[i]) / 2);
	bindings[key] = { part: a.parent, pivot: partLocal(a.parent, p), track: t, rot: opts.rot, pos: opts.pos };
}
// Rozdzielone skrzydła (Assets/WingsV2: Left/Right na Motor6D "WingMotor"): osobne ścieżki L/R, zawias z modelu.
function wing(key, nodeL, nodeR) {
	for (const [role, node] of [["Left", nodeL], ["Right", nodeR]]) {
		const t = addTrack(trackOf(node));
		if (t >= 0) bindings[key + ":" + role] = { part: "Torso", pivot: null, track: t, joint: "WingMotor" };
	}
}

// ── Relikty popiołu II (zestawy linii): nazwa elementu = nazwa węzła ─────────────────────
for (const k of ["01_FaceFront_Jezyk", "01_Hat_Diadem", "01_Neck_Luski", "01_WaistBack_Ogon"]) one(k, k);
for (const k of ["02_Hat_Czulki", "02_Neck_Gorget", "02_WaistBack_Odwlok", "09_Hat_Czulki", "09_Neck_Gorget", "09_WaistBack_Odwlok"]) one(k, k);
sym("02_BodyBack_Lotki", "02_BodyBack_Lotki_L", "02_BodyBack_Lotki_R");
sym("09_BodyBack_Platki", "09_BodyBack_Platki_L", "09_BodyBack_Platki_R");
for (const k of ["03", "05"]) {
	for (const s of ["Hat_Pioropusze", "Neck_Kryza", "WaistBack_Sterowki"]) one(`${k}_${s}`, `${k}_${s}`);
	wing(`${k}_BodyBack_Skrzydla`, `${k}_BodyBack_Skrzydla_L`, `${k}_BodyBack_Skrzydla_R`);
}
for (const k of ["04", "08"]) {
	for (const s of ["Hat_Wasy", "Neck_Karapaks"]) one(`${k}_${s}`, `${k}_${s}`);
	sym(`${k}_BodyBack_Pokrywy`, `${k}_BodyBack_Pokrywy_L`, `${k}_BodyBack_Pokrywy_R`);
}
for (const s of ["Hat_Pierzaste_czulki", "Neck_Puch"]) one("06_" + s, "06_" + s);
wing("06_BodyBack_Skrzydla_lunuli", "06_BodyBack_Skrzydla_lunuli_L", "06_BodyBack_Skrzydla_lunuli_R");
for (const s of ["Hat_Korona_Tkacza", "Neck_Obroza", "WaistBack_Kokon"]) one("07_" + s, "07_" + s);
sym("07_BodyBack_Dodatkowe_ramiona", "07_BodyBack_Dodatkowe_ramiona_L", "07_BodyBack_Dodatkowe_ramiona_R");

// ── Cechy V1 (Config/TraitMeshes, jedna siatka na miejsce): przybliżenie sztywną bryłą ─────────
// Ogon Beastkin to jedna siatka, a w pakiecie jest łańcuch 8 segmentów: obracamy całą siatkę w nasadzie, rot = wzmocnienie kąta
// (tip ogona ma przebyć drogę zbliżoną do łańcucha). Gdy powstaną osobne segmenty, trzeba zamienić na łańcuch.
one("Lupine_2", "Tail_0", { line: "Lupine", rot: 3 });
one("Feline_2", "Tail_0", { line: "Feline", rot: 3 });
one("Ursine_2", "Tail_0", { line: "Ursine", rot: 2 });
for (const [k, l] of [["Lupine_1", "Lupine"], ["Feline_1", "Feline"], ["Ursine_1", "Ursine"]]) sym(k, "Ear-1", "Ear1", { line: l });
sym("Tideborn_1", "Gill-1", "Gill1", { line: "Tideborn" });
for (const k of ["Mycelian_1", "Mycelian_2", "Mycelian_3"]) one(k, "Canopy");
for (const k of ["Florakin_1", "Florakin_2", "Florakin_3"]) sym(k, "Leaf-1_0", "Leaf1_0");

// ── zapis Luau ────────────────────────────────────────────────────────────────
const num = (x) => (Math.abs(x) < 1e-9 ? "0" : String(x));
const vec = (p) => `Vector3.new(${p.map((v) => num(+v.toFixed(4))).join(", ")})`;
let out = `--!strict
-- WYGENEROWANE przez assets/living/gen_passive_motion.js z Modele/Living_R6 (Motion.json, manifest.json) — nie edytować ręcznie.
-- Ścieżki ruchu pasywnego dekoracji ras (cykl ${motion.seconds} s, ${Math.floor(144 / STEP) + 1} próbek, ostatnia = pierwsza). Kanały: dx dy dz (study) i qx qy qz (kwaternion;
-- qw liczy Util/PassiveMotion). Ruch jest lokalny względem pivota; Bindings wiążą element z gry (nazwa siatki z Assets/RacePieces*, Assets/Traits
-- albo „zestaw:Left/Right” dla rozdzielonych skrzydeł) ze ścieżką, częścią R6 i pivotem w układzie tej części.
export type Track = { dx: { number }?, dy: { number }?, dz: { number }?, qx: { number }?, qy: { number }?, qz: { number }? }
export type Binding = { part: string, pivot: Vector3?, track: number, rot: number?, pos: number?, joint: string? }

local Tracks: { Track } = {
`;
for (const t of tracks) {
	out += "\t{ " + Object.entries(t).map(([c, col]) => `${c} = { ${col.map(num).join(", ")} }`).join(", ") + " },\n";
}
out += `}

local Bindings: { [string]: Binding } = {
`;
for (const [k, b] of Object.entries(bindings).sort()) {
	out += `\t["${k}"] = { part = "${b.part}", pivot = ${b.pivot ? vec(b.pivot) : "nil"}, track = ${b.track}${b.rot ? `, rot = ${b.rot}` : ""}${b.pos ? `, pos = ${b.pos}` : ""}${b.joint ? `, joint = "${b.joint}"` : ""} },\n`;
}
out += `}

return table.freeze({
	Duration = ${motion.seconds},
	Samples = ${Math.floor(144 / STEP) + 1},
	Tracks = Tracks,
	Bindings = Bindings,
})
`;
fs.writeFileSync(path.join(root, "src", "shared", "Config", "PassiveMotion.luau"), out);
console.log(`tracks ${tracks.length}, bindings ${Object.keys(bindings).length}, ${(out.length / 1024).toFixed(1)} KB`);
