// Koło kolorów 64×64 (pixel-art, w grze Pixelated): odcień = kąt, nasycenie = odległość od środka, jasność 1.
// Konwencja jak w CharacterCreator: kąt = atan2(dy, dx) w osiach ekranu (y w dół), odcień = kąt / 2π (mod 1).
const fs = require("fs");
const zlib = require("zlib");
const N = 64, R = N / 2;
const crcT = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const x of b) c = crcT[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const hsv = (h, s, v) => { const i = Math.floor(h * 6), f = h * 6 - i, p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s); return [[v, t, p], [q, v, p], [p, v, t], [p, q, v], [t, p, v], [v, p, q]][i % 6]; };
const raw = Buffer.alloc((N * 4 + 1) * N);
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
	const dx = x + 0.5 - R, dy = y + 0.5 - R, d = Math.hypot(dx, dy) / R;
	if (d > 1) continue;
	const h = ((Math.atan2(dy, dx) / (2 * Math.PI)) % 1 + 1) % 1;
	const [r, g, b] = hsv(h, Math.min(1, d), 1);
	const o = y * (N * 4 + 1) + 1 + x * 4;
	raw[o] = Math.round(r * 255); raw[o + 1] = Math.round(g * 255); raw[o + 2] = Math.round(b * 255); raw[o + 3] = 255;
}
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(N, 0); ihdr.writeUInt32BE(N, 4); ihdr[8] = 8; ihdr[9] = 6;
fs.writeFileSync(__dirname + "/color_wheel.png", Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", ihdr), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]));
console.log("ok");
