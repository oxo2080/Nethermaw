// Generator warstw twarzy (pixel-art, bez wygładzania) — Nethermaw. Siatka projektowa 128, rysowanie w 256, zapis 1024.
// Użycie: node assets/faces/facegen.js
// Wynik: assets/faces/v2/<warstwa>_<Nazwa>.png + preview_*.png (podgląd na skórze, powiększony ×4).
// Warstwy jak w grze: brows_, eyes_ (białka + kontury), irisL_/irisR_ (szare — gra barwi kolorem oczu), nose_, mouth_.
const fs = require("fs");
const path = require("path");

const D = 128; // siatka projektowa: wszystkie współrzędne kształtów są w 0–128
const S = Number(process.env.FACE_S ?? 4); // gęstość rysowania: siatka D*S px (mniejsze S = grubsze, voxelowe piksele)
const N = D * S;
let PX = S; // mnożnik prymitywów: S dla kształtów w siatce projektowej, 1 gdy kod rysuje już w pikselach (makeEye)
function inPixels(fn) {
	const prev = PX;
	PX = 1;
	try { return fn(); } finally { PX = prev; }
}
const OUT = path.join(__dirname, "v2");
const USER = path.join(__dirname, "user");
const USER512 = path.join(__dirname, "user512"); // ręcznie rysowane warstwy 512 (import_user.js) — generator ich nie nadpisuje

const { readPng, writePng } = require("./png");

// ── Warstwa i prymitywy (bez wygładzania) ───────────────────────────────────
const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));
const hex = (h, a = 255) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), a];
const C = {
	ink: hex("#1a1214"), // główny kontur, rzęsy
	inkSoft: hex("#4a3330"), // dolna powieka, nos, usta
	white: hex("#f1ede6"),
	whiteShade: hex("#c7c0ba"), // cień powieki na białku
	irisBase: hex("#c4c4c4"),
	irisShade: hex("#8c8c8c"), // cień od powieki
	irisRing: hex("#6a6a6a"), // ciemna obwódka tęczówki
	irisLight: hex("#e4e4e4"), // jaśniejszy dół tęczówki (światło odbite)
	irisStreak: hex("#a9a9a9"), // promienie tęczówki
	caruncle: hex("#e0a39c"), // różowy kącik oka
	crease: [74, 51, 48, 150], // fałd powieki, półprzezroczysty
	browHair: hex("#3d2a27"), // włoski brwi
	pupil: hex("#3a3a3a"),
	shadow: [40, 20, 20, 70], // półprzezroczysty cień (warga, policzek) — działa na każdej skórze
	teeth: hex("#efe9df"),
	mouthIn: hex("#3b1f22"),
	tongue: hex("#8a4048"),
};
function layer() {
	return Buffer.alloc(N * N * 4);
}
function put(L, x, y, c) {
	x = Math.round(x); y = Math.round(y);
	if (x < 0 || y < 0 || x >= N || y >= N) return;
	const o = (y * N + x) * 4;
	L[o] = c[0]; L[o + 1] = c[1]; L[o + 2] = c[2]; L[o + 3] = c[3];
}
function get(L, x, y) {
	if (x < 0 || y < 0 || x >= N || y >= N) return 0;
	return L[(y * N + x) * 4 + 3];
}
function clear(L, x, y) {
	if (x < 0 || y < 0 || x >= N || y >= N) return;
	L[(y * N + x) * 4 + 3] = 0;
}
// Skala twarzy na głowie R6 (2026-12-15): boki głowy zaokrąglają się, więc oczy/brwi/znaki trzymamy ≥ 22 px siatki projektowej (44 px w 256) od krawędzi.
const MARGIN = 22;
const V_MIN = 20, V_MAX = 108; // pionowy pas twarzy (paski w CharacterLook.luau, |y| ≤ 0.42 studa)
const EYE_SCALE = 0.72; // oczy + brwi, wokół (64, 45)
const MARK_SCALE_X = 0.75; // znaki: ściśnięte poziomo do środka
let XF = null; // aktywny transform { f(x, y) -> [x, y], sx, sy } albo null
const scaleAround = (sx, sy, cx, cy) => ({ f: (x, y) => [cx + (x - cx) * sx, cy + (y - cy) * sy], sx, sy });
function withXF(t, fn) {
	const prev = XF;
	XF = t;
	try { return fn(); } finally { XF = prev; }
}
// Pędzel kwadratowy w×h px
function dab(L, x, y, c, w = 1, h = w) {
	if (XF) [x, y] = XF.f(x, y);
	x *= PX; y *= PX;
	w = Math.max(1, Math.round(w * PX)); h = Math.max(1, Math.round(h * PX));
	const x0 = Math.round(x - (w - 1) / 2), y0 = Math.round(y - (h - 1) / 2);
	for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(L, x0 + i, y0 + j, c);
}
// Linia łamana przez punkty; szerokość może zmieniać się wzdłuż (tablica albo liczba)
function stroke(L, pts, c, width = 1) {
	const total = pts.length - 1;
	for (let s = 0; s < total; s++) {
		const [x0, y0] = pts[s], [x1, y1] = pts[s + 1];
		const steps = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1) * 2 * PX;
		for (let k = 0; k <= steps; k++) {
			const t = k / steps;
			const w = typeof width === "function" ? width((s + t) / total) : width;
			dab(L, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, c, w, w);
		}
	}
}
// Krzywa Béziera (kwadratowa / sześcienna) → punkty
function bez(p0, p1, p2, p3, n = 24) {
	const pts = [];
	for (let i = 0; i <= n; i++) {
		const t = i / n, u = 1 - t;
		if (p3) pts.push([u * u * u * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t * t * t * p3[0], u * u * u * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t * t * t * p3[1]]);
		else pts.push([u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0], u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1]]);
	}
	return pts;
}
// Wypełnienie wielokąta (scanline, środek piksela)
function fillPoly(L, pts, c, clip) {
	pts = pts.map(([x, y]) => { if (XF) [x, y] = XF.f(x, y); return [x * PX, y * PX]; });
	const ys = pts.map((p) => p[1]);
	for (let y = Math.floor(Math.min(...ys)); y <= Math.ceil(Math.max(...ys)); y++) {
		const cy = y + 0.5, xs = [];
		for (let i = 0; i < pts.length; i++) {
			const [ax, ay] = pts[i], [bx, by] = pts[(i + 1) % pts.length];
			if ((ay <= cy && by > cy) || (by <= cy && ay > cy)) xs.push(ax + ((cy - ay) / (by - ay)) * (bx - ax));
		}
		xs.sort((a, b) => a - b);
		for (let k = 0; k + 1 < xs.length; k += 2)
			for (let x = Math.ceil(xs[k] - 0.5); x <= Math.floor(xs[k + 1] - 0.5); x++) if (!clip || clip(x, y)) put(L, x, y, c);
	}
}
function fillEllipse(L, cx, cy, rx, ry, c, clip) {
	if (XF) { [cx, cy] = XF.f(cx, cy); rx *= XF.sx; ry *= XF.sy; }
	cx *= PX; cy *= PX; rx *= PX; ry *= PX;
	for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++)
		for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
			const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
			if (dx * dx + dy * dy <= 1 && (!clip || clip(x, y))) put(L, x, y, c);
		}
}
// Rysuje funkcją f(L, side) dla lewego oka, prawe = lustro (side -1/+1)
function both(L, draw) {
	const tmp = layer();
	draw(tmp);
	for (let y = 0; y < N; y++)
		for (let x = 0; x < N; x++) {
			const o = (y * N + x) * 4;
			if (tmp[o + 3]) {
				L[o] = tmp[o]; L[o + 1] = tmp[o + 1]; L[o + 2] = tmp[o + 2]; L[o + 3] = tmp[o + 3];
				const m = (y * N + (N - 1 - x)) * 4;
				L[m] = tmp[o]; L[m + 1] = tmp[o + 1]; L[m + 2] = tmp[o + 2]; L[m + 3] = tmp[o + 3];
			}
		}
}

