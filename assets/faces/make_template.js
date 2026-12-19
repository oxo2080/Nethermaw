// Szablon do ręcznego rysowania twarzy w 512×512: template/guides.png (marginesy, linie) + template/reference.png (obecna twarz jako podkład).
// Użycie: node assets/faces/make_template.js  (potem warstwy złożone w Photopea → template/twarz_512.psd)
const fs = require("fs");
const path = require("path");
const { readPng, writePng } = require("./png");

const N = 512;
const MARGIN = 88; // = 22 px siatki projektowej 128; boki głowy R6 są zaokrąglone
const DIR = path.join(__dirname, "template");
fs.mkdirSync(DIR, { recursive: true });

// prowadnice
const g = Buffer.alloc(N * N * 4);
const set = (x, y, c) => { const o = (y * N + x) * 4; g[o] = c[0]; g[o + 1] = c[1]; g[o + 2] = c[2]; g[o + 3] = c[3]; };
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) if (x < MARGIN || x >= N - MARGIN) set(x, y, [220, 40, 40, 70]); // nie rysować
for (let y = 0; y < N; y++) set(N / 2, y, [40, 200, 220, 160]); // oś symetrii
for (const [y, c] of [[126, [240, 200, 60, 160]], [180, [60, 220, 90, 160]], [300, [240, 140, 60, 160]], [368, [220, 80, 200, 160]]]) // brwi, oczy, nos, usta
	for (let x = MARGIN; x < N - MARGIN; x++) if (x % 4 < 2) set(x, y, c);
writePng(path.join(DIR, "guides.png"), N, N, g);

// podkład: obecna twarz z generatora (v2 jest 1024 = 512 ×2, więc co drugi piksel to dokładny obraz)
const ref = Buffer.alloc(N * N * 4);
const tint = [122, 82, 50];
for (const [file, color] of [["eyes_Sharp"], ["irisL_Sharp", tint], ["irisR_Sharp", tint], ["brows_Neutral"], ["nose_Dot"], ["mouth_Neutral"]]) {
	const { width, rgba } = readPng(path.join(__dirname, "v2", file + ".png"));
	const k = width / N;
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		const s = (y * k * width + x * k) * 4;
		if (!rgba[s + 3]) continue;
		const o = (y * N + x) * 4;
		for (let i = 0; i < 3; i++) ref[o + i] = color ? Math.round((rgba[s + i] * color[i]) / 255) : rgba[s + i];
		ref[o + 3] = rgba[s + 3];
	}
}
writePng(path.join(DIR, "reference.png"), N, N, ref);
console.log("template ok");
