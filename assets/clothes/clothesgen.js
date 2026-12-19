// Generator ubrań startowych: klasyczne szablony Shirt / Pants Robloxa 585×559 (gładkie, cieniowane — CLAUDE.md §2, bez pikselizacji).
// Wynik: shirt_<Zestaw>.png, pants_<Zestaw>.png + preview.png (siatka wszystkich szablonów). Uruchom: node assets/clothes/clothesgen.js
// Układ szablonu (standard Robloxa): tułów przód 231,74 (128×128), tył 427,74, prawy bok 165,74 (64×128), lewy bok 361,74, góra 231,8 (128×64), dół 231,204;
// ręka/noga P: góra 217,289 (64×64), dół 217,485, ściany 19/85/151/217,355 (L/tył/P/przód, 64×128); ręka/noga L: przód 308,355, L 374, tył 440, P 506; góra 308,289, dół 308,485.
const fs = require("fs");
const path = require("path");
const { writePng } = require("../faces/png.js");

const W = 585, H = 559;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const hash = (x, y) => { const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); };
const noise = (x, y) => { // gładki szum wartości (tkanina)
	const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
	return lerp(lerp(hash(xi, yi), hash(xi + 1, yi), u), lerp(hash(xi, yi + 1), hash(xi + 1, yi + 1), u), v);
};

// ściany: [x, y, w, h, rola]; rola mówi, co narysować (u, v ∈ 0..1 w obrębie ściany, v=0 u góry)
const TORSO = { front: [231, 74, 128, 128], back: [427, 74, 128, 128], right: [165, 74, 64, 128], left: [361, 74, 64, 128], up: [231, 8, 128, 64], down: [231, 204, 128, 64] };
const LIMB_R = { left: [19, 355, 64, 128], back: [85, 355, 64, 128], right: [151, 355, 64, 128], front: [217, 355, 64, 128], up: [217, 289, 64, 64], down: [217, 485, 64, 64] };
const LIMB_L = { front: [308, 355, 64, 128], left: [374, 355, 64, 128], back: [440, 355, 64, 128], right: [506, 355, 64, 128], up: [308, 289, 64, 64], down: [308, 485, 64, 64] };

function canvas() { return Buffer.alloc(W * H * 4); }
function paint(img, rect, fn) { // fn(u, v, px, py) → [r,g,b,a] albo null
	const [x0, y0, w, h] = rect;
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const c = fn((x + 0.5) / w, (y + 0.5) / h, x, y);
		if (!c) continue;
		const o = ((y0 + y) * W + x0 + x) * 4;
		img[o] = clamp(Math.round(c[0]), 0, 255); img[o + 1] = clamp(Math.round(c[1]), 0, 255); img[o + 2] = clamp(Math.round(c[2]), 0, 255); img[o + 3] = c[3] ?? 255;
	}
}
const shade = (c, k) => [c[0] * k, c[1] * k, c[2] * k];
const mix = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
// tkanina: kolor bazowy × szum splotu × miękkie cieniowanie brzegów ściany (bryła wygląda na zaokrągloną)
function cloth(base, u, v, px, py, o = {}) {
	const weave = 0.94 + 0.06 * noise(px * 0.9, py * 0.9) + 0.03 * ((px + py) % 2);
	const fold = 1 + (o.folds ?? 0.06) * (noise(px * 0.08 + (o.seed ?? 0), py * 0.03) - 0.5) * 2;
	const edge = 1 - 0.16 * Math.pow(Math.abs(u - 0.5) * 2, 3) - 0.1 * Math.pow(v, 4) * (o.bottomDark ?? 1);
	const light = 1.06 - 0.12 * v * (o.vertical ?? 1); // światło z góry
	return shade(base, weave * fold * edge * light);
}
const seam = (c, d, w = 1.2) => (d < w ? shade(c, 0.72) : d < w + 1 ? shade(c, 1.08) : c); // ciemny szew + jasny refleks

