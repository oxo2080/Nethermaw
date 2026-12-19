// Generator modeli 3D cech ras, linii i wariantów (stylizowane bloki / low poly + pikselowa tekstura w odcieniach szarości).
// Kolor nadaje gra (SurfaceAppearance.Color wg klucza cechy: fur, chitin, fin… — Config/Looks.FeatureColors, warianty nadpisują).
// Współrzędne: study, układ ciała R6 — środek tułowia (0,0,0), przód = −Z, góra = +Y, prawa ręka postaci = +X.
// Wynik: traits_pack.glb (wszystkie części, jeden upload), src/shared/Config/TraitMeshes.luau (część ciała, klucz, przesunięcie),
// traits_meta.json (rozmiar + wierzchołek kontrolny do sprawdzenia obrotu po imporcie), podglądy preview_*.png.
// Uruchom: node assets/traits/traitgen.js   (dodaj nazwę cechy, np. Mantis, żeby zrobić tylko jej podgląd)
const fs = require("fs");
const path = require("path");
const { writePng } = require("../faces/png.js");

// ── wektory ──
const add = (a, b, k = 1) => a.map((v, i) => v + b[i] * k);
const sub = (a, b) => a.map((v, i) => v - b[i]);
const mul = (a, k) => a.map((v) => v * k);
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const len = (v) => Math.hypot(...v);
const norm = (v) => { const l = len(v) || 1; return v.map((a) => a / l); };
const lerp = (a, b, t) => a + (b - a) * t;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const rng = (seed) => () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
const catmull = (P, per = 3) => { // gładka ścieżka przez punkty
	if (P.length < 3) { const out = []; for (let i = 0; i <= per; i++) out.push(P[0].map((v, k) => lerp(v, P[1][k], i / per))); return out; }
	const out = [];
	for (let i = 0; i < P.length - 1; i++) {
		const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
		for (let s = 0; s < per; s++) { const t = s / per, t2 = t * t, t3 = t2 * t; out.push([0, 1, 2].map((k) => 0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2 + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3))); }
	}
	out.push(P[P.length - 1]);
	return out;
};

// ── ciało R6 (do podglądu i do przeliczenia na układ części) ──
const PARTS = { Head: [0, 1.5, 0], Torso: [0, 0, 0], "Left Arm": [-1.5, 0, 0], "Right Arm": [1.5, 0, 0], "Left Leg": [-0.5, -2, 0], "Right Leg": [0.5, -2, 0] };
const HEAD_R = 0.6, HEAD_TOP = 2.1; // widoczna głowa R6: zaokrąglony walec r 0,6 studa

// ── tekstura 96×96: komórki 32×32 — sierść, chityna (segmenty), kryształ / błona, łuska, gładki pancerz / pióra ──
const TEX = 128;
const CELL = { fur: [0, 0], chitin: [32, 0], crystal: [64, 0], membrane: [0, 32], scale: [32, 32], smooth: [64, 32], feather: [0, 64], gem: [32, 64], rock: [64, 64], inner: [96, 0] };
function texture(striped = false) {
	const img = Buffer.alloc(TEX * TEX * 4);
	for (let i = 3; i < img.length; i += 4) img[i] = 255;
	const put = (x, y, v) => { // ciepłe cienie jak we włosach: im ciemniej, tym mniej zieleni i błękitu
		const o = (y * TEX + x) * 4, c = clamp(v, 0, 1), w = clamp((0.86 - c) / 0.36, 0, 1);
		img[o] = Math.round(c * 255); img[o + 1] = Math.round(c * (1 - 0.16 * w) * 255); img[o + 2] = Math.round(c * (1 - 0.34 * w) * 255); img[o + 3] = 255;
	};
	const r = rng(7);
	const col = Array.from({ length: 32 }, () => 0.78 + r() * 0.17);
	const bar = Array.from({ length: 32 }, () => 0.9 + r() * 0.1);
	const rr = rng(13), rockB = Array.from({ length: 64 }, () => rr()); // osobne ziarno: nie przesuwa losowania starych komórek
	const putN = (x, y, v) => { const o = (y * TEX + x) * 4, c = Math.round(clamp(v, 0, 1) * 255); img[o] = img[o + 1] = img[o + 2] = c; }; // bez ciepłych cieni (kryształ)
	for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) {
		// sierść: pasma wzdłuż v (y), ciemniejsza nasada, jaśniejsze końce; pręgi dla wariantu Striped
		let f = col[x] * lerp(0.72, 1.02, y / 31);
		if ((x + Math.floor(y / 4)) % 7 === 0) f *= 0.84;
		if (striped && Math.floor((y + (x % 5 === 0 ? 1 : 0)) / 4) % 2 === 1) f *= 0.42;
		put(x, y, f);
		// chityna: jasny refleks w pasie, ciemniejsze brzegi, miękkie segmenty co 16 px
		let c = 0.8 - Math.abs(x - 15.5) * 0.012;
		if (x >= 9 && x <= 12) c = 0.99;
		if (y % 16 === 0) c *= 0.84;
		if (x < 2 || x > 29) c *= 0.85;
		put(32 + x, y, c);
		// kryształ: jasne ścianki z ukośnymi krawędziami
		let k = 0.86 + ((x + y) % 11 === 0 ? 0.14 : 0) - ((x - y + 32) % 13 === 0 ? 0.18 : 0);
		if (x < 2 || x > 29) k = 1.0;
		put(64 + x, y, k);
		// błona / liść: żyłki od środka (u = 0,5) na skos
		let m = 0.84 + r() * 0.04;
		if (Math.abs(x - 15.5) < 1) m = 0.62;
		if ((Math.abs(x - 15.5) + y) % 6 === 0) m *= 0.8;
		if (x < 1 || x > 30 || y < 1 || y > 30) m *= 0.75;
		put(x, 32 + y, m);
		// łuska: rzędy zachodzących na siebie łusek (co drugi rząd przesunięty), ciemny dolny brzeg, jasny szczyt
		const row = Math.floor(y / 4), lx = (x + (row % 2) * 2) % 4, ly = y % 4;
		let sc = 0.8 + 0.05 * (3 - ly) / 3 + (lx === 1 && ly === 0 ? 0.08 : 0) + (r() - 0.5) * 0.04;
		if (ly === 3 && (lx === 0 || lx === 3)) sc *= 0.8;
		else if (ly === 3) sc *= 0.9;
		put(32 + x, 32 + y, sc);
		// gładki pancerz: lekki gradient, szeroki połysk, delikatny szum
		let g = 0.8 + 0.06 * Math.sin((x / 31) * Math.PI) - 0.05 * (y / 31) + (r() - 0.5) * 0.03;
		if (x >= 10 && x <= 14 && y > 4 && y < 27) g = 0.95;
		put(64 + x, 32 + y, g);
		// pióra: rzędy piór (łuk w dół), stosina pośrodku każdego, ciemny dolny brzeg
		const fr = Math.floor(y / 6), fx = (x + (fr % 2) * 3) % 6, fy = y % 6;
		let fe = bar[x] * (0.76 + 0.05 * fy) * (fx === 0 ? 0.85 : 1);
		if (fy === 5 || (fy === 4 && (fx === 0 || fx === 5))) fe *= 0.68;
		if (striped && fr % 2 === 1) fe *= 0.5;
		put(x, 64 + y, fe);
			// szlif (gem): jedna ściana = cała komórka; v od nasady (ciemny rdzeń) do czubka, jasna lewa i górna krawędź, ciemna prawa
			let gm = 0.5 + 0.4 * Math.pow(y / 31, 0.8);
			if (x <= 1 || y >= 30) gm = 1.0;
			else if (x >= 30) gm *= 0.72;
			else if (Math.abs(x - 6 - y * 0.55) < 0.8) gm += 0.1; // smuga wewnątrz
			if (x >= 5 && x <= 7 && y >= 24 && y <= 26 && (x + y) % 2 === 0) gm = 1.0; // błysk
			putN(32 + x, 64 + y, gm);
			// skała: bloki 4×4 o losowej jasności, pęknięcia, góra bloku jaśniejsza
			const rb = rockB[Math.floor(y / 4) * 8 + Math.floor(x / 4)];
			let rk = 0.5 + rb * 0.22 + 0.08 * (y / 31) + (y % 4 === 0 ? 0.05 : 0) - (y % 4 === 3 ? 0.06 : 0);
			if ((x + Math.floor(y / 4) * 3) % 13 === 0 && y % 4 !== 0) rk = 0.34;
			putN(64 + x, 64 + y, rk);
	}
	const ri = rng(17); // inner: ciemne futro ~0,5 — po zabarwieniu ten sam odcień co sierść, tylko głębszy
	for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) { let v = 0.46 + ri() * 0.06; if ((x + Math.floor(y / 3)) % 5 === 0) v *= 0.85; put(96 + x, y, v); }
	return img;
}
const cellUV = (cell, u, v) => [(CELL[cell][0] + 0.5 + clamp(u, 0, 1) * 31) / TEX, (CELL[cell][1] + 0.5 + clamp(v, 0, 1) * 31) / TEX];

// ── budowanie siatek: każdy trójkąt ma normalną na zewnątrz (względem punktu `ref` albo jawnie) ──
function tri(out, a, b, c, ua, ub, uc, ref) {
	const n = cross(sub(b, a), sub(c, a));
	if (ref && dot(n, sub(a, ref)) < 0) { out.push({ p: [a, c, b], uv: [ua, uc, ub] }); return; }
	out.push({ p: [a, b, c], uv: [ua, ub, uc] });
}
// rura / kolec / ogon: ścieżka pts, przekrój n-kąt o promieniach [w, h](s), oś „up” wyznacza kierunek h
function loft(out, pts, size, o = {}) {
	const n = o.sides ?? 6, cell = o.cell ?? "fur", P = o.per ? catmull(pts, o.per) : pts, rings = [];
	let N = norm(o.up ?? [0, 0, 1]);
	for (let i = 0; i < P.length; i++) {
		const T = norm(sub(P[Math.min(i + 1, P.length - 1)], P[Math.max(i - 1, 0)]));
		let Nv = sub(N, mul(T, dot(N, T)));
		if (len(Nv) < 1e-3) Nv = Math.abs(T[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0];
		N = norm(Nv);
		const B = cross(T, N), s = i / (P.length - 1), [w, h] = size(s), ring = [];
		for (let k = 0; k < n; k++) { const a = (k / n) * 2 * Math.PI + (o.rot ?? 0); ring.push(add(add(P[i], B, Math.cos(a) * w), N, Math.sin(a) * h)); }
		rings.push({ c: P[i], ring });
	}
	for (let i = 0; i < rings.length - 1; i++) for (let k = 0; k < n; k++) {
		const k2 = (k + 1) % n, A = rings[i].ring[k], Bq = rings[i].ring[k2], C = rings[i + 1].ring[k2], D = rings[i + 1].ring[k];
		const ref = mul(add(rings[i].c, rings[i + 1].c), 0.5), v0 = i / (rings.length - 1), v1 = (i + 1) / (rings.length - 1);
		const u0 = o.facetUV ? 0 : k / n, u1 = o.facetUV ? 1 : (k + 1) / n; // facetUV: każda ścianka = cała komórka
		tri(out, A, Bq, C, cellUV(cell, u0, v0), cellUV(cell, u1, v0), cellUV(cell, u1, v1), ref);
		tri(out, A, C, D, cellUV(cell, u0, v0), cellUV(cell, u1, v1), cellUV(cell, u0, v1), ref);
	}
	const capRing = (r, inward) => { // zamknięcie końca (wachlarz)
		for (let k = 1; k < n - 1; k++) tri(out, r.ring[0], r.ring[k], r.ring[k + 1], cellUV(cell, 0.5, 0.5), cellUV(cell, 0.4, 0.6), cellUV(cell, 0.6, 0.6), add(r.c, inward, 1));
	};
	const T0 = norm(sub(rings[1].c, rings[0].c)), T1 = norm(sub(rings.at(-1).c, rings.at(-2).c));
	capRing(rings[0], T0);
	capRing(rings.at(-1), mul(T1, -1));
}
// płaski kształt (skrzydło, płetwa, liść, ostrze): wielokąt 2D w płaszczyźnie (origin, ax, ay), grubość thick
function sheet(out, poly, origin, ax, ay, thick, o = {}) {
	const cell = o.cell ?? "membrane", nrm = norm(cross(ax, ay)), P3 = (p, side) => add(add(add(origin, ax, p[0]), ay, p[1]), nrm, side * thick / 2);
	const xs = poly.map((p) => p[0]), ys = poly.map((p) => p[1]), x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
	const uv = (p) => cellUV(cell, (p[0] - x0) / (x1 - x0 || 1), (p[1] - y0) / (y1 - y0 || 1));
	const idx = earClip(poly);
	for (const [a, b, c] of idx) {
		tri(out, P3(poly[a], 1), P3(poly[b], 1), P3(poly[c], 1), uv(poly[a]), uv(poly[b]), uv(poly[c]), add(P3(poly[a], 0), nrm, -1));
		tri(out, P3(poly[a], -1), P3(poly[b], -1), P3(poly[c], -1), uv(poly[a]), uv(poly[b]), uv(poly[c]), add(P3(poly[a], 0), nrm, 1));
	}
	for (let i = 0; i < poly.length; i++) { // ścianki boczne, na zewnątrz od krawędzi
		const p = poly[i], q = poly[(i + 1) % poly.length], e = [q[0] - p[0], q[1] - p[1]];
		const out2 = signedArea(poly) > 0 ? [e[1], -e[0]] : [-e[1], e[0]];
		const ref = add(P3([(p[0] + q[0]) / 2 - out2[0], (p[1] + q[1]) / 2 - out2[1]], 0), [0, 0, 0]);
		const A = P3(p, 1), B = P3(q, 1), C = P3(q, -1), D = P3(p, -1), u = uv(p), w = uv(q);
		tri(out, A, B, C, u, w, w, ref);
		tri(out, A, C, D, u, w, u, ref);
	}
}
const signedArea = (poly) => { let s = 0; for (let i = 0; i < poly.length; i++) { const p = poly[i], q = poly[(i + 1) % poly.length]; s += p[0] * q[1] - q[0] * p[1]; } return s / 2; };
function earClip(poly) { // triangulacja wielokąta prostego (także wklęsłego)
	const idx = poly.map((_, i) => i), outT = [], ccw = signedArea(poly) > 0;
	const crossZ = (a, b, c) => (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]);
	const inside = (p, a, b, c) => { const d1 = crossZ(a, b, p), d2 = crossZ(b, c, p), d3 = crossZ(c, a, p); return ccw ? d1 > 0 && d2 > 0 && d3 > 0 : d1 < 0 && d2 < 0 && d3 < 0; };
	let guard = 0;
	while (idx.length > 3 && guard++ < 5000) {
		let cut = false;
		for (let i = 0; i < idx.length; i++) {
			const a = idx[(i + idx.length - 1) % idx.length], b = idx[i], c = idx[(i + 1) % idx.length];
			const z = crossZ(poly[a], poly[b], poly[c]);
			if (ccw ? z <= 0 : z >= 0) continue;
			if (idx.some((j) => j !== a && j !== b && j !== c && inside(poly[j], poly[a], poly[b], poly[c]))) continue;
			outT.push([a, b, c]); idx.splice(i, 1); cut = true; break;
		}
		if (!cut) throw new Error("earClip: wielokąt niepoprawny (przecina się?)");
	}
	outT.push([idx[0], idx[1], idx[2]]);
	return outT;
}
// bryła eliptyczna low poly; el0/el1 = zakres wysokości kątowej (−90…90), oś Y elipsoidy wzdłuż `axis`
function blob(out, c, r, o = {}) {
	const seg = o.seg ?? 8, ring = o.ring ?? 5, cell = o.cell ?? "chitin", e0 = (o.el0 ?? -90) * Math.PI / 180, e1 = (o.el1 ?? 90) * Math.PI / 180;
	const Y = norm(o.axis ?? [0, 1, 0]), X = norm(cross(Y, Math.abs(Y[2]) < 0.9 ? [0, 0, 1] : [1, 0, 0])), Z = cross(X, Y);
	const pt = (i, j) => { const a = (i / seg) * 2 * Math.PI, e = lerp(e0, e1, j / ring); return add(add(add(c, X, Math.cos(e) * Math.cos(a) * r[0]), Y, Math.sin(e) * r[1]), Z, Math.cos(e) * Math.sin(a) * r[2]); };
	for (let i = 0; i < seg; i++) for (let j = 0; j < ring; j++) {
		const A = pt(i, j), B = pt(i + 1, j), C = pt(i + 1, j + 1), D = pt(i, j + 1), u0 = i / seg, u1 = (i + 1) / seg, v0 = j / ring, v1 = (j + 1) / ring;
		if (len(sub(A, B)) > 1e-6) tri(out, A, B, C, cellUV(cell, u0, v0), cellUV(cell, u1, v0), cellUV(cell, u1, v1), c);
		if (len(sub(C, D)) > 1e-6) tri(out, A, C, D, cellUV(cell, u0, v0), cellUV(cell, u1, v1), cellUV(cell, u0, v1), c);
	}
	if (o.el0 !== undefined && o.el0 > -90) { const base = add(c, Y, Math.sin(e0) * r[1]); for (let i = 0; i < seg; i++) tri(out, base, pt(i + 1, 0), pt(i, 0), cellUV(cell, 0.5, 0.5), cellUV(cell, 0.6, 0.4), cellUV(cell, 0.4, 0.4), add(base, Y, 1)); }
}
// kryształ: graniastosłup sześciokątny z ostrym czubkiem
function gem(out, base, dir, length, r, o = {}) {
	const d = norm(dir), sides = o.sides ?? 6, tipL = length * 0.32, body = length - tipL;
	const pts = [base, add(base, d, body * 0.5), add(base, d, body), add(base, d, length)];
	loft(out, pts, (s) => (s < 0.99 ? [r, r] : [0.001, 0.001]), { sides, cell: "crystal", up: o.up ?? [0, 0, 1], rot: o.rot ?? 0.3 });
}
const spike = (out, base, tip, r, o = {}) => loft(out, [base, add(base, sub(tip, base), 0.5), tip], (s) => [r * (1 - s) + 0.004, r * (1 - s) * (o.flat ?? 1) + 0.004], { sides: o.sides ?? 4, cell: o.cell ?? "chitin", up: o.up ?? [0, 0, 1] });