// piksel konturu (dokładny kolor tuszu) — działa też przy ciemnej twardówce
const isInk = (L, x, y) => { const o = (y * N + x) * 4; return [C.ink, C.inkSoft].some((c) => L[o] === c[0] && L[o + 1] === c[1] && L[o + 2] === c[2]); };
// ── Znaki w tęczówce (specjalne oczy) — rysowane dla każdego oka: dark = ciemny (barwiony), glow = biały świecący ──
function disc(f, cx, cy, rx, ry) {
	for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++)
		for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
			const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
			if (dx * dx + dy * dy <= 1) f(x, y);
		}
}
function ring(f, cx, cy, rr, w = 1) {
	for (let y = Math.floor(cy - rr - 1); y <= Math.ceil(cy + rr + 1); y++)
		for (let x = Math.floor(cx - rr - 1); x <= Math.ceil(cx + rr + 1); x++) {
			const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy);
			if (d <= rr && d > rr - w) f(x, y);
		}
}
// kwadrat px×px wokół punktu (linie znaków mają tę samą grubość co w siatce projektowej)
const blk = (f, x, y, px) => { for (let j = 0; j < px; j++) for (let i = 0; i < px; i++) f(x + i - (px - 1) / 2, y + j - (px - 1) / 2); };
const SYMBOLS = {
	Pupil: ({ dark, cx, cy, r }) => disc(dark, cx, cy, r * 0.42, r * 0.5),
	Slit: ({ dark, cx, cy, r, px }) => disc(dark, cx, cy, 1.3 * px, r * 0.9), // pionowa źrenica (zwierzęca)
	Cross: ({ dark, cx, cy, r, px }) => { for (let i = -r * 0.6; i <= r * 0.6; i++) for (let o = 0.5 - px; o < px; o++) { dark(cx - 0.5 + i, cy + o); dark(cx + o, cy + i); } },
	Star: ({ dark, glow, cx, cy, r, px }) => {
		disc(dark, cx, cy, r * 0.55, r * 0.6);
		const k = r * 0.5; // czteroramienna gwiazda
		for (let t = -k; t <= k; t += 0.5) { const w = Math.max(0, 1.6 * px * (1 - Math.abs(t) / k)); for (let u = -w; u <= w; u += 0.5) { glow(cx + t - 0.5, cy + u - 0.5); glow(cx + u - 0.5, cy + t - 0.5); } }
	},
	Halo: ({ dark, cx, cy, r, px }) => { ring(dark, cx, cy, r * 0.7, 1.2 * px); disc(dark, cx, cy, 1.6 * px, 1.6 * px); }, // pierścień + punkt
	Hollow: ({ L, cx, cy, r, px }) => { // puste, martwe oczy: bez źrenicy, tęczówka wyblakła
		for (let i = 0; i < N * N; i++) if (L[i * 4 + 3]) { L[i * 4] = L[i * 4 + 1] = L[i * 4 + 2] = Math.min(235, L[i * 4] + 40); }
		ring((x, y) => { if (get(L, x, y)) put(L, x, y, C.irisShade); }, cx, cy, r * 0.6, px);
	},
	Crescent: ({ dark, cx, cy, r }) => { disc(dark, cx, cy, r * 0.55, r * 0.6); disc((x, y) => dark(x, y, C.irisBase), cx + r * 0.25, cy - r * 0.12, r * 0.42, r * 0.48); }, // źrenica-sierp
	Diamond: ({ dark, glow, cx, cy, r, px }) => {
		const k = r * 0.6;
		for (let y = -k; y <= k; y++) for (let x = -k; x <= k; x++) { const d = Math.abs(x) + Math.abs(y); if (d <= k && d >= k - 1.5 * px) dark(cx + x - 0.5, cy + y - 0.5); }
		for (const [x, y] of [[0, -1], [-1, 0], [0, 0], [1, 0], [0, 1]]) blk(glow, cx + x * px - 0.5, cy + y * px - 0.5, px); // świecący środek
	},
	Sigil: ({ dark, cx, cy, r, px }) => { // trójkąt-pieczęć
		const k = r * 0.62, pts = [0, 1, 2].map((i) => [cx + k * Math.sin((i * 2 * Math.PI) / 3), cy - k * Math.cos((i * 2 * Math.PI) / 3)]);
		for (let i = 0; i < 3; i++) { const [a, b] = [pts[i], pts[(i + 1) % 3]]; for (let t = 0; t <= 1; t += 0.02) blk(dark, a[0] + (b[0] - a[0]) * t - 0.5, a[1] + (b[1] - a[1]) * t - 0.5, px); }
		disc(dark, cx, cy, 1.2 * px, 1.2 * px);
	},
	Fractured: ({ dark, glow, cx, cy, r, px }) => { // pęknięta tęczówka — białe pęknięcia
		disc(dark, cx, cy, r * 0.35, r * 0.4);
		for (const path of [[[0, 0], [-0.4, -0.5], [-0.3, -0.95]], [[0, 0], [0.55, -0.2], [0.95, -0.35]], [[0, 0], [0.15, 0.6], [-0.1, 0.95]]])
			for (let s2 = 0; s2 + 1 < path.length; s2++) for (let t = 0; t <= 1; t += 0.04) blk(glow, cx + r * (path[s2][0] + (path[s2 + 1][0] - path[s2][0]) * t) - 0.5, cy + r * (path[s2][1] + (path[s2 + 1][1] - path[s2][1]) * t) - 0.5, px);
	},
	Bloom: ({ dark, glow, cx, cy, r, px }) => { // kwiat: 6 płatków-kropek wokół źrenicy
		disc(dark, cx, cy, r * 0.3, r * 0.33);
		for (let i = 0; i < 6; i++) disc(glow, cx + r * 0.62 * Math.cos((i * Math.PI) / 3), cy + r * 0.62 * Math.sin((i * Math.PI) / 3), 1.3 * px, 1.3 * px);
	},
	Spiral: ({ dark, cx, cy, r, px }) => {
		// w grubej siatce spirala zlewa się w szum → pierścienie hipnozy
		if (r < 8) { ring(dark, cx, cy, r * 0.8, 1); ring(dark, cx, cy, r * 0.42, 1); return; } for (let t = 0; t < 4 * Math.PI; t += 0.03) { const rr = (t / (4 * Math.PI)) * r * 0.8; blk(dark, cx + rr * Math.cos(t) - 0.5, cy + rr * Math.sin(t) - 0.5, px); } },
	Void: ({ dark, cx, cy, r }) => disc(dark, cx, cy, r * 0.75, r * 0.8), // ogromna źrenica
	Pinprick: ({ dark, cx, cy, px }) => disc(dark, cx, cy, px, 1.2 * px), // maleńka źrenica (szok, szaleństwo)
};