// ── zestawy (kolory zgodne z Config/Looks.Outfits) ──
const C = (r, g, b) => [r, g, b];
const OUTFITS = {
	Recruit: { shirt: C(72, 82, 98), pants: C(62, 46, 36), trim: C(48, 40, 34), leather: C(96, 64, 38), metal: C(150, 150, 150), quilt: true, belt: true },
	Gatherer: { shirt: C(86, 96, 62), pants: C(122, 102, 72), trim: C(64, 70, 44), leather: C(110, 74, 42), metal: C(170, 150, 100), strap: true, rolled: true },
	Smith: { shirt: C(150, 140, 122), pants: C(72, 62, 52), trim: C(60, 50, 40), leather: C(102, 66, 40), metal: C(130, 125, 118), apron: true, bareArms: true },
	Alchemist: { shirt: C(70, 46, 96), pants: C(56, 40, 72), trim: C(190, 160, 80), leather: C(78, 52, 36), metal: C(200, 170, 90), robe: true, vials: true },
};

function shirt(o) {
	const img = canvas(), base = o.shirt;
	for (const [face, rect] of Object.entries(TORSO)) paint(img, rect, (u, v, px, py) => {
		let c = cloth(base, u, v, rect[0] + px, rect[1] + py, { seed: 3 });
		if (face === "up" || face === "down") return shade(c, face === "up" ? 1.05 : 0.8);
		const front = face === "front", back = face === "back";
		// kołnierz / dekolt
		if (front || back) {
			const neck = Math.hypot((u - 0.5) * 1.6, v * 2.2);
			if (front && neck < 0.32 && !o.robe) return neck > 0.25 ? shade(o.trim, 1.1) : shade(c, 0.8 + 0.5 * neck); // dekolt: cień + obszycie, nie czarna dziura
			if (neck < 0.4) c = shade(c, 0.88 + 0.12 * (neck / 0.4)); // cień pod kołnierzem
		}
		if (o.quilt && (front || back)) { // pikowany przeszywanica: poziome przeszycia + szwy
			const row = (v * 128) % 16; c = row < 1.2 ? shade(c, 0.75) : row < 3 ? shade(c, 1.07) : shade(c, 1 - 0.07 * (row / 16));
			if (Math.abs(u - 0.5) * 128 < 1 && front) c = shade(c, 0.6); // zapięcie
		}
		if (o.robe && front) { // szata: złota lamówka wzdłuż zapięcia, poła zachodzi na skos
			const d = Math.abs(u - (0.5 + (v - 0.5) * 0.22)) * 128;
			if (d < 5) c = mix(shade(o.trim, 0.95 + 0.1 * noise(px * 0.3, py * 0.3)), c, d < 3.5 ? 0 : 0.5);
			else if (d < 9) c = shade(c, 0.82);
			const neck = Math.hypot((u - 0.5) * 1.6, v * 2.2);
			if (neck < 0.3) c = shade(o.trim, 0.85);
		}
		if (o.apron && front) { // skórzany fartuch kowala z kieszenią i nitami
			const inApron = u > 0.14 && u < 0.86 && v > 0.12;
			if (inApron) {
				let a = cloth(o.leather, (u - 0.14) / 0.72, v, px, py, { folds: 0.12, seed: 9 });
				const edgeD = Math.min((u - 0.14) * 128, (0.86 - u) * 128);
				if (edgeD < 2) a = shade(a, 0.7); else if (edgeD < 5) a = shade(a, 1.12);
				if (v > 0.62 && v < 0.86 && u > 0.32 && u < 0.68) a = shade(a, (v - 0.62) * 128 < 2 ? 0.7 : 0.93); // kieszeń
				for (const [rx, ry] of [[0.2, 0.18], [0.8, 0.18]]) if (Math.hypot(u - rx, (v - ry) * 1) * 128 < 3) a = mix(o.metal, [255, 255, 255], 0.2);
				return a;
			}
			if (Math.abs(u - 0.21) * 128 < 4 && v < 0.12 || Math.abs(u - 0.79) * 128 < 4 && v < 0.12) return shade(o.leather, 0.9); // szelki
		}
		if (o.strap && (front || back)) { // pas torby zbieracza na skos
			const d = Math.abs((u - 0.15) - v * 0.72 * (front ? 1 : -1) - (front ? 0 : 0.72)) * 128;
			if (d < 7) { let s = shade(o.leather, 0.95 + 0.1 * noise(px * 0.4, py * 0.4)); if (d > 5.5) s = shade(s, 0.7); return s; }
			if (d < 10) c = shade(c, 0.85);
		}
		if ((face === "right" || face === "left") && o.strap) { const d = Math.abs(v - 0.55) * 128; if (d < 7) return shade(o.leather, 0.9); }
		// dół koszuli: obszycie
		const hem = (1 - v) * 128;
		if (hem < 6 && !o.apron) c = hem < 1.2 ? shade(c, 0.7) : shade(c, 0.92);
		if (o.belt && hem < 16 && hem >= 6) { // pas z klamrą (Recruit)
			let b = shade(o.leather, 0.92 + 0.12 * noise(px * 0.5, py * 0.5));
			if (hem < 7.2 || hem > 14.8) b = shade(b, 0.7);
			if (front && Math.abs(u - 0.5) * 128 < 9) b = Math.abs(u - 0.5) * 128 > 6.5 || hem < 8.5 || hem > 13.5 ? o.metal : shade(o.leather, 0.6);
			return b;
		}
		if (o.vials && hem < 18 && hem >= 6) { // pas z fiolkami (Alchemist)
			let b = shade(o.leather, 0.95);
			if (front || face === "right" || face === "left") {
				const k = Math.floor(u * 6), cu = (u * 6) % 1;
				if (cu > 0.25 && cu < 0.75 && hem > 7 && hem < 17) {
					const glass = [[90, 200, 150], [200, 90, 120], [120, 140, 230]][k % 3];
					b = hem > 15 ? shade(o.metal, 0.9) : mix(glass, [255, 255, 255], cu < 0.38 ? 0.45 : 0);
				}
			}
			return b;
		}
		return c;
	});
	for (const [side, limb] of [["R", LIMB_R], ["L", LIMB_L]]) for (const [face, rect] of Object.entries(limb)) paint(img, rect, (u, v, px, py) => {
		if (o.bareArms) { // rękawy podwinięte nad łokieć, dalej skóra (przezroczysto)
			if (face === "down") return null;
			if (face !== "up" && v > 0.28) return null;
			let c = cloth(base, u, v, rect[0] + px, rect[1] + py, { seed: 5 });
			if (face !== "up" && v > 0.2) c = shade(c, 0.8 - (v - 0.2) * 1.5);
			return c;
		}
		if (face === "up") return shade(cloth(base, u, 0.1, rect[0] + px, rect[1] + py), 1.03);
		let c = cloth(base, u, v, rect[0] + px, rect[1] + py, { seed: 7, folds: 0.09 });
		const cuff = (1 - v) * 128;
		if (o.rolled && v > 0.5) { if (v < 0.6) return shade(c, 1.05 - (v - 0.5) * 2); return null; } // podwinięte rękawy, skóra niżej
		if (face === "down") return o.robe ? shade(o.trim, 0.8) : shade(c, 0.75);
		if (o.robe && cuff < 14) return cuff < 10 ? shade(o.trim, 0.9 + 0.1 * noise(px * 0.3, py * 0.3)) : shade(c, 0.8);
		if (cuff < 10) c = cuff < 1.2 ? shade(c, 0.72) : shade(o.quilt ? o.trim : c, 0.92);
		if (o.quilt && cuff >= 10 && v > 0.08) { const row = (v * 128) % 18; if (row < 1.2) c = shade(c, 0.76); }
		if (face === "front" || face === "back") c = seam(c, Math.abs(u - 0.5) * 64 + 40, 0); // brak szwu z przodu
		if (face === (side === "R" ? "right" : "left")) c = seam(c, Math.abs(u - 0.5) * 64, 1); // szew rękawa od strony tułowia
		return c;
	});
	return img;
}

