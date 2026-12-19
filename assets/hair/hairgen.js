// Generator fryzur „stylizowane bloki / low poly” pod głowę R6.
// Każdy kosmyk = wygięta bryła o prostokątnym przekroju, zwężająca się do szpica, płaskie cieniowanie ścianek;
// na ściankach pikselowa tekstura pasma w szarościach (w grze barwiona kolorem włosów: SurfaceAppearance.Color, Pixelated).
// Pod kosmykami ciemna, kanciasta czapka (żeby nie prześwitywała skóra).
// Jednostka = 1/16 głowy (Blockbench: głowa 16×16×16), 1 j. = 0,075 studa. Środek głowy = (0,0,0), przód = −Z, góra = +Y.
// Uruchom: node assets/hair/hairgen.js [Nazwa]  →  hair_<Nazwa>.glb / .bbmodel / .png, preview_<Nazwa>.png, hair_meta.json
const fs = require("fs");
const path = require("path");
const { readPng, writePng } = require("../faces/png.js");

const STUD = 1.2 / 16;
const DEG = Math.PI / 180;
const TEX = 64; // atlas 64×64: wiersz 0–31 = 8 wariantów pasma (8×32 px), wiersz 32–63 = czapka

// ── matematyka ──
const add = (a, b, k = 1) => a.map((v, i) => v + b[i] * k);
const sub = (a, b) => a.map((v, i) => v - b[i]);
const mul = (a, k) => a.map((v) => v * k);
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const norm = (v) => { const l = Math.hypot(...v) || 1; return v.map((a) => a / l); };
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
function rng(seed) { // deterministyczny 0..1
	let s = seed >>> 0;
	return () => { s = (s + 0x6d2b79f5) >>> 0; let t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

// ── głowa R6: zaokrąglony walec (r 8, połowa wysokości 8, zaokrąglenie 4) — zgodne z head.mesh ──
function headSdf(x, y, z) {
	const qx = Math.hypot(x, z) - 4, qy = Math.abs(y) - 4;
	return Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - 4;
}
function headNormal(p) {
	const e = 0.01;
	return norm([headSdf(p[0] + e, p[1], p[2]) - headSdf(p[0] - e, p[1], p[2]), headSdf(p[0], p[1] + e, p[2]) - headSdf(p[0], p[1] - e, p[2]), headSdf(p[0], p[1], p[2] + e) - headSdf(p[0], p[1], p[2] - e)]);
}
// kierunek od środka głowy: θ (0 = przód, 90 = +X, 180 = tył), φ (0 = wysokość środka głowy, 90 = czubek; > 90 = za czubkiem)
const dirOf = (th, ph) => [Math.sin(th * DEG) * Math.cos(ph * DEG), Math.sin(ph * DEG), -Math.cos(th * DEG) * Math.cos(ph * DEG)];
// punkt na głowie w kierunku d (jednostkowym), odsunięty o `off` wzdłuż normalnej
function surfDir(d, off = 0) {
	let lo = 0, hi = 13;
	for (let i = 0; i < 40; i++) { const m = (lo + hi) / 2; if (headSdf(...mul(d, m)) < 0) lo = m; else hi = m; }
	const p = mul(d, lo);
	return add(p, headNormal(p), off);
}
const surf = (th, ph, off = 0) => surfDir(dirOf(th, ph), off);
const bez = (a, b, c, s) => a.map((v, i) => (1 - s) * (1 - s) * v + 2 * (1 - s) * s * b[i] + s * s * c[i]);
const bez1 = (a, b, c, s) => (1 - s) * (1 - s) * a + 2 * (1 - s) * s * b + s * s * c;
function catmull(P, per) { // krzywa przez wszystkie punkty, `per` próbek na odcinek
	const out = [P[0]];
	for (let i = 0; i + 1 < P.length; i++) {
		const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
		for (let k = 1; k <= per; k++) {
			const t = k / per, t2 = t * t, t3 = t2 * t;
			out.push([0, 1, 2].map((a) => 0.5 * (2 * p1[a] + (-p0[a] + p2[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t2 + (-p0[a] + 3 * p1[a] - 3 * p2[a] + p3[a]) * t3)));
		}
	}
	return out;
}
// tułów R6 (do sprawdzenia, czy włosy w niego nie wchodzą): górna ściana 0,5 studa pod środkiem głowy
const TORSO = { top: -6.67, x: 13.33, z: 6.67 };

// ── fryzury ──
// kosmyk: root/mid/tip = [θ, φ, odsunięcie] — ścieżka to łuk Beziera we współrzędnych głowy (kosmyk przylega do głowy);
// w, t = szerokość i grubość; kosmyk jest szeroki do ok. 55% długości, potem zwęża się do szpica
function messy() {
	const r = rng(11), J = (a) => (r() - 0.5) * 2 * a;
	const S = [];
	const side = (th) => Math.abs(((th + 540) % 360) - 180); // 0 = przód, 180 = tył
	const tipPh = (th) => { // gdzie kończy się kosmyk bryły (φ) zależnie od strony głowy
		const a = side(th);
		if (a < 40) return 24; // przód: pod grzywką
		if (a < 75) return lerp(24, -20, (a - 40) / 35); // pasma obramowujące twarz
		if (a < 115) return lerp(-20, -18, (a - 75) / 40);
		return lerp(-18, -48, clamp((a - 115) / 50, 0, 1)); // tył do karku
	};
	// A: bryła włosów — 20 szerokich kosmyków dookoła, od czubka w dół
	for (let i = 0; i < 20; i++) {
		const th = i * 18 + J(4);
		const front = side(th) < 45;
		S.push({ root: [th, 88, 0.45 + 0.04 * (i % 4)], mid: [th + J(6), 50, 1.25 + J(0.25)], tip: [th + J(8), tipPh(th) + J(4), 1.0 + J(0.3)], w: front ? 5.0 : 6.2, t: 1.35, tex: i % 8 });
	}
	// B: grzywka — nad oczami kończy się na brwiach (φ ≈ 19–23), między oczami i przy skroniach schodzi niżej
	for (const [k, [th, ph]] of [[-47, 2], [-33, 19], [-20, 22], [-10, 19], [1, 8], [12, 20], [22, 23], [34, 18], [48, 3]].entries()) {
		S.push({ root: [th * 0.45, 76, 1.1], mid: [th * 0.95, 46, 1.9], tip: [th * 1.04 + J(2), ph, 1.35], w: 4.0, t: 1.4, tex: (k + 3) % 8 });
	}
	// C: druga warstwa — boki i tył, dla objętości
	for (const [k, th] of [62, 82, 104, 130, 155, 180, 205, 230, 256, 278, 298].entries()) {
		S.push({ root: [th, 82, 1.0], mid: [th + J(6), 40, 2.0], tip: [th + J(8), tipPh(th) + 16 + J(5), 1.9], w: 5.8, t: 1.45, tex: (k + 5) % 8 });
	}
	// E: kolce — grube, zaczesane w górę i do tyłu (potargany czubek)
	for (const [k, [th, ph, len]] of [[-12, 70, 4.4], [40, 66, 3.6], [140, 72, 4.0], [210, 70, 4.2], [95, 62, 3.0], [265, 62, 3.2]].entries()) {
		const back = th + (180 - th) * 0.3; // koniec przesunięty ku tyłowi
		S.push({ root: [th, ph - 8, 1.0], mid: [th + (back - th) * 0.5 + J(4), ph + 4, 2.5], tip: [back + J(6), ph - 4, len + 1.4], w: 4.6, t: 2.3, tex: (k + 2) % 8 });
	}
	// brzeg czapki musi kończyć się nad końcami kosmyków (inaczej „opaska” i szare łaty)
	return { strands: S, hairline: [[0, 35], [40, 35], [70, 10], [110, 6], [140, -12], [180, -20]] };
}
// ── pomocnicze do projektowania fryzur ──
const side = (th) => Math.abs(((((th % 360) + 540) % 360)) - 180); // 0 = przód, 180 = tył
const tbl = (t) => (a) => { for (let i = 1; i < t.length; i++) if (a <= t[i][0]) return lerp(t[i - 1][1], t[i][1], (a - t[i - 1][0]) / (t[i][0] - t[i - 1][0])); return t[t.length - 1][1]; };
const capOf = (len, m = 7) => len.map(([a, ph]) => [a, ph + m]); // brzeg czapki (−2°) nad końcami kosmyków
const HL = [[0, 35], [40, 35], [70, 10], [110, 6], [140, -12], [180, -20]]; // zwykła linia włosów
const below = (hl, d) => hl.map(([a, p]) => [a, p - d]);
const sgnOf = (th) => (Math.sin(th * DEG) >= 0 ? 1 : -1);

// bryła: n kosmyków od czubka w dół; len = [[a, φ końca]] (a: 0 przód … 180 tył); ext(th, a, J) = dalszy ciąg w powietrzu
function body(S, o) {
	const r = rng(o.seed ?? 1), J = (a) => (r() - 0.5) * 2 * a, n = o.n ?? 20, len = tbl(o.len);
	for (let i = 0; i < n; i++) {
		const th = (o.th0 ?? 0) + (i * 360) / n + J(o.jt ?? 4), a = side(th);
		if (o.skip && o.skip(a, th)) continue;
		const ph = len(a) + J(o.jl ?? 4) * (a > 120 ? 1.5 : 1), sw = typeof o.sweep === "function" ? o.sweep(th) : o.sweep ?? 0;
		const st = { root: [th, o.rootPh ?? 88, (o.rootOff ?? 0.45) + 0.04 * (i % 4)], mid: [th + J(6) + sw * 0.5, o.midPh ?? Math.max(50, ph + 14), (o.midOff ?? 1.25) + J(0.25)], tip: [th + J(8) + sw, ph, (o.tipOff ?? 1.0) + J(0.3)], w: a < 45 ? o.wf ?? 5 : o.w ?? 6.2, t: o.t ?? 1.35, tex: i % 8 };
		if (o.keep) st.keep = o.keep;
		const e = o.ext && o.ext(th, a, J);
		if (e) { st.ext = e; st.keep = o.extKeep ?? 0.72; }
		S.push(st);
	}
}
// grzywka: [θ końca, φ końca, w?]; sweep = przesunięcie końców w bok (liczba albo funkcja θ)
function fringe(S, list, o = {}) {
	const r = rng(o.seed ?? 7), J = (a) => (r() - 0.5) * 2 * a;
	list.forEach(([th, ph, w], k) => {
		const sw = typeof o.sweep === "function" ? o.sweep(th) : o.sweep ?? 0;
		S.push({ root: [th * 0.45 + (o.part ?? 0), o.rootPh ?? 76, o.rootOff ?? 1.1], mid: [th * 0.95 + sw * 0.5, o.midPh ?? 46, o.midOff ?? 1.9], tip: [th * 1.04 + J(2) + sw, ph, o.tipOff ?? 1.35], w: w ?? o.w ?? 4.0, t: o.t ?? 1.4, tex: (k + 3) % 8, keep: o.keep });
	});
}
// kolce odstające od głowy: [θ, φ, długość (odsunięcie końca), odchył θ końca, uniesienie φ końca]
function spikes(S, list, o = {}) {
	list.forEach(([th, ph, len, dth = 0, dph = 4], k) => S.push({ root: [th, ph - 6, o.rootOff ?? 0.9], mid: [th + dth * 0.4, ph + dph * 0.5, (len + 1) * 0.42], tip: [th + dth, ph + dph, len], w: o.w ?? 4.8, t: o.t ?? 2.2, keep: o.keep, tex: (k + 2) % 8 }));
}
// kosmyki zebrane w jednym miejscu (kucyk, kok, zaczesane do tyłu): od linii włosów po wielkim kole do `to` = [θ, φ] albo funkcja θ
function gather(S, o) {
	const r = rng(o.seed ?? 5), J = (a) => (r() - 0.5) * 2 * a, n = o.n ?? 18, hl = tbl(o.from ?? below(HL, 3));
	for (let i = 0; i < n; i++) {
		const th = (o.th0 ?? 0) + (i * 360) / n + J(4), a = side(th);
		if (o.skip && o.skip(a, th)) continue;
		const [tth, tph] = typeof o.to === "function" ? o.to(th, a) : o.to;
		const d0 = dirOf(th, hl(a) + J(2)), d1 = dirOf(tth + J(4), tph + J(3));
		const dm = norm(add(norm(add(d0, d1)), [0, o.lift ?? 0.6, 0]));
		S.push({ g: true, root: [d0, o.rootOff ?? 0.55], mid: [dm, o.midOff ?? 1.6], tip: [d1, o.tipOff ?? 1.3], w: o.w ?? 6, t: o.t ?? 1.1, keep: o.keep ?? 0.72, flip: true, tex: i % 8 });
	}
}
function combBack(S, o) {
	const r = rng(o.seed ?? 6), J = (a) => (r() - 0.5) * 2 * a, n = o.n ?? 13, hl = tbl(o.from ?? below(HL, 2));
	for (let i = 0; i < n; i++) {
		const th = -o.span + (i * 2 * o.span) / (n - 1) + J(2), d0 = dirOf(th, hl(side(th)));
		const x = d0[0], rr = Math.sqrt(1 - x * x), a0 = Math.atan2(d0[1], -d0[2]) / DEG, a1 = 180 + (o.end ?? 10) + J(4);
		const pts = [];
		for (let k = 0; k <= 6; k++) { const u = k / 6, al = lerp(a0, a1, u) * DEG; pts.push(surfDir([x, rr * Math.sin(al), -rr * Math.cos(al)], bez1(o.rootOff ?? 0.5, o.midOff ?? 1.5, o.tipOff ?? 1.1, u))); }
		S.push({ pts, per: 2, hug: true, prof: o.prof, w: o.w ?? 5.6, t: o.t ?? 1.3, keep: o.keep ?? 0.7, flip: true, tex: i % 8 });
	}
}
// gumka: krótka kanciasta bryła w punkcie p wzdłuż kierunku d
function tieAt(S, p, d, w, up) {
	S.push({ pts: [add(p, d, -0.7), add(p, d, 0.7)], per: 1, prof: "blunt", w, t: w, up, capTex: true, tex: 0 });
}
// kucyk / pasmo z gumki: n kosmyków od p w kierunku d, długość L, opadanie `droop` (dodawane kwadratowo)
function tail(S, p, d, o = {}) {
	const r = rng(o.seed ?? 9), J = (a) => (r() - 0.5) * 2 * a, n = o.n ?? 6, L = o.len ?? 12, fl = o.flare ?? 1, dr = o.droop ?? [0, 0, 0];
	const sx = norm(cross(d, o.up ?? [0, 0, 1])), sz = norm(cross(sx, d));
	for (let k = 0; k < n; k++) {
		const ang = (k / n) * 2 * Math.PI + 0.4, ox = Math.cos(ang), oz = Math.sin(ang);
		const p0 = add(add(p, sx, ox * 0.7), sz, oz * 0.5);
		const p1 = add(add(add(add(p0, d, L * 0.33), sx, ox * 1.3 * fl), sz, oz * 0.9), dr, 0.11);
		const p2 = add(add(add(add(p0, d, L * 0.7), sx, ox * (1.1 + J(0.4)) * fl), sz, oz * 0.6), dr, 0.5);
		const p3 = add(add(add(p0, d, L * (1 + J(0.12))), sx, ox * 0.5 * fl + J(0.5)), dr, 1);
		S.push({ pts: [p0, p1, p2, p3], per: 2, w: o.w ?? 3.4, t: o.t ?? 1.8, keep: 0.6, up: sz, tex: (k + 1) % 8 });
	}
}
// warkocz od `top` do `bottom`: soczewki na przemian w skos, gumka, pędzelek
function braid(S, top, bottom, o = {}) {
	const n = o.n ?? 7, w = o.w ?? 3.4, D = sub(bottom, top), T = norm(D), seg = Math.hypot(...D) / n;
	const sx = norm(cross(T, o.up ?? [0, 0, 1])), sz = norm(cross(sx, T));
	for (let i = 0; i < n; i++) {
		const f = 1 - 0.3 * (i / n), c = add(top, T, seg * (i + 0.5)), sg = i % 2 ? 1 : -1;
		const a = add(add(c, T, -seg * 0.85), sx, sg * w * 0.3 * f), b = add(add(c, T, seg * 0.85), sx, -sg * w * 0.3 * f);
		S.push({ pts: [a, add(c, sz, 0.2), b], per: 2, prof: "lens", w: w * 0.78 * f, t: w * 0.56 * f, up: sz, tex: (i + 2) % 8 });
	}
	tieAt(S, add(bottom, T, 0.3), T, w * 0.5, sz);
	[-0.7, 0, 0.7].forEach((ox, k) => S.push({ pts: [add(add(bottom, T, 0.6), sx, ox * 0.5), add(add(bottom, T, 2.0), sx, ox * 1.0), add(add(bottom, T, 3.6), sx, ox * 1.4)], per: 2, w: 1.7, t: 1.0, keep: 0.4, up: sz, tex: k + 3 }));
}
// kok: pasma owinięte spiralą wokół środka c (oś A = od głowy na zewnątrz), pod spodem mały rdzeń zasłaniający szpary
function coil(S, balls, c, A, R, o = {}) {
	const n = o.n ?? 7, e1 = norm(cross(A, Math.abs(A[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0])), e2 = norm(cross(A, e1));
	const P = (ang, el, r) => add(c, add(add(mul(e1, Math.cos(ang) * Math.cos(el) * r), mul(e2, Math.sin(ang) * Math.cos(el) * r)), mul(A, Math.sin(el) * r)));
	for (let k = 0; k < n; k++) {
		const pts = [];
		for (let i = 0; i <= 6; i++) { const t = i / 6; pts.push(P((k / n) * 2 * Math.PI + t * 3.6, lerp(-0.5, 1.2, t), R * lerp(1.04, 0.62, t * t))); }
		S.push({ pts, per: 2, prof: "lens", w: o.w ?? R * 1.0, t: o.t ?? R * 0.46, center: c, keep: 0.5, tex: (k + (o.tex ?? 1)) % 8 });
	}
	balls.push({ c: add(c, A, -R * 0.12), r: [R * 0.82, R * 0.82, R * 0.82], tex: 0 });
}
// czubek-antena (ahoge): łuk w górę i do przodu
function ahoge(S, th = 0, o = {}) {
	const b = surf(th, o.ph ?? 84, o.off ?? 0.6), f = [Math.sin(th * DEG), 0, -Math.cos(th * DEG)], U = [0, 1, 0], h = o.h ?? 1;
	S.push({ pts: [b, add(add(b, U, 3.2 * h), f, -0.2), add(add(b, U, 5.6 * h), f, 2.0), add(add(b, U, 4.4 * h), f, 4.6)], per: 3, w: o.w ?? 3.6, t: 1.3, keep: 0.3, up: f, tex: 4 });
}
// pasma przy twarzy, z przodu ramion (Hime, Locks): od skroni w dół przed tułów
function locks(S, o = {}) {
	for (const sg of [-1, 1]) {
		const th = sg * (o.th ?? 52);
		S.push({ root: [sg * (o.rootTh ?? 38), o.rootPh ?? 70, o.rootOff ?? 1.3], mid: [th, 30, o.midOff ?? 1.8], tip: [th + sg * 4, -12, 1.5], ext: [[sg * 6.8, -5.6, -7.9], [sg * 6.5, -9, -8.1], [sg * 6.2, o.yEnd ?? -15, -8.2]], per: 2, w: o.w ?? 4.2, t: 1.5, keep: 0.7, tex: 5 });
	}
}
// długie włosy z tyłu: kosmyki z tyłu i boków schodzą za ramiona (z > tułów)
const tuck = (yEnd, z0 = 8.8) => (th, a, J) => {
	if (a < 100) return null;
	const s = Math.sin(th * DEG), c = -Math.cos(th * DEG);
	return [[s * 8.0, -5.4, Math.max(z0, c * 9.3)], [s * 7.4, -10, Math.max(z0 + 0.2, c * 9.5)], [s * 6.9 + J(0.6), yEnd + J(1.5), Math.max(z0 + 0.4, c * 9.7)]];
};
function longBase(S, seed, yEnd = -21) {
	body(S, { seed, n: 24, len: [[0, 26], [40, 22], [70, -8], [100, -18], [140, -20], [180, -20]], w: 6.4, wf: 5, t: 1.4, jl: 3, ext: tuck(yEnd, 9.6) });
	body(S, { seed: seed + 1, n: 12, th0: 15, len: [[0, 30], [90, 0], [180, -8]], rootPh: 82, midOff: 2.0, tipOff: 1.9, w: 6, t: 1.5, skip: (a) => a < 95, ext: tuck(yEnd + 2, 10.4) });
}
const HL_LONG = capOf([[0, 26], [40, 22], [70, -2], [100, -10], [140, -14], [180, -14]], 7);

// ── fryzury (kolejność bez znaczenia; numery w grze nadaje Config/Looks) ──
function crop() {
	const S = [], len = [[0, 33], [45, 30], [75, 12], [110, 6], [150, -6], [180, -10]];
	body(S, { seed: 21, n: 22, len, w: 5.8, wf: 5, t: 1.1, midOff: 1.0, tipOff: 0.7, jl: 2 });
	fringe(S, [[-38, 31], [-25, 28], [-12, 26], [1, 28], [14, 26], [27, 28], [40, 31]], { seed: 21, w: 4.2, t: 1.2, midOff: 1.5, tipOff: 1.0 });
	return { strands: S, hairline: capOf(len) };
}
function buzz() {
	const S = [], len = [[0, 40], [45, 38], [75, 16], [110, 8], [150, -6], [180, -12]];
	body(S, { seed: 22, n: 32, len, w: 4.2, wf: 3.8, t: 0.5, rootOff: 0.6, midOff: 0.8, tipOff: 0.65, jl: 1.5, jt: 3 });
	return { strands: S, hairline: capOf(len, 4), capTone: 0.72 };
}
function sidePart() {
	const S = [], len = [[0, 28], [45, 24], [75, 4], [110, -2], [150, -14], [180, -18]];
	body(S, { seed: 23, n: 20, len, sweep: 10, w: 6, wf: 5, t: 1.3 });
	[[-32, 27], [-18, 25], [-4, 23], [10, 21], [24, 19], [38, 14], [50, 6]].forEach(([th, ph], k) =>
		S.push({ root: [-44 + k * 3, 74, 1.1], mid: [th - 14, 52, 2.0], tip: [th + 4, ph, 1.4], w: 4.6, t: 1.4, tex: (k + 3) % 8 }));
	return { strands: S, hairline: capOf(len) };
}
function shaggy() {
	const S = [], len = [[0, 22], [40, 14], [70, -10], [110, -16], [150, -30], [180, -36]];
	body(S, { seed: 24, n: 22, len, w: 6.2, wf: 5, t: 1.35, jl: 5, jt: 5 });
	body(S, { seed: 25, n: 12, th0: 15, len: len.map(([a, p]) => [a, p + 16]), rootPh: 82, midOff: 2, tipOff: 1.9, w: 5.8, t: 1.45, skip: (a) => a < 50 });
	fringe(S, [[-44, 4], [-31, 17], [-18, 19], [-6, 14], [6, 20], [18, 17], [31, 19], [44, 6]], { seed: 24 });
	return { strands: S, hairline: capOf([[0, 22], [40, 14], [70, -4], [110, -10], [150, -16], [180, -20]], 7) };
}
function long() {
	const S = [];
	longBase(S, 26);
	fringe(S, [[-46, 0], [-33, 14], [-20, 19], [-7, 21], [6, 21], [19, 19], [32, 14], [45, 0]], { seed: 26 });
	return { strands: S, hairline: HL_LONG };
}
function ponytail() { // tył zebrany do gumki na karku, długi ogon
	const S = [], T = surf(180, -15, 1.8), d = norm([0, -1, 0.25]);
	const len = [[0, 30], [45, 26], [75, 4], [110, -4], [150, -12], [180, -14]];
	body(S, { seed: 28, n: 22, len, w: 6, wf: 5, t: 1.25, jl: 2, sweep: (th) => (side(th) > 100 ? (180 - (((th % 360) + 360) % 360)) * 0.75 : 0) });
	gather(S, { seed: 29, n: 14, from: [[0, 40], [70, 40], [90, 6], [120, -6], [150, -16], [180, -20]], to: [180, -14], skip: (a) => a < 75 || a > 160, w: 5.2, t: 1.1, lift: 0.2, midOff: 1.3 });
	fringe(S, [[-40, 14], [-27, 22], [-14, 24], [-1, 26], [12, 24], [25, 22], [38, 16]], { seed: 28, w: 4.4, sweep: 6 });
	tieAt(S, T, d, 3.4, [0, 0, 1]);
	tail(S, add(T, d, 0.6), d, { seed: 28, n: 7, len: 14, droop: [0, 0, 0.8] });
	return { strands: S, hairline: capOf(len) };
}
function bun() {
	const S = [];
	gather(S, { seed: 29, n: 18, to: [180, 46], skip: (a) => a > 165 });
	fringe(S, [[-30, 26], [-16, 28], [-3, 30], [10, 28], [24, 26]], { seed: 29, w: 4 });
	for (const sg of [-1, 1]) S.push({ root: [sg * 40, 62, 1.2], mid: [sg * 50, 30, 1.7], tip: [sg * 54, -12, 1.3], w: 3.2, t: 1.2, keep: 0.6, tex: 3 });
	const balls = [];
	coil(S, balls, surf(180, 50, 3.6), dirOf(180, 50), 3.7, { n: 8 });
	return { strands: S, hairline: HL, balls };
}
function mohawk() {
	const S = [];
	// grzebień z płaskich płetw: szerokość wzdłuż grzebienia (up = w bok), końce odchylone do tyłu, najwyższe w środku
	for (let k = 0; k < 9; k++) { const ph = 44 + k * 12.5; S.push({ root: [0, ph - 6, 0.5], mid: [0, ph + 3, 3.6 + (k % 2) * 0.6], tip: [0, ph + 20, 7.4 - Math.abs(k - 3.5) * 0.45 - (k % 2) * 1.4], w: 6.4, t: 1.8, keep: 0.22, up: [1, 0, 0], tex: k % 8 }); }
	body(S, { seed: 30, n: 36, len: [[0, 40], [180, 20]], skip: (a, th) => Math.abs(Math.sin(th * DEG)) > 0.22, w: 5, t: 1.2 });
	return { strands: S, hairline: HL, capTone: 0.4 };
}
function spiky() {
	const S = [], len = [[0, 30], [45, 26], [75, 8], [110, 2], [150, -10], [180, -14]], r = rng(31);
	body(S, { seed: 31, n: 20, len, w: 6, wf: 5, t: 1.3 });
	const list = [];
	for (let k = 0; k < 14; k++) { const th = k * (360 / 14) + 8, a = side(th), ph = a < 50 ? 62 : a < 120 ? 50 : 40; list.push([th, ph, 6.6 + r() * 1.4, 4, a > 120 ? -6 : 4]); }
	spikes(S, list);
	fringe(S, [[-36, 22], [-20, 18], [-5, 22], [10, 18], [25, 22], [40, 14]], { seed: 31, w: 4.6 });
	return { strands: S, hairline: capOf(len) };
}
function braided() { // przedziałek, długie pasma przy twarzy, antena, warkocz z karku
	const S = [], len = [[0, 30], [45, 22], [75, -4], [110, -10], [150, -18], [180, -22]];
	body(S, { seed: 32, n: 20, len, w: 6, wf: 5, t: 1.35, sweep: (th) => sgnOf(th) * 4 });
	fringe(S, [[-34, 20], [-22, 18], [-9, 15], [9, 15], [22, 18], [34, 20]], { seed: 32, w: 4.4, sweep: (th) => Math.sign(th) * 8 });
	for (const sg of [-1, 1]) S.push({ root: [sg * 16, 78, 1.3], mid: [sg * 44, 40, 2.0], tip: [sg * 50, -14, 1.4], w: 4.4, t: 1.5, keep: 0.6, tex: 5 });
	ahoge(S, 0);
	const top = surf(180, -16, 1.9);
	braid(S, top, add(top, [0, -15, 0.8]), { n: 7, w: 3.6 });
	return { strands: S, hairline: capOf(len) };
}
function swept() { // krótkie, grzywka opada na czoło w bok
	const S = [], len = [[0, 26], [45, 22], [75, 4], [110, 0], [150, -10], [180, -14]];
	body(S, { seed: 33, n: 22, len, sweep: -8, w: 6, wf: 5, t: 1.3, jl: 2, jt: 3 });
	fringe(S, [[-42, 12], [-29, 19], [-16, 22], [-3, 19], [10, 23], [23, 20], [36, 18], [48, 6]], { seed: 33, w: 4.4, sweep: -12 });
	return { strands: S, hairline: capOf(len) };
}
function palm() { // długie, kolczaste, rozłożone jak liście palmy
	const S = [], len = [[0, 20], [40, 12], [70, -12], [110, -16], [150, -18], [180, -18]];
	const ext = (th, a, J) => { if (a < 60) return null; const s = Math.sin(th * DEG), c = -Math.cos(th * DEG); return [[s * 10, -5.4 + J(1), Math.max(8.4, c * 11)], [s * 11.5, -10, Math.max(8.8, c * 11.8)], [s * 12 + J(1), -18 + J(3), Math.max(9.2, c * 12.5)]]; };
	body(S, { seed: 34, n: 26, len, w: 5.6, wf: 4.8, t: 1.6, tipOff: 2.2, midOff: 2.0, jl: 6, jt: 5, ext });
	body(S, { seed: 35, n: 14, len: len.map(([a, p]) => [a, p + 14]), rootPh: 80, midOff: 3, tipOff: 4.5, w: 5, t: 1.8, skip: (a) => a < 40 });
	fringe(S, [[-46, -2], [-33, 18], [-20, 20], [-7, 16], [6, 20], [19, 17], [32, 19], [45, -4]], { seed: 34, w: 4.4, tipOff: 2.0 });
	return { strands: S, hairline: capOf([[0, 20], [40, 12], [70, -4], [180, -10]]) };
}
function slicked() { // zaczesane do tyłu, gładko po bokach, kilka luźnych pasm na czole
	const S = [], hl = [[0, 36], [45, 34], [75, 10], [110, 4], [150, -10], [180, -16]];
	combBack(S, { seed: 36, n: 15, span: 78, from: below(hl, 2), end: 24, rootOff: 0.35, midOff: 1.05, tipOff: 0.9, w: 6.2, t: 1.1, keep: 0.8, prof: "lens" });
	body(S, { seed: 36, n: 22, len: [[0, 40], [60, 30], [80, 4], [110, -4], [150, -12], [180, -16]], rootPh: 72, midPh: 36, w: 6, t: 1.0, midOff: 1.0, tipOff: 0.8, sweep: (th) => Math.sign(Math.sin(th * DEG)) * 10, midOff: 0.8, skip: (a) => a < 70 });
	S.push({ root: [-6, 66, 0.9], mid: [-14, 52, 1.9], tip: [-20, 34, 1.5], w: 2.6, t: 1.1, keep: 0.5, tex: 4 });
	S.push({ root: [8, 68, 0.9], mid: [12, 54, 1.9], tip: [16, 40, 1.6], w: 2.2, t: 1.0, keep: 0.5, tex: 6 });
	return { strands: S, hairline: hl };
}
function clipped() { // upięte z tyłu (skręt + kępka), pasma przy twarzy
	const S = [];
	gather(S, { seed: 37, n: 18, to: [180, 20], skip: (a) => a > 150 });
	for (let i = 0; i < 4; i++) { const sg = i % 2 ? 1 : -1, ph = 6 + i * 12; S.push({ pts: [surf(180 - 12 * sg, ph - 6, 2.0), surf(180, ph, 2.9), surf(180 + 12 * sg, ph + 6, 2.0)], per: 2, prof: "lens", w: 4.4, t: 2.2, tex: i + 2 }); }
	const top = surf(180, 54, 2.4);
	[[-1.6, 4.2], [0, 5.2], [1.6, 4.2]].forEach(([ox, h], k) => S.push({ pts: [top, add(top, [ox * 0.6, h * 0.5, 0.6]), add(top, [ox, h, 0.2])], per: 2, w: 3, t: 1.4, keep: 0.45, up: [0, 0, 1], tex: k }));
	fringe(S, [[-30, 24], [-16, 22], [-3, 26]], { seed: 37, w: 4.2, sweep: -6 });
	locks(S, { yEnd: -11, w: 3.4 });
	return { strands: S, hairline: HL };
}
function veil() { // długie, z dużym pasmem zaczesanym na bok nad oko
	const S = [];
	longBase(S, 38);
	[[-44, 0, 5.2], [-32, 10, 5.0], [-18, 18, 4.6], [-4, 24, 4.4]].forEach(([th, ph, w], k) => S.push({ root: [26 - k * 4, 74, 1.2], mid: [th + 18, 44, 2.1], tip: [th, ph, 1.5], w, t: 1.5, keep: 0.62, tex: (k + 2) % 8 }));
	fringe(S, [[14, 22], [27, 18], [40, 8]], { seed: 38, w: 4.2 });
	return { strands: S, hairline: HL_LONG };
}
function highTail() { // wysoki kucyk z grzywką
	const S = [], T = surf(180, 46, 1.7), d = norm([0, 0.15, 1]);
	gather(S, { seed: 39, n: 18, to: [180, 44], skip: (a) => a > 165 });
	fringe(S, [[-40, 10], [-27, 20], [-14, 22], [-1, 24], [12, 22], [25, 20], [38, 12]], { seed: 39, w: 4.4 });
	tieAt(S, T, d, 3.2, [0, 1, 0]);
	tail(S, add(T, d, 0.6), d, { seed: 39, n: 7, len: 7, droop: [0, -19, -1.5], up: [0, 1, 0], flare: 1.2 });
	return { strands: S, hairline: HL };
}
function undercut() { // dłuższa góra z przedziałkiem, wygolone boki
	const S = [];
	body(S, { seed: 40, n: 20, len: [[0, 26], [45, 30], [90, 34], [180, 30]], w: 6.4, wf: 5.4, t: 1.6, tipOff: 1.6, midOff: 1.5, sweep: (th) => sgnOf(th) * 6, jl: 2 });
	fringe(S, [[-36, 24], [-24, 22], [-10, 24], [10, 24], [24, 22], [36, 24]], { seed: 40, w: 4.6, sweep: (th) => Math.sign(th) * 10 });
	return { strands: S, hairline: [[0, 36], [45, 34], [75, 12], [110, 6], [150, -10], [180, -16]], capTone: 0.4 };
}
function hime() { // równa grzywka, pasma przy twarzy, długie z tyłu
	const S = [];
	longBase(S, 41, -23);
	fringe(S, [[-40, 21], [-28, 21], [-16, 21], [-4, 21], [8, 21], [20, 21], [32, 21], [44, 21]], { seed: 41, w: 4.6, keep: 0.9 });
	locks(S, { yEnd: -17 });
	return { strands: S, hairline: HL_LONG };
}
function twintails() { // dwa kucyki wysoko po bokach
	const S = [];
	gather(S, { seed: 42, n: 20, to: (th) => [sgnOf(th) * 112, 34], skip: (a) => a < 12 });
	fringe(S, [[-36, 18], [-24, 22], [-12, 20], [0, 23], [12, 20], [24, 22], [36, 18]], { seed: 42, w: 4.2 });
	for (const sg of [-1, 1]) {
		const T = surf(sg * 112, 34, 1.7), d = norm([sg * 0.75, 0.1, 0.55]);
		tieAt(S, T, d, 3, [0, 1, 0]);
		tail(S, add(T, d, 0.6), d, { seed: 42 + sg, n: 6, len: 5.5, droop: [sg * 1.5, -18, 2.6], up: [0, 1, 0], flare: 1.1 });
	}
	return { strands: S, hairline: HL };
}
function bob() {
	const S = [], len = [[0, 26], [40, 18], [70, -24], [110, -30], [150, -32], [180, -34]];
	body(S, { seed: 43, n: 24, len, w: 6.2, wf: 5, t: 1.6, tipOff: 1.8, midOff: 1.6, jl: 2, keep: 0.75 });
	fringe(S, [[-40, 18], [-28, 21], [-16, 21], [-4, 21], [8, 21], [20, 21], [32, 21], [44, 18]], { seed: 43, w: 4.6, keep: 0.85 });
	return { strands: S, hairline: capOf([[0, 26], [40, 18], [70, -6], [110, -10], [150, -14], [180, -16]]) };
}
function wolf() { // warstwy, dłuższy tył (mullet)
	const S = [], len = [[0, 20], [45, 10], [75, -14], [110, -20], [150, -24], [180, -26]];
	body(S, { seed: 44, n: 22, len, w: 6, wf: 5, t: 1.4, jl: 5, jt: 5, ext: (th, a, J) => (a > 130 ? [[Math.sin(th * DEG) * 5.5, -5.6, 8.8], [Math.sin(th * DEG) * 4.5 + J(0.6), -12.5 + J(1.5), 9.2]] : null) });
	body(S, { seed: 45, n: 14, th0: 12, len: len.map(([a, p]) => [a, p + 18]), rootPh: 82, midOff: 2.2, tipOff: 2.4, w: 5.4, t: 1.5, jl: 5, skip: (a) => a < 45 });
	fringe(S, [[-42, 2], [-30, 16], [-17, 18], [-5, 12], [7, 19], [19, 15], [31, 18], [43, 2]], { seed: 44, w: 4.2 });
	return { strands: S, hairline: capOf([[0, 20], [45, 10], [75, -6], [110, -10], [150, -16], [180, -20]]) };
}
function upswept() { // kolce w górę i do tyłu, odsłonięte czoło (wachlarz: końce rozchodzą się, nie zbiegają na czubku)
	const S = [], len = [[0, 40], [45, 38], [75, 10], [110, 4], [150, -8], [180, -12]];
	body(S, { seed: 46, n: 20, len, w: 6, wf: 5, t: 1.3 });
	const front = [], mid = [];
	for (let k = 0; k < 9; k++) { const th = -72 + k * 18; front.push([th, 46 + Math.abs(th) * 0.05, 8.6 - Math.abs(th) * 0.025 - (k % 2) * 1.2, th * 0.18, 12]); }
	for (let k = 0; k < 6; k++) { const th = -60 + k * 24; mid.push([th, 64, 7.8 - (k % 2) * 0.8, th * 0.25, 8]); }
	spikes(S, front, { w: 5.2, t: 2.4, keep: 0.35 });
	spikes(S, mid, { w: 5, t: 2.3, keep: 0.35 });
	spikes(S, [[140, 48, 6, 8, 4], [165, 54, 6.6, 2, 6], [195, 54, 6.6, -2, 6], [220, 48, 6, -8, 4]], { w: 5, t: 2 });
	return { strands: S, hairline: capOf(len, 5) };
}
function fluffy() { // puszyste, kolce we wszystkie strony
	const S = [], len = [[0, 22], [45, 12], [75, -8], [110, -12], [150, -20], [180, -24]], r = rng(47);
	body(S, { seed: 47, n: 22, len, w: 6.2, wf: 5, t: 1.5, tipOff: 2.0, midOff: 1.9, jl: 5 });
	const list = [];
	for (let k = 0; k < 18; k++) { const th = k * 20 + 10, a = side(th); if (a < 30) continue; list.push([th, 20 + r() * 40, 4.5 + r() * 2, (r() - 0.5) * 20, (r() - 0.5) * 16]); }
	spikes(S, list, { w: 5, t: 2.1 });
	fringe(S, [[-40, 8], [-27, 18], [-14, 17], [-1, 20], [12, 17], [25, 18], [38, 8]], { seed: 47, w: 4.6, tipOff: 1.8 });
	return { strands: S, hairline: capOf([[0, 22], [45, 12], [75, -2], [180, -16]]) };
}
function duckback() { // długie pasma z przodu, z tyłu kolce do góry
	const S = [], len = [[0, 24], [45, 16], [75, -6], [110, -10], [150, -14], [180, -16]];
	body(S, { seed: 48, n: 20, len, w: 6, wf: 5, t: 1.4 });
	fringe(S, [[-40, -10, 4.6], [-26, 16], [-12, 20], [2, 18], [16, 20], [28, 16], [42, -10, 4.6]], { seed: 48, w: 4.4 });
	spikes(S, [[140, 30, 6.4, 6, 14], [160, 40, 7.2, 4, 18], [180, 44, 7.6, 0, 18], [200, 40, 7.2, -4, 18], [220, 30, 6.4, -6, 14], [170, 22, 6, 2, 10], [190, 22, 6, -2, 10]], { w: 5, t: 2.3 });
	return { strands: S, hairline: capOf([[0, 24], [45, 16], [75, 0], [180, -10]]) };
}
function curtain() { // przedziałek na środku, grzywka rozchylona na boki
	const S = [], len = [[0, 22], [45, 8], [75, -12], [110, -16], [150, -22], [180, -26]];
	body(S, { seed: 49, n: 22, len, w: 6, wf: 5, t: 1.4, sweep: (th) => sgnOf(th) * 5 });
	for (const sg of [-1, 1]) [[30, 18], [42, 8], [54, -4]].forEach(([th, ph], k) => S.push({ root: [sg * (4 + k * 6), 74, 1.2], mid: [sg * (th - 8), 44, 2.0], tip: [sg * th, ph, 1.5], w: 4.6, t: 1.5, keep: 0.6, tex: (k + 2 + (sg > 0 ? 3 : 0)) % 8 }));
	return { strands: S, hairline: capOf([[0, 22], [45, 8], [75, -6], [110, -10], [150, -14], [180, -18]]) };
}
function topKnot() { // krótkie boki, kok na czubku
	const S = [], len = [[0, 32], [45, 28], [75, 12], [110, 6], [150, -4], [180, -8]];
	gather(S, { seed: 50, n: 18, from: below(capOf(len, 5), 3), to: [180, 76], keep: 0.7, w: 5.8, t: 1.1, skip: (a) => a > 170 });
	const K = surf(180, 76, 0.6);
	tieAt(S, add(K, [0, 0.6, 0.3], 1), norm([0, 1, 0.3]), 2.6, [0, 0, 1]);
	const balls = [];
	coil(S, balls, add(K, [0, 2.7, 0.8]), norm([0, 1, 0.3]), 2.6, { n: 6 });
	return { strands: S, hairline: capOf(len, 5), balls };
}
function wild() { // dużo dużych kolców (bujna, kolczasta)
	const S = [], len = [[0, 26], [45, 18], [75, 0], [110, -6], [150, -14], [180, -18]], r = rng(51);
	body(S, { seed: 51, n: 22, len, w: 6, wf: 5, t: 1.4 });
	const list = [];
	for (let k = 0; k < 16; k++) { const th = k * 22.5 + 11, a = side(th); list.push([th, a < 40 ? 60 : 30 + r() * 30, 7.2 + r() * 1.6, (r() - 0.5) * 16, a > 120 ? -8 : 2]); }
	spikes(S, list, { w: 5.4, t: 2.4 });
	fringe(S, [[-40, 10, 5], [-24, 18, 5], [-8, 16, 5], [8, 16, 5], [24, 18, 5], [40, 10, 5]], { seed: 51, tipOff: 2.2 });
	return { strands: S, hairline: capOf(len) };
}
// dodatki (druga fryzura): bez czapki, nakładane na pierwszą
function pieceAhoge() { const S = []; ahoge(S, 0, { off: 2.4, h: 1.1 }); ahoge(S, 22, { off: 2.4, w: 2.2, h: 0.8 }); return { strands: S }; }
function pieceBraid() { const S = [], top = surf(180, -14, 2.6); braid(S, top, add(top, [0, -15, 0.8]), { n: 7, w: 3.6 }); return { strands: S }; }
function pieceTail() {
	const S = [], T = surf(180, 44, 2.6), d = norm([0, 0.15, 1]);
	tieAt(S, T, d, 3.2, [0, 1, 0]);
	tail(S, add(T, d, 0.6), d, { seed: 52, n: 7, len: 7, droop: [0, -19, -1.5], up: [0, 1, 0], flare: 1.2 });
	return { strands: S };
}
function pieceKnot() { const S = [], K = surf(180, 54, 2.2); tieAt(S, K, norm([0, 0.5, 1]), 3, [0, 1, 0]); const balls = []; coil(S, balls, surf(180, 54, 5.4), dirOf(180, 54), 3.4, { n: 7 }); return { strands: S, balls }; }
function pieceLocks() { const S = []; locks(S, { rootTh: 44, rootPh: 46, rootOff: 2.2, midOff: 2.5, yEnd: -16, w: 4 }); return { strands: S }; }
function pieceMane() {
	const S = [];
	body(S, { seed: 53, n: 16, len: [[0, 0], [180, -10]], rootPh: 30, midPh: 10, rootOff: 1.9, midOff: 2.4, tipOff: 2.4, w: 6, t: 1.5, skip: (a) => a < 105, ext: tuck(-22, 10.2) });
	return { strands: S };
}
// ── fryzury dodane 2026-12-16 (druga partia) ──
function pixie() { // krótkie, postrzępione, grzywka mocno w bok
	const S = [], len = [[0, 30], [45, 24], [75, 8], [110, 2], [150, -6], [180, -10]];
	body(S, { seed: 60, n: 22, len, w: 5.6, wf: 4.8, t: 1.2, jl: 4, jt: 4, sweep: -6 });
	fringe(S, [[-44, 10], [-30, 14], [-16, 16], [-2, 12], [12, 16], [26, 12], [40, 6]], { seed: 60, w: 4.2, sweep: -16, tipOff: 1.5 });
	return { strands: S, hairline: capOf(len) };
}
function blaze() { // wysokie kolce w górę i do tyłu, krótkie boki
	const S = [], len = [[0, 30], [45, 26], [75, 10], [110, 4], [150, -6], [180, -10]];
	body(S, { seed: 61, n: 20, len, w: 5.8, wf: 5, t: 1.2 });
	spikes(S, [[-50, 52, 8.6, -12, 22], [-25, 58, 10.4, -6, 28], [0, 60, 11.2, 0, 30], [25, 58, 10.4, 6, 28], [50, 52, 8.6, 12, 22],
		[-75, 40, 7.2, -14, 14], [75, 40, 7.2, 14, 14], [140, 48, 8.4, 6, 18], [180, 52, 9, 0, 20], [220, 48, 8.4, -6, 18]], { w: 5.6, t: 2.6, keep: 0.3 });
	fringe(S, [[-30, 26], [-12, 22], [8, 24], [26, 26]], { seed: 61, w: 4.4, tipOff: 1.6 });
	return { strands: S, hairline: capOf(len, 5) };
}
function sideTail() { // kucyk z boku, nisko przy ramieniu
	const S = [], T = surf(122, -2, 1.8), d = norm([0.35, -0.8, 0.55]);
	gather(S, { seed: 62, n: 20, to: [122, -2], skip: (a) => a < 14 });
	fringe(S, [[-40, 12], [-27, 20], [-14, 22], [-1, 24], [12, 22], [25, 18], [38, 10]], { seed: 62, w: 4.4, sweep: 8 });
	tieAt(S, T, d, 3.1, [0, 0, 1]);
	tail(S, add(T, d, 0.6), d, { seed: 62, n: 7, len: 11, droop: [-0.6, -1, 2.6], flare: 1.1 });
	return { strands: S, hairline: HL };
}
function lowTail() { // przedziałek, pasma przy twarzy, niski długi kucyk
	const S = [], T = surf(180, -12, 1.8), d = norm([0, -1, 0.22]);
	gather(S, { seed: 63, n: 20, to: [180, -12], skip: (a) => a < 30, lift: 0.3 });
	for (const sg of [-1, 1]) S.push({ root: [sg * 10, 80, 1.2], mid: [sg * 40, 42, 2.0], tip: [sg * 50, 2, 1.5], w: 4.6, t: 1.5, keep: 0.6, tex: sg > 0 ? 6 : 2 });
	fringe(S, [[-26, 18], [-12, 22], [12, 22], [26, 18]], { seed: 63, w: 4.2, sweep: (th) => Math.sign(th) * 8 });
	tieAt(S, T, d, 3.2, [0, 0, 1]);
	tail(S, add(T, d, 0.6), d, { seed: 63, n: 7, len: 17, droop: [0, 0, 1.4], flare: 0.9 });
	return { strands: S, hairline: HL };
}
function twinBuns() { // dwa koki na czubku po bokach
	const S = [];
	gather(S, { seed: 64, n: 20, to: (th) => [sgnOf(th) * 58, 62], skip: (a) => a < 10 });
	fringe(S, [[-36, 20], [-23, 23], [-10, 21], [3, 24], [16, 21], [29, 23], [40, 16]], { seed: 64, w: 4.2 });
	const balls = [];
	for (const sg of [-1, 1]) coil(S, balls, surf(sg * 58, 62, 3.2), dirOf(sg * 58, 62), 3.1, { n: 6, tex: sg > 0 ? 4 : 1 });
	return { strands: S, hairline: HL, balls };
}
function swoop() { // duża grzywka zasłaniająca jedno oko, krótki tył
	const S = [], len = [[0, 26], [45, 18], [75, 0], [110, -6], [150, -12], [180, -16]];
	body(S, { seed: 65, n: 22, len, w: 5.8, wf: 5, t: 1.3, jl: 3, sweep: (th) => (side(th) < 60 ? 8 : 0) });
	[[-46, -2, 5.6], [-34, 2, 5.6], [-22, 6, 5.2], [-10, 10, 4.8], [2, 16, 4.4]].forEach(([th, ph, w], k) =>
		S.push({ root: [34 - k * 6, 76, 1.2], mid: [th + 22, 46, 2.2], tip: [th, ph, 1.6], w, t: 1.6, keep: 0.65, tex: (k + 1) % 8 }));
	fringe(S, [[16, 20], [30, 14], [44, 4]], { seed: 65, w: 4 });
	return { strands: S, hairline: capOf(len) };
}
function shoulder() { // do ramion, z przedziałkiem w bok
	const S = [];
	longBase(S, 66, -12);
	[[-44, 0], [-30, 12], [-16, 18], [-2, 22], [12, 20]].forEach(([th, ph], k) =>
		S.push({ root: [22 - k * 4, 76, 1.2], mid: [th + 14, 46, 2.0], tip: [th, ph, 1.5], w: 4.6, t: 1.5, keep: 0.62, tex: (k + 4) % 8 }));
	fringe(S, [[26, 16], [40, 4]], { seed: 66, w: 4.2 });
	return { strands: S, hairline: HL_LONG };
}
function pompadour() { // wysoki lok nad czołem, krótkie boki
	const S = [], len = [[0, 40], [45, 32], [75, 10], [110, 4], [150, -8], [180, -12]];
	body(S, { seed: 67, n: 22, len, w: 5.6, wf: 5, t: 1.0, midOff: 0.9, tipOff: 0.7, skip: (a) => a < 40 });
	combBack(S, { seed: 67, n: 9, span: 42, end: 0, rootOff: 1.6, midOff: 4.2, tipOff: 1.4, w: 6.4, t: 2.0 });
	return { strands: S, hairline: capOf(len, 5), capTone: 0.45 };
}
function puff() { // bujne, kręcone: duża objętość z krótkich zakręconych kępek
	const S = [], len = [[0, 26], [45, 16], [75, -2], [110, -8], [180, -12]], r = rng(68);
	body(S, { seed: 68, n: 26, len, rootOff: 1.4, midOff: 3.2, tipOff: 2.8, w: 7, wf: 6, t: 2.2, jl: 4, jt: 4, keep: 0.6 });
	for (const [ph0, n] of [[86, 3], [70, 9], [52, 13], [34, 15], [16, 15], [-2, 12], [-16, 9]])
		for (let i = 0; i < n; i++) {
			const th = (i * 360) / n + ph0 * 0.7 + (r() - 0.5) * 16, a2 = side(th), ph = ph0 + (r() - 0.5) * 9;
			if ((ph0 < 40 && a2 < 48) || (ph0 < 8 && a2 < 70) || (ph0 < -10 && a2 < 110)) continue; // twarz i uszy odsłonięte
			const curl = (i % 2 ? 1 : -1) * (14 + r() * 8), off = 3.3 + r() * 0.6;
			S.push({ root: [th - curl * 0.3, ph - 7, off - 1.2], mid: [th + curl * 0.2, ph + 1, off + 0.9], tip: [th + curl, ph - 3 + r() * 6, off + 0.4], w: 5.2 + r(), t: 2.6, keep: 0.4, tex: (i + Math.round(ph)) % 8 });
		}
	fringe(S, [[-34, 26], [-20, 30], [-6, 27], [8, 30], [22, 27], [35, 25]], { seed: 68, w: 5, t: 2, rootOff: 2.2, midOff: 3.2, tipOff: 2.2 });
	return { strands: S, hairline: capOf(len) };
}
function braids() { // krótka góra, kilka cienkich warkoczyków z tyłu
	const S = [], len = [[0, 30], [45, 24], [75, 6], [110, 0], [150, -10], [180, -14]];
	body(S, { seed: 69, n: 22, len, w: 5.6, wf: 4.8, t: 1.0, midOff: 0.9, tipOff: 0.8 });
	for (const th of [130, 155, 180, 205, 230]) {
		const top = surf(th, -12, 1.4), s = Math.sin(th * DEG), c = -Math.cos(th * DEG);
		braid(S, top, [s * 7, -13, Math.max(9.2, c * 9.4)], { n: 5, w: 2.4 });
	}
	return { strands: S, hairline: capOf(len) };
}
function unkempt() { // długie, potargane, kolczaste końcówki
	const S = [];
	body(S, { seed: 70, n: 26, len: [[0, 20], [40, 12], [70, -12], [100, -20], [140, -22], [180, -22]], w: 6, wf: 5, t: 1.5, jl: 6, jt: 6, tipOff: 1.9, ext: tuck(-16, 9.6) });
	body(S, { seed: 71, n: 14, th0: 13, len: [[0, 30], [60, 10], [120, -2], [180, -6]], rootPh: 82, midOff: 2.4, tipOff: 2.8, w: 5.4, t: 1.6, jl: 6, skip: (a) => a < 35 });
	fringe(S, [[-44, -2], [-31, 12], [-18, 16], [-6, 10], [6, 18], [18, 12], [31, 16], [44, -2]], { seed: 70, w: 4.4, tipOff: 1.8 });
	return { strands: S, hairline: HL_LONG };
}
function pieceBangs() { const S = []; fringe(S, [[-36, 16], [-23, 20], [-10, 18], [3, 22], [16, 18], [29, 20], [40, 12]], { seed: 72, w: 4.4, rootOff: 2.0, midOff: 2.6, tipOff: 1.9 }); return { strands: S }; }
function pieceBuns() { const S = [], balls = []; for (const sg of [-1, 1]) coil(S, balls, surf(sg * 58, 62, 4.4), dirOf(sg * 58, 62), 3.1, { n: 6, tex: sg > 0 ? 4 : 1 }); return { strands: S, balls }; }
function pieceSideTail() {
	const S = [], T = surf(122, -2, 2.6), d = norm([0.35, -0.8, 0.55]);
	tieAt(S, T, d, 3.1, [0, 0, 1]);
	tail(S, add(T, d, 0.6), d, { seed: 73, n: 7, len: 11, droop: [-0.6, -1, 2.6], flare: 1.1 });
	return { strands: S };
}
function pieceSpikes() { const S = []; spikes(S, [[140, 46, 7.6, 6, 16], [165, 50, 8.4, 2, 18], [195, 50, 8.4, -2, 18], [220, 46, 7.6, -6, 16], [180, 70, 7, 0, 16]], { rootOff: 2.2, w: 5.2, t: 2.4 }); return { strands: S }; }
const STYLES = {
	Messy: messy, Crop: crop, Buzz: buzz, SidePart: sidePart, Shaggy: shaggy, Long: long, Ponytail: ponytail, Bun: bun, Mohawk: mohawk, Spiky: spiky,
	Braided: braided, Swept: swept, Palm: palm, Slicked: slicked, Clipped: clipped, Veil: veil, HighTail: highTail, Undercut: undercut, Hime: hime,
	Twintails: twintails, Bob: bob, Wolf: wolf, Upswept: upswept, Fluffy: fluffy, Duckback: duckback, Curtain: curtain, TopKnot: topKnot, Wild: wild,
	Ahoge: pieceAhoge, BraidPiece: pieceBraid, TailPiece: pieceTail, KnotPiece: pieceKnot, Locks: pieceLocks, Mane: pieceMane,
	Pixie: pixie, Blaze: blaze, SideTail: sideTail, LowTail: lowTail, TwinBuns: twinBuns, Swoop: swoop, Shoulder: shoulder, Pompadour: pompadour, Puff: puff, Braids: braids, Unkempt: unkempt,
	Bangs: pieceBangs, Buns: pieceBuns, SideTailPiece: pieceSideTail, SpikesPiece: pieceSpikes,
};

// ── tekstura: 8 wariantów pasma 8×32 + czapka ──
// Wiersze pasma (0–31) to WYSOKOŚĆ na głowie, nie długość kosmyka (UV v liczone z pozycji wierzchołka, VH niżej):
// u góry średni ton, potem wspólny połysk dookoła głowy (anime), niżej coraz ciemniej. Kolumny: miękka krawędź, smuga, linia.
function texture(capTone = 0.56) {
	const img = Buffer.alloc(TEX * TEX * 4);
	const put = (x, y, v) => {
		const o = (y * TEX + x) * 4, c = clamp(v, 0, 1), w = clamp((0.86 - c) / 0.36, 0, 1); // w: siła ciepłego cienia
		img[o] = Math.round(c * 255); img[o + 1] = Math.round(c * (1 - 0.16 * w) * 255); img[o + 2] = Math.round(c * (1 - 0.34 * w) * 255); img[o + 3] = 255;
	};
	for (let k = 0; k < 8; k++) {
		const r = rng(100 + k);
		const hi = 2 + Math.floor(r() * 4); // kolumna jasnej smugi
		const dark = ((hi + 2 + Math.floor(r() * 2)) % 6) + 1; // ciemniejsza linia pasma
		for (let y = 0; y < 32; y++) for (let x = 0; x < 8; x++) {
			let v = y < 2 ? 0.66 : y < 7 ? 0.76 : lerp(0.82, 0.5, (y - 10) / 21);
			const ring = 7 + ((x + k) % 3 === 0 ? 0 : 1); // połysk: ząbkowany pas
			if (y >= ring && y <= ring + 2) v = x === 0 || x === 7 ? 0.9 : 1.0;
			else {
				if (x === 0 || x === 7) v *= 0.84; // miękka krawędź ścianki
				else if (x === hi) v *= 1.07;
				else if (x === dark) v *= 0.92;
			}
			put(k * 8 + x, y, v * [1, 0.9, 1.05, 0.94, 0.98, 0.88, 1.03, 0.96][k]);
		}
	}
	const r = rng(99);
	for (let y = 32; y < 64; y++) for (let x = 0; x < TEX; x++) put(x, y, capTone + r() * 0.06 * (capTone / 0.56)); // czapka: przyciemniona (cień pod kosmykami)
	return img;
}
const VH = (p) => clamp((84 - Math.asin(clamp(p[1] / Math.hypot(...p), -1, 1)) / DEG) / 150, 0.005, 0.995); // wysokość → wiersz pasma

// ── siatka ──
// próbki osi kosmyka: P (punkty), T (styczne), s (0 = nasada … 1 = koniec)
function strandGeom(st) {
	if (!st.pts && !st.ext && !st.g) { // po głowie, łuk we współrzędnych głowy (pierwotny tryb, Messy) — styczna analityczna
		const at = (u) => surf(...bez(st.root, st.mid, st.tip, u));
		const K = 5, P = [], T = [], s = [];
		for (let i = 0; i <= K; i++) { P.push(at(i / K)); T.push(norm(sub(at(Math.min(1, i / K + 0.01)), at(Math.max(0, i / K - 0.01))))); s.push(i / K); }
		return { P, T, s };
	}
	let P;
	if (st.pts) P = catmull(st.pts, st.per ?? 3); // w powietrzu (kucyk, warkocz)
	else {
		const K = st.K ?? 5;
		// g: po wielkim kole (kierunki zamiast θ/φ — kosmyk może przejść przez czubek); root/mid/tip = [kierunek, odsunięcie]
		const at = st.g ? (u) => surfDir(norm(bez(st.root[0], st.mid[0], st.tip[0], u)), bez1(st.root[1], st.mid[1], st.tip[1], u)) : (u) => surf(...bez(st.root, st.mid, st.tip, u));
		P = [];
		for (let i = 0; i <= K; i++) P.push(at(i / K));
		if (st.ext) P = P.concat(catmull([P[K], ...st.ext], st.per ?? 2).slice(1)); // dalej w powietrzu (długie włosy)
	}
	const L = [0];
	for (let i = 1; i < P.length; i++) L.push(L[i - 1] + Math.hypot(...sub(P[i], P[i - 1])));
	return { P, T: P.map((_, i) => norm(sub(P[Math.min(P.length - 1, i + 1)], P[Math.max(0, i - 1)]))), s: L.map((v) => v / L[L.length - 1]) };
}
// szerokość przekroju wzdłuż kosmyka: spike = szeroki do `keep`, potem szpic; lens = soczewka (warkocz); blunt = stała (gumka)
function taper(st, s) {
	const p = st.prof ?? "spike";
	if (p === "blunt") return 1;
	if (p === "lens") return 0.45 + 0.55 * Math.sin(Math.PI * s);
	const k = st.keep ?? 0.55, span = st.keep === undefined ? 0.45 : 1 - k, top = st.keep === undefined ? 0.93 : 1 - 0.12 * k;
	return s < k ? 1 - 0.12 * s : top * Math.pow((1 - s) / span, 0.85);
}
// UV v kosmyków i kulek z wysokości wierzchołka (wspólny połysk na całej głowie); u (kolumna pasma) bez zmian
function heightUV(tris) {
	for (const t of tris) if (t.h) t.uv = t.uv.map((uv, k) => [uv[0], (0.02 + VH(t.p[k]) * 31.96) / TEX]);
	return tris;
}
function mesh(style) {
	const tris = []; // { p: [a,b,c], uv: [ua,ub,uc] }
	const pushTri = (a, b, c, ua, ub, uc, out) => { // normalna ma wskazywać od punktu `out`
		const n = cross(sub(b, a), sub(c, a));
		const ctr = mul(add(add(a, b), c), 1 / 3);
		if (dot(n, sub(ctr, out)) < 0) { [b, c] = [c, b]; [ub, uc] = [uc, ub]; }
		tris.push({ p: [a, b, c], uv: [ua, ub, uc] });
	};
	const quad = (a, b, c, d, ua, ub, uc, ud, out) => { pushTri(a, b, c, ua, ub, uc, out); pushTri(a, c, d, ua, uc, ud, out); };
	// kosmyki: kolejność wierzchołków z układu (styczna T, góra N, bok S = T×N) — normalne na zewnątrz z samej konstrukcji
	// (test „środek ścianki vs oś” zawodził na długich, mocno wygiętych kosmykach na karku)
	const raw = (a, b, c, ua, ub, uc, h = true) => tris.push({ p: [a, b, c], uv: [ua, ub, uc], h });
	const UVS = (k, x, s) => [(k * 8 + 0.02 + x * 7.96) / TEX, (0.02 + s * 31.96) / TEX];

	// kosmyki
	for (const st of style.strands) {
		const { P, T, s: sv } = strandGeom(st);
		const point = (st.prof ?? "spike") === "spike"; // szpic: ostatnia próbka = wierzchołek
		const nR = point ? P.length - 1 : P.length;
		const uv = st.capTex ? () => [0.5, 48 / TEX] : st.flip ? (x, s) => UVS(st.tex, x, 1 - s) : (x, s) => UVS(st.tex, x, s);
		const secs = [];
		let N = null; // „góra” przekroju przenoszona z przekroju na przekrój (bez skręcania)
		for (let i = 0; i < nR; i++) {
			const c = P[i], Ti = T[i];
			let ref = st.center ? norm(sub(c, st.center)) : st.g || st.hug ? headNormal(c) : N || (st.up ? norm(st.up) : headNormal(P[0]));
			let Nv = sub(ref, mul(Ti, dot(ref, Ti)));
			if (Math.hypot(...Nv) < 0.15) { ref = Math.abs(Ti[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0]; Nv = sub(ref, mul(Ti, dot(ref, Ti))); }
			N = norm(Nv);
			const Sd = norm(cross(Ti, N));
			const tp = taper(st, sv[i]);
			const hw = (st.w / 2) * tp, ht = (st.t / 2) * tp;
			secs.push({ s: sv[i], c, ring: [add(add(c, Sd, hw), N, ht), add(add(c, Sd, -hw), N, ht), add(add(c, Sd, -hw), N, -ht), add(add(c, Sd, hw), N, -ht)] });
		}
		for (let i = 0; i + 1 < nR; i++) {
			const A = secs[i], B = secs[i + 1];
			for (let j = 0; j < 4; j++) {
				const j2 = (j + 1) % 4;
				const [a, b, c, d] = [A.ring[j], B.ring[j], B.ring[j2], A.ring[j2]];
				const [ua, ub, uc, ud] = [uv(1, A.s), uv(1, B.s), uv(0, B.s), uv(0, A.s)];
				raw(a, b, c, ua, ub, uc, !st.capTex);
				raw(a, c, d, ua, uc, ud, !st.capTex);
			}
		}
		const L = secs[nR - 1];
		if (point) {
			const tip = P[P.length - 1];
			for (let j = 0; j < 4; j++) {
				const j2 = (j + 1) % 4;
				raw(L.ring[j], tip, L.ring[j2], uv(1, L.s), uv(0.5, 1), uv(0, L.s), !st.capTex);
			}
		} else { // denko końca (normalna +T)
			raw(L.ring[0], L.ring[2], L.ring[1], uv(1, 1), uv(0, 1), uv(0, 1), !st.capTex);
			raw(L.ring[0], L.ring[3], L.ring[2], uv(1, 1), uv(1, 1), uv(0, 1), !st.capTex);
		}
		const R0 = secs[0]; // denko nasady (normalna −T)
		raw(R0.ring[0], R0.ring[1], R0.ring[2], uv(1, 0), uv(0, 0), uv(0, 0), !st.capTex);
		raw(R0.ring[0], R0.ring[2], R0.ring[3], uv(1, 0), uv(0, 0), uv(1, 0), !st.capTex);
	}

	// kulki (kok): kanciasta elipsoida, paski tekstury od bieguna do bieguna
	for (const b of style.balls ?? []) {
		const SEG = 8, RING = 6;
		const pt = (i, j) => { const a = (i / SEG) * 2 * Math.PI, e = -Math.PI / 2 + (j / RING) * Math.PI; return [b.c[0] + b.r[0] * Math.cos(e) * Math.cos(a), b.c[1] + b.r[1] * Math.sin(e), b.c[2] + b.r[2] * Math.cos(e) * Math.sin(a)]; };
		for (let i = 0; i < SEG; i++) for (let j = 0; j < RING; j++) {
			const u = (x, jj) => UVS(((b.tex ?? 0) + i) % 8, x, jj / RING);
			const A = pt(i, j), B = pt(i + 1, j), C = pt(i + 1, j + 1), D = pt(i, j + 1);
			const n0 = tris.length;
			if (j === 0) pushTri(A, C, D, u(0, j), u(1, j + 1), u(0, j + 1), b.c);
			else if (j === RING - 1) pushTri(A, B, D, u(0, j), u(1, j), u(0, j + 1), b.c);
			else quad(A, B, C, D, u(0, j), u(1, j), u(1, j + 1), u(0, j + 1), b.c);
			for (let q = n0; q < tris.length; q++) tris[q].h = true;
		}
	}

	// czapka: kanciasta kopuła 0,3 j. nad głową (niżej przebija skóra głowy w grze — sprawdzone 2026-12-16), od linii włosów w górę
	if (!style.hairline) return heightUV(tris); // dodatki (pasmo, kucyk) — bez czapki
	const capOff = style.capOff ?? 0.3;
	const hl = (th) => { const a = Math.abs(((th + 540) % 360) - 180), t = style.hairline; for (let i = 1; i < t.length; i++) if (a <= t[i][0]) return lerp(t[i - 1][1], t[i][1], (a - t[i - 1][0]) / (t[i][0] - t[i - 1][0])); return t[t.length - 1][1]; };
	const SEG = 48, ROWS = 16, capStart = tris.length; // gęsto: płaskie trójkąty nie mogą zapadać się pod zaokrąglenie głowy (sprawdzane niżej)
	for (let i = 0; i < SEG; i++) {
		const t0 = (i / SEG) * 360, t1 = ((i + 1) / SEG) * 360;
		const p0 = hl(t0) - 2, p1 = hl(t1) - 2;
		for (let rI = 0; rI < ROWS; rI++) {
			const fa = lerp(p0, 90, rI / ROWS), fb = lerp(p1, 90, rI / ROWS), fc = lerp(p1, 90, (rI + 1) / ROWS), fd = lerp(p0, 90, (rI + 1) / ROWS);
			const a = surf(t0, fa, capOff), b = surf(t1, fb, capOff), c = surf(t1, fc, capOff), d = surf(t0, fd, capOff);
			const cu = (th, ph) => [(th / 360) * 0.98 + 0.01, (33 + ((ph + 40) / 130) * 30) / TEX];
			if (rI === ROWS - 1) pushTri(a, b, c, cu(t0, fa), cu(t1, fb), cu(t1, fc), [0, 0, 0]); // biegun: c == d
			else quad(a, b, c, d, cu(t0, fa), cu(t1, fb), cu(t1, fc), cu(t0, fd), [0, 0, 0]);
		}
	}
	for (let k = capStart; k < tris.length; k++) tris[k].cap = true;
	return heightUV(tris);
}

// ── zapis ──
function flatten(tris) { // płaskie cieniowanie: osobne wierzchołki na trójkąt
	const pos = [], nrm = [], uv = [], ind = [];
	for (const t of tris) {
		const n = norm(cross(sub(t.p[1], t.p[0]), sub(t.p[2], t.p[0])));
		for (let k = 0; k < 3; k++) { ind.push(pos.length / 3); pos.push(...t.p[k]); nrm.push(...n); uv.push(...t.uv[k]); }
	}
	return { pos, nrm, uv, ind };
}
function writeGlb(file, name, q, pngBytes) {
	const P = Float32Array.from(q.pos.map((v) => v * STUD)), N = Float32Array.from(q.nrm), U = Float32Array.from(q.uv), I = Uint32Array.from(q.ind);
	const parts = [Buffer.from(P.buffer), Buffer.from(N.buffer), Buffer.from(U.buffer), Buffer.from(I.buffer), pngBytes];
	const views = [], chunks = [];
	let off = 0;
	for (const b of parts) {
		views.push({ buffer: 0, byteOffset: off, byteLength: b.length });
		chunks.push(b);
		const pad = (4 - (b.length % 4)) % 4;
		if (pad) chunks.push(Buffer.alloc(pad));
		off += b.length + pad;
	}
	const bin = Buffer.concat(chunks);
	const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
	for (let n = 0; n < P.length; n += 3) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], P[n + a]); mx[a] = Math.max(mx[a], P[n + a]); }
	const json = {
		asset: { version: "2.0", generator: "Nethermaw hairgen" },
		scene: 0, scenes: [{ nodes: [0] }], nodes: [{ mesh: 0, name }],
		meshes: [{ name, primitives: [{ attributes: { POSITION: 0, NORMAL: 1, TEXCOORD_0: 2 }, indices: 3, material: 0 }] }],
		materials: [{ name, pbrMetallicRoughness: { baseColorTexture: { index: 0 }, metallicFactor: 0, roughnessFactor: 1 } }],
		textures: [{ sampler: 0, source: 0 }], samplers: [{ magFilter: 9728, minFilter: 9728 }],
		images: [{ bufferView: 4, mimeType: "image/png" }],
		accessors: [
			{ bufferView: 0, componentType: 5126, count: P.length / 3, type: "VEC3", min: mn, max: mx },
			{ bufferView: 1, componentType: 5126, count: N.length / 3, type: "VEC3" },
			{ bufferView: 2, componentType: 5126, count: U.length / 2, type: "VEC2" },
			{ bufferView: 3, componentType: 5125, count: I.length, type: "SCALAR" },
		],
		bufferViews: views, buffers: [{ byteLength: bin.length }],
	};
	let js = Buffer.from(JSON.stringify(json));
	js = Buffer.concat([js, Buffer.alloc((4 - (js.length % 4)) % 4, 0x20)]);
	const head = Buffer.alloc(12), jh = Buffer.alloc(8), bh = Buffer.alloc(8);
	head.writeUInt32LE(0x46546c67, 0); head.writeUInt32LE(2, 4); head.writeUInt32LE(12 + 8 + js.length + 8 + bin.length, 8);
	jh.writeUInt32LE(js.length, 0); jh.writeUInt32LE(0x4e4f534a, 4);
	bh.writeUInt32LE(bin.length, 0); bh.writeUInt32LE(0x004e4942, 4);
	fs.writeFileSync(file, Buffer.concat([head, jh, js, bh, bin]));
	return { min: mn, max: mx };
}
function writeBbmodel(file, name, q, pngBytes, headElement) {
	const uid = (n) => `${((n * 2654435761) >>> 0).toString(16).padStart(8, "0")}-0000-4000-8000-${n.toString(16).padStart(12, "0")}`;
	const vertices = {}, faces = {};
	for (let n = 0; n < q.pos.length / 3; n++) vertices["v" + n] = [q.pos[n * 3], q.pos[n * 3 + 1], q.pos[n * 3 + 2]];
	for (let f = 0; f < q.ind.length / 3; f++) {
		const vs = [0, 1, 2].map((c) => "v" + q.ind[f * 3 + c]), uv = {};
		vs.forEach((k, c) => { const i = q.ind[f * 3 + c]; uv[k] = [q.uv[i * 2] * TEX, q.uv[i * 2 + 1] * TEX]; });
		faces["f" + f] = { uv, vertices: vs, texture: 0 };
	}
	const meshEl = { name, color: 0, origin: [0, 0, 0], rotation: [0, 0, 0], export: true, visibility: true, locked: false, render_order: "default", shading: "flat", allow_mirror_modeling: false, vertices, faces, type: "mesh", uuid: uid(1) };
	const elements = [meshEl];
	if (headElement) elements.push({ ...headElement, name: "R6 Head (reference)", export: false, locked: true, uuid: uid(2) });
	fs.writeFileSync(file, JSON.stringify({
		meta: { format_version: "4.10", model_format: "free", box_uv: false },
		name: `hair_${name}`, model_identifier: "", visible_box: [1, 1, 0], variable_placeholders: "", variable_placeholder_buttons: [],
		timeline_setups: [], unhandled_root_fields: {}, resolution: { width: TEX, height: TEX },
		elements, outliner: elements.map((e) => e.uuid),
		textures: [{ path: "", name: `hair_${name}.png`, folder: "", namespace: "", id: "0", width: TEX, height: TEX, uv_width: TEX, uv_height: TEX, particle: false, use_as_default: false, layers_enabled: false, sync_to_project: "", render_mode: "default", render_sides: "auto", frame_time: 1, frame_order_type: "loop", frame_order: "", frame_interpolate: false, visible: true, internal: true, saved: true, uuid: uid(3), source: "data:image/png;base64," + pngBytes.toString("base64") }],
	}));
}
function loadHead() { // siatka głowy R6 (od użytkownika), wyśrodkowana
	const src = path.join(__dirname, "r6_head.bbmodel");
	if (!fs.existsSync(src)) return null;
	const el = JSON.parse(fs.readFileSync(src, "utf8")).elements[0];
	const V = Object.values(el.vertices), mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
	for (const v of V) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], v[a]); mx[a] = Math.max(mx[a], v[a]); }
	const c = mn.map((v, a) => (v + mx[a]) / 2), vertices = {};
	for (const [k, v] of Object.entries(el.vertices)) vertices[k] = v.map((x, a) => x - c[a]);
	return { ...el, vertices };
}