// ── Oczy: kształt powiek → białka, kontury, tęczówka ────────────────────────
// spec (lewe oko, x rośnie do środka twarzy): upper/lower = punkty Béziera powiek, iris = {cx, cy, r}
function makeEye(spec) {
	return inPixels(() => makeEyePx(spec));
}
function makeEyePx(spec) {
	const eyes = layer(), irisL = layer();
	const upper = bez(...spec.upper, 32), lower = bez(...spec.lower, 32);
	const outline = upper.concat(lower.slice().reverse());
	const upperDense = bez(...spec.upper, 128); // gęste próbki: cień powieki bez dziur w siatce 256
	const inside = (x, y) => {
		// czy piksel w kształcie oka
		let c = false;
		const px = x + 0.5, py = y + 0.5;
		for (let i = 0, j = outline.length - 1; i < outline.length; j = i++) {
			const [xi, yi] = outline[i], [xj, yj] = outline[j];
			if (yi > py !== yj > py && px < ((xj - xi) * (py - yi)) / (yj - yi) + xi) c = !c;
		}
		return c;
	};
	const white = spec.sclera ? hex(spec.sclera) : C.white;
	const whiteShade = spec.sclera ? hex(spec.scleraShade ?? spec.sclera) : C.whiteShade;
	both(eyes, (L) => {
		fillPoly(L, outline, white);
		// cień powieki na białku: ciemniejszy pas tuż pod powieką, pod nim półton
		const shade = (spec.lidShade ?? 2) * S;
		for (const [d0, d1, c] of [[1, shade * 2, mix(white, whiteShade, 0.5)], [1, shade, whiteShade]])
			for (const [x, y] of upperDense) for (let d = d0; d <= d1; d++) if (inside(Math.round(x), Math.round(y + d))) put(L, x, y + d, c);
		// różowy kącik oka (strona nosa)
		if (!spec.sclera) { const [ix, iy] = lower[lower.length - 1]; fillEllipse(L, ix - 1.6 * S, iy + 0.3 * S, 1.7 * S, 1.3 * S, C.caruncle, inside); }
		if (spec.bags) stroke(L, lower.map(([x, y]) => [x, y + 3 * S]).slice(6, 28), C.shadow, 2 * S); // cienie pod oczami
		stroke(L, lower, C.inkSoft, (spec.lowerWidth ?? 1) * S);
		stroke(L, lower.slice(0, 7), C.ink, ((spec.lowerWidth ?? 1) + 0.5) * S); // ciemniejszy zewnętrzny kącik
		stroke(L, upper, C.ink, (t) => S * ((spec.lashWidth ?? 3) * (0.55 + 0.45 * Math.sin(Math.min(1, t * 1.25) * Math.PI)) + (t < 0.18 ? (spec.outerFlick ?? 1) : 0)));
		if (spec.wing) stroke(L, spec.wing, C.ink, 2 * S); // kreska / rzęsa w zewnętrznym kąciku
		if (spec.lashes) for (const l of spec.lashes) stroke(L, l, C.ink, S); // pojedyncze rzęsy
		// pojedyncze rzęsy w zewnętrznym kąciku (u = 1 px siatki projektowej w pikselach)
		const u = EYE_SCALE * S;
		if (spec.strands !== false) for (const [t, len, ang] of [[0.03, 6.5, 2.6], [0.1, 5.6, 2.3], [0.18, 4.4, 2.02]]) {
			const [x0, y0] = upper[Math.round(t * (upper.length - 1))];
			stroke(L, [[x0, y0 + 0.5 * S], [x0 + Math.cos(ang) * len * u, y0 - Math.sin(ang) * len * u]], C.ink, (tt) => S * 1.3 * (1 - tt * 0.65));
		}
		// fałd powieki: z danych albo automatycznie nad środkiem powieki
		if (spec.crease) stroke(L, bez(...spec.crease, 24), C.crease, 0.8 * S);
		else if (spec.crease !== false) stroke(L, upperDense.slice(38, 110).map(([x, y]) => [x, y - 4.2 * u]), C.crease, 0.8 * S);
	});
	// tęczówka: lewa rysowana, prawa = lustro; potem źrenica/znak i odblask osobno dla każdego oka (ta sama orientacja)
	const { cx, cy, r } = spec.iris;
	const sq = spec.irisSquash ?? 1.05;
	const clip = (x, y) => inside(x, y) && get(eyes, x, y) && eyes[(y * N + x) * 4 + 3] === 255 && !isInk(eyes, x, y); // nie zakrywa konturów
	fillEllipse(irisL, cx, cy, r, r * sq, C.irisRing, clip);
	const ri = r - 1.5 * S;
	fillEllipse(irisL, cx, cy, ri, ri * sq, C.irisBase, clip);
	const innerIris = (x, y) => ((x + 0.5 - cx) / ri) ** 2 + ((y + 0.5 - cy) / (ri * sq)) ** 2 <= 1 && clip(x, y);
	fillEllipse(irisL, cx, cy + r * 0.4, r * 0.66, r * 0.42 * sq, C.irisLight, innerIris);
	for (let k = 0; k < 18; k++) {
		const a = (k * 2 * Math.PI) / 18;
		for (let rr = r * 0.4; rr <= r * 0.84; rr += 0.5) {
			const x = Math.round(cx + Math.cos(a) * rr), y = Math.round(cy + Math.sin(a) * rr * sq);
			for (let dx = 0; dx < Math.max(1, S / 2); dx++) if (innerIris(x + dx, y)) put(irisL, x + dx, y, C.irisStreak);
		}
	}
	for (const [x, y] of upperDense) for (let d = 1; d <= 3 * S; d++) if (get(irisL, Math.round(x), Math.round(y + d))) put(irisL, x, y + d, C.irisShade);
	const irisR = layer();
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		const o = (y * N + x) * 4;
		if (irisL[o + 3]) irisL.copy(irisR, (y * N + (N - 1 - x)) * 4, o, o + 4);
	}
	const symbol = SYMBOLS[spec.symbol ?? "Pupil"];
	for (const [L, ccx] of [[irisL, cx], [irisR, N - cx]]) {
		const dark = (x, y, c = C.pupil) => { x = Math.round(x); y = Math.round(y); if (get(L, x, y)) put(L, x, y, c); };
		// biały znak: dziura w tęczówce + biel w warstwie eyes (nie barwi się kolorem oczu)
		const glow = (x, y) => { x = Math.round(x); y = Math.round(y); if (get(L, x, y)) { clear(L, x, y); put(eyes, x, y, hex("#ffffff")); } };
		symbol({ dark, glow, cx: ccx, cy: cy + 0.5 * S, r, L, px: S });
		if (spec.highlight !== false) {
			disc(glow, ccx - r * 0.36, cy - r * 0.3, r * 0.24, r * 0.24); // duży, okrągły odblask
			disc(glow, ccx + r * 0.34, cy + r * 0.38, r * 0.1, r * 0.1); // mały, odbity
		}
	}
	return { eyes, irisL, irisR };
}

// Układ pionowy (2026-12-16, uwaga użytkownika: za długi pusty pas policzków): oczy i brwi 5 px niżej, nos 3 px i usta 5 px wyżej.
const EYE_DY = 5, NOSE_DY = -3, MOUTH_DY = -5;
const shiftXF = (t, dy) => ({ f: (x, y) => { const [a, b] = t.f(x, y); return [a, b + dy]; }, sx: t.sx, sy: t.sy });
const IDENTITY_XF = { f: (x, y) => [x, y], sx: 1, sy: 1 };
const EYE_XF = shiftXF(scaleAround(EYE_SCALE, EYE_SCALE, 64, 45), EYE_DY);
// Męska wersja oka (2026-12-16, uwaga użytkownika: „wszystkie oczy wyglądają na damskie”): bez pojedynczych rzęs, kreski
// i pogrubienia w kąciku, cieńsza górna linia, łuk powieki spłaszczony o 30% (węższe, poważniejsze oko). Fałd automatyczny (idzie za powieką).
function maleSpec(spec) {
	const [a, , , d] = spec.upper;
	const flatten = ([x, y]) => [x, y + (a[1] + ((d[1] - a[1]) * (x - a[0])) / (d[0] - a[0]) - y) * 0.3];
	return { ...spec, upper: [a, flatten(spec.upper[1]), flatten(spec.upper[2]), d], lashWidth: (spec.lashWidth ?? 3) * 0.62, outerFlick: 0, strands: false, wing: undefined, lashes: undefined, crease: spec.crease === false ? false : undefined };
}
function scaleEyeSpec(spec) {
	// siatka projektowa → piksele 256 (makeEye rysuje już w pikselach)
	const m = (pts) => pts && pts.map(([x, y]) => EYE_XF.f(x, y).map((v) => v * S));
	const [icx, icy] = EYE_XF.f(spec.iris.cx, spec.iris.cy).map((v) => v * S);
	return { ...spec, upper: m(spec.upper), lower: m(spec.lower), wing: m(spec.wing), crease: m(spec.crease), lashes: spec.lashes && spec.lashes.map(m), iris: { cx: icx, cy: icy, r: spec.iris.r * EYE_SCALE * S } };
}
function pickBlock(L, n, x0, x1, y0, y1) {
	const counts = new Map();
	let opaque = 0, area = 0;
	for (let sy = Math.max(0, Math.floor(y0)); sy < Math.min(n, Math.ceil(y1)); sy++) for (let sx = Math.max(0, Math.floor(x0)); sx < Math.min(n, Math.ceil(x1)); sx++) {
		area++;
		const o = (sy * n + sx) * 4;
		if (!L[o + 3]) continue;
		opaque++;
		const key = (L[o] << 16) | (L[o + 1] << 8) | L[o + 2];
		const e = counts.get(key);
		if (e) e.c++; else counts.set(key, { c: 1, o, lum: L[o] + L[o + 1] + L[o + 2] });
	}
	if (!area || opaque * 3 < area) return -1;
	let best = null;
	for (const e of counts.values()) if (!best || e.c > best.c || (e.c === best.c && e.lum < best.lum)) best = e;
	return best.o;
}
// Zmniejszenie gotowej warstwy pikselowej (szkic użytkownika): w bloku wygrywa najczęstszy kolor (pickBlock).
function shrinkLayer(L, s, cx, cy) {
	const out = layer();
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		const x0 = cx + (x - cx) / s, x1 = cx + (x + 1 - cx) / s, y0 = cy + (y - cy) / s, y1 = cy + (y + 1 - cy) / s;
		const best = pickBlock(L, N, x0, x1, y0, y1);
		if (best >= 0) L.copy(out, (y * N + x) * 4, best, best + 4);
	}
	return out;
}

// ── Brwi ────────────────────────────────────────────────────────────────────
function makeBrows(curve, width, extra) {
	const L = layer();
	withXF(EYE_XF, () => both(L, (t) => {
		if (curve) {
			const pts = bez(...curve, 32);
			stroke(t, pts, C.ink, (tt) => width * (0.5 + 0.6 * tt)); // ogon (zewnątrz) cieńszy, głowa grubsza
			for (let i = 2; i < pts.length - 1; i += 2) { // włoski: krótkie skośne kreski w górę ku zewnętrzu
				const [x, y] = pts[i], w = width * (0.5 + (0.6 * i) / 32);
				stroke(t, [[x + 0.4, y + w * 0.3], [x - 0.8, y - w * 0.5]], C.browHair, 0.6);
			}
		}
		if (extra) extra(t);
	}));
	return L;
}

// ── Usta ────────────────────────────────────────────────────────────────────
function makeMouth(draw) {
	const L = layer();
	draw(L);
	return L;
}

// ── Nos ─────────────────────────────────────────────────────────────────────
function makeNose(pts) {
	const L = layer();
	stroke(L, pts, C.inkSoft, 1);
	return L;
}