// ── bryły fasetowane (2026-12 Kryształowcy / Kamieniosercy) ──
// wypukła otoczka punktów: ostre ścianki low poly; UV planarne na każdą płaszczyznę (stała gęstość, górna krawędź ściany = v 1)
function hull(out, pts, o = {}) {
	const cell = o.cell ?? "gem", k = (o.density ?? 40) / 31, P = pts;
	const nrmOf = (f) => cross(sub(P[f[1]], P[f[0]]), sub(P[f[2]], P[f[0]]));
	const above = (f, p) => dot(norm(nrmOf(f)), sub(p, P[f[0]])) > 1e-6;
	let i1 = -1, i2 = -1, i3 = -1;
	for (let i = 1; i < P.length && i1 < 0; i++) if (len(sub(P[i], P[0])) > 1e-4) i1 = i;
	for (let i = 1; i < P.length && i2 < 0; i++) if (len(cross(sub(P[i1], P[0]), sub(P[i], P[0]))) > 1e-5) i2 = i;
	for (let i = 1; i < P.length && i3 < 0; i++) if (Math.abs(dot(cross(sub(P[i1], P[0]), sub(P[i2], P[0])), sub(P[i], P[0]))) > 1e-6) i3 = i;
	if (i3 < 0) throw new Error("hull: punkty w jednej płaszczyźnie");
	const cen = mul(add(add(P[0], P[i1]), add(P[i2], P[i3])), 0.25), seed = [0, i1, i2, i3];
	let faces = [[0, i1, i2], [0, i1, i3], [0, i2, i3], [i1, i2, i3]].map((f) => (dot(nrmOf(f), sub(P[f[0]], cen)) > 0 ? f : [f[0], f[2], f[1]]));
	for (let i = 0; i < P.length; i++) {
		if (seed.includes(i)) continue;
		const vis = faces.filter((f) => above(f, P[i]));
		if (!vis.length) continue;
		const edges = new Map();
		for (const f of vis) for (let e = 0; e < 3; e++) { const a = f[e], b = f[(e + 1) % 3]; if (edges.has(b + "," + a)) edges.delete(b + "," + a); else edges.set(a + "," + b, [a, b]); }
		faces = faces.filter((f) => !vis.includes(f));
		for (const [a, b] of edges.values()) faces.push([a, b, i]);
	}
	const planes = new Map(); // ściany współpłaszczyznowe dzielą jedno mapowanie UV
	for (const f of faces) { const n = norm(nrmOf(f)), key = [...n, dot(n, P[f[0]])].map((v) => v.toFixed(3)).join(); if (!planes.has(key)) planes.set(key, { n, fs: [] }); planes.get(key).fs.push(f); }
	for (const { n, fs } of planes.values()) {
		let V = sub([0, 1, 0], mul(n, n[1]));
		if (len(V) < 0.2) V = sub([0, 0, -1], mul(n, -n[2]));
		V = norm(V); const U = cross(V, n), ids = fs.flat();
		const u0 = Math.min(...ids.map((i) => dot(P[i], U))), v1 = Math.max(...ids.map((i) => dot(P[i], V)));
		const uv = (i) => cellUV(cell, (dot(P[i], U) - u0) * k, 1 - (v1 - dot(P[i], V)) * k);
		for (const f of fs) tri(out, P[f[0]], P[f[1]], P[f[2]], uv(f[0]), uv(f[1]), uv(f[2]), cen);
	}
}
// płyta fasetowana (policzek, łuska skały): środek c, normalna n (na zewnątrz), góra up; przód ścięty o bevel
const slab = (out, c, n, up, w, h, t, o = {}) => {
	n = norm(n); const ax = norm(cross(up, n)), ay = cross(n, ax), b = o.bevel ?? 0.3, pts = [];
	for (const sx of [-1, 1]) for (const sy of [-1, 1]) for (const sz of [-1, 1]) { const q = sz > 0 ? 1 - b : 1; pts.push(add(add(add(c, ax, sx * w / 2 * q), ay, sy * h / 2 * q), n, sz * t / 2)); }
	hull(out, pts, o);
};
// prostopadłościan (styl voxel): środek c, rozmiar s
const box = (out, c, s, o = {}) => { const pts = []; for (const x of [-1, 1]) for (const y of [-1, 1]) for (const z of [-1, 1]) pts.push(add(c, [x * s[0] / 2, y * s[1] / 2, z * s[2] / 2])); hull(out, pts, o); };
// odłamek skały: otoczka 8 losowo przesuniętych narożników pudełka (deterministycznie z r)
const rock = (out, c, s, r, o = {}) => { const pts = []; for (const x of [-1, 1]) for (const y of [-1, 1]) for (const z of [-1, 1]) pts.push(add(c, [x * s[0] / 2 * (0.6 + r() * 0.4), y * s[1] / 2 * (0.6 + r() * 0.4), z * s[2] / 2 * (0.6 + r() * 0.4)])); hull(out, pts, { cell: "rock", ...o }); };
// szpic kwarcu: zakopana nasada (r·0,8), graniastosłup, piramidka; lean = przesunięcie czubka (w r) — asymetryczna terminacja; flat < 1 = ostrze (selenit)
function shard(out, base, dir, length, r, o = {}) {
	const d = norm(dir), tipL = length * (o.tip ?? 0.34), body = length - tipL, f = o.flat ?? 1;
	const pts = [add(base, d, -r * 0.4), add(base, d, body * 0.2), add(base, d, body), add(add(base, d, length), o.lean ?? [0, 0, 0], r)];
	const size = (s) => (s < 0.01 ? [r * 0.8, r * 0.8 * f] : s < 0.99 ? [r, r * f] : [0.002, 0.002]);
	loft(out, pts, size, { sides: o.sides ?? 6, cell: "gem", up: o.up ?? (Math.abs(d[1]) > 0.9 ? [0, 0, 1] : [0, 1, 0]), rot: o.rot ?? 0, facetUV: true });
}
// druza: kilka szpiców z jednego zakopanego źródła O, rozchodzących się wachlarzem: [kierunek, długość, promień, (boki)]
const druse = (out, O, list, o = {}) => { for (const [d, L, r, sides] of list) shard(out, add(O, norm(d), o.sink ?? 0.12), d, L, r, { sides: sides ?? 6, ...o }); };

// ── pomoce do anatomii ──
const mirror = (fn) => [-1, 1].map((s) => fn(s));
const ear = (o, s, base, shape, tilt = 0.25) => sheet(o, shape, base, norm([1, 0, s * 0.35]), norm([s * tilt, 1, 0.12]), 0.09, { cell: "fur" });
const EAR_WOLF = [[-0.25, 0], [0.25, 0], [0.15, 0.42], [0.04, 0.84], [-0.03, 0.86], [-0.12, 0.5]];
const EAR_CAT = [[-0.25, 0], [0.25, 0], [0.15, 0.4], [0.03, 0.7], [-0.05, 0.7], [-0.16, 0.4]];
const leafShape = (w, h, n = 6) => { const L = [], R = []; for (let i = 0; i <= n; i++) { const t = i / n, x = Math.sin(t * Math.PI) * w * (1 - 0.25 * t); L.push([-x, t * h]); R.push([x, t * h]); } return R.concat(L.reverse().slice(1, -1)); };
const fanShape = (w, h, ribs = 4) => { const p = [[0, 0]]; for (let i = 0; i <= ribs * 2; i++) { const t = i / (ribs * 2), a = lerp(-0.15, 1.75, t), r = h * (i % 2 ? 0.78 : 1); p.push([Math.cos(a) * r * (w / h), Math.sin(a) * r]); } return p; };

// ── cechy: lista części { key (kolor), part (część R6), build(out) } ──
// key: klucz koloru z Looks.FeatureColors (warianty nadpisują); cell tekstury dobrany do materiału
const T = {};
const def = (id, parts) => { T[id] = parts; };
const P = (key, part, build, extra = {}) => ({ key, part, build, ...extra });