// ── podgląd: rasteryzacja trójkątów (głowa R6 z twarzą + włosy z teksturą, najbliższy sąsiad) ──
function faceLayers() {
	const dir = path.join(__dirname, "../faces/v2"), L = (n) => readPng(path.join(dir, n + ".png"));
	return [[L("nose_Hook")], [L("mouth_Neutral")], [L("eyes_UserFixed_M")], [L("irisL_UserFixed_M"), [122, 82, 50]], [L("irisR_UserFixed_M"), [122, 82, 50]], [L("brows_UserFixed")]];
}
function render(hairTris, headTris, tex, face, { W = 320, yaw = 0, pitch = 8, tint = process.env.TINT ? process.env.TINT.split(",").map(Number) : [92, 84, 110], skin = [222, 178, 142], cy = 1.5, dist = 46, body = [] }) {
	const camDir = norm([-Math.sin(yaw * DEG) * Math.cos(pitch * DEG), -Math.sin(pitch * DEG), Math.cos(yaw * DEG) * Math.cos(pitch * DEG)]);
	const R = norm([Math.cos(yaw * DEG), 0, Math.sin(yaw * DEG)]);
	let up = norm(cross(camDir, R));
	if (dot(up, [0, 1, 0]) < 0) up = mul(up, -1);
	const eye = add([0, cy, 0], camDir, -dist), light = norm([-0.4, 0.85, -0.5]);
	const img = Buffer.alloc(W * W * 4), zb = new Float32Array(W * W).fill(1e9);
	for (let i = 0; i < W * W; i++) { img[i * 4] = 30; img[i * 4 + 1] = 27; img[i * 4 + 2] = 36; img[i * 4 + 3] = 255; }
	const proj = (p) => { const r = sub(p, eye), z = dot(r, camDir); return [((dot(r, R) / z) / 0.62 + 0.5) * W, (0.5 - (dot(r, up) / z) / 0.62) * W, z]; };
	const draw = (tri, shade) => {
		const P = tri.p.map(proj);
		const minX = Math.max(0, Math.floor(Math.min(P[0][0], P[1][0], P[2][0]))), maxX = Math.min(W - 1, Math.ceil(Math.max(P[0][0], P[1][0], P[2][0])));
		const minY = Math.max(0, Math.floor(Math.min(P[0][1], P[1][1], P[2][1]))), maxY = Math.min(W - 1, Math.ceil(Math.max(P[0][1], P[1][1], P[2][1])));
		const area = (P[1][0] - P[0][0]) * (P[2][1] - P[0][1]) - (P[2][0] - P[0][0]) * (P[1][1] - P[0][1]);
		if (Math.abs(area) < 1e-9) return;
		for (let y = minY; y <= maxY; y++) for (let x = minX; x <= maxX; x++) {
			const px = x + 0.5, py = y + 0.5;
			const w0 = ((P[1][0] - px) * (P[2][1] - py) - (P[2][0] - px) * (P[1][1] - py)) / area;
			const w1 = ((P[2][0] - px) * (P[0][1] - py) - (P[0][0] - px) * (P[2][1] - py)) / area;
			const w2 = 1 - w0 - w1;
			if (w0 < 0 || w1 < 0 || w2 < 0) continue;
			const iz = w0 / P[0][2] + w1 / P[1][2] + w2 / P[2][2], z = 1 / iz;
			if (z >= zb[y * W + x]) continue;
			const col = shade(tri, [w0 / P[0][2] / iz, w1 / P[1][2] / iz, w2 / P[2][2] / iz]);
			zb[y * W + x] = z;
			const o = (y * W + x) * 4; img[o] = col[0]; img[o + 1] = col[1]; img[o + 2] = col[2];
		}
	};
	const lit = (tri) => { const n = norm(cross(sub(tri.p[1], tri.p[0]), sub(tri.p[2], tri.p[0]))); return 0.58 + 0.42 * Math.max(0, dot(n, light)); };
	for (const tri of headTris) {
		const l = lit(tri);
		draw(tri, (t, b) => {
			const p = add(add(mul(t.p[0], b[0]), t.p[1], b[1]), t.p[2], b[2]);
			let col = skin.map((c) => c * l);
			const th = Math.atan2(p[0], -p[2]) / DEG;
			if (Math.abs(th) < 45 && Math.abs(p[1]) < 6.72) {
				const w = face[0][0].width, sx = Math.floor((0.5 - p[0] / 16) * w), sy = Math.floor((0.5 - p[1] / 16) * w), o = (sy * w + sx) * 4;
				for (const [Ly, tn] of face) { const a = Ly.rgba[o + 3] / 255; if (a) col = col.map((c, ch) => c * (1 - a) + (tn ? (Ly.rgba[o + ch] * tn[ch]) / 255 : Ly.rgba[o + ch]) * l * a); }
			}
			return col.map(Math.round);
		});
	}
	for (const tri of body) { const l = lit(tri); draw(tri, () => [58, 66, 92].map((c) => Math.round(c * l))); }
	for (const tri of hairTris) {
		const n = cross(sub(tri.p[1], tri.p[0]), sub(tri.p[2], tri.p[0]));
		if (!process.env.NOCULL && dot(n, sub(tri.p[0], eye)) >= 0) continue; // tylna strona — Roblox jej nie rysuje
		const l = lit(tri);
		draw(tri, (t, b) => {
			const u = t.uv[0][0] * b[0] + t.uv[1][0] * b[1] + t.uv[2][0] * b[2], v = t.uv[0][1] * b[0] + t.uv[1][1] * b[1] + t.uv[2][1] * b[2];
			const o = (clamp(Math.floor(v * TEX), 0, TEX - 1) * TEX + clamp(Math.floor(u * TEX), 0, TEX - 1)) * 4;
			return tint.map((c, ch) => clamp(Math.round(c * (tex[o + ch] / 255) * l * 1.35), 0, 255));
		});
	}
	return img;
}
function headTriangles(headEl) {
	const out = [];
	for (const f of Object.values(headEl.faces)) {
		const vs = f.vertices.map((k) => headEl.vertices[k]);
		for (let i = 1; i + 1 < vs.length; i++) out.push({ p: [vs[0], vs[i], vs[i + 1]] });
	}
	return out;
}