// ── Poprawiony szkic użytkownika (warstwy z assets/faces/user) ──────────────
function fixUser() {
	const load = (n) => upscale(readPng(path.join(USER, n + ".png")).rgba, D, S);
	const brows = load("brows_01"), eyes = load("eyes_01"), iris = load("iris_01");
	// brwi i kontury: czerń → ciepły ciemny; dolna powieka (pod tęczówką, y ≥ 51) → miękki brąz
	for (const L of [brows, eyes])
		for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
			const o = (y * N + x) * 4;
			if (L[o + 3] && L[o] < 60) { const c = L === eyes && y >= 51 * S ? C.inkSoft : C.ink; L[o] = c[0]; L[o + 1] = c[1]; L[o + 2] = c[2]; }
		}
	// dolna linia oka cieńsza: usuń dolny rząd konturu (najniższy piksel w kolumnie)
	for (let pass = 0; pass < Math.max(1, Math.round(S)); pass++) for (let x = 0; x < N; x++) for (let y = N - 1; y >= 50 * S; y--) if (get(eyes, x, y)) { if (eyes[(y * N + x) * 4] < 120 && get(eyes, x, y - 1) && eyes[((y - 1) * N + x) * 4] < 120) clear(eyes, x, y); break; }
	// białka: cień pod górną powieką (2 px)
	for (let x = 0; x < N; x++) {
		let seen = 0;
		for (let y = 30 * S; y < 56 * S; y++) {
			const o = (y * N + x) * 4;
			if (!eyes[o + 3]) continue;
			if (eyes[o] < 120) seen = 1;
			else if (seen && seen <= 2 * S) { const c = C.whiteShade; eyes[o] = c[0]; eyes[o + 1] = c[1]; eyes[o + 2] = c[2]; seen++; }
			else if (seen) seen = 99;
		}
	}
	// tęczówka: obwódka, źrenica, cień od powieki (zostawia dziury na odblask)
	const fixIris = (side) => {
		const L = layer();
		let minX = N, maxX = 0, minY = N, maxY = 0;
		for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
			if ((side < 0 ? x < N / 2 : x >= N / 2) && get(iris, x, y)) { minX = Math.min(minX, x); maxX = Math.max(maxX, x); minY = Math.min(minY, y); maxY = Math.max(maxY, y); }
		}
		const cx = (minX + maxX + 1) / 2, cy = (minY + maxY + 1) / 2;
		for (let y = minY; y <= maxY; y++) for (let x = minX; x <= maxX; x++) {
			if (!get(iris, x, y)) continue;
			const edge = !get(iris, x - 1, y) || !get(iris, x + 1, y) || !get(iris, x, y + 1);
			let c = edge ? C.irisRing : C.irisBase;
			if (y < minY + 3 * S) c = C.irisShade;
			const dx = (x + 0.5 - cx) / (4.2 * S), dy = (y + 0.5 - cy - S) / (5 * S);
			if (dx * dx + dy * dy <= 1) c = C.pupil;
			put(L, x, y, c);
		}
		return L;
	};
	// usta: jedna węższa linia z lekkim „m” + cień dolnej wargi
	const mouth = makeMouth((L) => {
		stroke(L, bez([46, 92], [56, 90], [62, 92], [64, 92.5], 16), C.inkSoft, 2);
		stroke(L, bez([64, 92.5], [66, 92], [72, 90], [82, 92], 16), C.inkSoft, 2);
		stroke(L, [[58, 99], [70, 99]], C.shadow, 2);
	});
	const nose = makeNose([[62, 75], [66, 75], [67, 74]]);
	return { brows, eyes, irisL: fixIris(-1), irisR: fixIris(1), mouth, nose };
}

