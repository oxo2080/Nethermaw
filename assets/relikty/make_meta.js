// Czyta paczkę „Relikty popiołu II” (Modele/Relikty_Popiolu_II/GLB/*/*.glb — modele kolegi, tu tylko CZYTANE)
// i zapisuje src/shared/Config/RacePieces.luau: dla każdego akcesorium punkt zaczepienia, środek siatki i rozmiar w studach.
// Środek i rozmiar są w układzie z pliku (osie Robloxa, początek siatki = punkt zaczepienia). 1 stud = 0,28 m (potwierdzone
// przesunięciami zaczepów w plikach Zestawy/*.glb: szyja 0,28 m = 1 stud nad środkiem tułowia).
// Uruchom: node assets/relikty/make_meta.js
const fs = require("fs");
const path = require("path");

const ROOT = path.join(__dirname, "..", "..", "Modele", "Relikty_Popiolu_II", "GLB");
const OUT = path.join(__dirname, "..", "..", "src", "shared", "Config", "RacePieces.luau");
const STUD = 0.28;
const ATTACHMENTS = new Set(["FaceFrontAttachment", "HatAttachment", "NeckAttachment", "BodyBackAttachment", "WaistBackAttachment"]);

const rows = [];
for (const dir of fs.readdirSync(ROOT).sort()) {
	for (const file of fs.readdirSync(path.join(ROOT, dir)).sort()) {
		if (!file.endsWith(".glb")) continue;
		const buf = fs.readFileSync(path.join(ROOT, dir, file));
		const json = JSON.parse(buf.slice(20, 20 + buf.readUInt32LE(12)).toString("utf8"));
		if (json.nodes.length !== 1 || json.meshes.length !== 1) throw new Error(`${file}: oczekiwano jednego węzła i jednej siatki`);
		const attachment = json.nodes[0].extras && json.nodes[0].extras.Attachment;
		if (!ATTACHMENTS.has(attachment)) throw new Error(`${file}: nieznany zaczep ${attachment}`);
		const mn = [1e9, 1e9, 1e9];
		const mx = [-1e9, -1e9, -1e9];
		for (const prim of json.meshes[0].primitives) {
			const a = json.accessors[prim.attributes.POSITION];
			for (let i = 0; i < 3; i++) {
				mn[i] = Math.min(mn[i], a.min[i]);
				mx[i] = Math.max(mx[i], a.max[i]);
			}
		}
		const f = (v) => (Math.round((v / STUD) * 10000) / 10000).toString();
		const center = mn.map((v, i) => f((v + mx[i]) / 2));
		const size = mn.map((v, i) => f(mx[i] - v));
		rows.push(`\t["${file.replace(/\.glb$/, "")}"] = { attachment = "${attachment}", center = Vector3.new(${center.join(", ")}), size = Vector3.new(${size.join(", ")}) },`);
	}
}

const text = `--!strict
-- WYGENEROWANE przez assets/relikty/make_meta.js z paczki Modele/Relikty_Popiolu_II/GLB — nie edytować ręcznie.
-- Akcesoria ras (modele kolegi): punkt zaczepienia (nazwa załącznika R6), środek siatki względem punktu zaczepienia i rozmiar, w studach.
-- Szablony MeshPart leżą w ReplicatedStorage/Assets/RacePieces/<nazwa>. Strukturę zestawów opisuje Config/RaceSets.
export type Piece = { attachment: string, center: Vector3, size: Vector3 }

return table.freeze({
${rows.join("\n")}
}) :: { [string]: Piece }
`;
fs.writeFileSync(OUT, text);
console.log(`zapisano ${rows.length} akcesoriów → ${OUT}`);