function pants(o) {
	const img = canvas(), base = o.pants;
	for (const [face, rect] of Object.entries(TORSO)) paint(img, rect, (u, v, px, py) => {
		if (face === "up") return null;
		// spodnie na tułowiu: tylko dół (biodra); wyżej przezroczysto, koszula przykrywa i tak
		if (v < 0.72) return o.apron && face === "front" ? null : null;
		let c = cloth(base, u, v, rect[0] + px, rect[1] + py, { seed: 11 });
		if (v < 0.78) c = shade(c, 0.75); // pasek spodni
		if (face === "front" && Math.abs(u - 0.5) * 128 < 1.2 && v > 0.8) c = shade(c, 0.7); // rozporek
		return c;
	});
	for (const [side, limb] of [["R", LIMB_R], ["L", LIMB_L]]) for (const [face, rect] of Object.entries(limb)) paint(img, rect, (u, v, px, py) => {
		let c = cloth(base, u, v, rect[0] + px, rect[1] + py, { seed: side === "R" ? 13 : 17, folds: 0.1, bottomDark: 0 });
		if (face === "up") return shade(c, 0.9);
		const boot = v > 0.68, sole = v > 0.95;
		if (face === "down") return shade(o.leather, 0.4);
		if (boot) { // buty z cholewką i podeszwą
			let b = cloth(shade(o.leather, 0.62), u, (v - 0.68) / 0.32, rect[0] + px, rect[1] + py, { folds: 0.05, seed: 21 });
			if (v < 0.71) b = shade(b, 1.25); // wywinięta cholewka
			if (sole) b = shade(o.leather, 0.32);
			if (face === "front" && v > 0.74 && v < 0.93 && Math.abs(u - 0.5) * 64 < 7) { const lace = ((v - 0.74) * 128) % 6; if (lace < 1.5) b = shade(o.trim, 0.6); }
			return b;
		}
		if (v > 0.63) c = shade(c, 0.85 - (v - 0.63) * 2); // fałdy nad butem
		if (o.quilt && face === "front" && v > 0.38 && v < 0.52) { // nakolanniki (Recruit)
			let k = shade(o.leather, 0.85 + 0.15 * noise(px * 0.4, py * 0.4));
			if (v < 0.395 || v > 0.505 || u < 0.13 || u > 0.87) k = shade(k, 0.7);
			if (u > 0.1 && u < 0.9) return k;
		}
		if (o.strap && face === (side === "R" ? "right" : "left") && v > 0.2 && v < 0.42) { // kieszeń bojówki
			let p = shade(c, 0.95); if (v < 0.215 || v > 0.405 || u < 0.15 || u > 0.85) p = shade(p, 0.72);
			if (u > 0.12 && u < 0.88) return p;
		}
		if (o.robe && face === "front" && v < 0.55) c = mix(c, shade(o.shirt, 0.95), 0.6); // poły szaty nachodzą na uda
		if (face === (side === "R" ? "right" : "left") || face === (side === "R" ? "left" : "right")) c = seam(c, Math.abs(u - 0.5) * 64, 0.8); // szew boczny
		return c;
	});
	return img;
}

const out = __dirname, sheets = [];
for (const [name, o] of Object.entries(OUTFITS)) {
	const s = shirt(o), p = pants(o);
	writePng(path.join(out, `shirt_${name}.png`), W, H, s);
	writePng(path.join(out, `pants_${name}.png`), W, H, p);
	sheets.push(s, p);
}
// podgląd: 4 zestawy × (koszula, spodnie), na szarym tle (widać przezroczystość)
const PW = W * 2, PH = H * 4, prev = Buffer.alloc(PW * PH * 4);
sheets.forEach((img, n) => {
	const ox = (n % 2) * W, oy = Math.floor(n / 2) * H;
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
		const i = (y * W + x) * 4, o = ((oy + y) * PW + ox + x) * 4, a = img[i + 3] / 255, bg = ((x >> 3) + (y >> 3)) % 2 ? 70 : 90;
		for (let k = 0; k < 3; k++) prev[o + k] = Math.round(img[i + k] * a + bg * (1 - a));
		prev[o + 3] = 255;
	}
});
writePng(path.join(out, "preview.png"), PW, PH, prev);
console.log(`${Object.keys(OUTFITS).length} zestawów → shirt_*.png, pants_*.png, preview.png`);