// ── Zestaw wariantów ────────────────────────────────────────────────────────
const EYES = {
	// ostre, jak szkic użytkownika
	Sharp: { upper: [[12, 41], [22, 33], [40, 33], [53, 46]], lower: [[12, 41], [22, 55], [42, 56], [53, 46]], iris: { cx: 37, cy: 45, r: 9 }, lashWidth: 3, wing: [[12, 41], [8, 39]] },
	// miękkie, okrągławe
	Soft: { upper: [[14, 46], [20, 32], [44, 30], [53, 44]], lower: [[14, 46], [22, 58], [44, 58], [53, 44]], iris: { cx: 35, cy: 45, r: 10 }, lashWidth: 3, crease: [[20, 31], [34, 25], [50, 33]] },
	// zmęczone / półprzymknięte (iris zasłonięty górą)
	Sleepy: { upper: [[12, 45], [22, 40], [42, 39], [53, 47]], lower: [[12, 45], [22, 55], [42, 56], [53, 47]], iris: { cx: 36, cy: 48, r: 9 }, lashWidth: 4, lidShade: 3 },
	// duże, szeroko otwarte
	Wide: { upper: [[13, 44], [18, 28], [46, 27], [54, 42]], lower: [[13, 44], [20, 60], [46, 60], [54, 42]], iris: { cx: 35, cy: 44, r: 11 }, lashWidth: 3, irisSquash: 1.15 },
	// wąskie, zmrużone
	Narrow: { upper: [[11, 44], [24, 37], [42, 37], [54, 44]], lower: [[11, 44], [24, 51], [42, 51], [54, 44]], iris: { cx: 36, cy: 44, r: 8 }, lashWidth: 3, wing: [[11, 44], [7, 42]] },
	// opadające kąciki (smutne / łagodne)
	Droopy: { upper: [[12, 49], [20, 34], [42, 32], [53, 42]], lower: [[12, 49], [24, 57], [44, 55], [53, 42]], iris: { cx: 35, cy: 45, r: 9 }, lashWidth: 3 },
	// kocie: zewnętrzny kącik wyżej
	Cat: { upper: [[12, 36], [24, 30], [44, 34], [53, 46]], lower: [[12, 36], [22, 52], [42, 56], [53, 46]], iris: { cx: 35, cy: 43, r: 9 }, lashWidth: 3, wing: [[12, 36], [7, 31]] },
	// lalkowe: wielkie, okrągłe
	Doll: { upper: [[15, 46], [17, 26], [46, 26], [51, 46]], lower: [[15, 46], [18, 62], [48, 62], [51, 46]], iris: { cx: 34, cy: 45, r: 12 }, lashWidth: 3, crease: [[19, 25], [33, 19], [48, 26]] },
	// groźne: mała tęczówka, dużo białka
	Fierce: { upper: [[12, 42], [22, 35], [42, 35], [54, 44]], lower: [[12, 42], [22, 53], [42, 53], [54, 44]], iris: { cx: 35, cy: 43, r: 6 }, lashWidth: 3 },
	// ciężka powieka
	Hooded: { upper: [[12, 44], [22, 38], [42, 37], [53, 44]], lower: [[12, 44], [24, 54], [42, 54], [53, 44]], iris: { cx: 35, cy: 46, r: 9 }, lashWidth: 5, lidShade: 3, crease: [[14, 36], [30, 31], [50, 35]] },
	// zmęczone, z cieniami pod oczami
	Tired: { upper: [[13, 45], [20, 34], [44, 33], [53, 45]], lower: [[13, 45], [22, 56], [44, 56], [53, 45]], iris: { cx: 35, cy: 46, r: 9 }, lashWidth: 3, lidShade: 3, bags: true },
	// płaskie, migdałowe
	Monolid: { upper: [[12, 44], [20, 38], [44, 38], [54, 44]], lower: [[12, 44], [24, 50], [42, 50], [54, 44]], iris: { cx: 35, cy: 44, r: 7 }, lashWidth: 2, crease: false },
	// z wyraźnymi rzęsami
	Lashed: { upper: [[14, 46], [20, 32], [44, 30], [53, 44]], lower: [[14, 46], [22, 58], [44, 58], [53, 44]], iris: { cx: 35, cy: 45, r: 10 }, lashWidth: 3, lashes: [[[15, 41], [10, 38]], [[17, 36], [13, 32]], [[21, 33], [18, 28]]] },
};
// Specjalne oczy: kształt bazowy + znak w tęczówce (+ ewentualnie ciemne białko)
const SPECIAL = {
	Starry: { base: "Doll", symbol: "Star" },
	Feral: { base: "Sharp", symbol: "Slit" },
	Crosshair: { base: "Wide", symbol: "Cross" },
	Halo: { base: "Soft", symbol: "Halo" },
	Hollow: { base: "Sleepy", symbol: "Hollow", highlight: false },
	Lunar: { base: "Soft", symbol: "Crescent" },
	Gem: { base: "Doll", symbol: "Diamond" },
	Sigil: { base: "Sharp", symbol: "Sigil" },
	Fractured: { base: "Wide", symbol: "Fractured" },
	Bloom: { base: "Soft", symbol: "Bloom" },
	Hypno: { base: "Wide", symbol: "Spiral", highlight: false },
	Madness: { base: "Wide", symbol: "Pinprick", highlight: false },
	Abyssal: { base: "Sharp", symbol: "Void", sclera: "#1d1522", scleraShade: "#130e17" }, // Otchłań: czarne białka
	Fiend: { base: "Narrow", symbol: "Slit", highlight: false, sclera: "#2c0f13", scleraShade: "#1d090c" },
};
// [krzywa lewej brwi, grubość, dodatek(L) rysowany po lewej i odbijany]
const BROWS = {
	Angry: [[[14, 25], [28, 24], [40, 28], [53, 35]], 3],
	Neutral: [[[14, 28], [26, 23], [40, 23], [52, 27]], 3],
	Worried: [[[14, 28], [28, 28], [42, 24], [52, 19]], 3],
	Thick: [[[13, 27], [26, 22], [40, 23], [52, 28]], 5],
	Raised: [[[15, 22], [26, 15], [40, 15], [52, 21]], 3],
	Arched: [[[14, 27], [22, 17], [40, 17], [52, 25]], 3],
	Thin: [[[14, 27], [26, 23], [40, 23], [52, 27]], 2],
	Furrowed: [[[14, 24], [28, 24], [40, 29], [54, 36]], 4, (L) => stroke(L, [[59, 31], [60, 37]], C.inkSoft, 1)],
	Slanted: [[[14, 22], [27, 25], [40, 28], [52, 31]], 3],
	Scarred: [[[14, 28], [26, 23], [40, 23], [52, 27]], 3, (L) => { const [gx] = XF.f(31.5, 0); for (let y = 25 * PX; y < 46 * PX; y++) for (let i = 0; i < 2 * PX; i++) clear(L, Math.floor(gx * PX) + i, y); }],
	Bushy: [[[13, 27], [26, 22], [40, 23], [52, 28]], 5, (L) => { for (const x of [16, 22, 28, 34, 40, 46]) dab(L, x, 20 + (x > 30 ? 0 : 1), C.ink, 2); }],
	Dots: [null, 0, (L) => fillEllipse(L, 36, 23, 6, 2.6, C.ink)], // krótkie, okrągłe brwi
};
// Usta i nos (detal 512, 2026-12-15): linia warg zwężona na końcach, półprzezroczysty kolor i cień dolnej wargi,
// odblask; nos z cieniem boku, odblaskiem czubka i nozdrzami. Półprzezroczyste kolory pasują do każdej skóry.
const LIP = { tint: [190, 84, 92, 52], shade: [70, 26, 30, 64], soft: [70, 26, 30, 34], shine: [255, 240, 235, 96] };
const NOSE = { shade: [70, 34, 28, 42], tip: [255, 236, 226, 72] };
const taper = (w, min = 0.35) => (t) => w * (min + (1 - min) * Math.sin(Math.PI * t));
function lowerLip(L, cx, cy, rx, ry) {
	fillEllipse(L, cx, cy, rx, ry, LIP.tint);
	fillEllipse(L, cx, cy + ry * 1.05, rx * 0.7, ry * 0.42, LIP.soft); // cień pod wargą
	dab(L, cx - rx * 0.28, cy - ry * 0.15, LIP.shine, 1.3, 0.7);
}
const lipLine = (L, pts, w = 2.4) => stroke(L, pts, C.inkSoft, taper(w));
const dimple = (L, a, b) => stroke(L, [a, b], LIP.shade, 0.9);
const NEUTRAL_LIP = bez([48, 93], [58, 92], [70, 92], [80, 93], 24);
const MOUTHS = {
	Neutral: (L) => { lowerLip(L, 64, 96.6, 7, 2); lipLine(L, NEUTRAL_LIP); },
	Smile: (L) => {
		lowerLip(L, 64, 99.4, 6.5, 1.8);
		lipLine(L, bez([46, 90], [56, 97], [72, 97], [82, 90], 24));
	},
	Smirk: (L) => { lowerLip(L, 65, 98.3, 6, 1.8); lipLine(L, bez([50, 94], [60, 95], [72, 93], [82, 88], 24)); dimple(L, [82.4, 87.4], [83.4, 90]); },
	Frown: (L) => { fillEllipse(L, 64, 96.2, 5, 1.5, LIP.soft); lipLine(L, bez([48, 97], [56, 91], [72, 91], [80, 97], 24)); },
	Open: (L) => {
		const shape = bez([50, 91], [58, 89], [70, 89], [78, 91], 16).concat(bez([78, 91], [72, 102], [56, 102], [50, 91], 16));
		stroke(L, bez([78, 92], [72, 103.5], [56, 103.5], [50, 92], 16), LIP.tint, 2.6); // dolna warga
		fillPoly(L, shape, C.mouthIn);
		fillPoly(L, bez([53, 91.2], [58, 90], [70, 90], [75, 91.2], 12).concat([[73, 93], [55, 93]]), C.teeth);
		fillPoly(L, bez([54, 99], [60, 95], [68, 95], [74, 99], 12).concat([[64, 101]]), C.tongue);
		dab(L, 61, 97.6, LIP.shine, 1.6, 0.8);
		lipLine(L, bez([50, 91], [58, 89], [70, 89], [78, 91], 24), 2.2);
		stroke(L, bez([78, 91], [72, 102], [56, 102], [50, 91], 16), C.inkSoft, taper(1.2, 0.2));
	},
	Grit: (L) => {
		const shape = [[48, 90], [80, 90], [78, 98], [50, 98]];
		fillEllipse(L, 64, 100, 9, 1.6, LIP.tint);
		fillPoly(L, shape, C.teeth);
		fillPoly(L, [[48, 90], [80, 90], [79.6, 91.6], [48.4, 91.6]], C.whiteShade); // cień górnej wargi na zębach
		stroke(L, [[48, 94], [80, 94]], C.inkSoft, 1);
		for (const x of [55, 61, 67, 73]) stroke(L, [[x, 90], [x, 98]], C.whiteShade, 0.8);
		stroke(L, [[48, 90], [80, 90], [78, 98], [50, 98], [48, 90]], C.inkSoft, 1.8);
	},
	Grin: (L) => {
		const shape = [[48, 89], [80, 89]].concat(bez([80, 89], [76, 103], [52, 103], [48, 89], 16));
		stroke(L, bez([80, 90], [76, 104.5], [52, 104.5], [48, 90], 16), LIP.tint, 2.6);
		fillPoly(L, shape, C.mouthIn);
		fillPoly(L, [[49, 89], [79, 89], [78, 93], [50, 93]], C.teeth);
		stroke(L, [[50, 92.6], [78, 92.6]], C.whiteShade, 0.7);
		fillPoly(L, bez([56, 100], [61, 96], [67, 96], [72, 100], 10), C.tongue);
		dab(L, 61.5, 98.4, LIP.shine, 1.6, 0.8);
		stroke(L, shape.concat([[48, 89]]), C.inkSoft, 1.8);
	},
	Pout: (L) => {
		fillEllipse(L, 64, 92.2, 5, 1.7, LIP.tint);
		lowerLip(L, 64, 96.8, 5.5, 2.4);
		lipLine(L, bez([57, 94.5], [61, 93.4], [67, 93.4], [71, 94.5], 16), 2);
	},
	Fang: (L) => {
		lowerLip(L, 66, 96.6, 6.5, 1.9);
		lipLine(L, NEUTRAL_LIP);
		fillPoly(L, [[55, 94], [60, 94], [57.5, 99]], C.teeth);
		stroke(L, [[57.5, 94.4], [57.5, 97.6]], C.whiteShade, 0.6);
		stroke(L, [[55, 94], [57.5, 99], [60, 94]], C.inkSoft, 1);
	},
	Wavy: (L) => {
		fillEllipse(L, 64, 97.8, 6, 1.5, LIP.soft);
		stroke(L, [[50, 94], [54, 92], [58, 95], [62, 92], [66, 95], [70, 92], [74, 95], [78, 93]], C.inkSoft, taper(1.6, 0.45));
	},
	Gasp: (L) => {
		fillEllipse(L, 64, 95.2, 5.2, 6.2, LIP.tint);
		fillEllipse(L, 64, 95, 3.5, 4.5, C.mouthIn);
		fillEllipse(L, 64, 98.2, 2.2, 1.4, C.tongue);
		stroke(L, bez([60, 95], [60, 89], [68, 89], [68, 95], 10).concat(bez([68, 95], [68, 101], [60, 101], [60, 95], 10)), C.inkSoft, 1);
		dab(L, 62, 100.8, LIP.shine, 1.2, 0.6);
	},
	Sneer: (L) => {
		// prawa strona uniesiona: zęby między górną i dolną wargą
		lowerLip(L, 62, 97.6, 7, 1.8);
		fillPoly(L, [[69, 93.4], [72, 91.6], [80, 88], [79.4, 91.6], [74, 94.2], [69, 94.6]], C.teeth);
		for (const x of [73, 76.5]) stroke(L, [[x, 90.4 + (80 - x) * 0.05], [x, 93.6 - (x - 72) * 0.25]], C.whiteShade, 0.6);
		stroke(L, [[68, 94.6], [74, 94.2], [79.4, 91.6]], C.inkSoft, 1);
		lipLine(L, [[50, 95], [66, 94], [72, 91.6], [80, 88]]);
	},
	Tight: (L) => { fillEllipse(L, 64, 96.8, 4.5, 1, LIP.soft); lipLine(L, [[56, 94], [64, 94.2], [72, 94]], 2.2); },
	Cat: (L) => {
		fillEllipse(L, 64, 96.4, 5, 1.4, LIP.tint);
		stroke(L, [[54, 91], [58, 95], [62, 93], [64, 92], [66, 93], [70, 95], [74, 91]], C.inkSoft, taper(2, 0.5));
	},
};
const NOSES = {
	Dot: (L) => {
		stroke(L, [[66.4, 68], [67.4, 73], [66.2, 75.4]], NOSE.shade, 1.6);
		dab(L, 63.4, 73.2, NOSE.tip, 1.4, 1);
		stroke(L, [[62.4, 76], [66.6, 76]], C.inkSoft, taper(1.3, 0.5));
	},
	Hook: (L) => {
		stroke(L, [[66, 66.5], [67.6, 72.8]], NOSE.shade, 1.6);
		dab(L, 63, 72.6, NOSE.tip, 1.4, 1);
		stroke(L, [[61.5, 75], [66, 75.3], [67.5, 73.8]], C.inkSoft, taper(1.3, 0.45));
		dab(L, 62.6, 76.3, NOSE.shade, 1.2, 0.8);
	},
	Line: (L) => {
		stroke(L, [[67.4, 64], [68.6, 72.4]], NOSE.shade, 2);
		stroke(L, [[66, 64], [67, 73.6], [63, 75.6]], C.inkSoft, taper(1.3, 0.35));
		dab(L, 64.2, 72.6, NOSE.tip, 1.2, 0.9);
	},
	Button: (L) => {
		fillEllipse(L, 64, 77.2, 4, 1, NOSE.shade);
		fillEllipse(L, 64, 73.6, 2.2, 1.4, NOSE.tip);
		dab(L, 61.6, 76, C.inkSoft, 1.2, 0.9); dab(L, 66.4, 76, C.inkSoft, 1.2, 0.9);
	},
	Bridge: (L) => {
		stroke(L, [[60.8, 58], [61.4, 72]], NOSE.shade, 2.2);
		dab(L, 64.4, 72.8, NOSE.tip, 1.4, 1);
		fillEllipse(L, 64.5, 77.4, 3.4, 0.8, NOSE.shade);
		stroke(L, [[61.6, 76], [67.2, 76]], C.inkSoft, taper(1.3, 0.45));
	},
};