function torsoTriangles() {
	const x = TORSO.x, z = TORSO.z, y0 = TORSO.top, y1 = TORSO.top - 26.7;
	const V = [[-x, y0, -z], [x, y0, -z], [x, y0, z], [-x, y0, z], [-x, y1, -z], [x, y1, -z], [x, y1, z], [-x, y1, z]];
	const F = [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]];
	const out = [];
	for (const f of F) { out.push({ p: [V[f[0]], V[f[1]], V[f[2]]] }); out.push({ p: [V[f[0]], V[f[2]], V[f[3]]] }); }
	return out;
}
// kilka fryzur w jednym .glb (jeden upload): każda = osobny węzeł i siatka z własną teksturą
function writeGlbMulti(file, items) {
	const views = [], chunks = [];
	let off = 0;
	const push = (b) => { views.push({ buffer: 0, byteOffset: off, byteLength: b.length }); chunks.push(b); const pad = (4 - (b.length % 4)) % 4; if (pad) chunks.push(Buffer.alloc(pad)); off += b.length + pad; return views.length - 1; };
	const json = { asset: { version: "2.0", generator: "Nethermaw hairgen" }, scene: 0, scenes: [{ nodes: items.map((_, i) => i) }], nodes: [], meshes: [], materials: [], textures: [], samplers: [{ magFilter: 9728, minFilter: 9728 }], images: [], accessors: [], bufferViews: views };
	items.forEach((it, n) => {
		const P = Float32Array.from(it.q.pos.map((v) => v * STUD)), N = Float32Array.from(it.q.nrm), U = Float32Array.from(it.q.uv), I = Uint32Array.from(it.q.ind);
		const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
		for (let k = 0; k < P.length; k += 3) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], P[k + a]); mx[a] = Math.max(mx[a], P[k + a]); }
		const a0 = json.accessors.length;
		json.accessors.push(
			{ bufferView: push(Buffer.from(P.buffer)), componentType: 5126, count: P.length / 3, type: "VEC3", min: mn, max: mx },
			{ bufferView: push(Buffer.from(N.buffer)), componentType: 5126, count: N.length / 3, type: "VEC3" },
			{ bufferView: push(Buffer.from(U.buffer)), componentType: 5126, count: U.length / 2, type: "VEC2" },
			{ bufferView: push(Buffer.from(I.buffer)), componentType: 5125, count: I.length, type: "SCALAR" },
		);
		json.images.push({ bufferView: push(it.png), mimeType: "image/png" });
		json.textures.push({ sampler: 0, source: n });
		json.materials.push({ name: it.name, pbrMetallicRoughness: { baseColorTexture: { index: n }, metallicFactor: 0, roughnessFactor: 1 } });
		json.meshes.push({ name: it.name, primitives: [{ attributes: { POSITION: a0, NORMAL: a0 + 1, TEXCOORD_0: a0 + 2 }, indices: a0 + 3, material: n }] });
		json.nodes.push({ mesh: n, name: it.name });
	});
	const bin = Buffer.concat(chunks);
	json.buffers = [{ byteLength: bin.length }];
	let js = Buffer.from(JSON.stringify(json));
	js = Buffer.concat([js, Buffer.alloc((4 - (js.length % 4)) % 4, 0x20)]);
	const head = Buffer.alloc(12), jh = Buffer.alloc(8), bh = Buffer.alloc(8);
	head.writeUInt32LE(0x46546c67, 0); head.writeUInt32LE(2, 4); head.writeUInt32LE(12 + 8 + js.length + 8 + bin.length, 8);
	jh.writeUInt32LE(js.length, 0); jh.writeUInt32LE(0x4e4f534a, 4);
	bh.writeUInt32LE(bin.length, 0); bh.writeUInt32LE(0x004e4942, 4);
	fs.writeFileSync(file, Buffer.concat([head, jh, js, bh, bin]));
}