// ── nowe pomocnicze ──
const rotY = (v, a) => [v[0] * Math.cos(a) + v[2] * Math.sin(a), v[1], -v[0] * Math.sin(a) + v[2] * Math.cos(a)];
const around = (a, r, y) => [Math.sin(a) * r, y, -Math.cos(a) * r]; // a = 0 → przód (−Z), a = 90° → +X
const deg = Math.PI / 180;
// ucho bryłowe: prostokątny przekrój zwężany do czubka + ciemne wnętrze z przodu
function earBlock(o, base, dir, w, h, d, o2 = {}) {
	const D = norm(dir), tipR = o2.tip ?? 0.025;
	const pts = [base, add(base, D, h * 0.45), add(add(base, D, h), o2.bend ?? [0, 0, 0])];
	const sz = (s) => [lerp(w, tipR, Math.pow(s, o2.pow ?? 0.9)) / 0.707, lerp(d, tipR * 0.6, s) / 0.707];
	loft(o, pts, sz, { sides: 4, rot: Math.PI / 4, cell: "fur", up: [0, 0, 1], per: 2 });
	const fwd = [0, 0, -1], inPts = pts.map((p, i) => add(p, fwd, d * 0.62 - i * 0.01));
	loft(o, [add(inPts[0], D, h * 0.08), inPts[1], add(inPts[2], D, -h * 0.12)], (s) => [lerp(w * 0.6, 0.012, s) / 0.707, lerp(d * 0.4, 0.01, s) / 0.707], { sides: 4, rot: Math.PI / 4, cell: "inner", up: [0, 0, 1], per: 2 });
}
// ogon: ścieżka Catmull-Roma podzielona na korpus (cellA) i końcówkę (cellB); clumps = „kępki” (co drugi pierścień grubszy)
function tail(o, pts, size, o2 = {}) {
	const P2 = catmull(pts, o2.per ?? 3), n = P2.length - 1, k = Math.round(n * (o2.split ?? 1));
	const sz = (i0, i1) => (s) => { const g = lerp(i0, i1, s) / n, i = Math.round(lerp(i0, i1, s)), cl = o2.clumps ? (i % 2 ? 1 + o2.clumps : 1) : 1; const [w, h] = size(g); return [w * cl, h * cl]; };
	loft(o, P2.slice(0, k + 1), sz(0, k), { sides: o2.sides ?? 6, cell: o2.cell ?? "fur", up: o2.up ?? [1, 0, 0], rot: o2.rot ?? 0 });
	if (k < n) loft(o, P2.slice(k), sz(k, n), { sides: o2.sides ?? 6, cell: o2.tipCell ?? "inner", up: o2.up ?? [1, 0, 0], rot: o2.rot ?? 0 });
	return P2;
}
// liść złożony w „V” wzdłuż nerwu: dwie połówki uniesione o fold ku normalnej
function leaf3(o, base, dir, side, w, h, o2 = {}) {
	const D = norm(dir), S = norm(sub(side, mul(D, dot(side, D)))), Nn = norm(cross(S, D)), f = o2.fold ?? 0.35, n = o2.n ?? 5, cell = o2.cell ?? "membrane";
	const half = [[0, 0]]; for (let i = 1; i < n; i++) { const t = i / n; half.push([Math.sin(t * Math.PI) * w * (1 - 0.3 * t), t * h]); } half.push([0, h]);
	sheet(o, half, base, norm(add(S, Nn, f)), D, o2.thick ?? 0.03, { cell });
	sheet(o, half.map(([x, y]) => [-x, y]), base, norm(add(S, Nn, -f)), D, o2.thick ?? 0.03, { cell });
}
// kwiat: płatki w miseczce wokół normalnej n
function flower(o, c, n, R, o2 = {}) {
	const N = norm(n), U = norm(cross(N, Math.abs(N[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0])), V = cross(N, U), k = o2.petals ?? 5;
	for (let ring = 0; ring < (o2.rings ?? 2); ring++) for (let i = 0; i < k; i++) {
		const a = (i / k) * 2 * Math.PI + ring * Math.PI / k, rad = add(mul(U, Math.cos(a)), V, Math.sin(a)), sc = ring ? 0.62 : 1;
		const dirp = norm(add(rad, N, ring ? 0.75 : 0.32));
		sheet(o, leafShape(R * 0.42 * sc, R * sc, 4), add(c, N, ring * 0.02), norm(cross(N, rad)), dirp, 0.03, { cell: "membrane" });
	}
}
const flowerCore = (o, c, n, R) => blob(o, add(c, norm(n), 0.03), [R * 0.28, R * 0.2, R * 0.28], { seg: 6, ring: 3, axis: norm(n), cell: "fur" });
// pnącze na prawej ręce: spirala po zaokrąglonym kwadracie (ręka 1×1) — nie wchodzi w narożniki
const VINE = (() => { const pts = []; for (let i = 0; i <= 20; i++) { const t = i / 20, a = t * Math.PI * 3.3 + 0.4, m = 0.5 / Math.max(Math.abs(Math.cos(a)), Math.abs(Math.sin(a))); pts.push([1.5 + Math.cos(a) * (m + 0.07), 0.85 - t * 1.75, Math.sin(a) * (m + 0.07)]); } return pts; })();
// plamy na kapeluszu (elipsoida grzyba)
const CAP_C = [0, 2.02, 0.02], CAP_R = [0.98, 0.5, 0.98];
const capNormal = (d) => norm([d[0] / CAP_R[0] ** 2, d[1] / CAP_R[1] ** 2, d[2] / CAP_R[2] ** 2]);
const capPoint = (a, e) => { const d = [Math.sin(a) * Math.cos(e), Math.sin(e), -Math.cos(a) * Math.cos(e)]; const p = onEll(CAP_C, CAP_R, d); return { p, n: capNormal(sub(p, CAP_C)) }; };
// żebrowana płetwa: błona + żebra od nasady do wierzchołków
function finRibbed(o, poly, root, tips, origin, ax, ay) {
	sheet(o, poly, origin, ax, ay, 0.03, { cell: "membrane" });
	const at = (p) => add(add(origin, ax, p[0]), ay, p[1]);
	for (const t of tips) spike(o, at(root), at(t), 0.035, { sides: 4, cell: "chitin", up: norm(cross(ax, ay)) });
}

// ── Bestiokrwiści ──
def("Lupine", [
	P("fur", "Head", (o) => mirror((s) => earBlock(o, [s * 0.42, 2.06, 0.06], [s * 0.4, 1, 0.1], 0.32, 0.86, 0.1, { pow: 1.25 })), { striped: true }),
	P("fur", "Torso", (o) => tail(o, [[0, -0.5, 0.42], [0, -0.5, 0.9], [0.03, -0.68, 1.4], [0.06, -1.08, 1.85], [0.08, -1.55, 2.1]], (t) => { const r = 0.12 + 0.3 * Math.sin(Math.PI * Math.pow(t, 0.75)) * (1 - 0.35 * t); return [r, r * 0.9]; }, { split: 0.8, clumps: 0.14, sides: 6 }), { striped: true }),
]);
def("Feline", [
	P("fur", "Head", (o) => mirror((s) => earBlock(o, [s * 0.44, 2.06, 0.03], [s * 0.5, 1, 0.05], 0.3, 0.6, 0.09, { tip: 0.045, pow: 0.7 })), { striped: true }),
	P("fur", "Torso", (o) => tail(o, [[0, -0.55, 0.42], [0, -0.62, 0.9], [0.05, -0.6, 1.4], [0.12, -0.25, 1.75], [0.15, 0.25, 1.85], [0.12, 0.6, 1.65], [0.08, 0.68, 1.45]], (t) => { const r = 0.12 + 0.02 * t; return [r, r]; }, { split: 0.86, sides: 6 }), { striped: true }),
]);
def("Ursine", [
	P("fur", "Head", (o) => mirror((s) => { blob(o, [s * 0.52, 2.26, 0.0], [0.27, 0.25, 0.1], { seg: 8, ring: 4, axis: [0, 1, 0], cell: "fur" }); blob(o, [s * 0.52, 2.27, -0.1], [0.16, 0.15, 0.035], { seg: 6, ring: 3, cell: "inner" }); }), { striped: true }),
	P("fur", "Torso", (o) => {
		blob(o, [0, -0.5, 0.6], [0.22, 0.2, 0.18], { seg: 6, ring: 3, cell: "fur" });
		// płaszcz ze skóry niedźwiedzia: zachodzące na siebie kopuły futra na barkach i górze pleców (kolce czytały się jak cierniowa obroża)
		for (const [x, z, rx, rz] of [[0, 0.12, 0.36, 0.34], [0.42, 0.05, 0.3, 0.36], [0.78, 0.02, 0.26, 0.34]]) mirror((s) => blob(o, [s * x, 0.98, z], [rx, 0.13, rz], { seg: 7, ring: 3, el0: 0, el1: 90, cell: "fur" }));
		for (const [x, y, rx, ry] of [[0.2, 0.74, 0.36, 0.24], [0.62, 0.78, 0.28, 0.2], [0.3, 0.46, 0.28, 0.18]]) mirror((s) => blob(o, [s * x, y, 0.47], [rx, ry, 0.1], { seg: 8, ring: 4, el0: 0, el1: 90, axis: [0, 0, 1], cell: "fur" }));
	}, { striped: true }),
]);
def("Reptilian", [
	P("scale", "Torso", (o) => {
		const pts = tail(o, [[0, -0.42, 0.4], [0, -0.66, 1.0], [0, -1.05, 1.7], [0.05, -1.55, 2.4], [0.12, -1.95, 3.0], [0.2, -2.25, 3.5]], (t) => [0.36 * Math.pow(1 - t, 0.9) + 0.025, 0.28 * Math.pow(1 - t, 0.9) + 0.025], { clumps: 0.08, sides: 6, cell: "scale", up: [0, 1, 0], rot: 0 });
		for (let k = 0; k < 6; k++) { const i = 2 + k * 2, p = pts[i], q = pts[i + 1], T2 = norm(sub(q, p)), h = 0.2 - k * 0.022, top = add(p, [0, 1, 0], 0.22 * Math.pow(1 - i / (pts.length - 1), 0.9) + 0.01); spike(o, add(top, [0, -0.04, 0]), add(add(top, [0, 1, 0], h), T2, h * 0.6), 0.09 - k * 0.008, { sides: 3, flat: 0.35, cell: "chitin", up: [1, 0, 0] }); }
	}),
]);
const featherPoly = (L, W) => [[-W * 0.35, 0], [W * 0.35, 0], [W, L * 0.55], [W * 0.85, L * 0.92], [W * 0.25, L * 0.86], [0, L], [-W * 0.3, L * 0.9], [-W * 0.9, L * 0.95], [-W, L * 0.55]];
def("Avian", [
	P("feather", "Torso", (o) => { for (let k = -3; k <= 3; k++) { const d = norm([k * 0.3, -0.3, 1]), L = 1.15 - Math.abs(k) * 0.06; sheet(o, featherPoly(L, 0.13), [k * 0.05, -0.58 + Math.abs(k) * 0.02, 0.48], norm(cross([0, 1, 0], d)), d, 0.035, { cell: "feather" }); } }, { striped: true }),
	...["Left Arm", "Right Arm"].map((arm) => P("feather", arm, (o) => { const s = arm === "Right Arm" ? 1 : -1; for (let k = 0; k < 5; k++) { const d = norm([s * 0.3, -0.5 - k * 0.08, 1]), up = norm(sub([0, 1, 0], mul(d, d[1]))); sheet(o, featherPoly(0.7 + k * 0.15, 0.16), [s * 1.96, 0.65 - k * 0.34, 0.3], up, d, 0.035, { cell: "feather" }); } }, { striped: true })),
]);
// ── Chitynici ──
def("Beetle", [
	P("chitin", "Torso", (o) => {
		mirror((s) => loft(o, [[s * 0.46, 1.04, 0.47], [s * 0.48, 0.85, 0.5], [s * 0.48, 0.2, 0.5], [s * 0.36, -0.32, 0.5], [s * 0.08, -0.62, 0.5]], (t) => [[0.38, 0.5, 0.5, 0.38, 0.06][Math.min(4, Math.round(t * 4))], [0.06, 0.14, 0.2, 0.16, 0.04][Math.min(4, Math.round(t * 4))]], { sides: 8, cell: "chitin", up: [0, 0, 1], per: 3 }));
		sheet(o, [[-0.16, 0], [0.16, 0], [0, -0.3]], [0, 0.98, 0.56], [1, 0, 0], [0, 1, 0], 0.06, { cell: "smooth" }); // tarczka
	}),
	...["Left Arm", "Right Arm"].map((arm) => P("chitin", arm, (o) => { const s = arm === "Right Arm" ? 1 : -1; blob(o, [s * 1.55, 0.86, 0], [0.62, 0.3, 0.62], { seg: 8, ring: 4, el0: -20, el1: 90, axis: norm([s * 0.25, 1, 0]), cell: "smooth" }); for (const z of [-0.25, 0.25]) spike(o, [s * 1.75, 1.08, z], [s * 2.05, 1.32, z * 1.2], 0.09, { sides: 4 }); })),
]);
def("Mantis", ["Left Arm", "Right Arm"].map((arm) => P("chitin", arm, (o) => {
	const s = arm === "Right Arm" ? 1 : -1;
	loft(o, [[s * 1.5, 0.08, 0], [s * 1.5, -0.85, 0]], () => [0.775, 0.775], { sides: 4, rot: Math.PI / 4, cell: "chitin", up: [1, 0, 0] }); // naramiennik chitynowy na przedramieniu
	const path = [[s * 2.05, 0.15, 0.25], [s * 2.16, -0.36, 0.04], [s * 2.3, -0.86, -0.24], [s * 2.42, -1.25, -0.58], [s * 2.45, -1.42, -0.95], [s * 2.38, -1.3, -1.25]];
	const P2 = catmull(path, 3);
	loft(o, P2, (t) => [0.08 + 0.3 * Math.sin(Math.PI * Math.min(1, t * 1.1)) * (1 - 0.6 * t) * (1 - t) + 0.015, 0.06 * (1 - t) + 0.015], { sides: 4, cell: "smooth", up: norm([s, 0, -0.6]) });
	for (const i of [3, 5, 7, 9, 11]) { const p = P2[i], T2 = norm(sub(P2[i + 1], P2[i - 1])), inw = norm(cross(T2, [s, 0, 0])); spike(o, add(p, inw, -0.06), add(add(p, inw, -0.22), T2, -0.06), 0.035, { sides: 3, cell: "chitin" }); }
})));
def("Spider", [
	P("chitin", "Torso", (o) => {
		for (const [s, k] of [[-1, 0], [-1, 1], [1, 0], [1, 1]]) {
			const y0 = 0.55 - k * 0.5, root = [s * 0.3, y0, 0.48], cox = [s * 0.55, y0 + 0.15, 0.85], knee = [s * (1.22 + k * 0.12), y0 + 1.15 - k * 0.1, 1.05 + k * 0.2], tip = [s * (2.1 + k * 0.2), y0 - 0.35 - k * 0.1, 1.25 + k * 0.2];
			loft(o, catmull([root, cox, knee], 2), (t) => [0.085 - t * 0.01, 0.085 - t * 0.01], { sides: 5, cell: "chitin", up: [0, 0, 1] });
			blob(o, knee, [0.105, 0.105, 0.105], { seg: 6, ring: 3, cell: "chitin" });
			loft(o, [knee, add(knee, sub(tip, knee), 0.55), tip], (t) => [0.075 * (1 - t) + 0.012, 0.075 * (1 - t) + 0.012], { sides: 5, cell: "chitin", up: [0, 0, 1] });
		}
		blob(o, [0, -0.25, 0.82], [0.42, 0.42, 0.34], { seg: 8, ring: 5, cell: "smooth" }); // odwłok
	}),
]);
def("Moth", [
	P("wing", "Torso", (o) => mirror((s) => {
		const up = [[0, 0], [0.3, 0.35], [0.75, 0.85], [1.25, 1.25], [1.6, 1.35], [1.75, 1.1], [1.55, 0.6], [1.2, 0.15], [0.6, -0.1], [0.2, -0.12]];
		const lo = [[0, 0], [0.4, -0.1], [0.95, -0.45], [1.2, -0.95], [1.0, -1.3], [0.6, -1.2], [0.25, -0.7], [0.05, -0.3]];
		const ax = norm([s * 0.72, 0.05, 0.7]), axLo = norm([s * 0.5, 0, 0.87]);
		sheet(o, up, [s * 0.2, 0.55, 0.52], ax, [0, 1, 0], 0.03, { cell: "membrane" });
		sheet(o, lo, [s * 0.18, 0.45, 0.55], axLo, [0, 1, 0], 0.03, { cell: "membrane" });
	}), { wing: true }),
	P("pupil", "Torso", (o) => mirror((s) => { const ax = norm([s * 0.72, 0.05, 0.7]), ring = Array.from({ length: 8 }, (_, i) => [Math.cos(i * Math.PI / 4) * 0.2, Math.sin(i * Math.PI / 4) * 0.2]); sheet(o, ring, add(add([s * 0.2, 0.55, 0.52], ax, 1.1), [0, 1, 0], 0.72), ax, [0, 1, 0], 0.06, { cell: "smooth" }); })),
	P("eye", "Torso", (o) => mirror((s) => { const ax = norm([s * 0.72, 0.05, 0.7]), ring = Array.from({ length: 8 }, (_, i) => [Math.cos(i * Math.PI / 4) * 0.1, Math.sin(i * Math.PI / 4) * 0.1]); sheet(o, ring, add(add([s * 0.2, 0.55, 0.52], ax, 1.1), [0, 1, 0], 0.72), ax, [0, 1, 0], 0.09, { cell: "crystal" }); })),
]);
// ── pozostałe rasy ──
def("Tideborn", [
	P("fin", "Head", (o) => mirror((s) => {
		const poly = [[0, -0.12], [0.12, 0.3], [0.38, 0.56], [0.46, 0.4], [0.62, 0.36], [0.6, 0.16], [0.74, 0.06], [0.58, -0.06], [0.6, -0.2], [0.36, -0.2]];
		finRibbed(o, poly, [0.04, 0.0], [[0.38, 0.56], [0.62, 0.36], [0.74, 0.06], [0.6, -0.2]], [s * 0.66, 1.48, 0.12], norm([s * 0.45, 0, 1]), norm([0, 1, 0.12]));
	}), { wing: true }),
	P("fin", "Torso", (o) => finRibbed(o, [[0, 0.05], [0.4, 0.08], [0.7, -0.12], [0.5, -0.32], [0.62, -0.55], [0.4, -0.72], [0.44, -0.98], [0.18, -1.15], [0, -1.25]], [0.0, -0.1], [[0.7, -0.12], [0.62, -0.55], [0.44, -0.98]], [0, 0.95, 0.48], [0, 0, 1], [0, 1, 0]), { wing: true }),
	...["Left Arm", "Right Arm"].map((arm) => P("fin", arm, (o) => { const s = arm === "Right Arm" ? 1 : -1; finRibbed(o, [[0, 0.1], [0.3, 0.0], [0.5, -0.2], [0.42, -0.4], [0.5, -0.62], [0.3, -0.78], [0, -0.9]], [0, 0], [[0.5, -0.2], [0.5, -0.62], [0.3, -0.78]], [s * 1.98, -0.02, 0.12], norm([s, 0, 0.45]), [0, 1, 0]); }, { wing: true })),
]);
def("Mycelian", [
	P("cap", "Head", (o) => blob(o, CAP_C, CAP_R, { seg: 10, ring: 4, el0: -15, el1: 90, cell: "chitin" })),
	P("capGill", "Head", (o) => { for (let k = 0; k < 20; k++) { const a = (k / 20) * 2 * Math.PI; sheet(o, [[0.3, 0], [0.86, 0], [0.78, -0.045], [0.36, -0.035]], [0, CAP_C[1] - 0.5 * Math.sin(15 * deg) - 0.005, 0.02], [Math.sin(a), 0, -Math.cos(a)], [0, 1, 0], 0.03, { cell: "membrane" }); } }),
	P("capSpots", "Head", (o) => { for (const [a, e, r] of [[30, 48, 0.15], [150, 40, 0.13], [250, 52, 0.12], [305, 22, 0.1], [95, 22, 0.11], [200, 18, 0.09], [0, 75, 0.11], [60, 15, 0.08]]) { const { p, n } = capPoint(a * deg, e * deg); blob(o, add(p, n, -0.02), [r, 0.05, r], { seg: 6, ring: 2, el0: 0, el1: 90, axis: n, cell: "membrane" }); } }),
	P("capGill", "Torso", (o) => { for (const [x, z, h] of [[-0.7, -0.05, 0.3], [-0.5, 0.22, 0.2], [-0.78, 0.28, 0.14]]) loft(o, [[x, 0.98, z], [x - 0.03, 1.0 + h * 0.6, z], [x - 0.06, 1.0 + h, z + 0.02]], () => [0.05, 0.05], { sides: 5, cell: "membrane" }); }),
	P("cap", "Torso", (o) => {
		for (const [x, z, h, r] of [[-0.7, -0.05, 0.3, 0.2], [-0.5, 0.22, 0.2, 0.15], [-0.78, 0.28, 0.14, 0.11]]) blob(o, [x - 0.06, 1.0 + h, z + 0.02], [r, r * 0.55, r], { seg: 7, ring: 3, el0: -15, el1: 90, cell: "chitin" });
		for (const [x, y, r] of [[0.5, 0.35, 0.32], [0.66, 0.05, 0.24], [0.42, -0.25, 0.18]]) { const semi = Array.from({ length: 7 }, (_, i) => [Math.cos(i * Math.PI / 6) * r, Math.sin(i * Math.PI / 6) * r * 0.9]); sheet(o, semi, [x, y, 0.49], [1, 0, 0], norm([0, -0.15, 1]), 0.08, { cell: "chitin" }); }
	}),
]);
def("Florakin", [
	P("leaf", "Head", (o) => { for (const [a, y, h, w] of [[72, 1.86, 0.62, 0.17], [100, 1.98, 0.74, 0.19], [130, 2.06, 0.82, 0.2], [158, 2.1, 0.86, 0.2], [180, 2.08, 0.8, 0.2], [-158, 2.1, 0.86, 0.2], [-130, 2.06, 0.82, 0.2], [-100, 1.98, 0.74, 0.19], [-72, 1.86, 0.62, 0.17]]) { const ar = a * deg, out = [Math.sin(ar), 0, -Math.cos(ar)]; leaf3(o, around(ar, 0.6, y), add(add(out, [0, 1.05, 0]), [0, 0, 0.45]), [Math.cos(ar), 0, Math.sin(ar)], w, h, { fold: 0.4 }); } }),
	P("flower", "Head", (o) => flower(o, [0.66, 1.9, -0.24], [0.85, 0.2, -0.5], 0.26)),
	P("flowerCore", "Head", (o) => flowerCore(o, [0.66, 1.9, -0.24], [0.85, 0.2, -0.5], 0.26)),
	P("leaf", "Right Arm", (o) => { loft(o, VINE, () => [0.06, 0.06], { sides: 5, cell: "fur", up: [0, 1, 0] }); for (const i of [2, 6, 10, 14, 18]) { const p = VINE[i], out = norm([p[0] - 1.5, 0, p[2]]); leaf3(o, p, add(out, [0, -0.5, 0]), [0, 1, 0], 0.11, 0.3, { fold: 0.3 }); } }),
]);
// Kryształowcy: druzy na barkach (wachlarz z jednego źródła, nasada na kryształowej skorupie), grzbiet, lewe ramię
const CK_SHOULDER = (s) => [
	[[s * 0.55, 1, 0.25], 0.95, 0.18], [[s * 0.35, 1, -0.2], 0.55, 0.12], [[s * 1, 0.55, 0.1], 0.45, 0.1, 5], [[s * 0.6, 0.8, 0.8], 0.55, 0.11, 5], [[s * 0.9, 1, -0.45], 0.3, 0.07, 5],
];
def("Crystalkin", [
	P("crystal", "Torso", (o) => {
		mirror((s) => { druse(o, [s * 0.74, 0.86, 0.1], CK_SHOULDER(s)); slab(o, [s * 0.76, 1.0, 0.08], [0, 1, 0], [0, 0, -1], 0.42, 0.5, 0.12, { bevel: 0.35 }); });
		druse(o, [0, 0.5, 0.3], [[[0, 0.7, 1], 0.75, 0.16], [[0.5, 0.5, 1], 0.55, 0.12, 5], [[-0.5, 0.5, 1], 0.55, 0.12, 5], [[0.2, -0.15, 1], 0.42, 0.1, 5], [[-0.25, 0.05, 1], 0.36, 0.09, 5]]);
	}),
	P("crystal", "Left Arm", (o) => druse(o, [-1.85, 0.25, 0.05], [[[-1, 0.5, 0.2], 0.6, 0.14], [[-1, 0.1, 0.5], 0.45, 0.11, 5], [[-0.8, 0.8, -0.1], 0.38, 0.09, 5], [[-1, -0.3, -0.25], 0.3, 0.07, 5]])),
]);
// Kamieniosercy: Kamień Bestii (szlif: rondysta, korona, tafla) w kraterze z odłamków skały, żyłki od kamienia, skalne narośle na barkach
const HS = [-0.2, 0.3, -0.5]; // przy sercu (lewa strona postaci = −X)
const ring6 = (c, rx, ry, z, a0) => Array.from({ length: 6 }, (_, k) => { const a = a0 + (k * Math.PI) / 3; return [c[0] + Math.cos(a) * rx, c[1] + Math.sin(a) * ry, z]; });
def("Stoneheart", [
	P("heartstone", "Torso", (o) => {
		hull(o, [...ring6(HS, 0.24, 0.3, -0.47, Math.PI / 2), ...ring6(HS, 0.24, 0.3, -0.58, Math.PI / 2), ...ring6(HS, 0.16, 0.2, -0.7, Math.PI / 2 + Math.PI / 6), ...ring6(HS, 0.08, 0.1, -0.76, Math.PI / 2)]);
		for (const [deg, L] of [[200, 0.3], [250, 0.38], [305, 0.34], [20, 0.36], [140, 0.32]]) { // żyłki: zygzak po przodzie tułowia
			const a = deg * Math.PI / 180, d = [Math.cos(a), Math.sin(a), 0], nrm = [-d[1], d[0], 0], pts = [];
			for (let i = 0; i <= 4; i++) pts.push(add(add(add(HS, d, 0.36 + (L * i) / 4), nrm, i % 2 ? 0.04 : -0.02), [0, 0, -0.015]));
			loft(o, pts, (t) => [0.045 * (1 - t) + 0.015, 0.025], { sides: 3, cell: "gem", up: [0, 0, -1] });
		}
		mirror((s) => { shard(o, [s * 0.78, 0.98, 0.05], [s * 0.5, 1, 0.2], 0.38, 0.08, { sides: 5 }); shard(o, [s * 0.62, 0.98, -0.14], [s * 0.2, 1, -0.3], 0.26, 0.06, { sides: 5 }); });
	}),
	P("stone", "Torso", (o) => {
		const r = rng(21);
		for (let k = 0; k < 10; k++) { const a = (k / 10) * 2 * Math.PI + 0.2, c = add(HS, [Math.cos(a) * 0.33, Math.sin(a) * 0.39, -0.05]); rock(o, c, [0.26, 0.22, 0.18 + 0.06 * (k % 2)], r); }
		mirror((s) => { for (const [x, z, w, h] of [[0.74, 0.05, 0.4, 0.24], [0.56, -0.2, 0.28, 0.18], [0.9, -0.22, 0.24, 0.16], [0.86, 0.3, 0.26, 0.16]]) rock(o, [s * x, 1.0 + h * 0.25, z], [w, h, w * 0.9], r); });
	}),
]);
// ── warianty ──
def("Spined", ["Left Arm", "Right Arm"].map((arm) => P("chitin", arm, (o) => { const s = arm === "Right Arm" ? 1 : -1; const L = [0.42, 0.56, 0.62, 0.5, 0.36]; for (let k = 0; k < 5; k++) { const b = [s * 1.95, 0.08 - k * 0.24, 0.4], d = norm([s * 0.75, 0.3, 0.6]); loft(o, [b, add(add(b, d, L[k] * 0.5), [0, 0.04, 0]), add(add(b, d, L[k]), [0, 0.12, 0])], (t) => [0.11 * (1 - t) + 0.006, 0.11 * (1 - t) + 0.006], { sides: 4, cell: "chitin", up: [0, 1, 0] }); } for (let k = 0; k < 4; k++) { const b = [s * 1.98, -0.04 - k * 0.24, 0.12]; spike(o, b, add(b, norm([s, 0.3, 0.3]), 0.24), 0.06, { sides: 4 }); } })));
def("Pearlscale", [
	P("pearl", "Torso", (o) => { for (const [y, n] of [[0.92, 6], [0.74, 5], [0.56, 4], [0.38, 3], [0.2, 2]]) for (let i = 0; i < n; i++) { const x = (i - (n - 1) / 2) * 0.25; blob(o, [x, y, 0.5], [0.14, 0.12, 0.05], { seg: 6, ring: 2, el0: 0, el1: 90, axis: norm([0, -0.45, 1]), cell: "crystal" }); } for (let i = 0; i < 6; i++) { const x = (i - 2.5) * 0.3; if (Math.abs(x) < 0.5) continue; blob(o, [x, 1.0, 0.18], [0.14, 0.05, 0.13], { seg: 6, ring: 2, el0: 0, el1: 90, axis: norm([0, 1, 0.4]), cell: "crystal" }); } }),
	P("pearl", "Head", (o) => mirror((s) => { for (const [a, y] of [[62, 1.3], [70, 1.2], [60, 1.12]]) { const ar = s * a * deg, n = [Math.sin(ar), 0, -Math.cos(ar)]; blob(o, around(ar, 0.6, y), [0.07, 0.06, 0.03], { seg: 6, ring: 2, el0: 0, el1: 90, axis: n, cell: "crystal" }); } })),
]);
def("Capcrown", [
	P("capGill", "Head", (o) => { for (const [a, e, h, lean] of [[40, 50, 0.42, 0.25], [200, 45, 0.32, 0.3], [300, 40, 0.24, 0.35]]) { const { p, n } = capPoint(a * deg, e * deg), d = norm(add(n, [0, 1.4, 0])); loft(o, [add(p, n, -0.05), add(p, d, h * 0.5), add(add(p, d, h), n, lean * h)], (t) => [0.06 - t * 0.012, 0.06 - t * 0.012], { sides: 5, cell: "membrane", per: 2 }); } }),
	P("cap", "Head", (o) => { for (const [a, e, h, lean, r] of [[40, 50, 0.42, 0.25, 0.26], [200, 45, 0.32, 0.3, 0.2], [300, 40, 0.24, 0.35, 0.15]]) { const { p, n } = capPoint(a * deg, e * deg), d = norm(add(n, [0, 1.4, 0])), top = add(add(p, d, h), n, lean * h); blob(o, top, [r, r * 0.55, r], { seg: 8, ring: 3, el0: -20, el1: 90, axis: norm(add([0, 1, 0], n, 0.4)), cell: "chitin" }); } }),
]);
def("Moldling", [
	P("capSpots", "Head", (o) => { const r = rng(21), tops = []; for (let k = 0; k < 13; k++) { const a = (35 + k * 22.5) * deg; const top = around(a, 0.9, 1.83), L = 0.3 + r() * 0.35, w = (r() - 0.5) * 0.12; const mid = add(top, [w, -L * 0.5, 0], 1), end = add(add(top, [0, -L, 0]), [Math.sin(a) * 0.05 + w, 0, -Math.cos(a) * 0.05]); loft(o, [top, mid, end], (t) => [0.04 * (1 - t) + 0.016, 0.04 * (1 - t) + 0.016], { sides: 4, cell: "fur", per: 2 }); tops.push(mid); } for (let k = 0; k < tops.length - 1; k++) loft(o, [tops[k], add(mul(add(tops[k], tops[k + 1]), 0.5), [0, -0.06, 0]), tops[k + 1]], () => [0.016, 0.016], { sides: 3, cell: "fur" }); }),
	P("capSpots", "Torso", (o) => { const r = rng(4); for (const [cx, cy, cz] of [[-0.7, 1.0, 0.1], [0.7, 1.0, 0.15], [0.3, 0.6, 0.5], [-0.45, 0.1, 0.5]]) for (let k = 0; k < 6; k++) { const d = norm([(r() - 0.5) * 1.2, cy > 0.9 ? 1 : (r() - 0.5), cy > 0.9 ? (r() - 0.5) : 1]); spike(o, [cx, cy, cz], add([cx, cy, cz], d, 0.16 + r() * 0.12), 0.05, { sides: 3, cell: "fur" }); } }),
]);
def("Mossback", [P("moss", "Torso", (o) => {
	const r = rng(9);
	for (let k = 0; k < 16; k++) { const x = (r() - 0.5) * 1.3, y = 0.95 - r() * (0.9 - Math.abs(x) * 0.35), sz = 0.18 + r() * 0.12; blob(o, [x, y, 0.5], [sz, sz * 0.9, 0.12 + r() * 0.05], { seg: 6, ring: 3, el0: -30, el1: 90, axis: [0, 0, 1], cell: "fur" }); }
	for (const sgn of [-1, 1]) for (let k = 0; k < 4; k++) { const sz = 0.15 + r() * 0.06, x = sgn * (0.98 - sz - r() * 0.2), z = -0.25 + k * 0.22; blob(o, [x, 1.0, z], [sz, 0.12 + r() * 0.05, sz], { seg: 6, ring: 3, el0: -30, el1: 90, cell: "fur" }); }
	for (let k = 0; k < 9; k++) { const x = (k - 4) * 0.19, y = 0.15 - Math.abs(x) * 0.2 + (r() - 0.5) * 0.15, L = 0.22 + r() * 0.3; spike(o, [x, y, 0.56], [x + (r() - 0.5) * 0.1, y - L, 0.6], 0.07, { sides: 3, flat: 0.4, cell: "fur", up: [0, 0, 1] }); }
	for (const [x, z] of [[0.8, 0.0], [-0.75, 0.3]]) for (let k = 0; k < 3; k++) { const a = k * 2.1 + x, d = norm([Math.cos(a) * 0.5, 1, Math.sin(a) * 0.5]); leaf3(o, [x, 1.08, z], d, [-Math.sin(a), 0, Math.cos(a)], 0.06, 0.28, { fold: 0.3 }); }
})]);
const BLOOM = [[-65, 1.95, 0.85], [-110, 2.02, 1.0], [-150, 2.0, 0.8], [160, 2.04, 0.9], [118, 1.98, 0.75]];
def("Bloomed", [
	P("flower", "Head", (o) => { for (const [a, y, sc] of BLOOM) { const ar = a * deg, c = around(ar, 0.76, y); flower(o, c, add([Math.sin(ar), 0, -Math.cos(ar)], [0, 0.6, 0]), 0.27 * sc); } }),
	P("flowerCore", "Head", (o) => { for (const [a, y, sc] of BLOOM) { const ar = a * deg, c = around(ar, 0.76, y); flowerCore(o, c, add([Math.sin(ar), 0, -Math.cos(ar)], [0, 0.6, 0]), 0.27 * sc); } }),
	P("flower", "Right Arm", (o) => { for (const i of [4, 8, 12, 16]) { const p = VINE[i], out = norm([p[0] - 1.5, 0.1, p[2]]); flower(o, add(p, out, 0.04), out, 0.18, { rings: 1 }); } }),
	P("flowerCore", "Right Arm", (o) => { for (const i of [4, 8, 12, 16]) { const p = VINE[i], out = norm([p[0] - 1.5, 0.1, p[2]]); flowerCore(o, add(p, out, 0.04), out, 0.18); } }),
]);


// ── Głowy 3D (2026-12-17): cała głowa z modelu zamiast ludzkiej twarzy — Chitynici (4 linie), Gadzia i Ptasia linia, Kryształowcy ──
// Głowa R6 (część Head) zostaje, ale jest niewidoczna; podstawa + jedna opcja z każdego slotu kreatora (Config/TraitMeshes.Heads).
// Klucze kolorów: skóra rasy (chitin / scale / feather / wing / crystal; warianty nadpisują), eye = kolor oczu gracza,
// eyeGlow = kolor oczu, zawsze świeci, accent = kolor włosów z kreatora (czułki, grzebienie, rogi), pupil / maw / beak = stałe.
const HC = PARTS.Head; // środek głowy (0; 1,5; 0)
const onEll = (c, r, d) => { d = norm(d); const t = 1 / Math.sqrt((d[0] / r[0]) ** 2 + (d[1] / r[1]) ** 2 + (d[2] / r[2]) ** 2); return add(c, d, t); };
const H = {};
const head = (id, base, slots) => { H[id] = { base, slots }; };
// dodatki na ludzką głowę (decyzja 2026-12-17, „bardziej ludzkie”): twarz z tekstur i fryzury zostają, opcje slotów to czułki, hełmy, kołnierze…;
// skala 1 (nie HEAD3D_SCALE), siatki mają omijać fryzurę (bryła włosów sięga ~0,8 studa od środka głowy, czubek y ≈ 2,35)
const faceHead = (id, slots) => { H[id] = { base: [], slots, keepFace: true }; };
const opt = (id, ...parts) => ({ id, parts });
const NONE = opt("None");
// oko na powierzchni elipsoidy: gałka (key) + źrenica (pupil) z przodu
const eyeOn = (o, c, r, dir, er, pupil) => { const p = onEll(c, r, dir); blob(o, p, er, { seg: 10, ring: 6, axis: norm(dir), cell: "crystal" }); if (pupil) blob(pupil.o, add(p, norm(dir), er[1] * 0.92), pupil.r, { seg: 6, ring: 3, axis: norm(dir), cell: "chitin" }); };

// Modliszka v2: odwrócony trójkąt szerszy niż wyższy — oczy SĄ górnymi narożnikami; płaska twarz z płytkami; głowa na smukłej szyi (przedplecze)
const MEYE = (s) => [s * 0.47, 1.93, -0.08], MEYE_R = [0.22, 0.26, 0.26];
const mPupil = (o, c, r, dir, pr) => { const d = norm(dir); blob(o, add(onEll(c, r, d), d, -0.006), pr, { seg: 6, ring: 3, axis: d, cell: "chitin" }); };
const MANTIS_SKULL = (o) => {
	blob(o, [0, 1.96, 0.04], [0.42, 0.17, 0.3], { seg: 8, ring: 4, cell: "smooth" }); // ciemię: płaska belka między oczami
	loft(o, [[0, 2.0, -0.02], [0, 1.7, -0.08], [0, 1.4, -0.13], [0, 1.14, -0.16]], (t) => [lerp(0.46, 0.14, Math.pow(t, 0.8)), lerp(0.28, 0.13, t)], { sides: 6, cell: "smooth", up: [0, 0, -1] }); // twarz: sześciokąt, płaska ścianka z przodu, ostre listwy policzków po bokach
	blob(o, [0, 1.72, 0.1], [0.36, 0.3, 0.2], { seg: 8, ring: 4, cell: "smooth" }); // potylica: pełny tył głowy
	loft(o, [[0, 1.5, 0.12], [0, 1.04, 0.12]], () => [0.17, 0.14], { sides: 6, cell: "chitin", up: [0, 0, -1] }); // szyja
	sheet(o, [[-0.15, 0], [0.15, 0], [0.17, 0.09], [0, 0.15], [-0.17, 0.09]], [0, 1.6, -0.275], [1, 0, 0], norm([0, 1, 0.12]), 0.04, { cell: "smooth" }); // tarcza czoła
	sheet(o, [[-0.1, 0], [0.1, 0], [0.12, 0.08], [-0.12, 0.08]], [0, 1.4, -0.28], [1, 0, 0], norm([0, 1, 0.1]), 0.035, { cell: "chitin" }); // nadustek
	sheet(o, [[-0.07, 0.08], [-0.06, 0], [0, -0.04], [0.06, 0], [0.07, 0.08]], [0, 1.2, -0.27], [1, 0, 0], [0, 1, 0], 0.035, { cell: "chitin" }); // warga
	mirror((s) => blob(o, [s * 0.13, 1.86, -0.26], [0.05, 0.05, 0.04], { seg: 6, ring: 3, cell: "chitin" })); // panewki czułków
	mirror((s) => loft(o, [[s * 0.1, 1.2, -0.2], [s * 0.17, 1.12, -0.27], [s * 0.16, 1.05, -0.31]], (t) => [0.026 - t * 0.006, 0.026 - t * 0.006], { sides: 4, cell: "chitin" })); // głaszczki
};
const MANTIS_OCELLI = (o) => { for (const [x, y, z] of [[0, 1.99, -0.26], [-0.075, 2.05, -0.22], [0.075, 2.05, -0.22]]) blob(o, [x, y, z], [0.032, 0.032, 0.032], { seg: 6, ring: 3, cell: "crystal" }); };
head("Mantis", [P("chitin", "Head", MANTIS_SKULL), P("eye", "Head", MANTIS_OCELLI)], [
	{ id: "Eyes", options: [
		opt("Bulbous", P("eye", "Head", (o) => mirror((s) => blob(o, MEYE(s), MEYE_R, { seg: 10, ring: 6, cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => mPupil(o, MEYE(s), MEYE_R, [s * 0.35, 0, -1], [0.055, 0.02, 0.06])))),
		opt("Coned", P("eye", "Head", (o) => mirror((s) => blob(o, [s * 0.46, 1.92, -0.08], [0.2, 0.23, 0.23], { seg: 10, ring: 6, cell: "crystal" }))), P("chitin", "Head", (o) => mirror((s) => loft(o, [[s * 0.48, 2.04, -0.07], [s * 0.57, 2.28, -0.05], [s * 0.64, 2.5, -0.02]], (t) => [0.14 * (1 - t) + 0.012, 0.12 * (1 - t) + 0.012], { sides: 5, cell: "chitin" }))), P("pupil", "Head", (o) => mirror((s) => mPupil(o, [s * 0.46, 1.92, -0.08], [0.2, 0.23, 0.23], [s * 0.35, -0.1, -1], [0.05, 0.02, 0.055])))),
		opt("Narrow", P("eye", "Head", (o) => mirror((s) => blob(o, [s * 0.45, 1.9, -0.12], [0.17, 0.28, 0.22], { seg: 10, ring: 6, axis: norm([s * 0.3, 1, 0]), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => mPupil(o, [s * 0.45, 1.88, -0.12], [0.17, 0.25, 0.22], [s * 0.3, -0.05, -1], [0.04, 0.02, 0.045])))),
		opt("Hooded", P("eye", "Head", (o) => mirror((s) => blob(o, [s * 0.47, 1.91, -0.08], [0.2, 0.22, 0.24], { seg: 10, ring: 6, cell: "crystal" }))), P("chitin", "Head", (o) => mirror((s) => loft(o, [[s * 0.18, 2.02, -0.3], [s * 0.44, 2.14, -0.33], [s * 0.68, 2.2, -0.14], [s * 0.8, 2.42, 0.08]], (t) => [0.08 * (1 - t * 0.8) + 0.012, 0.06 * (1 - t * 0.8) + 0.01], { sides: 4, per: 2, cell: "chitin", up: [0, 1, 0] }))), P("pupil", "Head", (o) => mirror((s) => mPupil(o, [s * 0.47, 1.91, -0.08], [0.2, 0.22, 0.24], [s * 0.3, -0.2, -1], [0.05, 0.02, 0.05])))),
	] },
	{ id: "Mandibles", options: [
		opt("Hooked", P("chitin", "Head", (o) => mirror((s) => loft(o, [[s * 0.1, 1.23, -0.2], [s * 0.21, 1.15, -0.3], [s * 0.18, 1.07, -0.4], [s * 0.05, 1.06, -0.42]], (t) => [0.07 * (1 - t) + 0.014, 0.05 * (1 - t) + 0.012], { sides: 4, per: 3, cell: "chitin", up: [0, 1, 0] })))),
		opt("Serrated", P("chitin", "Head", (o) => mirror((s) => sheet(o, [[0, 0.06], [0.14, 0.02], [0.2, -0.08], [0.16, -0.18], [0.06, -0.22], [0.1, -0.16], [0.06, -0.14], [0.1, -0.1], [0.04, -0.06], [0, -0.04]], [s * 0.08, 1.28, -0.25], norm([s, 0, -0.6]), [0, 1, 0], 0.05, { cell: "chitin" })))),
		opt("Short", P("chitin", "Head", (o) => mirror((s) => spike(o, [s * 0.12, 1.21, -0.22], [s * 0.04, 1.09, -0.36], 0.065, { sides: 4 })))),
		opt("Crossed", P("chitin", "Head", (o) => mirror((s) => loft(o, [[s * 0.12, 1.23 + s * 0.015, -0.22], [s * 0.22, 1.17 + s * 0.015, -0.34], [s * 0.1, 1.11 + s * 0.015, -0.46], [-s * 0.1, 1.1 + s * 0.015, -0.47]], (t) => [0.065 * (1 - t) + 0.012, 0.04 * (1 - t) + 0.012], { sides: 4, per: 3, cell: "chitin", up: [0, 1, 0] })))),
	] },
	{ id: "Antennae", options: [
		opt("Long", P("accent", "Head", (o) => mirror((s) => loft(o, [[s * 0.13, 1.86, -0.27], [s * 0.18, 2.14, -0.38], [s * 0.3, 2.52, -0.36], [s * 0.46, 2.82, -0.18], [s * 0.58, 2.97, 0.12]], (t) => [0.034 - t * 0.016, 0.034 - t * 0.016], { sides: 4, per: 3, cell: "chitin" })))),
		opt("Curled", P("accent", "Head", (o) => mirror((s) => { const pts = []; for (let i = 0; i <= 14; i++) { const t = i / 14, a = t * Math.PI * 1.6; pts.push([s * (0.13 + t * 0.3), 1.86 + Math.sin(a) * 0.5 + t * 0.15, -0.27 - Math.sin(a * 0.5) * 0.12 + (1 - Math.cos(a)) * 0.18]); } loft(o, pts, (t) => [0.034 - t * 0.014, 0.034 - t * 0.014], { sides: 4, cell: "chitin" }); }))),
		opt("Short", P("accent", "Head", (o) => mirror((s) => { loft(o, [[s * 0.13, 1.86, -0.27], [s * 0.2, 2.08, -0.36], [s * 0.3, 2.24, -0.36]], () => [0.032, 0.032], { sides: 4, per: 2, cell: "chitin" }); blob(o, [s * 0.31, 2.26, -0.36], [0.05, 0.065, 0.05], { seg: 6, ring: 3, axis: norm([s * 0.5, 1, 0]), cell: "chitin" }); }))),
		opt("Swept", P("accent", "Head", (o) => mirror((s) => loft(o, [[s * 0.13, 1.86, -0.27], [s * 0.18, 2.1, -0.32], [s * 0.26, 2.24, -0.06], [s * 0.34, 2.26, 0.34], [s * 0.42, 2.2, 0.74]], (t) => [0.034 - t * 0.016, 0.034 - t * 0.016], { sides: 4, per: 3, cell: "chitin" })))),
	] },
	{ id: "Crest", options: [
		NONE,
		opt("Cone", P("accent", "Head", (o) => { loft(o, [[0, 2.04, 0.06], [0, 2.36, 0.1], [0, 2.66, 0.2], [0, 2.86, 0.3]], (t) => [0.17 * (1 - t) + 0.03, 0.08 * (1 - t) + 0.02], { sides: 6, per: 2, cell: "chitin" }); mirror((s) => { spike(o, [0, 2.82, 0.28], [s * 0.1, 3.02, 0.36], 0.035, { sides: 4 }); sheet(o, leafShape(0.07, 0.22, 4), [s * 0.08, 2.28, 0.1], norm([1, 0, 0]), norm([s * 0.8, 0.6, 0.15]), 0.025, { cell: "membrane" }); }); })),
		opt("Ridge", P("accent", "Head", (o) => sheet(o, [[-0.36, -0.06], [0.36, -0.06], [0.33, 0.07], [0.24, 0.02], [0.16, 0.13], [0.08, 0.05], [0, 0.18], [-0.08, 0.05], [-0.16, 0.13], [-0.24, 0.02], [-0.33, 0.07]], [0, 2.08, 0.0], [1, 0, 0], norm([0, 1, 0.15]), 0.06, { cell: "chitin" }))),
		opt("Leaf", P("accent", "Head", (o) => { sheet(o, leafShape(0.2, 0.75, 7), [0, 2.06, 0.08], norm([1, 0, 0.1]), norm([0.15, 1, 0.55]), 0.035, { cell: "membrane" }); loft(o, [[0, 2.04, 0.06], [0.05, 2.38, 0.24], [0.1, 2.7, 0.4]], (t) => [0.03 * (1 - t) + 0.012, 0.03 * (1 - t) + 0.012], { sides: 4, cell: "chitin" }); })),
	] },
]);

// Żuk v2: hełm-pancerz z rantem nad oczami, łopatowy nadustek, czułki z wachlarzykiem; rogi wyrastają z czoła/pancerza
// profile (tył → przód): [z, środek y, pół-szerokość, pół-wysokość]; ośmiokąt z płaskim wierzchem i bokami (rot π/8)
const BTL_HELM = [[0.6, 1.56, 0.16, 0.1], [0.52, 1.6, 0.34, 0.22], [0.36, 1.7, 0.52, 0.36], [0.06, 1.74, 0.6, 0.4], [-0.22, 1.68, 0.58, 0.32], [-0.34, 1.62, 0.5, 0.22]]; // hełm (przedplecze), przód = daszek nad twarzą
const BTL_FACE = [[0.2, 1.5, 0.3, 0.2], [-0.05, 1.44, 0.4, 0.28], [-0.36, 1.44, 0.44, 0.28], [-0.52, 1.42, 0.4, 0.24], [-0.6, 1.4, 0.3, 0.16]]; // twarz (czoło + nadustek), płaska maska z przodu
const octLoft = (o, prof, cell) => loft(o, prof.map(([z, y]) => [0, y, z]), (s) => { const p = prof[Math.round(s * (prof.length - 1))]; return [p[2], p[3]]; }, { sides: 8, rot: Math.PI / 8, cell, up: [0, 1, 0] });
const BTL_U = [0, 1.3, -0.2], BTL_UR = [0.36, 0.22, 0.36]; // żuchwa / spód głowy
const BEETLE_SKULL = (o) => {
	octLoft(o, BTL_HELM, "smooth");
	octLoft(o, BTL_FACE, "chitin");
	loft(o, BTL_HELM.slice(1).map(([z, y, , h]) => [0, y + h * 0.97, z]), () => [0.035, 0.04], { sides: 4, cell: "chitin", up: [1, 0, 0] }); // grzbiet środkowy hełmu
	blob(o, BTL_U, BTL_UR, { seg: 8, ring: 4, cell: "chitin" });
	sheet(o, [[-0.24, 0], [0.24, 0], [0.2, 0.1], [0.08, 0.14], [0, 0.09], [-0.08, 0.14], [-0.2, 0.1]], [0, 1.3, -0.56], [1, 0, 0], norm([0, 0.15, -1]), 0.06, { cell: "chitin" }); // brzeg nadustka z wcięciem
	loft(o, [[0, 1.3, 0.15], [0, 1.0, 0.15]], () => [0.24, 0.2], { sides: 6, cell: "chitin", up: [0, 0, -1] }); // szyja
};
const BEETLE_ANTENNAE = (o) => mirror((s) => { loft(o, [[s * 0.26, 1.3, -0.5], [s * 0.4, 1.26, -0.58], [s * 0.45, 1.2, -0.64]], () => [0.024, 0.024], { sides: 4, cell: "chitin" }); blob(o, [s * 0.46, 1.18, -0.68], [0.045, 0.075, 0.05], { seg: 6, ring: 3, axis: norm([s * 0.3, 1, -0.4]), cell: "chitin" }); });
head("Beetle", [P("chitin", "Head", BEETLE_SKULL), P("accent", "Head", BEETLE_ANTENNAE)], [
	{ id: "Horn", options: [
		opt("Rhino", P("accent", "Head", (o) => loft(o, [[0, 1.44, -0.42], [0, 1.7, -0.58], [0, 2.05, -0.6], [0, 2.32, -0.44], [0, 2.42, -0.28]], (t) => [0.15 * (1 - t) + 0.02, 0.17 * (1 - t) + 0.02], { sides: 6, per: 2, cell: "chitin" }))),
		opt("Twin", P("accent", "Head", (o) => mirror((s) => loft(o, [[s * 0.22, 1.95, -0.12], [s * 0.3, 2.15, -0.3], [s * 0.3, 2.22, -0.52], [s * 0.24, 2.18, -0.68]], (t) => [0.09 * (1 - t) + 0.015, 0.09 * (1 - t) + 0.015], { sides: 5, per: 3, cell: "chitin", up: [0, 1, 0] })))),
		opt("Hercules", P("accent", "Head", (o) => {
			loft(o, [[0, 1.98, 0.25], [0, 2.2, -0.15], [0, 2.2, -0.55], [0, 2.05, -0.9], [0, 1.85, -1.05]], (t) => [0.12 * (1 - 0.7 * t) + 0.01, 0.09 * (1 - 0.7 * t) + 0.01], { sides: 6, per: 3, cell: "chitin", up: [1, 0, 0] });
			for (const [y, z] of [[2.1, -0.45], [2.03, -0.72]]) spike(o, [0, y, z], [0, y - 0.11, z - 0.03], 0.035, { sides: 4 });
			loft(o, [[0, 1.44, -0.48], [0, 1.52, -0.75], [0, 1.66, -0.92], [0, 1.8, -0.98]], (t) => [0.08 * (1 - t) + 0.015, 0.07 * (1 - t) + 0.015], { sides: 5, per: 2, cell: "chitin", up: [1, 0, 0] });
			spike(o, [0, 1.58, -0.8], [0, 1.69, -0.79], 0.03, { sides: 4 });
		})),
		NONE,
		opt("Forked", P("accent", "Head", (o) => { loft(o, [[0, 1.44, -0.42], [0, 1.75, -0.6], [0, 2.02, -0.6]], (t) => [0.12 - t * 0.04, 0.12 - t * 0.04], { sides: 6, per: 2, cell: "chitin" }); mirror((s) => { loft(o, [[0, 2.0, -0.6], [s * 0.12, 2.22, -0.56], [s * 0.2, 2.34, -0.46]], (t) => [0.07 * (1 - t) + 0.015, 0.07 * (1 - t) + 0.015], { sides: 5, per: 2, cell: "chitin" }); spike(o, [s * 0.14, 2.24, -0.55], [s * 0.26, 2.32, -0.6], 0.03, { sides: 4 }); spike(o, [s * 0.06, 2.0, -0.02], [s * 0.1, 2.14, -0.24], 0.05, { sides: 4 }); }); })),
		opt("Goliath", P("accent", "Head", (o) => { loft(o, [[0, 1.46, -0.5], [0, 1.56, -0.7]], () => [0.06, 0.06], { sides: 5, cell: "chitin" }); mirror((s) => { loft(o, [[0, 1.55, -0.68], [s * 0.1, 1.64, -0.82], [s * 0.16, 1.76, -0.86]], (t) => [0.045 * (1 - t) + 0.015, 0.045 * (1 - t) + 0.015], { sides: 5, per: 2, cell: "chitin" }); loft(o, [[s * 0.38, 1.6, -0.28], [s * 0.48, 1.64, -0.4]], () => [0.05, 0.04], { sides: 4, cell: "chitin" }); }); })),
		opt("Atlas", P("accent", "Head", (o) => { loft(o, [[0, 1.44, -0.42], [0, 1.66, -0.68], [0, 2.0, -0.84], [0, 2.24, -0.82]], (t) => [0.11 * (1 - t) + 0.015, 0.11 * (1 - t) + 0.015], { sides: 6, per: 2, cell: "chitin" }); mirror((s) => loft(o, [[s * 0.34, 1.86, -0.1], [s * 0.42, 2.0, -0.45], [s * 0.38, 1.98, -0.8], [s * 0.3, 1.9, -1.0]], (t) => [0.08 * (1 - t) + 0.015, 0.08 * (1 - t) + 0.015], { sides: 5, per: 3, cell: "chitin", up: [0, 1, 0] })); })),
	] },
	{ id: "Eyes", options: [
		opt("Round", P("eye", "Head", (o) => mirror((s) => { blob(o, [s * 0.4, 1.5, -0.42], [0.13, 0.14, 0.13], { seg: 10, ring: 6, cell: "crystal" }); })), P("chitin", "Head", (o) => mirror((s) => loft(o, [[s * 0.24, 1.38, -0.56], [s * 0.38, 1.44, -0.5]], () => [0.03, 0.04], { sides: 4, cell: "chitin", up: [0, 1, 0] })))),
		opt("Visor", P("eye", "Head", (o) => loft(o, [[-0.46, 1.5, -0.34], [-0.4, 1.5, -0.5], [-0.22, 1.5, -0.6], [0, 1.5, -0.625], [0.22, 1.5, -0.6], [0.4, 1.5, -0.5], [0.46, 1.5, -0.34]], () => [0.04, 0.055], { sides: 6, per: 2, cell: "crystal", up: [0, 1, 0] }))),
		opt("Compound", P("eye", "Head", (o) => mirror((s) => { blob(o, [s * 0.42, 1.5, -0.36], [0.19, 0.2, 0.17], { seg: 6, ring: 4, axis: norm([s, 0.3, -0.4]), cell: "crystal" }); }))),
		opt("Divided", P("eye", "Head", (o) => mirror((s) => { for (const c of [[s * 0.42, 1.6, -0.42], [s * 0.4, 1.34, -0.44]]) blob(o, c, [0.1, 0.1, 0.1], { seg: 8, ring: 5, cell: "crystal" }); }))),
	] },
	{ id: "Mandibles", options: [
		opt("Short", P("chitin", "Head", (o) => mirror((s) => loft(o, [[s * 0.2, 1.26, -0.42], [s * 0.26, 1.22, -0.6], [s * 0.16, 1.2, -0.7], [s * 0.05, 1.21, -0.7]], (t) => [0.07 * (1 - t) + 0.015, 0.05 * (1 - t) + 0.012], { sides: 4, per: 2, cell: "chitin", up: [0, 1, 0] })))),
		opt("Stag", P("chitin", "Head", (o) => mirror((s) => { loft(o, [[s * 0.22, 1.28, -0.42], [s * 0.4, 1.32, -0.7], [s * 0.38, 1.42, -1.0], [s * 0.18, 1.5, -1.2]], (t) => [0.1 * (1 - 0.6 * t) + 0.01, 0.07 * (1 - 0.6 * t) + 0.01], { sides: 4, per: 3, cell: "chitin", up: [0, 1, 0] }); spike(o, [s * 0.38, 1.36, -0.84], [s * 0.24, 1.44, -0.88], 0.04, { sides: 4 }); spike(o, [s * 0.22, 1.48, -1.15], [s * 0.2, 1.62, -1.12], 0.03, { sides: 4 }); }))),
		NONE,
		opt("Saw", P("chitin", "Head", (o) => mirror((s) => { loft(o, [[s * 0.22, 1.28, -0.42], [s * 0.3, 1.3, -0.75], [s * 0.24, 1.34, -1.05], [s * 0.1, 1.36, -1.2]], (t) => [0.07 * (1 - 0.6 * t) + 0.01, 0.05 * (1 - 0.6 * t) + 0.01], { sides: 4, per: 3, cell: "chitin", up: [0, 1, 0] }); for (const z of [-0.62, -0.78, -0.94]) spike(o, [s * 0.27, 1.31, z], [s * 0.18, 1.32, z - 0.03], 0.025, { sides: 4 }); }))),
	] },
]);

// ── pomoce do głów 3D na dowolnej siatce (nie tylko na elipsoidzie) ──
// promień z punktu `from` → najdalsze trafienie w trójkąty (Möller–Trumbore): punkt + normalna ścianki na zewnątrz
const rayHit = (tris, from, dir) => {
	const d = norm(dir);
	let best = null;
	for (const t of tris) {
		const [a, b, c] = t.p, e1 = sub(b, a), e2 = sub(c, a), pv = cross(d, e2), det = dot(e1, pv);
		if (Math.abs(det) < 1e-9) continue;
		const tv = sub(from, a), u = dot(tv, pv) / det;
		if (u < 0 || u > 1) continue;
		const qv = cross(tv, e1), v = dot(d, qv) / det;
		if (v < 0 || u + v > 1) continue;
		const dist = dot(e2, qv) / det;
		if (dist > 1e-4 && (!best || dist > best.dist)) { let n = norm(cross(e1, e2)); if (dot(n, d) < 0) n = mul(n, -1); best = { dist, p: add(from, d, dist), n }; }
	}
	if (!best) throw new Error(`rayHit: brak trafienia z ${from} w ${dir}`);
	return best;
};
const trisOf = (fn) => { const t = []; fn(t); return t; };
// soczewka: niska kopuła z płaską podstawą (promień r, wysokość h), oś = kierunek patrzenia
const lens = (o, p, dir, r, h, cell = "crystal", seg = 8) => blob(o, p, [r, h, r], { seg, ring: 3, el0: 0, el1: 90, axis: norm(dir), cell });
// oko przyklejone do czaszki: kopuła (eye) + źrenica (pupil) na powierzchni kopuły w kierunku `look` (domyślnie oś oka)
const eyeStick = (skull, from, dir, r, h, pr = 0.5, look = null) => {
	const hit = rayHit(skull, from, dir), n = norm(add(hit.n, norm(dir))), base = add(hit.p, n, -h * 0.3);
	const q = look ? norm(add(n, look)) : n, ph = rayHit(trisOf((o) => lens(o, base, n, r, h)), base, q);
	return { eye: (o) => lens(o, base, n, r, h), pupil: (o) => lens(o, add(ph.p, q, -h * 0.22), q, r * pr, h * 0.4, "chitin", 8) };
};
// pary oczu: wpis [from, dir, r, h, pr, look?] dla strony +X, lustro w X → [P(eye), P(pupil)]
const eyesPair = (skull, list) => {
	const all = [];
	for (const [from, dir, r, h, pr, look] of list) for (const s of [-1, 1]) all.push(eyeStick(skull, [from[0] * s, from[1], from[2]], [dir[0] * s, dir[1], dir[2]], r, h, pr, look && [look[0] * s, look[1], look[2]]));
	return [P("eye", "Head", (o) => all.forEach((e) => e.eye(o))), P("pupil", "Head", (o) => all.forEach((e) => e.pupil(o)))];
};
// kosmyk: miękki, spłaszczony pęk włosia (przekrój prostokąt w × h, h wzdłuż `up`), tępy koniec przy małym taper
const lock = (o, pts, w, h, up, cell = "fur", taper = 0.8) => loft(o, pts, (t) => [w * (1 - t * taper) + 0.008, h * (1 - t * 0.7) + 0.008], { sides: 4, per: 2, cell, up, rot: Math.PI / 4 });
// kosmyk przylegający do czaszki: punkty = trafienia promieni z c w kierunkach dirs, odsunięte o lift[i] po normalnej
const surfLock = (o, skull, c, dirs, lift, w, h, taper = 0.6) => { const hs = dirs.map((d) => rayHit(skull, c, d)); lock(o, hs.map((hh, i) => add(hh.p, hh.n, lift[i])), w, h, hs[0].n, "fur", taper); };
const sph = (a, e) => { a *= Math.PI / 180; e *= Math.PI / 180; return [Math.sin(a) * Math.cos(e), Math.sin(e), -Math.cos(a) * Math.cos(e)]; }; // a: 0 = przód, +90 = prawa (+X); e: wysokość

// Pająk: kanciasty głowotułów (ośmiokąt z płaskim czołem i płaską twarzą jak u skakuna), belka brwi w „V”, chelicery
const SPIDER_PATH = [[0, 1.5, -0.5], [0, 1.5, -0.36], [0, 1.6, -0.05], [0, 1.56, 0.28], [0, 1.4, 0.5]];
const SPIDER_W = [0.58, 0.62, 0.64, 0.56, 0.4], SPIDER_H = [0.46, 0.53, 0.56, 0.48, 0.34];
const spiderShell = (o) => loft(o, SPIDER_PATH, (t) => { const i = Math.round(t * 4); return [SPIDER_W[i], SPIDER_H[i]]; }, { sides: 8, cell: "chitin", up: [0, 1, 0], rot: Math.PI / 8 });
const SPIDER_SHELL = trisOf(spiderShell);
const SC = [0, 1.6, 0]; // środek do promieni
const chelicerae = (o) => mirror((s) => loft(o, [[s * 0.17, 1.34, -0.44], [s * 0.18, 1.18, -0.54], [s * 0.15, 1.02, -0.54]], (t) => [lerp(0.14, 0.1, t), lerp(0.15, 0.1, t)], { sides: 6, cell: "chitin", up: [0, 0, 1], rot: Math.PI / 6 }));
const fangShort = (o) => mirror((s) => spike(o, [s * 0.13, 1.03, -0.58], [s * 0.05, 0.93, -0.62], 0.045, { sides: 5 }));
const TUBER = (o) => blob(o, [0, 1.98, -0.38], [0.24, 0.14, 0.18], { seg: 8, ring: 3, cell: "chitin" });
head("Spider", [P("chitin", "Head", (o) => {
	spiderShell(o);
	blob(o, [0, 1.13, 0.02], [0.44, 0.14, 0.42], { seg: 8, ring: 3, cell: "chitin" }); // spód / kark — bez szpary nad tułowiem
	loft(o, [[-0.52, 1.7, -0.5], [-0.26, 1.93, -0.55], [0, 1.82, -0.58], [0.26, 1.93, -0.55], [0.52, 1.7, -0.5]], () => [0.065, 0.1], { sides: 4, cell: "chitin", rot: Math.PI / 4 }); // brew w „V”
})], [
	{ id: "Eyes", options: [
		// skakun: 2 ogromne oczy główne (AME), boczne ALE, małe PME i duże PLE na „dachu”
		opt("Eight", ...eyesPair(SPIDER_SHELL, [[[0.18, 1.56, 0], [0, 0, -1], 0.165, 0.11, 0.68], [[0.42, 1.68, -0.2], [0, 0.05, -1], 0.08, 0.06, 0.5], [[0.3, 1.7, -0.2], [0.45, 1, -0.35], 0.045, 0.035, 0.5], [[0.3, 1.7, 0.05], [1, 0.75, 0], 0.08, 0.06, 0.5]])),
		// sześć oczu w „U” (pustelnik): para środkowa wyżej, boczne na krawędziach twarzy
		opt("Six", ...eyesPair(SPIDER_SHELL, [[[0.12, 1.74, 0], [0, 0, -1], 0.1, 0.075, 0.5], [[0.36, 1.56, 0], [0, 0, -1], 0.115, 0.08, 0.5], [[0.3, 1.62, -0.2], [1, 0.25, -0.55], 0.1, 0.075, 0.5]])),
		// wilczak: rząd 4 małych nisko, 2 wielkie wyżej pod brwią, 2 na dachu
		opt("Hunter", ...eyesPair(SPIDER_SHELL, [[[0.1, 1.38, 0], [0, 0, -1], 0.06, 0.045, 0.5], [[0.3, 1.38, 0], [0, 0, -1], 0.06, 0.045, 0.5], [[0.22, 1.64, 0], [0, 0, -1], 0.175, 0.12, 0.68], [[0.3, 1.7, 0.0], [0.7, 1, 0.1], 0.08, 0.06, 0.5]])),
		// DOPISANE: ptasznik — guzek oczny na czole, 8 oczek ciasno
		opt("Cluster", P("chitin", "Head", TUBER), ...eyesPair(trisOf(TUBER), [[[0.06, 1.98, -0.38], [0, 0.2, -1], 0.06, 0.045, 0.6], [[0.17, 1.96, -0.38], [0.5, 0.1, -1], 0.055, 0.04, 0.6], [[0.06, 1.98, -0.38], [0, 1, -0.5], 0.05, 0.04, 0.6], [[0.16, 1.98, -0.38], [0.5, 1, -0.4], 0.05, 0.04, 0.6]])),
	] },
	{ id: "Fangs", options: [
		opt("Short", P("chitin", "Head", chelicerae), P("pupil", "Head", fangShort)),
		opt("Long", P("chitin", "Head", chelicerae), P("pupil", "Head", (o) => mirror((s) => loft(o, [[s * 0.14, 1.05, -0.58], [s * 0.15, 0.93, -0.63], [s * 0.09, 0.83, -0.62]], (t) => [0.05 * (1 - t) + 0.01, 0.045 * (1 - t) + 0.01], { sides: 5, per: 2, cell: "chitin", up: [1, 0, 0] })))),
		opt("Hooked", P("chitin", "Head", chelicerae), P("pupil", "Head", (o) => mirror((s) => loft(o, [[s * 0.2, 1.05, -0.58], [s * 0.2, 0.96, -0.65], [s * 0.12, 0.91, -0.68], [s * 0.03, 0.94, -0.64]], (t) => [0.05 * (1 - t) + 0.01, 0.045 * (1 - t) + 0.01], { sides: 5, per: 2, cell: "chitin", up: [0, 1, 0] })))),
		// DOPISANE: nogogłaszczki skakuna — „rękawice bokserskie” w kolorze akcentu
		opt("Palps", P("chitin", "Head", (o) => { chelicerae(o); mirror((s) => lock(o, [[s * 0.33, 1.26, -0.38], [s * 0.44, 1.16, -0.56], [s * 0.4, 1.1, -0.66]], 0.06, 0.06, [0, 0, -1], "chitin", 0.3)); }), P("pupil", "Head", fangShort), P("accent", "Head", (o) => mirror((s) => blob(o, [s * 0.4, 1.08, -0.72], [0.1, 0.09, 0.1], { seg: 7, ring: 4, cell: "fur" })))),
	] },
	{ id: "Fuzz", options: [
		NONE,
		// skakun Phidippus: „rogi” z włosia nad brwiami + puszek na policzkach
		opt("Tufts", P("accent", "Head", (o) => mirror((s) => {
			lock(o, [[s * 0.38, 1.9, -0.4], [s * 0.46, 2.1, -0.44], [s * 0.6, 2.24, -0.38]], 0.1, 0.07, [0, 0, -1]);
			lock(o, [[s * 0.26, 1.96, -0.3], [s * 0.32, 2.12, -0.3], [s * 0.42, 2.22, -0.2]], 0.075, 0.05, [0, 0, -1]);
			lock(o, [[s * 0.4, 1.3, -0.46], [s * 0.52, 1.24, -0.48], [s * 0.62, 1.12, -0.42]], 0.08, 0.05, [0, 0, -1]);
		}))),
		// ptasznik: kudłata grzywa — miękkie kępki w dwóch rzędach na bokach i z tyłu
		opt("Mane", P("accent", "Head", (o) => {
			for (let k = -2; k <= 2; k++) surfLock(o, SPIDER_SHELL, SC, [sph(k * 22, 62), sph(k * 26, 90), sph(k * 34, 122)], [-0.02, 0.04, 0.05], 0.21, 0.07, 0.4); // dach: do tyłu
			for (let k = 0; k < 7; k++) { const a = 120 + k * 20; surfLock(o, SPIDER_SHELL, SC, [sph(a, 34), sph(a, 8), sph(a, -20 + (k & 1) * 10)], [-0.02, 0.05, 0.06], 0.22, 0.07, 0.4); } // tył: w dół
			for (const s of [-1, 1]) for (const a of [80, 102]) surfLock(o, SPIDER_SHELL, SC, [sph(s * a, 40), sph(s * (a + 8), 14), sph(s * (a + 14), -14)], [-0.02, 0.05, 0.06], 0.2, 0.065, 0.4); // boki
		})),
	] },
]);

// Ćma: mała futrzana głowa wtulona w grubą kryzę; wielkie kopuły oczu po bokach, grzywka, puszysty pyszczek
const MOTH_C = [0, 1.62, 0.02], MOTH_R = [0.42, 0.42, 0.4];
const MOTH_SKULL = trisOf((o) => blob(o, MOTH_C, MOTH_R, { seg: 8, ring: 5, cell: "fur" }));
// grzebieniasta czułka: płaski liść o przekroju rombu (żebro pośrodku), krawędź w ząbki (co drugi pierścień węższy)
const featherAnt = (pts, wMax, teeth, up) => (o) => mirror((s) => {
	const P2 = pts.map(([x, y, z]) => [s * x, y, z]), n = P2.length - 1, per = Math.max(1, Math.round((teeth * 2) / n));
	loft(o, P2, (t) => { const i = Math.round(t * n * per), w = 0.025 + wMax * Math.pow(Math.sin(Math.PI * Math.min(1, 0.12 + t * 0.95)), 0.7); return [i % 2 ? w * 0.55 : w, 0.03]; }, { sides: 4, per, cell: "membrane", up: up(s) });
});
const MOTH_EYE_LOOK = [-0.45, 0, -0.7]; // źrenice zezują lekko do przodu — „słodkie” spojrzenie
head("Moth", [P("wing", "Head", (o) => {
	blob(o, MOTH_C, MOTH_R, { seg: 8, ring: 5, cell: "fur" });
	blob(o, [0, 1.13, 0.04], [0.34, 0.16, 0.32], { seg: 8, ring: 4, cell: "fur" }); // szyja pod kryzą
	for (let k = -3; k <= 3; k++) surfLock(o, MOTH_SKULL, MOTH_C, [sph(k * 16, 50), sph(k * 18, 78), sph(k * 20, 102 - (k & 1) * 14)], [-0.02, 0.08, 0.06], 0.16, 0.07, 0.45); // czubek: zaczesane do tyłu
	for (let k = 0; k < 7; k++) { const a = 110 + k * (140 / 6); surfLock(o, MOTH_SKULL, MOTH_C, [sph(a, 40), sph(a, 12), sph(a, -18 + (k & 1) * 12)], [-0.02, 0.08, 0.07], 0.18, 0.07, 0.45); } // potylica: w dół
	for (const s of [-1, 1]) surfLock(o, MOTH_SKULL, MOTH_C, [sph(s * 98, 40), sph(s * 102, 12), sph(s * 106, -18)], [-0.02, 0.05, 0.05], 0.13, 0.06); // za oczami
	for (let k = -1; k <= 1; k++) surfLock(o, MOTH_SKULL, MOTH_C, [sph(k * 14, 72), sph(k * 16, 48), sph(k * 18, 28)], [-0.02, 0.08, 0.1], 0.12, 0.06); // grzywka nad czołem
	blob(o, [0, 1.5, -0.33], [0.22, 0.21, 0.12], { seg: 8, ring: 4, cell: "fur" }); // puszysty pyszczek (frons)
})], [
	{ id: "Antennae", options: [
		opt("Feather", P("accent", "Head", featherAnt([[0.12, 1.93, -0.3], [0.2, 2.18, -0.36], [0.34, 2.46, -0.32], [0.5, 2.68, -0.18], [0.6, 2.8, 0.02]], 0.17, 9, () => [0, 0.1, -1]))),
		opt("Fern", P("accent", "Head", (o) => mirror((s) => {
			const st = [s * 0.12, 1.93, -0.3], d = norm([s * 0.32, 0.9, 0.12]);
			loft(o, [st, add(st, d, 0.45), add(add(st, d, 0.85), [s * 0.04, 0, 0.1])], (t) => [0.03 * (1 - t * 0.5), 0.03 * (1 - t * 0.5)], { sides: 4, per: 2, cell: "chitin" });
			for (let k = 1; k <= 6; k++) { const b = add(st, d, 0.1 + k * 0.11), L = 0.17 - k * 0.015; mirror((u) => spike(o, b, add(add(b, norm([u * 0.95, 0.1, -0.3 * u * s]), L), d, 0.07), 0.035, { sides: 4, flat: 0.45, cell: "fur", up: [0, 0, -1] })); }
		}))),
		opt("Plume", P("accent", "Head", featherAnt([[0.12, 1.93, -0.3], [0.24, 2.2, -0.28], [0.42, 2.42, -0.1], [0.56, 2.52, 0.14]], 0.24, 11, () => [0, 0.35, -1]))),
		// DOPISANE: nitkowata czułka z haczykiem na końcu (samica / zawisak)
		opt("Thread", P("accent", "Head", (o) => mirror((s) => loft(o, [[s * 0.12, 1.93, -0.3], [s * 0.2, 2.3, -0.4], [s * 0.32, 2.62, -0.38], [s * 0.42, 2.78, -0.26], [s * 0.44, 2.78, -0.17]], (t) => { const w = 0.028 + (t > 0.6 && t < 0.85 ? 0.025 * (t - 0.6) / 0.25 : 0); return [w, w]; }, { sides: 5, per: 3, cell: "chitin" })))),
	] },
	{ id: "Eyes", options: [
		opt("Large", ...eyesPair(MOTH_SKULL, [[[0, 1.62, 0.02], [0.78, 0.04, -0.6], 0.25, 0.2, 0.42, MOTH_EYE_LOOK]])),
		opt("Round", ...eyesPair(MOTH_SKULL, [[[0, 1.62, 0.02], [0.62, 0.08, -0.78], 0.19, 0.15, 0.45, MOTH_EYE_LOOK]])),
		opt("Small", ...eyesPair(MOTH_SKULL, [[[0, 1.62, 0.02], [0.58, 0.16, -0.8], 0.12, 0.1, 0.5, MOTH_EYE_LOOK]])),
		// DOPISANE: wyłupiaste gogle — prawie półkule wystające z boków
		opt("Bulging", ...eyesPair(MOTH_SKULL, [[[0, 1.62, 0.02], [0.9, 0.02, -0.45], 0.3, 0.27, 0.4, MOTH_EYE_LOOK]])),
	] },
	{ id: "Ruff", options: [
		opt("Fluffy", P("wing", "Head", (o) => {
			for (let k = 0; k < 11; k++) { const d = sph((k / 11) * 360, 0); lock(o, [add([0, 1.44, 0.04], d, 0.3), add([0, 1.32, 0.04], d, 0.5), add([0, 1.16, 0.04], d, 0.6)], 0.27, 0.1, d, "fur", 0.35); }
			for (let k = 0; k < 10; k++) { const d = sph(((k + 0.5) / 10) * 360, 0); lock(o, [add([0, 1.3, 0.04], d, 0.36), add([0, 1.2, 0.04], d, 0.58), add([0, 1.08, 0.04], d, 0.66)], 0.3, 0.1, d, "fur", 0.35); }
		})),
		opt("Thin", P("wing", "Head", (o) => { for (let k = 0; k < 12; k++) { const d = sph((k / 12) * 360, 0); lock(o, [add([0, 1.32, 0.04], d, 0.32), add([0, 1.22, 0.04], d, 0.46), add([0, 1.1, 0.04], d, 0.52)], 0.15, 0.06, d, "fur", 0.5); } })),
		NONE,
		// DOPISANE: płaszcz — kryza szeroka na barkach i z tyłu, krótka z przodu
		opt("Mantle", P("wing", "Head", (o) => {
			for (let k = 0; k < 16; k++) { const d = sph((k / 16) * 360, 0), f = Math.max(0, -d[2]), r = lerp(0.85, 0.5, f); lock(o, [add([0, 1.38, 0.04], d, 0.3), add([0, 1.26, 0.04], d, r * 0.8), add([0, 1.1 + f * 0.05, 0.04], d, r)], 0.24, 0.08, d, "fur", 0.45); }
		})),
	] },
]);

// ── wspólne pomoce głów zwierzęcych ──
// profil przekroju: tablice pół-szerokości (X) i pół-wysokości (Y) na kolejnych stacjach ścieżki (interpolacja liniowa)
const prof = (W, Hh) => (s) => { const f = s * (W.length - 1), i = Math.min(Math.floor(f), W.length - 2), t = f - i; return [lerp(W[i], W[i + 1], t), lerp(Hh[i], Hh[i + 1], t)]; };
const OCT = { sides: 8, rot: Math.PI / 8, up: [0, 1, 0] }; // ośmiokąt: płaska góra, dół i boki — „klocek” z fazowanymi krawędziami
const RIDGE = { sides: 6, rot: 0, up: [1, 0, 0] }; // sześciokąt z ostrą krawędzią u góry i u dołu (dziób, pysk); size = [pół-wysokość, pół-szerokość]
// wysokość górnej ścianki loftu OCT w punkcie z (ścieżka wzdłuż −Z) — do sadzenia kolców / piór na czaszce
const topAt = (pts, H, z) => { for (let i = 0; i < pts.length - 1; i++) { const a = pts[i], b = pts[i + 1]; if ((z - a[2]) * (z - b[2]) <= 0) { const t = (z - a[2]) / (b[2] - a[2] || 1); return lerp(a[1], b[1], t) + lerp(H[i], H[i + 1], t) * 0.924; } } return pts.at(-1)[1] + H.at(-1) * 0.924; };
// pióro / płytka: liść w płaszczyźnie (oś szerokości ax, kierunek dir), grubość th — chunky, nigdy cieńsze niż 0,035
const plate = (o, base, ax, dir, w, l, th = 0.05, cell = "fur", n = 3) => sheet(o, leafShape(w, l, n), base, norm(ax), norm(dir), th, { cell });
// pióro-lotka: bryła o przekroju rombu (szerokość w, grubość th ≥ 0,4·w), profil liścia; czytelna pod każdym kątem (arkusz z boku znika)
// side = kierunek szerokości (np. [0,0,1] dla pióra stojącego — widać je z boku); ścieżka base → mid → tip
const quill = (o, base, mid, tip, w, th = w * 0.5, side = [0, 0, 1], cell = "fur") => loft(o, [base, mid, tip], (t) => { const k = Math.sin(Math.PI * Math.min(1, 0.22 + t * 0.9)) * (1 - 0.15 * t); return [w * k + 0.012, th * k + 0.012]; }, { sides: 4, per: 3, cell, up: cross(norm(sub(tip, base)), norm(side)) });
const disc = (r, n = 10) => Array.from({ length: n }, (_, k) => [Math.cos((k / n) * 2 * Math.PI) * r, Math.sin((k / n) * 2 * Math.PI) * r]);

// ── Gad (linia Gadzia) ── klinowata czaszka: płaski strop, szeroki zawias żuchwy, ciężkie łuki nadoczodołowe, oczy wysoko pod łukiem
const REP_P = [[0, 1.6, 0.7], [0, 1.64, 0.48], [0, 1.66, 0.22], [0, 1.66, -0.08], [0, 1.63, -0.3]], REP_W = [0.08, 0.34, 0.46, 0.47, 0.41], REP_H = [0.08, 0.3, 0.37, 0.36, 0.3];
const repTop = (z) => topAt(REP_P, REP_H, z);
const REP_SKULL = (o) => {
	loft(o, REP_P, prof(REP_W, REP_H), { ...OCT, cell: "smooth" }); // puszka mózgowa
	mirror((s) => blob(o, [s * 0.36, 1.37, 0.1], [0.21, 0.23, 0.3], { seg: 6, ring: 4, cell: "scale" })); // policzki / zawias żuchwy (najszerszy punkt głowy)
	loft(o, [[0, 1.25, 0.26], [0, 1.26, 0.0], [0, 1.29, -0.34]], prof([0.3, 0.4, 0.34], [0.12, 0.13, 0.11]), { ...OCT, cell: "scale" }); // tył żuchwy
	mirror((s) => loft(o, [[s * 0.1, 1.86, -0.52], [s * 0.3, 1.92, -0.42], [s * 0.42, 1.88, -0.2], [s * 0.38, 1.78, 0.0]], prof([0.08, 0.09, 0.075, 0.03], [0.055, 0.065, 0.08, 0.03]), { sides: 6, rot: 0, up: [0, 1, 0], cell: "chitin" })); // łuki nadoczodołowe — „gniewne V”
	mirror((s) => blob(o, [s * 0.47, 1.62, 0.18], [0.07, 0.1, 0.1], { seg: 6, ring: 3, cell: "chitin" })); // tarczka podbębenkowa (jak u legwana)
};
const REP_THROAT = (o) => {
	loft(o, [[0, 0.98, 0.1], [0, 1.12, 0.06], [0, 1.24, 0.0]], prof([0.3, 0.33, 0.3], [0.26, 0.3, 0.28]), { sides: 8, rot: Math.PI / 8, up: [0, 0, 1], cell: "scale" }); // szyja / gardło
	loft(o, [[0, 1.17, 0.12], [0, 1.18, -0.12], [0, 1.22, -0.34]], prof([0.27, 0.3, 0.24], [0.05, 0.06, 0.05]), { ...OCT, cell: "scale" }); // płytka podbródka
};
// pysk: górna szczęka (OCT), żuchwa, linia ust (maw) zawinięta w górę przy zawiasie, nozdrza; geometria wspólna dla wszystkich części opcji
const snoutGeo = (len, w, h, drop = 0.1) => {
	const z = (t) => -0.18 - (0.12 + len) * t;
	const up = { P: [[0, 1.64, z(0)], [0, 1.62 - drop * 0.3, z(0.45)], [0, 1.6 - drop * 0.7, z(0.85)], [0, 1.58 - drop, z(1)]], W: [0.4, lerp(0.4, w, 0.6), w, w * 0.72], H: [0.27, lerp(0.27, h, 0.6), h, h * 0.7] };
	const seamY = (i) => up.P[i][1] - up.H[i] * 0.924; // dolna ścianka górnej szczęki
	const lo = { P: [[0, 1.27, -0.3], [0, seamY(1) - 0.075, z(0.45)], [0, seamY(2) - 0.06, z(0.82)]], W: [0.33, up.W[1] * 0.92, w * 0.82], H: [0.1, 0.085, 0.07] };
	return { len, w, h, z, up, lo, seamY };
};
const snoutUpper = (g) => (o) => {
	loft(o, g.up.P, prof(g.up.W, g.up.H), { ...OCT, cell: "smooth" });
	loft(o, g.lo.P, prof(g.lo.W, g.lo.H), { ...OCT, cell: "scale" });
	mirror((s) => blob(o, [s * g.w * 0.42, g.up.P[3][1] + g.up.H[3] * 0.85, g.up.P[3][2] + 0.1], [0.06, 0.045, 0.07], { seg: 6, ring: 3, cell: "chitin" })); // garby nozdrzy
};
const snoutMaw = (g) => (o) => {
	const P = g.up.P.slice(0, 3).map((p, i) => [0, g.seamY(i) - 0.02, p[2]]);
	loft(o, P, prof(g.up.W.slice(0, 3).map((v) => v * 0.97), [0.03, 0.03, 0.03]), { ...OCT, cell: "chitin" }); // szpara ust widoczna z boku i z przodu
	mirror((s) => loft(o, [[s * 0.36, P[0][1], -0.2], [s * 0.44, 1.38, 0.0], [s * 0.5, 1.45, 0.12]], () => [0.03, 0.03], { sides: 4, cell: "chitin", up: [0, 1, 0] })); // kącik ust w górę (uśmiech gada)
	mirror((s) => blob(o, [s * g.w * 0.42, g.up.P[3][1] + g.up.H[3] * 0.95 + 0.03, g.up.P[3][2] + 0.06], [0.035, 0.03, 0.04], { seg: 6, ring: 3, cell: "chitin" })); // nozdrza
};
// zęby: kolce z linii ust w dół (górne) i w górę (dolne kły z przodu)
const snoutTeeth = (g, n, fang) => (o) => mirror((s) => {
	for (let k = 0; k < n; k++) {
		const t = 0.15 + (k / Math.max(1, n - 1)) * 0.65, i = t * 2, i0 = Math.floor(i), f = i - i0;
		const y = lerp(g.seamY(i0), g.seamY(Math.min(i0 + 1, 2)), f) - 0.02, x = s * lerp(g.up.W[i0], g.up.W[Math.min(i0 + 1, 2)], f) * 0.86, zz = lerp(g.up.P[i0][2], g.up.P[Math.min(i0 + 1, 2)][2], f);
		spike(o, [x, y + 0.02, zz], [x * 1.04, y - 0.085 - (k % 2) * 0.03, zz - 0.01], 0.032, { sides: 4, cell: "chitin" });
	}
	if (fang) spike(o, [s * g.w * 0.62, g.seamY(2) - 0.06, g.up.P[2][2] + 0.02], [s * g.w * 0.66, g.seamY(2) + 0.1, g.up.P[2][2] - 0.01], 0.04, { sides: 4, cell: "chitin" });
});
const snoutOpt = (id, g, teeth = 0, fang = false) => opt(id, P("scale", "Head", snoutUpper(g)), P("maw", "Head", snoutMaw(g)), ...(teeth || fang ? [P("pearl", "Head", snoutTeeth(g, teeth, fang))] : []));
const REP_EYE = (s) => [s * 0.39, 1.75, -0.3], REP_EDIR = (s) => norm([s * 0.85, 0.12, -0.52]);
const repTang = (s) => norm([0.52, 0, s * 0.85]); // pozioma styczna oka (w tył)
head("Reptilian", [P("scale", "Head", REP_SKULL), P("underside", "Head", REP_THROAT)], [
	{ id: "Snout", options: [
		snoutOpt("Short", snoutGeo(0.42, 0.3, 0.2)),
		snoutOpt("Long", snoutGeo(0.78, 0.24, 0.16, 0.14), 4),
		snoutOpt("Blunt", snoutGeo(0.36, 0.38, 0.24, 0.06), 0, true),
		snoutOpt("Croc", snoutGeo(0.7, 0.33, 0.15, 0.16), 5, true), // nowa (dopisana na końcu)
	] },
	{ id: "Crest", options: [
		opt("Spines", P("accent", "Head", (o) => { const hs = [0.16, 0.24, 0.3, 0.3, 0.25, 0.19, 0.13]; hs.forEach((hh, k) => { const z = -0.14 + k * 0.125, y = repTop(z) - 0.04; spike(o, [0, y, z], [0, y + hh, z + hh * 0.6], 0.12, { sides: 4, cell: "chitin", flat: 0.4, up: [1, 0, 0] }); }); })),
		opt("Frill", P("accent", "Head", (o) => mirror((s) => sheet(o, fanShape(0.62, 0.7, 5), [s * 0.3, 1.3, 0.26], norm([s, 0, 0.35]), norm([0, 1, 0.45]), 0.045, { cell: "membrane" })))),
		opt("Horns", P("accent", "Head", (o) => mirror((s) => {
			loft(o, [[s * 0.3, 1.92, 0.0], [s * 0.42, 2.08, 0.28], [s * 0.48, 2.1, 0.58], [s * 0.46, 1.97, 0.82]], (t) => [0.11 * (1 - t) + 0.016, 0.1 * (1 - t) + 0.016], { sides: 6, per: 3, cell: "chitin", up: [0, 0, 1] });
			spike(o, [s * 0.46, 1.34, 0.22], [s * 0.7, 1.28, 0.5], 0.075, { sides: 5 }); // kolce policzkowe — sylwetka z przodu
			spike(o, [s * 0.44, 1.93, -0.18], [s * 0.54, 2.06, -0.06], 0.055, { sides: 4 }); // guzek nad okiem
		}))),
		NONE,
		opt("Crown", P("accent", "Head", (o) => { for (let k = 0; k < 7; k++) { const a = lerp(-1.35, 1.35, k / 6), b = [Math.sin(a) * 0.38, 1.86 - Math.abs(Math.sin(a)) * 0.2, 0.16 + Math.cos(a) * 0.28], L = k === 3 ? 1.6 : 1.3; spike(o, b, add(b, [Math.sin(a) * 0.26 * L, 0.24 * L, Math.cos(a) * 0.3 * L]), 0.09, { sides: 5 }); } })), // nowa: korona rogów (jaszczurka rogata)
		opt("Casque", P("accent", "Head", (o) => sheet(o, [[-0.42, 0], [0.5, 0], [0.62, 0.56], [0.3, 0.42], [-0.12, 0.17]], [0, 1.9, 0.0], [0, 0, 1], [0, 1, 0], 0.11, { cell: "chitin" }))), // nowa: hełm kameleona
	] },
	{ id: "Eyes", options: [
		opt("Slit", P("eye", "Head", (o) => mirror((s) => blob(o, REP_EYE(s), [0.12, 0.11, 0.12], { seg: 10, ring: 6, axis: REP_EDIR(s), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => blob(o, add(REP_EYE(s), REP_EDIR(s), 0.1), [0.035, 0.085, 0.022], { seg: 6, ring: 3, cell: "chitin" })))),
		opt("Round", P("eye", "Head", (o) => mirror((s) => blob(o, REP_EYE(s), [0.125, 0.12, 0.125], { seg: 10, ring: 6, axis: REP_EDIR(s), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => blob(o, add(REP_EYE(s), REP_EDIR(s), 0.1), [0.055, 0.035, 0.055], { seg: 6, ring: 3, axis: REP_EDIR(s), cell: "chitin" })))),
		opt("Glare", P("pupil", "Head", (o) => mirror((s) => blob(o, REP_EYE(s), [0.12, 0.1, 0.12], { seg: 8, ring: 4, axis: REP_EDIR(s), cell: "chitin" }))), P("eyeGlow", "Head", (o) => mirror((s) => { const c = add(REP_EYE(s), REP_EDIR(s), 0.085); loft(o, [add(add(c, repTang(s), -0.11), [0, -0.035, 0]), add(add(c, repTang(s), 0.11), [0, 0.03, 0])], () => [0.03, 0.022], { sides: 4, cell: "crystal", up: [0, 1, 0] }); }))), // nowa: żarzące się szparki w ciemnym oczodole
		opt("Turret", P("scale", "Head", (o) => mirror((s) => loft(o, [add(REP_EYE(s), REP_EDIR(s), -0.05), add(REP_EYE(s), REP_EDIR(s), 0.08), add(REP_EYE(s), REP_EDIR(s), 0.15)], prof([0.14, 0.12, 0.075], [0.14, 0.12, 0.075]), { sides: 8, cell: "scale", up: [0, 1, 0] }))), P("eye", "Head", (o) => mirror((s) => blob(o, add(REP_EYE(s), REP_EDIR(s), 0.15), [0.07, 0.07, 0.04], { seg: 8, ring: 4, axis: REP_EDIR(s), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => blob(o, add(REP_EYE(s), REP_EDIR(s), 0.185), [0.03, 0.03, 0.015], { seg: 6, ring: 3, axis: REP_EDIR(s), cell: "chitin" })))), // nowa: oko kameleona
	] },
]);

// ── Ptak (linia Ptasia) ── czaszka-jajo z płaskim czołem, łuk brwiowy nad okiem (drapieżny wzrok), łuski piór, kryza na gardle, kępka na karku
const BIRD_P = [[0, 1.64, 0.66], [0, 1.67, 0.4], [0, 1.65, 0.12], [0, 1.63, -0.18], [0, 1.6, -0.36]], BIRD_W = [0.08, 0.4, 0.5, 0.46, 0.34], BIRD_H = [0.08, 0.4, 0.46, 0.42, 0.3];
const birdTop = (z) => topAt(BIRD_P, BIRD_H, z);
const BIRD_SKULL = (o) => {
	loft(o, BIRD_P, prof(BIRD_W, BIRD_H), { ...OCT, cell: "smooth" });
	mirror((s) => blob(o, [s * 0.3, 1.42, 0.02], [0.24, 0.26, 0.32], { seg: 6, ring: 4, cell: "feather" })); // policzki
	mirror((s) => loft(o, [[s * 0.08, 1.84, -0.43], [s * 0.26, 1.9, -0.38], [s * 0.38, 1.9, -0.2], [s * 0.37, 1.84, 0.0]], prof([0.08, 0.085, 0.07, 0.03], [0.055, 0.06, 0.05, 0.03]), { sides: 6, rot: 0, up: [0, 1, 0], cell: "fur" })); // łuk brwiowy — opada ku dziobowi
	for (const [x, l, y] of [[0, 0.62, 1.9], [-0.2, 0.46, 1.78], [0.2, 0.46, 1.78], [-0.3, 0.34, 1.6], [0.3, 0.34, 1.6]]) quill(o, [x, y, 0.3], [x * 1.25, y + 0.02, 0.3 + l * 0.5], [x * 1.5, y - 0.1, 0.3 + l], 0.15, 0.075, [1, 0, 0]); // kępka na karku
};
const BIRD_RUFF = (o) => {
	loft(o, [[0, 0.98, 0.1], [0, 1.12, 0.06], [0, 1.3, 0.02]], prof([0.3, 0.32, 0.32], [0.26, 0.3, 0.3]), { sides: 8, rot: Math.PI / 8, up: [0, 0, 1], cell: "feather" }); // szyja
	for (let k = 0; k < 9; k++) { const a = lerp(-2.3, 2.3, k / 8), d = [Math.sin(a), 0, -Math.cos(a)], b = [d[0] * 0.3, 1.3, 0.04 + d[2] * 0.27], l = 0.24 - (k % 2) * 0.05; quill(o, b, add(b, [d[0] * 0.07, -l * 0.5, d[2] * 0.07]), add(b, [d[0] * 0.12, -l, d[2] * 0.12 + 0.03]), 0.1, 0.05, [Math.cos(a), 0, Math.sin(a)]); } // kryza / pióra gardła
};const BIRD_EYE = (s) => [s * 0.33, 1.73, -0.33], BIRD_EDIR = (s) => norm([s * 0.75, 0.1, -0.65]);
// dziób: górna szczęka (ostra krawędź grzbietu), żuchwa, szpara (maw); listy [punkt, pół-wysokość, pół-szerokość]
const beakPart = (stations) => (o) => loft(o, stations.map((st) => st[0]), (s) => { const f = s * (stations.length - 1), i = Math.min(Math.floor(f), stations.length - 2), t = f - i; return [lerp(stations[i][1], stations[i + 1][1], t), lerp(stations[i][2], stations[i + 1][2], t)]; }, { ...RIDGE, cell: "smooth" });
const beakOpt = (id, upper, lower, extra = []) => {
	const gapY = upper[0][0][1] - upper[0][1] + 0.005, gapZ = lower.at(-1)[0][2] + 0.04;
	const maw = P("maw", "Head", (o) => loft(o, [[0, gapY, -0.28], [0, gapY - 0.005, gapZ]], (t) => [0.016, lerp(upper[0][2] * 0.98, 0.04, t)], { ...RIDGE, cell: "chitin" }));
	return opt(id, P("beak", "Head", (o) => { beakPart(upper)(o); beakPart(lower)(o); }), maw, ...extra);
};
head("Avian", [P("feather", "Head", BIRD_SKULL, { striped: true }), P("feather", "Head", BIRD_RUFF, { striped: true })], [
	{ id: "Beak", options: [
		beakOpt("Hooked",
			[[[0, 1.66, -0.28], 0.17, 0.18], [[0, 1.68, -0.46], 0.15, 0.14], [[0, 1.64, -0.62], 0.12, 0.1], [[0, 1.54, -0.74], 0.09, 0.07], [[0, 1.42, -0.8], 0.055, 0.045], [[0, 1.3, -0.76], 0.008, 0.008]],
			[[[0, 1.43, -0.3], 0.06, 0.15], [[0, 1.42, -0.48], 0.045, 0.1], [[0, 1.43, -0.6], 0.01, 0.03]],
			[P("pupil", "Head", beakPart([[[0, 1.42, -0.8], 0.055, 0.045], [[0, 1.36, -0.8], 0.035, 0.03], [[0, 1.3, -0.76], 0.008, 0.008]])), P("beak", "Head", (o) => loft(o, [[0, 1.69, -0.24], [0, 1.69, -0.36]], () => [0.2, 0.2], { ...RIDGE, cell: "smooth" }))]), // woskówka
		beakOpt("Short",
			[[[0, 1.65, -0.28], 0.16, 0.17], [[0, 1.64, -0.46], 0.13, 0.13], [[0, 1.6, -0.62], 0.07, 0.07], [[0, 1.57, -0.72], 0.008, 0.008]],
			[[[0, 1.43, -0.3], 0.07, 0.14], [[0, 1.44, -0.5], 0.05, 0.09], [[0, 1.5, -0.64], 0.01, 0.02]]),
		beakOpt("Long",
			[[[0, 1.63, -0.28], 0.12, 0.13], [[0, 1.61, -0.66], 0.08, 0.08], [[0, 1.57, -1.0], 0.045, 0.045], [[0, 1.53, -1.22], 0.006, 0.006]],
			[[[0, 1.47, -0.3], 0.05, 0.11], [[0, 1.48, -0.78], 0.035, 0.06], [[0, 1.5, -1.1], 0.006, 0.01]]),
		beakOpt("Raven", // nowa: ciężki, łukowaty dziób kruka + szczecinki nosowe
			[[[0, 1.68, -0.28], 0.17, 0.17], [[0, 1.7, -0.48], 0.14, 0.13], [[0, 1.64, -0.68], 0.09, 0.08], [[0, 1.52, -0.84], 0.008, 0.008]],
			[[[0, 1.43, -0.3], 0.07, 0.15], [[0, 1.43, -0.56], 0.05, 0.1], [[0, 1.48, -0.74], 0.01, 0.02]],
			[P("feather", "Head", (o) => { for (const x of [-0.09, 0, 0.09]) quill(o, [x, 1.84, -0.3], [x * 1.1, 1.82, -0.42], [x * 1.2, 1.76, -0.54], 0.075, 0.035, [1, 0, 0]); })]),
		beakOpt("Hornbill", // nowa: zakrzywiony dziób z hełmem (kolor akcentu)
			[[[0, 1.62, -0.28], 0.15, 0.15], [[0, 1.6, -0.6], 0.11, 0.1], [[0, 1.5, -0.88], 0.06, 0.055], [[0, 1.36, -1.0], 0.008, 0.008]],
			[[[0, 1.45, -0.3], 0.055, 0.13], [[0, 1.42, -0.62], 0.04, 0.08], [[0, 1.36, -0.86], 0.008, 0.015]],
			[P("accent", "Head", (o) => loft(o, [[0, 1.78, -0.3], [0, 1.86, -0.5], [0, 1.82, -0.7]], prof([0.1, 0.09, 0.02], [0.08, 0.09, 0.01]), { ...OCT, cell: "chitin" }))]),
	] },
	{ id: "Crest", options: [
		opt("Plume", P("accent", "Head", (o) => { for (const [x, l, back] of [[0, 0.85, 0.3], [-0.1, 0.66, 0.42], [0.1, 0.66, 0.42]]) { const b = [x, birdTop(-0.05) - 0.06, -0.05]; quill(o, b, add(b, [x * 0.8, l * 0.5, back * l * 0.3]), add(b, [x * 2, l, back * l]), 0.14, 0.07); } }, { striped: true })),
		opt("Crown", P("accent", "Head", (o) => { for (let k = 0; k < 7; k++) { const a = (k - 3) * 0.34, l = 0.48 - Math.abs(k - 3) * 0.05, b = [Math.sin(a) * 0.16, birdTop(-0.1) - 0.05, -0.1 + Math.abs(a) * 0.12], d = [Math.sin(a) * 1.2, 1, 0.3]; quill(o, b, add(b, norm(d), l * 0.5), add(b, norm(d), l), 0.075, 0.045, [Math.cos(a), 0, -Math.sin(a) * 0.3]); } }, { striped: true })),
		opt("Swept", P("accent", "Head", (o) => { for (let k = 0; k < 5; k++) { const x = (k - 2) * 0.12, z = -0.3 + Math.abs(k - 2) * 0.07, l = 1.0 - Math.abs(k - 2) * 0.16, b = [x, birdTop(z) - 0.04, z]; quill(o, b, add(b, [x * 0.4, 0.18, l * 0.5]), add(b, [x * 0.8, 0.22 + 0.06 * (2 - Math.abs(k - 2)), l]), 0.11, 0.055, [1, 0, 0]); } }, { striped: true })),
		NONE,
		opt("Tufts", P("accent", "Head", (o) => mirror((s) => { const b = [s * 0.3, 1.9, -0.14]; quill(o, b, add(b, [s * 0.16, 0.22, 0.06]), add(b, [s * 0.3, 0.46, 0.18]), 0.12, 0.06); const c = [s * 0.38, 1.86, -0.02]; quill(o, c, add(c, [s * 0.16, 0.14, 0.08]), add(c, [s * 0.32, 0.3, 0.2]), 0.09, 0.05); }), { striped: true })), // nowa: „uszy” sowy
	] },
	{ id: "Eyes", options: [
		opt("Round", P("eye", "Head", (o) => mirror((s) => blob(o, BIRD_EYE(s), [0.12, 0.12, 0.12], { seg: 10, ring: 6, axis: BIRD_EDIR(s), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => blob(o, add(BIRD_EYE(s), BIRD_EDIR(s), 0.1), [0.055, 0.035, 0.055], { seg: 6, ring: 3, axis: BIRD_EDIR(s), cell: "chitin" })))),
		opt("Sharp", P("eye", "Head", (o) => mirror((s) => blob(o, BIRD_EYE(s), [0.11, 0.1, 0.11], { seg: 10, ring: 6, axis: BIRD_EDIR(s), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => { blob(o, add(BIRD_EYE(s), BIRD_EDIR(s), 0.09), [0.045, 0.03, 0.045], { seg: 6, ring: 3, axis: BIRD_EDIR(s), cell: "chitin" }); sheet(o, [[-0.065, 0], [0.065, 0], [0.04, -0.2], [0, -0.25], [-0.045, -0.15]], add(BIRD_EYE(s), BIRD_EDIR(s), 0.03), norm([0.6, 0, s * 0.8]), [0, 1, 0], 0.04, { cell: "fur" }); }))), // pręga wąsowa sokoła
		opt("Owl", P("underside", "Head", (o) => mirror((s) => sheet(o, disc(0.25, 10), add([s * 0.21, 1.66, -0.33], [0, 0, 0]), norm([1, 0, s * 0.25]), [0, 1, 0], 0.05, { cell: "fur" }))), P("eye", "Head", (o) => mirror((s) => blob(o, [s * 0.21, 1.68, -0.37], [0.14, 0.14, 0.08], { seg: 10, ring: 6, axis: norm([s * 0.25, 0, -1]), cell: "crystal" }))), P("pupil", "Head", (o) => mirror((s) => blob(o, [s * 0.21, 1.68, -0.445], [0.07, 0.07, 0.02], { seg: 8, ring: 3, axis: norm([s * 0.25, 0, -1]), cell: "chitin" })))), // nowa: tarcza twarzowa sowy
		opt("Glare", P("pupil", "Head", (o) => mirror((s) => blob(o, BIRD_EYE(s), [0.12, 0.1, 0.12], { seg: 8, ring: 4, axis: BIRD_EDIR(s), cell: "chitin" }))), P("eyeGlow", "Head", (o) => mirror((s) => { const c = add(BIRD_EYE(s), BIRD_EDIR(s), 0.085), tg = norm([0.65, 0, s * 0.75]); loft(o, [add(add(c, tg, -0.1), [0, -0.03, 0]), add(add(c, tg, 0.1), [0, 0.03, 0])], () => [0.03, 0.022], { sides: 4, cell: "crystal", up: [0, 1, 0] }); }))), // nowa
	] },
]);


// Kryształowiec: twarz z kryształu — płaska maska z przodu (z = −0,55, x ±0,44, y 1,44…1,76), nawis brwi, płyty policzkowe, żuchwa.
// Wszystkie kształty mają tę samą maskę, więc oczy (osobny slot) zawsze leżą na ściance, a nie w powietrzu.
const sym = (list) => list.flatMap(([x, y, z]) => (x === 0 ? [[0, y, z]] : [[-x, y, z], [x, y, z]]));
const CK_FACE = sym([[0.44, 1.76, -0.55], [0.44, 1.44, -0.55], [0.58, 1.42, -0.32], [0.36, 1.12, -0.4], [0.14, 1.0, -0.46], [0.6, 1.78, -0.3]]);
const CK_SKULL = sym([[0.34, 2.04, -0.42], [0, 2.1, -0.45], [0.2, 2.18, 0], [0.38, 2.02, 0.36], [0, 1.98, 0.56], [0.62, 1.62, 0.2], [0.34, 1.3, 0.5], [0, 1.12, 0.36], [0.4, 1.06, 0.1]]);
const CK_BROW = sym([[0.5, 1.74, -0.5], [0.46, 1.86, -0.47], [0.22, 1.78, -0.66], [0, 1.72, -0.66], [0.2, 1.9, -0.56], [0, 1.88, -0.6]]); // V w dół = groźne brwi
const CK_JAW = sym([[0.3, 1.28, -0.56], [0.36, 1.12, -0.46], [0.14, 0.98, -0.52], [0, 0.98, -0.56], [0, 1.3, -0.6], [0.3, 1.2, -0.36], [0.12, 1.02, -0.36]]);
const ckFace = (o, cell) => { hull(o, CK_BROW, { cell }); hull(o, CK_JAW, { cell }); mirror((s) => slab(o, [s * 0.4, 1.36, -0.53], [s * 0.55, -0.15, -1], [0, 1, 0], 0.26, 0.16, 0.1, { bevel: 0.35, cell })); };
const crystalShape = {
	Faceted: (o) => { hull(o, [...CK_FACE, ...CK_SKULL]); ckFace(o); },
	Spire: (o) => { hull(o, [...CK_FACE, ...sym([[0.29, 1.95, -0.5], [0.58, 1.95, 0], [0.29, 1.95, 0.5], [0.25, 2.25, -0.43], [0.5, 2.25, 0], [0.25, 2.25, 0.43], [0.4, 1.06, 0.1], [0.34, 1.3, 0.5], [0, 1.12, 0.36]]), [0, 2.72, 0.12]]); ckFace(o); },
	Cluster: (o) => { hull(o, [...CK_FACE, ...CK_SKULL.map(([x, y, z]) => [x, Math.min(y, 1.98), z])]); ckFace(o); druse(o, [0, 1.55, 0.1], [[[0, 1, 0.3], 0.85, 0.2], [[0.6, 0.9, 0.15], 0.7, 0.16], [[-0.6, 0.9, 0.15], 0.7, 0.16], [[0.3, 0.75, 0.7], 0.65, 0.14, 5], [[-0.3, 0.75, 0.7], 0.65, 0.14, 5]], { sink: 0.35 }); },
};
// dopisane kształty (nowe opcje na końcu listy — numery zapisanych opcji się nie zmieniają)
const CK_EXTRA = {
	Hopper: (o) => { // bizmut: schodkowe ramy jak w krysztale lejkowatym, czysty voxel
		box(o, [0, 1.52, 0], [1.12, 0.96, 1.1]);
		for (const [y, r, t] of [[2.07, 0.54, 0.16], [2.19, 0.4, 0.14], [2.3, 0.26, 0.12]]) { box(o, [0, y, -r + t / 2], [2 * r, 0.12, t]); box(o, [0, y, r - t / 2], [2 * r, 0.12, t]); mirror((s) => box(o, [s * (r - t / 2), y, 0], [t, 0.12, 2 * r - 2 * t])); }
		mirror((s) => { box(o, [s * 0.6, 1.62, 0.05], [0.1, 0.5, 0.8]); box(o, [s * 0.66, 1.58, 0.1], [0.06, 0.3, 0.5]); box(o, [s * 0.4, 1.36, -0.58], [0.24, 0.14, 0.08]); });
		box(o, [0, 1.81, -0.6], [0.98, 0.1, 0.14]); box(o, [0, 1.14, -0.56], [0.62, 0.18, 0.12]);
	},
};
head("Crystalkin", [], [
	{ id: "Shape", options: [
		...Object.entries(crystalShape).map(([id, fn]) => opt(id, P("crystal", "Head", fn))),
		opt("Hopper", P("crystal", "Head", CK_EXTRA.Hopper)),
		opt("Geode",
			P("stone", "Head", (o) => { hull(o, [...CK_FACE.map(([x, y, z]) => [x * 1.05, y, Math.max(z, -0.44)]), ...CK_SKULL.map(([x, y, z]) => [x * 1.05, y + 0.02, z * 1.04])], { cell: "rock" }); hull(o, CK_BROW, { cell: "rock" }); hull(o, CK_JAW, { cell: "rock" }); }),
			P("crystal", "Head", (o) => { hull(o, sym([[0.42, 1.74, -0.55], [0.42, 1.44, -0.55], [0.3, 1.78, -0.4], [0.3, 1.4, -0.4], [0, 1.36, -0.5], [0, 1.82, -0.5], [0, 1.6, -0.6]])); druse(o, [0, 1.7, 0.15], [[[0, 1, 0.1], 0.6, 0.16], [[0.5, 1, 0.3], 0.5, 0.13, 5], [[-0.5, 1, 0.3], 0.5, 0.13, 5], [[0.2, 0.8, 0.8], 0.45, 0.12, 5], [[-0.2, 0.8, 0.8], 0.45, 0.12, 5], [[0, 0.5, 1], 0.4, 0.1, 5]], { sink: 0.4 }); })),
	] },
	{ id: "Crystals", options: [
		opt("Crown", P("crystal", "Head", (o) => { for (let k = 0; k < 7; k++) { const a = (k / 7) * 2 * Math.PI, c = Math.cos(a); shard(o, [Math.sin(a) * 0.34, 1.95, -c * 0.34], [Math.sin(a) * 0.4, 1, -c * 0.4], 0.42 + 0.22 * (c > 0 ? c : 0), 0.1 + 0.03 * (k % 2), { sides: 5 }); } })),
		opt("Side", P("crystal", "Head", (o) => mirror((s) => druse(o, [s * 0.45, 1.75, 0.05], [[[s, 0.55, 0.15], 0.6, 0.13], [[s, 0.15, 0.35], 0.42, 0.1, 5], [[s * 0.7, 0.9, 0.2], 0.38, 0.09, 5]])))),
		opt("Back", P("crystal", "Head", (o) => druse(o, [0, 1.55, 0.3], [[[0, 0.75, 1], 0.75, 0.14], [[0.35, 0.6, 1], 0.6, 0.12, 5], [[-0.35, 0.6, 1], 0.6, 0.12, 5], [[0.2, 0.2, 1], 0.45, 0.1, 5], [[-0.2, 0.2, 1], 0.45, 0.1, 5]]))),
		NONE,
		opt("Horns", P("crystal", "Head", (o) => mirror((s) => loft(o, [[s * 0.32, 1.9, -0.22], [s * 0.48, 2.2, -0.08], [s * 0.6, 2.38, 0.2], [s * 0.64, 2.4, 0.52]], (t) => [0.13 * (1 - t) + 0.01, 0.11 * (1 - t) + 0.01], { sides: 5, cell: "gem", up: [s, 0, 0], facetUV: true })))),
		opt("Halo", P("crystal", "Head", (o) => { const c = [0, 1.9, 0.75], ax = [1, 0, 0], ay = norm([0, 1, 0.35]), n = cross(ax, ay); for (let k = 0; k < 9; k++) { const a = (k / 9) * 2 * Math.PI, d = add(mul(ax, Math.cos(a)), ay, Math.sin(a)), p = add(c, d, 0.62), L = 0.32 + 0.14 * (k % 2), e = cross(d, n); hull(o, [add(p, d, L * 0.6), add(p, d, -L * 0.4), add(p, n, 0.07), add(p, n, -0.07), add(p, e, 0.08), add(p, e, -0.08)]); } })),
	] },
	{ id: "Eyes", options: [
		opt("Slits", P("eyeGlow", "Head", (o) => mirror((s) => sheet(o, [[-0.14, -0.04], [0.12, 0.0], [0.15, 0.07], [-0.12, 0.03]], [s * 0.22, 1.6, -0.56], [s, 0, 0], [0, 1, 0], 0.03, { cell: "crystal" })))),
		opt("Gems", P("eyeGlow", "Head", (o) => mirror((s) => gem(o, [s * 0.22, 1.6, -0.53], [0, 0, -1], 0.13, 0.075, { sides: 4, rot: 0 })))),
		opt("Visor", P("eyeGlow", "Head", (o) => sheet(o, [[-0.4, 0.06], [-0.06, 0.0], [0, -0.03], [0.06, 0.0], [0.4, 0.06], [0.38, 0.12], [0, 0.06], [-0.38, 0.12]], [0, 1.56, -0.56], [1, 0, 0], [0, 1, 0], 0.03, { cell: "crystal" }))),
		opt("Cyclops", P("eyeGlow", "Head", (o) => gem(o, [0, 1.6, -0.52], [0, 0, -1], 0.16, 0.14, { sides: 6, rot: 0 }))),
		opt("Fissure", P("eyeGlow", "Head", (o) => mirror((s) => { gem(o, [s * 0.21, 1.61, -0.53], [0, 0, -1], 0.1, 0.06, { sides: 4, rot: 0 }); loft(o, [[s * 0.24, 1.74, -0.56], [s * 0.2, 1.64, -0.565], [s * 0.27, 1.52, -0.565], [s * 0.22, 1.42, -0.56], [s * 0.3, 1.3, -0.53]], (t) => [0.022 * (1 - t) + 0.01, 0.018], { sides: 3, cell: "crystal", up: [0, 0, -1] }); }))),
	] },
]);

// ── zapis siatek ──
function flatten(tris, center) {
	const pos = [], nrm = [], uv = [], ind = [];
	for (const t of tris) {
		const n = norm(cross(sub(t.p[1], t.p[0]), sub(t.p[2], t.p[0])));
		for (let k = 0; k < 3; k++) { ind.push(pos.length / 3); pos.push(...sub(t.p[k], center)); nrm.push(...n); uv.push(...t.uv[k]); }
	}
	return { pos, nrm, uv, ind };
}
function writeGlbMulti(file, items) {
	const views = [], chunks = [];
	let off = 0;
	const push = (b) => { views.push({ buffer: 0, byteOffset: off, byteLength: b.length }); chunks.push(b); const pad = (4 - (b.length % 4)) % 4; if (pad) chunks.push(Buffer.alloc(pad)); off += b.length + pad; return views.length - 1; };
	const json = { asset: { version: "2.0", generator: "Nethermaw traitgen" }, scene: 0, scenes: [{ nodes: items.map((_, i) => i) }], nodes: [], meshes: [], materials: [], textures: [], samplers: [{ magFilter: 9728, minFilter: 9728 }], images: [], accessors: [], bufferViews: views };
	items.forEach((it, n) => {
		const Pp = Float32Array.from(it.q.pos), N = Float32Array.from(it.q.nrm), U = Float32Array.from(it.q.uv), I = Uint32Array.from(it.q.ind);
		const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
		for (let k = 0; k < Pp.length; k += 3) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], Pp[k + a]); mx[a] = Math.max(mx[a], Pp[k + a]); }
		const a0 = json.accessors.length;
		json.accessors.push(
			{ bufferView: push(Buffer.from(Pp.buffer)), componentType: 5126, count: Pp.length / 3, type: "VEC3", min: mn, max: mx },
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
// tekstura w paczce ×4 (najbliższy sąsiad): Roblox kompresuje mapy SurfaceAppearance blokami 4×4 — każdy teksel = jednolity blok, piksele nie rozmywają się
const UPS = 4;
const pngBytes = (img) => {
	const W = TEX * UPS, big = Buffer.alloc(W * W * 4);
	for (let y = 0; y < W; y++) for (let x = 0; x < W; x++) img.copy(big, (y * W + x) * 4, (Math.floor(y / UPS) * TEX + Math.floor(x / UPS)) * 4, (Math.floor(y / UPS) * TEX + Math.floor(x / UPS)) * 4 + 4);
	const f = path.join(__dirname, ".tmp.png"); writePng(f, W, W, big); const b = fs.readFileSync(f); fs.unlinkSync(f); return b;
};

// ── podgląd: prosty rasteryzator (z-bufor, płaskie światło, tekstura × kolor) ──
const PREVIEW = { skin: [196, 150, 120], fur: [150, 105, 70], feather: [150, 105, 70], scale: [80, 120, 70], chitin: [70, 50, 40], wing: [180, 170, 150], fin: [70, 150, 150], cap: [140, 80, 50], capSpots: [235, 225, 200], capGill: [225, 205, 180], leaf: [80, 140, 60], flower: [240, 150, 190], flowerCore: [240, 200, 80], crystal: [170, 210, 240], compound: [120, 170, 80], spiderEye: [40, 20, 40], pearl: [240, 235, 245], moss: [70, 110, 50], eye: [110, 190, 90], eyeGlow: [150, 240, 255], accent: [150, 105, 70], pupil: [25, 18, 25], maw: [60, 30, 35], beak: [215, 170, 70], heartstone: [200, 40, 50], stone: [92, 88, 96] };
function bodyTris(noHead = false) {
	const out = [], box = (c, s, col) => { const h = mul(s, 0.5); const v = (x, y, z) => add(c, [x * h[0], y * h[1], z * h[2]]); const F = [[[1, -1, -1], [1, 1, -1], [1, 1, 1], [1, -1, 1]], [[-1, -1, 1], [-1, 1, 1], [-1, 1, -1], [-1, -1, -1]], [[-1, 1, -1], [-1, 1, 1], [1, 1, 1], [1, 1, -1]], [[-1, -1, 1], [-1, -1, -1], [1, -1, -1], [1, -1, 1]], [[-1, -1, -1], [-1, 1, -1], [1, 1, -1], [1, -1, -1]], [[1, -1, 1], [1, 1, 1], [-1, 1, 1], [-1, -1, 1]]]; for (const f of F) { const q = f.map((p) => v(...p)); out.push({ p: [q[0], q[1], q[2]], col }, { p: [q[0], q[2], q[3]], col }); } };
	box([0, 0, 0], [2, 2, 1], [62, 72, 92]); box([1.5, 0, 0], [1, 2, 1], [84, 96, 120]); box([-1.5, 0, 0], [1, 2, 1], [84, 96, 120]);
	box([0.5, -2, 0], [1, 2, 1], [58, 44, 36]); box([-0.5, -2, 0], [1, 2, 1], [58, 44, 36]);
	if (noHead) return out;
	const n = 16, c = PARTS.Head;
	for (let i = 0; i < n; i++) { const a0 = (i / n) * 2 * Math.PI, a1 = ((i + 1) / n) * 2 * Math.PI, p = (a, y) => [c[0] + Math.sin(a) * HEAD_R, y, c[2] - Math.cos(a) * HEAD_R]; const A = p(a0, 0.9), B = p(a1, 0.9), C = p(a1, HEAD_TOP), D = p(a0, HEAD_TOP), sk = [222, 178, 142]; out.push({ p: [A, C, B], col: sk }, { p: [A, D, C], col: sk }, { p: [D, [0, HEAD_TOP, 0], C], col: sk }); }
	// oczy i usta w podglądzie (orientacja przodu)
	for (const s of [-1, 1]) out.push({ p: [[s * 0.2 - 0.06, 1.55, -0.605], [s * 0.2 + 0.06, 1.55, -0.605], [s * 0.2, 1.47, -0.605]], col: [40, 30, 40] });
	out.push({ p: [[-0.12, 1.22, -0.605], [0.12, 1.22, -0.605], [0, 1.19, -0.605]], col: [120, 60, 60] });
	return out;
}
function render(traitTris, tex, { W = 360, yaw = 0, pitch = 10, dist = 10, cy = 0.6, noHead = false }) {
	const img = Buffer.alloc(W * W * 4), zb = new Float32Array(W * W).fill(1e9);
	for (let i = 0; i < W * W; i++) { img[i * 4] = 24; img[i * 4 + 1] = 22; img[i * 4 + 2] = 32; img[i * 4 + 3] = 255; }
	const ya = yaw * Math.PI / 180, pa = pitch * Math.PI / 180;
	const eye = [Math.sin(ya) * Math.cos(pa) * dist, cy + Math.sin(pa) * dist, -Math.cos(ya) * Math.cos(pa) * dist], tgt = [0, cy, 0];
	const fw = norm(sub(tgt, eye)), rt = norm(cross([0, 1, 0], fw)), up = cross(fw, rt), F = W * 1.9;
	const proj = (p) => { const d = sub(p, eye), z = dot(d, fw); return [W / 2 - (dot(d, rt) * F) / z, W / 2 - (dot(d, up) * F) / z, z]; };
	const light = norm([-0.4, 0.8, -0.5]);
	const draw = (t, shade) => {
		const n = norm(cross(sub(t.p[1], t.p[0]), sub(t.p[2], t.p[0])));
		if (dot(n, sub(t.p[0], eye)) >= 0 && !t.double) return; // tył — Roblox go nie rysuje (szablony mają DoubleSided, więc i tak sprawdzamy oba)
		const l = 0.45 + 0.55 * Math.abs(dot(n, light)) * (dot(n, light) > 0 ? 1 : 0.55);
		const s = t.p.map(proj);
		const x0 = Math.max(0, Math.floor(Math.min(s[0][0], s[1][0], s[2][0]))), x1 = Math.min(W - 1, Math.ceil(Math.max(s[0][0], s[1][0], s[2][0])));
		const y0 = Math.max(0, Math.floor(Math.min(s[0][1], s[1][1], s[2][1]))), y1 = Math.min(W - 1, Math.ceil(Math.max(s[0][1], s[1][1], s[2][1])));
		const area = (s[1][0] - s[0][0]) * (s[2][1] - s[0][1]) - (s[2][0] - s[0][0]) * (s[1][1] - s[0][1]);
		if (Math.abs(area) < 1e-9) return;
		for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
			const b1 = ((x + 0.5 - s[0][0]) * (s[2][1] - s[0][1]) - (s[2][0] - s[0][0]) * (y + 0.5 - s[0][1])) / area;
			const b2 = ((s[1][0] - s[0][0]) * (y + 0.5 - s[0][1]) - (x + 0.5 - s[0][0]) * (s[1][1] - s[0][1])) / area, b0 = 1 - b1 - b2;
			if (b0 < 0 || b1 < 0 || b2 < 0) continue;
			const z = b0 * s[0][2] + b1 * s[1][2] + b2 * s[2][2], k = y * W + x;
			if (z >= zb[k]) continue;
			zb[k] = z;
			const c = shade(t, [b0, b1, b2]);
			img[k * 4] = clamp(Math.round(c[0] * l), 0, 255); img[k * 4 + 1] = clamp(Math.round(c[1] * l), 0, 255); img[k * 4 + 2] = clamp(Math.round(c[2] * l), 0, 255);
		}
	};
	for (const t of bodyTris(noHead)) draw(t, () => t.col);
	for (const t of traitTris) draw({ ...t, double: true }, (tt, b) => {
		const u = tt.uv[0][0] * b[0] + tt.uv[1][0] * b[1] + tt.uv[2][0] * b[2], v = tt.uv[0][1] * b[0] + tt.uv[1][1] * b[1] + tt.uv[2][1] * b[2];
		const o = (clamp(Math.floor(v * TEX), 0, TEX - 1) * TEX + clamp(Math.floor(u * TEX), 0, TEX - 1)) * 4, img2 = tt.tex ?? tex;
		return tt.col.map((cc, ch) => cc * (img2[o + ch] / 255) * 1.25);
	});
	return img;
}

// ── główna ──
const args = process.argv.slice(2), only = args.filter((a) => T[a] || H[a]);
const texBase = texture(false), texStriped = texture(true), pngBase = pngBytes(texBase), pngStriped = pngBytes(texStriped);
const items = [], meta = {}, problems = [];
const DR = norm([0.31, 0.83, 0.47]); // kierunek wierzchołka kontrolnego (jak CHECK w hairgen.js)
const luaVec = (v) => `Vector3.new(${v.map((x) => +x.toFixed(4)).join(", ")})`;
// jedna część → siatka w pakiecie (+ wersja w pręgi) → wpis Luau; tris (z kolorem podglądu) dopisuje do preview
function emit(name, part, preview) {
	const tris = [];
	part.build(tris);
	for (const t of tris) for (const p of t.p) if (p.some((v) => !Number.isFinite(v))) throw new Error(`${name}: NaN w siatce`);
	if (!tris.length) throw new Error(`${name}: pusta siatka`);
	const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
	for (const t of tris) for (const p of t.p) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], p[a]); mx[a] = Math.max(mx[a], p[a]); }
	const center = mn.map((v, a) => (v + mx[a]) / 2), size = mn.map((v, a) => mx[a] - v);
	if (size.some((v) => v < 0.02)) problems.push(`${name}: zbyt cienka siatka (Roblox nie przyjmie)`);
	if (tris.length > 20000) problems.push(`${name}: ${tris.length} trójkątów`);
	const q = flatten(tris, center);
	let best = null, bs = -1e9;
	for (let k = 0; k < q.pos.length; k += 3) { const p = [q.pos[k], q.pos[k + 1], q.pos[k + 2]], d = dot(p, DR); if (d > bs) { bs = d; best = p; } }
	if (meta[`Trait_${name}`]) throw new Error(`powtórzona nazwa ${name}`);
	items.push({ name: `Trait_${name}`, q, png: pngBase });
	meta[`Trait_${name}`] = { size: size.map((v) => +v.toFixed(4)), check: best.map((v) => +v.toFixed(3)) };
	if (part.striped) { items.push({ name: `Trait_${name}_Striped`, q, png: pngStriped }); meta[`Trait_${name}_Striped`] = meta[`Trait_${name}`]; }
	const col = PREVIEW[part.key] ?? [200, 200, 200];
	if (preview) for (const t of tris) preview.push({ ...t, col });
	return `{ mesh = "${name}", part = "${part.part}", key = "${part.key}", offset = ${luaVec(sub(center, PARTS[part.part]))}${part.wing ? ", thin = true" : ""}${part.striped ? ", striped = true" : ""} }`;
}
const sheetOf = (file, views, W) => { // views: wiersze × kolumny obrazów W×W
	const rows = views.length, cols = views[0].length, out = Buffer.alloc(rows * cols * W * W * 4);
	views.forEach((row, r) => row.forEach((v, c) => { for (let y = 0; y < W; y++) v.copy(out, ((r * W + y) * cols * W + c * W) * 4, y * W * 4, (y + 1) * W * 4); }));
	writePng(path.join(__dirname, file), cols * W, rows * W, out);
};
// cechy ciała
const traitLua = [];
for (const [id, parts] of Object.entries(T)) {
	const preview = [];
	const entries = parts.map((part, n) => `\t\t${emit(`${id}_${n + 1}`, part, preview)},`);
	traitLua.push(`\t${id} = {\n${entries.join("\n")}\n\t},`);
	if (!only.length || only.includes(id)) sheetOf(`preview_${id}.png`, [[[200, 12], [0, 10], [140, 18]].map(([yaw, pitch]) => render(preview, texBase, { W: 360, yaw, pitch }))], 360);
}
// głowy 3D: podstawa + opcje slotów; podgląd = 3 zestawy (opcja nr k w każdym slocie) × 3 ujęcia
const headLua = [];
for (const [id, h] of Object.entries(H)) {
	const meshes = {}; // nazwa opcji → trójkąty podglądu
	const base = [];
	const baseLua = h.base.map((part, j) => emit(`H_${id}_Base_${j + 1}`, part, base));
	const slotLua = h.slots.map((slot) => {
		const opts = slot.options.map((o) => {
			const tris = [];
			const list = o.parts.map((part, j) => emit(`H_${id}_${slot.id}${o.id}_${j + 1}`, part, tris));
			meshes[`${slot.id}/${o.id}`] = tris;
			return `\t\t\t\t{ id = "${o.id}", meshes = { ${list.join(", ")} } },`;
		});
		return `\t\t\t{\n\t\t\t\tid = "${slot.id}",\n\t\t\t\toptions = {\n${opts.map((l) => "\t" + l).join("\n")}\n\t\t\t\t},\n\t\t\t},`;
	});
	headLua.push(`\t${id} = {\n${h.keepFace ? "\t\tkeepFace = true,\n" : ""}\t\tbase = { ${baseLua.join(", ")} },\n\t\tslots = {\n${slotLua.join("\n")}\n\t\t},\n\t},`);
	if (!only.length || only.includes(id)) {
		const rows = Array.from({ length: Math.max(...h.slots.map((s) => s.options.length)) }, (_, k) => k).map((k) => { // tyle wierszy, ile opcji ma najdłuższy slot
			const tris = [...base];
			if (h.keepFace) { const hp = []; blob(hp, [0, 1.86, 0.06], [0.72, 0.5, 0.76], { seg: 12, ring: 6, cell: "smooth" }); for (const t of hp) tris.push({ ...t, col: [70, 52, 44] }); } // zastępcza bryła fryzury (tylko podgląd)
			for (const slot of h.slots) { const o = slot.options[k % slot.options.length]; tris.push(...meshes[`${slot.id}/${o.id}`]); }
			return [[0, 6], [25, 12], [90, 8], [200, 14]].map(([yaw, pitch]) => render(tris, texBase, { W: 300, yaw, pitch, dist: h.keepFace ? 7 : 6, cy: h.keepFace ? 1.2 : 1.45, noHead: !h.keepFace }));
		});
		sheetOf(`preview_head_${id}.png`, rows, 300);
	}
}
if (!only.length) {
	writeGlbMulti(path.join(__dirname, "traits_pack.glb"), items);
	fs.writeFileSync(path.join(__dirname, "traits_meta.json"), JSON.stringify(meta));
	fs.writeFileSync(path.join(__dirname, "../../src/shared/Config/TraitMeshes.luau"), `--!strict
-- WYGENEROWANE przez assets/traits/traitgen.js — nie edytować ręcznie.
-- Modele 3D cech ras, linii i wariantów + całe głowy 3D: szablony MeshPart w ReplicatedStorage/Assets/Traits/Trait_<mesh>.
-- part = część R6, key = klucz koloru (Looks.FeatureColors, warianty nadpisują; eye / eyeGlow / accent = kolor oczu / włosów gracza),
-- offset = środek siatki względem środka części (study), thin = cienka błona (lekko przezroczysta),
-- striped = jest wersja <mesh>_Striped (wariant Striped).
-- Heads: głowa zamiast ludzkiej (bez twarzy i włosów; keepFace = dodatki na ludzką głowę, twarz i fryzury zostają) — base + po jednej opcji z każdego slotu (appearance.headParts[i] = numer opcji).
export type TraitMesh = { mesh: string, part: string, key: string, offset: Vector3, thin: boolean?, striped: boolean? }
export type HeadOption = { id: string, meshes: { TraitMesh } }
export type HeadSlot = { id: string, options: { HeadOption } }
export type Head = { keepFace: boolean?, base: { TraitMesh }, slots: { HeadSlot } }

local Traits: { [string]: { TraitMesh } } = {
${traitLua.join("\n")}
}

local Heads: { [string]: Head } = {
${headLua.join("\n")}
}

return {
	Traits = Traits,
	Heads = Heads,
}
`);
}
console.log(`${items.length} siatek: ${Object.keys(T).length} cech, ${Object.keys(H).length} głów`);
if (problems.length) { console.log("PROBLEMY:\n" + problems.join("\n")); process.exitCode = 1; }