// ── Znaki (Marks): blizny, tatuaże, malunki — jedna warstwa, bez barwienia ──
const M = {
	scar: hex("#e7b3a2", 210), scarDark: [90, 40, 40, 90], stitch: hex("#3b2422"),
	ink: hex("#241a2c"), red: hex("#b0262c"), teal: hex("#3fd6c6"), tealCore: hex("#c8fff7"), violet: hex("#9a52e0"), violetCore: hex("#e6c8ff"),
	blush: [230, 90, 110, 80], freckle: [105, 50, 32, 210], burn: [140, 50, 40, 110], tape: hex("#e9d9bf"), tapeShade: hex("#c4b08f"),
};
const scarLine = (L, pts, w = 2) => { stroke(L, pts.map(([x, y]) => [x + 1, y + 1]), M.scarDark, w); stroke(L, pts, M.scar, w); };
const ticks = (L, pts, every = 4, len = 3) => {
	const all = []; for (let s = 0; s + 1 < pts.length; s++) { const [a, b] = [pts[s], pts[s + 1]]; const n = Math.max(1, Math.hypot(b[0] - a[0], b[1] - a[1])); for (let t = 0; t < n; t++) all.push([a[0] + ((b[0] - a[0]) * t) / n, a[1] + ((b[1] - a[1]) * t) / n, -(b[1] - a[1]) / n, (b[0] - a[0]) / n]); }
	all.forEach(([x, y, nx, ny], i) => { if (i % every === 2) stroke(L, [[x - nx * len, y - ny * len], [x + nx * len, y + ny * len]], M.stitch, 1); });
};
const glowLine = (L, pts, c, core) => { stroke(L, pts, [c[0], c[1], c[2], 70], 5); stroke(L, pts, c, 2); for (const [x, y] of pts) dab(L, x, y, core); };
const MARKS = {
	EyeScar: (L) => scarLine(L, [[29, 22], [31, 30], [33, 40], [36, 56], [38, 70]]),
	CheekScar: (L) => { scarLine(L, [[86, 62], [96, 68], [106, 75]]); },
	CrossScar: (L) => { scarLine(L, [[22, 66], [34, 78]]); scarLine(L, [[34, 66], [22, 78]]); },
	NoseScar: (L) => scarLine(L, [[44, 64], [64, 62], [84, 63]]),
	ClawScars: (L) => { for (const d of [0, 9, 18]) scarLine(L, [[77 + d, 23], [88 + d, 44], [96 + d, 70]], 1.5); },
	Stitches: (L) => { const p = [[98, 56], [99, 70], [101, 84]]; stroke(L, p, M.stitch, 1); ticks(L, p, 4, 3); },
	MouthScar: (L) => { scarLine(L, [[80, 87], [87, 92], [92, 99]]); }, // kącik ust (MOUTH_DY)
	Bandage: (L) => {
		fillPoly(L, [[88, 66], [108, 62], [110, 72], [90, 76]], M.tape);
		stroke(L, [[90, 76], [110, 72]], M.tapeShade, 1);
		for (const [a, b] of [[[96, 66], [102, 72]], [[102, 65], [96, 73]]]) stroke(L, [a, b], M.tapeShade, 1);
	},
	Tear: (L) => { fillEllipse(L, 100, 69, 2.2, 2.6, M.ink); fillPoly(L, [[98.2, 68], [101.8, 68], [100, 63]], M.ink); },
	Mole: (L) => dab(L, 81, 94, M.ink, 2), // przy ustach (MOUTH_DY)
	WarPaint: (L) => both(L, (t) => { stroke(t, [[16, 64], [40, 64]], M.red, 2); stroke(t, [[20, 70], [36, 70]], M.red, 2); }),
	Fangs: (L) => both(L, (t) => { for (const [y, len] of [[62, 16], [72, 13]]) fillPoly(t, [[8, y - 3.5], [8, y + 3.5], [8 + len, y + 1]], M.ink); }),
	SealLines: (L) => both(L, (t) => { stroke(t, [[26, 60], [26, 74]], M.ink, 2); stroke(t, [[32, 60], [32, 70]], M.ink, 2); }),
	Dots: (L) => both(L, (t) => { for (const x of [22, 28, 34]) { dab(t, x, 63, M.teal, 2); } }),
	// czoło: między górną krawędzią pasa twarzy (y 20) a brwiami
	Sigil: (L) => { const k = 3.6, y = 24.5; stroke(L, [[64, y - k], [64 + k, y], [64, y + k], [64 - k, y], [64, y - k]], M.violet, 1.5); dab(L, 64, y, M.violetCore, 1.5); },
	Crescent: (L) => { fillEllipse(L, 64, 25, 5, 5, M.teal); fillEllipse(L, 66.6, 23.4, 4.3, 4.3, [0, 0, 0, 0]); },
	AbyssCracks: (L) => {
		glowLine(L, [[12, 50], [16, 58], [14, 66], [20, 76], [18, 86]], M.violet, M.violetCore);
		glowLine(L, [[16, 58], [24, 62]], M.violet, M.violetCore);
		glowLine(L, [[20, 76], [28, 80]], M.violet, M.violetCore);
	},
	Freckles: (L) => { for (const [x, y] of [[20, 64], [26, 62], [31, 66], [24, 69], [35, 63], [56, 70], [62, 68], [68, 70], [72, 68]]) { dab(L, x, y, M.freckle); dab(L, D - 1 - x, y, M.freckle); } },
	Blush: (L) => both(L, (t) => { fillEllipse(t, 26, 66, 10, 4, M.blush); for (const x of [20, 25, 30]) stroke(t, [[x + 2, 63], [x - 1, 69]], [200, 60, 80, 150], 1); }),
	Burn: (L) => { const p = [[92, 60], [104, 56], [114, 62], [114, 76], [104, 84], [94, 78], [90, 68]]; fillPoly(L, p, M.burn); fillPoly(L, [[98, 64], [106, 62], [110, 70], [102, 76], [96, 72]], [120, 40, 35, 70]); stroke(L, p.concat([p[0]]), [175, 95, 85, 140], 1); },
	// druga partia (2026-12-16)
	BrowScar: (L) => scarLine(L, [[86, 30], [89, 38], [91, 44]]),
	LipScar: (L) => scarLine(L, [[70, 82], [71, 90], [73, 99]], 1.5),
	JawScar: (L) => scarLine(L, [[14, 80], [22, 88], [32, 95]]),
	SlashScars: (L) => { for (const d of [0, 6, 12]) scarLine(L, [[88 + d, 62], [92 + d, 74]], 1.5); },
	Whiskers: (L) => both(L, (t) => { for (const [y0, y1] of [[63, 61], [68, 68], [73, 75]]) stroke(t, [[12, y0], [28, y1]], M.ink, 1); }),
	Chevrons: (L) => both(L, (t) => { stroke(t, [[12, 60], [22, 66], [12, 72]], M.ink, 2); stroke(t, [[20, 60], [30, 66], [20, 72]], M.ink, 1); }),
	ThirdEye: (L) => { fillEllipse(L, 64, 25, 2.6, 4.4, M.violet); fillEllipse(L, 64, 25, 1.2, 2.4, M.violetCore); },
	Star: (L) => { const c = [98, 64], p = []; for (let k = 0; k < 10; k++) { const a = (k * Math.PI) / 5 - Math.PI / 2, r = k % 2 ? 2.2 : 5.2; p.push([c[0] + Math.cos(a) * r, c[1] + Math.sin(a) * r]); } fillPoly(L, p, M.teal); dab(L, c[0], c[1], M.tealCore); },
	Heart: (L) => { fillEllipse(L, 95, 64, 2.6, 2.4, M.red); fillEllipse(L, 100, 64, 2.6, 2.4, M.red); fillPoly(L, [[92.6, 65], [102.4, 65], [97.5, 71]], M.red); },
	Mask: (L) => fillPoly(L, [[8, 38], [120, 38], [120, 56], [90, 60], [64, 54], [38, 60], [8, 56]], [24, 18, 32, 150]),
	TearStreaks: (L) => both(L, (t) => { stroke(t, [[32, 58], [31, 70], [32, 84]], M.ink, 1); stroke(t, [[36, 58], [36, 72]], M.ink, 1); }),
	Bruise: (L) => { fillEllipse(L, 96, 59, 11, 6, [110, 55, 120, 80]); fillEllipse(L, 96, 59, 6, 3.5, [90, 40, 100, 70]); },
	BeautyMark: (L) => dab(L, 90, 62, M.ink, 2),
	Rune: (L) => { stroke(L, [[96, 58], [96, 72]], M.teal, 1.5); stroke(L, [[96, 62], [101, 58]], M.teal, 1.5); stroke(L, [[96, 67], [91, 63]], M.teal, 1.5); dab(L, 96, 75, M.tealCore); },
	AbyssVeins: (L) => { glowLine(L, [[98, 104], [100, 94], [96, 86], [102, 76], [100, 68]], M.violet, M.violetCore); glowLine(L, [[96, 86], [88, 82]], M.violet, M.violetCore); },
	Trinity: (L) => { for (const [x, y] of [[64, 21.5], [60, 28], [68, 28]]) dab(L, x, y, M.red, 2); },
};