// ── główna ──
// node hairgen.js                → wszystkie fryzury + arkusze podglądu (preview_sheet_N.png)
// node hairgen.js Nazwa [big]     → jedna fryzura + jej podgląd
// node hairgen.js pack            → do tego hair_pack.glb (wszystkie poza Messy, jeden upload)
const args = process.argv.slice(2);
const only = args.filter((a) => STYLES[a]);
const big = args.includes("big"), pack = args.includes("pack");
const headEl = loadHead();
const headTris = headEl ? headTriangles(headEl) : [];
const torsoTris = torsoTriangles();
const face = faceLayers();
const metaFile = path.join(__dirname, "hair_meta.json");
const meta = fs.existsSync(metaFile) ? JSON.parse(fs.readFileSync(metaFile, "utf8")) : {};
const sheet = [], packItems = [], problems = [];
const CHECK = norm([0.31, 0.83, 0.47]); // kierunek do sprawdzenia obrotu po imporcie (wierzchołek najdalej w tę stronę)
for (const [name, make] of Object.entries(STYLES)) {
	if (only.length && !only.includes(name)) continue;
	const style = make();
	const tex = texture(style.capTone);
	const pngFile = path.join(__dirname, `hair_${name}.png`);
	writePng(pngFile, TEX, TEX, tex);
	const png = fs.readFileSync(pngFile);
	const tris = mesh(style);
	const q = flatten(tris);
	const box = writeGlb(path.join(__dirname, `hair_${name}.glb`), `Hair_${name}`, q, png);
	writeBbmodel(path.join(__dirname, `hair_${name}.bbmodel`), name, q, png, headEl);
	const center = box.min.map((v, a) => (v + box.max[a]) / 2);
	let best = null, bs = -1e9, torso = 0;
	for (let k = 0; k < q.pos.length; k += 3) {
		const p = [q.pos[k] * STUD - center[0], q.pos[k + 1] * STUD - center[1], q.pos[k + 2] * STUD - center[2]], d = dot(p, CHECK);
		if (d > bs) { bs = d; best = p; }
		const [x, y, z] = [q.pos[k], q.pos[k + 1], q.pos[k + 2]];
		if (y < TORSO.top - 0.6 && Math.abs(x) < TORSO.x - 0.6 && Math.abs(z) < TORSO.z - 0.6) torso++; // czubek muśnięty o włos — niewidoczny
	}
	if (torso) problems.push(`${name}: ${torso} wierzchołków w tułowiu`);
	// czapka musi leżeć NAD głową także między wierzchołkami (płaski trójkąt zapada się na zaokrągleniu → skóra przebija w grze)
	let sag = 0, worst = 9;
	for (const t of tris) if (t.cap) for (const [u, v] of [[1 / 3, 1 / 3], [0.5, 0], [0, 0.5], [0.5, 0.5], [0.2, 0.2], [0.6, 0.2], [0.2, 0.6]]) {
		const p = add(add(mul(t.p[0], 1 - u - v), t.p[1], u), t.p[2], v), d = headSdf(...p);
		worst = Math.min(worst, d);
		if (d < 0.12) sag++;
	}
	if (sag) problems.push(`${name}: czapka zapada się pod skórę w ${sag} punktach (min ${worst.toFixed(2)})`);
	meta[name] = { tris: q.ind.length / 3, texture: TEX, center: center.map((v) => +v.toFixed(4)), size: box.min.map((v, a) => +(box.max[a] - v).toFixed(4)), check: best.map((v) => +v.toFixed(3)) };
	if (meta[name].tris > 20000) throw new Error(`${name}: ${meta[name].tris} trójkątów — powyżej limitu Robloxa`);
	if (only.length) {
		const W = big ? 560 : 320, list = big ? [[28, 8], [-150, 14]] : [[0, 6], [35, 10], [90, 6], [180, 6], [-30, 38]];
		const views = list.map(([yaw, pitch]) => render(tris, headTris, tex, face, { W, yaw, pitch, cy: style.long ? -3 : 1.5, dist: style.long ? 58 : 46, body: style.long ? torsoTris : [] }));
		const out = Buffer.alloc(views.length * W * W * 4);
		views.forEach((v, n) => { for (let y = 0; y < W; y++) v.copy(out, (y * views.length * W + n * W) * 4, y * W * 4, (y + 1) * W * 4); });
		writePng(path.join(__dirname, big ? `preview_${name}_big.png` : `preview_${name}.png`), views.length * W, W, out);
	} else sheet.push({ name, views: [0, 40, 180].map((yaw) => render(style.hairline ? tris : mesh(crop()).concat(tris), headTris, tex, face, { W: 220, yaw, pitch: 8, cy: -1, dist: 72, body: torsoTris, tint: [134, 100, 74] })) });
	if (pack) packItems.push({ name: `Hair_${name}`, q, png });
}
// arkusze: 6 fryzur na obraz (2 w rzędzie × 3 rzędy), każda: przód, ¾, tył
const SW = 220, PER = 6;
for (let p = 0; p * PER < sheet.length; p++) {
	const part = sheet.slice(p * PER, p * PER + PER), Wd = SW * 6, Ht = SW * 3, out = Buffer.alloc(Wd * Ht * 4);
	part.forEach((e, k) => e.views.forEach((v, n) => { const ox = (k % 2) * 3 * SW + n * SW, oy = Math.floor(k / 2) * SW; for (let y = 0; y < SW; y++) v.copy(out, ((oy + y) * Wd + ox) * 4, y * SW * 4, (y + 1) * SW * 4); }));
	writePng(path.join(__dirname, `preview_sheet_${p + 1}.png`), Wd, Ht, out);
	console.log(`preview_sheet_${p + 1}: ${part.map((e) => e.name).join(", ")}`);
}
if (pack) writeGlbMulti(path.join(__dirname, "hair_pack.glb"), packItems);
fs.writeFileSync(metaFile, JSON.stringify(meta, null, "\t"));
if (problems.length) { console.error("PROBLEMY:\n" + problems.join("\n")); process.exitCode = 1; }
console.log(`${Object.keys(meta).length} fryzur w hair_meta.json`);