// ── Zapis i podglądy ────────────────────────────────────────────────────────
fs.mkdirSync(OUT, { recursive: true });
// Rysujemy w 256 px, a zapisujemy powiększone ×4 metodą najbliższego sąsiada (1024×1024): piksele zostają ostre
// także przy filtrowaniu tekstur 3D z bliska. Marginesy skalują się razem z obrazem (44 px → 176 px).
const OUT_SCALE = Math.max(1, Math.floor(1024 / N)); // zapis ok. 1024 px
const OUT_N = N * OUT_SCALE;
function upscale(L, n = N, k = OUT_SCALE) {
	if (k < 1) {
		const m = Math.round(n * k), step = n / m, small = Buffer.alloc(m * m * 4);
		for (let y = 0; y < m; y++) for (let x = 0; x < m; x++) {
			const best = pickBlock(L, n, x * step, (x + 1) * step, y * step, (y + 1) * step);
			if (best >= 0) L.copy(small, (y * m + x) * 4, best, best + 4);
		}
		return small;
	}
	const m = n * k, big = Buffer.alloc(m * m * 4);
	for (let y = 0; y < m; y++) for (let x = 0; x < m; x++) {
		const si = (Math.floor(y / k) * n + Math.floor(x / k)) * 4;
		L.copy(big, (y * m + x) * 4, si, si + 4);
	}
	return big;
}
const userDrawn = (name) => fs.existsSync(path.join(USER512, name.replace(/_UserFixed$/, "_Classic") + ".png"));
const save = (name, L) => { if (!userDrawn(name)) writePng(path.join(OUT, name + ".png"), OUT_N, OUT_N, upscale(L)); };
const SKIN = [hex("#d8a882"), hex("#f0cfb0"), hex("#9a6a48")];
function compose(layers, skin, irisColor) {
	const out = Buffer.alloc(N * N * 4);
	for (let i = 0; i < N * N; i++) { out[i * 4] = skin[0]; out[i * 4 + 1] = skin[1]; out[i * 4 + 2] = skin[2]; out[i * 4 + 3] = 255; }
	for (const [L, tint] of layers) {
		for (let i = 0; i < N * N; i++) {
			const a = L[i * 4 + 3] / 255;
			if (!a) continue;
			for (let k = 0; k < 3; k++) {
				const v = tint ? (L[i * 4 + k] * tint[k]) / 255 : L[i * 4 + k];
				out[i * 4 + k] = Math.round(out[i * 4 + k] * (1 - a) + v * a);
			}
		}
	}
	return out;
}
function sheet(file, faces, scale = 3, cols = 4) {
	scale = Math.max(1, Math.round(scale / S)); // podgląd tej samej wielkości co przy siatce 128
	const rows = Math.ceil(faces.length / cols), W = cols * (N * scale + 8), H = rows * (N * scale + 8);
	const img = Buffer.alloc(W * H * 4, 0);
	for (let i = 0; i < W * H; i++) { img[i * 4] = 24; img[i * 4 + 1] = 22; img[i * 4 + 2] = 26; img[i * 4 + 3] = 255; }
	faces.forEach((f, idx) => {
		const ox = (idx % cols) * (N * scale + 8) + 4, oy = Math.floor(idx / cols) * (N * scale + 8) + 4;
		for (let y = 0; y < N * scale; y++) for (let x = 0; x < N * scale; x++) {
			const si = (Math.floor(y / scale) * N + Math.floor(x / scale)) * 4;
			f.copy(img, ((oy + y) * W + ox + x) * 4, si, si + 4);
		}
	});
	writePng(path.join(__dirname, file), W, H, img);
}

const blue = hex("#4f7fc0"), green = hex("#5c9a5c"), brown = hex("#7a5232"), red = hex("#b03a3a"), violet = hex("#8a5ac8"), teal = hex("#3cb8b0");

// 1) poprawiony szkic: przed / po
const u = fixUser();
const CLASSIC_EYE = { upper: [[11, 42], [20, 33], [42, 31], [54, 45]], lower: [[11, 42], [22, 54], [44, 55], [54, 45]], iris: { cx: 36, cy: 44, r: 9.5 }, lashWidth: 3.5, wing: [[11, 42], [7, 39]] };
// Classic (pozycja 1, domyślna): narysowana od nowa w stylu 512 na wzór szkicu użytkownika — ostre migdałowe oko, groźne brwi
{
	const cl = makeEye(scaleEyeSpec(CLASSIC_EYE));
	Object.assign(u, { eyes: cl.eyes, irisL: cl.irisL, irisR: cl.irisR, brows: makeBrows([[13, 24], [27, 23], [40, 27], [53, 33]], 3.5) });
}
for (const [k, L] of Object.entries(u)) save(`${k}_UserFixed`.replace(/^(\w+?)_/, "$1_"), L);
const rawUser = ["brows_01", "eyes_01", "iris_01", "nose_01", "mouth_01"].map((n) => upscale(readPng(path.join(USER, n + ".png")).rgba, D, S));
sheet("preview_user_fix.png", [
	compose([[rawUser[1]], [rawUser[2]], [rawUser[0]], [rawUser[3]], [rawUser[4]]], SKIN[0]),
	compose([[u.eyes], [u.irisL, brown], [u.irisR, brown], [u.brows], [u.nose], [u.mouth]], SKIN[0]),
	compose([[u.eyes], [u.irisL, blue], [u.irisR, blue], [u.brows], [u.nose], [u.mouth]], SKIN[1]),
	compose([[u.eyes], [u.irisL, red], [u.irisR, red], [u.brows], [u.nose], [u.mouth]], SKIN[2]),
], 4, 4);

// 2) warianty
const made = {};
for (const [name, spec] of Object.entries(EYES)) made[name] = makeEye(scaleEyeSpec(spec));
for (const [name, sp] of Object.entries(SPECIAL)) made[name] = makeEye(scaleEyeSpec({ ...EYES[sp.base], ...sp }));
for (const [name, e] of Object.entries(made)) { save(`eyes_${name}`, e.eyes); save(`irisL_${name}`, e.irisL); save(`irisR_${name}`, e.irisR); }
// wersje męskie: <warstwa>_<Nazwa>_M (Classic = UserFixed_M); gra wybiera je dla płci Male (CharacterLook)
const madeM = { UserFixed: makeEye(scaleEyeSpec(maleSpec(CLASSIC_EYE))) };
for (const [name, spec] of Object.entries(EYES)) madeM[name] = makeEye(scaleEyeSpec(maleSpec(spec)));
for (const [name, sp] of Object.entries(SPECIAL)) madeM[name] = makeEye(scaleEyeSpec(maleSpec({ ...EYES[sp.base], ...sp })));
for (const [name, e] of Object.entries(madeM)) { save(`eyes_${name}_M`, e.eyes); save(`irisL_${name}_M`, e.irisL); save(`irisR_${name}_M`, e.irisR); }
const brows = {}; for (const [name, [curve, w, extra]] of Object.entries(BROWS)) { brows[name] = makeBrows(curve, w, extra); save(`brows_${name}`, brows[name]); }
const mouths = {}; for (const [name, fn] of Object.entries(MOUTHS)) { mouths[name] = withXF(shiftXF(IDENTITY_XF, MOUTH_DY), () => makeMouth(fn)); save(`mouth_${name}`, mouths[name]); }
const noses = {}; for (const [name, fn] of Object.entries(NOSES)) { noses[name] = withXF(shiftXF(IDENTITY_XF, NOSE_DY), () => makeMouth(fn)); save(`nose_${name}`, noses[name]); }
const MARK_XF = scaleAround(MARK_SCALE_X, 1, 64, 64);
const marks = {}; for (const [name, fn] of Object.entries(MARKS)) { marks[name] = withXF(MARK_XF, () => makeMouth(fn)); save(`face_${name}`, marks[name]); }

// Samosprawdzenie: oczy, brwi, znaki nie wchodzą w boczne marginesy (≥ MARGIN px)
{
	const bad = [];
	const MP = Math.round(MARGIN * S);
	const check = (name, L) => { for (let y = 0; y < N; y++) for (const x of [...Array(MP).keys(), ...Array(MP).keys()].map((v, i) => (i < MP ? v : N - 1 - v))) if (L[(y * N + x) * 4 + 3]) { bad.push(name); return; } };
	for (const [n, e] of Object.entries(made)) { check("eyes_" + n, e.eyes); check("irisL_" + n, e.irisL); check("irisR_" + n, e.irisR); }
	for (const [n, e] of Object.entries(madeM)) { check("eyes_" + n + "_M", e.eyes); check("irisL_" + n + "_M", e.irisL); check("irisR_" + n + "_M", e.irisR); }
	for (const [n, L] of Object.entries(brows)) check("brows_" + n, L);
	for (const [n, L] of Object.entries(marks)) check("face_" + n, L);
	for (const k of ["eyes", "irisL", "irisR", "brows"]) check(k + "_UserFixed", u[k]);
	if (bad.length) { console.error("MARGIN FAIL:", bad.join(", ")); process.exitCode = 1; }
	// Pion: w grze twarz leży na paskach |y| ≤ 0.42 studa (CharacterLook.luau), czyli v 0.15–0.85 → y 20–108 w siatce 128.
	const top = Math.round(V_MIN * S), bottom = Math.round(V_MAX * S), badV = [];
	const all = {};
	for (const [n, e] of Object.entries(made)) { all["eyes_" + n] = e.eyes; all["irisL_" + n] = e.irisL; all["irisR_" + n] = e.irisR; }
	for (const [n, e] of Object.entries(madeM)) { all["eyes_" + n + "_M"] = e.eyes; all["irisL_" + n + "_M"] = e.irisL; all["irisR_" + n + "_M"] = e.irisR; }
	for (const k of ["eyes", "irisL", "irisR", "brows"]) all[k + "_UserFixed"] = u[k];
	for (const [n, L] of Object.entries(brows)) all["brows_" + n] = L;
	for (const [n, L] of Object.entries(marks)) all["face_" + n] = L;
	for (const [n, L] of Object.entries(mouths)) all["mouth_" + n] = L;
	for (const [n, L] of Object.entries(noses)) all["nose_" + n] = L;
	for (const [n, L] of Object.entries(all)) {
		let hit = false;
		for (let y = 0; y < N && !hit; y++) {
			if (y >= top && y <= bottom) continue;
			for (let x = 0; x < N && !hit; x++) hit = L[(y * N + x) * 4 + 3] > 0;
		}
		if (hit) badV.push(n);
	}
	if (badV.length) { console.error("VERTICAL FAIL:", badV.join(", ")); process.exitCode = 1; }
}
const tints = [brown, blue, green, red, violet, teal];
const face = (e, b, m, n, i, mark, tint) => compose([...(mark ? [[marks[mark]]] : []), [made[e].eyes], [made[e].irisL, tint ?? tints[i % 6]], [made[e].irisR, tint ?? tints[i % 6]], [brows[b]], [noses[n]], [mouths[m]]], SKIN[i % 3]);
sheet("preview_eyes.png", Object.keys(EYES).map((e, i) => face(e, "Neutral", "Neutral", "Dot", i)), 3, 5);
const specialTint = { Starry: hex("#e0a030"), Abyssal: hex("#c040ff"), Fiend: hex("#ff4030"), Hollow: hex("#8090a0"), Gem: hex("#40c0e0") };
{
	const fm = (set, e, i) => compose([[set[e].eyes], [set[e].irisL, tints[i % 6]], [set[e].irisR, tints[i % 6]], [brows.Neutral], [noses.Dot], [mouths.Neutral]], SKIN[i % 3]);
	const names = ["UserFixed", ...Object.keys(EYES), ...Object.keys(SPECIAL)];
	const all2 = { ...made, UserFixed: { eyes: u.eyes, irisL: u.irisL, irisR: u.irisR } };
	sheet("preview_eyes_male.png", names.flatMap((e, i) => [fm(all2, e, i), fm(madeM, e, i)]), 2, 8);
}
sheet("preview_special.png", Object.keys(SPECIAL).map((e, i) => face(e, "Neutral", "Neutral", "Dot", i, null, specialTint[e])), 3, 5);
sheet("preview_marks.png", Object.keys(MARKS).map((k, i) => face("Soft", "Neutral", "Neutral", "Dot", i, k)), 3, 5);
const bn = Object.keys(BROWS), mn = Object.keys(MOUTHS), nn = Object.keys(NOSES), en = Object.keys(EYES);
sheet("preview_brows_mouths.png", mn.map((m, i) => face(en[i % en.length], bn[i % bn.length], m, nn[i % nn.length], i)), 3, 5);
const combos = [
	["Sharp", "Angry", "Neutral", "Hook", "EyeScar"], ["Doll", "Arched", "Cat", "Button", "Blush"], ["Feral", "Furrowed", "Fang", "Line", "ClawScars"], ["Starry", "Raised", "Grin", "Dot", "Freckles"],
	["Abyssal", "Slanted", "Tight", "Bridge", "AbyssCracks"], ["Hollow", "Thin", "Neutral", "Dot", "Stitches"], ["Tired", "Bushy", "Wavy", "Hook", "Bandage"], ["Lunar", "Dots", "Pout", "Button", "Crescent"],
	["Hooded", "Scarred", "Sneer", "Line", "CrossScar"], ["Sigil", "Neutral", "Smirk", "Dot", "SealLines"],
];
sheet("preview_variants.png", combos.map(([e, b, m, n, k], i) => face(e, b, m, n, i, k, SPECIAL[e] ? specialTint[e] : undefined)), 3, 5);
console.log("ok", en.length, "eyes", Object.keys(SPECIAL).length, "special", bn.length, "brows", mn.length, "mouths", nn.length, "noses", Object.keys(MARKS).length, "marks");
// Samosprawdzenie: każda warstwa ma ten sam rozmiar OUT_N×OUT_N (pokrywają się współrzędnymi).
for (const f of fs.readdirSync(OUT)) {
	const b = fs.readFileSync(path.join(OUT, f));
	const w = b.readUInt32BE(16), h = b.readUInt32BE(20);
	if (w !== OUT_N || h !== OUT_N) { console.error("SIZE FAIL:", f, w, h); process.exitCode = 1; }
}
