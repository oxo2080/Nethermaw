// Tnie arkusz twarzy 16x16 na osobne PNG powiększone nearest-neighbor (piksele zostają ostre na Decalu).
// Użycie: node split_faces.js <arkusz.png> <folder wyjściowy>
const fs = require("fs");
const zlib = require("zlib");
const path = require("path");

const [, , sheetPath, outDir] = process.argv;
const SCALE = 16;
const CELL = 16;

function readPng(file) {
	const buf = fs.readFileSync(file);
	let pos = 8;
	let width, height, bitDepth, colorType;
	const idat = [];
	let plte = null, trns = null;
	while (pos < buf.length) {
		const len = buf.readUInt32BE(pos);
		const type = buf.toString("ascii", pos + 4, pos + 8);
		const data = buf.subarray(pos + 8, pos + 8 + len);
		if (type === "IHDR") {
			width = data.readUInt32BE(0);
			height = data.readUInt32BE(4);
			bitDepth = data[8];
			colorType = data[9];
		} else if (type === "IDAT") idat.push(data);
		else if (type === "PLTE") plte = data;
		else if (type === "tRNS") trns = data;
		pos += 12 + len;
	}
	const indexed = colorType === 3;
	if (!indexed && (bitDepth !== 8 || (colorType !== 6 && colorType !== 2))) throw new Error(`unsupported png ${bitDepth}/${colorType}`);
	const bpp = indexed ? 1 : colorType === 6 ? 4 : 3;
	const raw = zlib.inflateSync(Buffer.concat(idat));
	const stride = indexed ? Math.ceil((width * bitDepth) / 8) : width * bpp;
	const out = Buffer.alloc(width * height * 4);
	let prev = Buffer.alloc(stride);
	for (let y = 0; y < height; y++) {
		const f = raw[y * (stride + 1)];
		const line = Buffer.from(raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)));
		for (let i = 0; i < stride; i++) {
			const a = i >= bpp ? line[i - bpp] : 0;
			const b = prev[i];
			const c = i >= bpp ? prev[i - bpp] : 0;
			let v = line[i];
			if (f === 1) v += a;
			else if (f === 2) v += b;
			else if (f === 3) v += (a + b) >> 1;
			else if (f === 4) {
				const p = a + b - c;
				const pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
				v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
			}
			line[i] = v & 255;
		}
		for (let x = 0; x < width; x++) {
			if (indexed) {
				const bit = x * bitDepth;
				const idx = (line[bit >> 3] >> (8 - bitDepth - (bit & 7))) & ((1 << bitDepth) - 1);
				out[(y * width + x) * 4] = plte[idx * 3];
				out[(y * width + x) * 4 + 1] = plte[idx * 3 + 1];
				out[(y * width + x) * 4 + 2] = plte[idx * 3 + 2];
				out[(y * width + x) * 4 + 3] = trns && idx < trns.length ? trns[idx] : 255;
				continue;
			}
			out[(y * width + x) * 4] = line[x * bpp];
			out[(y * width + x) * 4 + 1] = line[x * bpp + 1];
			out[(y * width + x) * 4 + 2] = line[x * bpp + 2];
			out[(y * width + x) * 4 + 3] = bpp === 4 ? line[x * bpp + 3] : 255;
		}
		prev = line;
	}
	return { width, height, rgba: out };
}

const crcTable = Array.from({ length: 256 }, (_, n) => {
	let c = n;
	for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
	return c >>> 0;
});
function crc(buf) {
	let c = 0xffffffff;
	for (const b of buf) c = crcTable[(c ^ b) & 255] ^ (c >>> 8);
	return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
	const len = Buffer.alloc(4);
	len.writeUInt32BE(data.length);
	const td = Buffer.concat([Buffer.from(type, "ascii"), data]);
	const c = Buffer.alloc(4);
	c.writeUInt32BE(crc(td));
	return Buffer.concat([len, td, c]);
}
function writePng(file, w, h, rgba) {
	const ihdr = Buffer.alloc(13);
	ihdr.writeUInt32BE(w, 0);
	ihdr.writeUInt32BE(h, 4);
	ihdr[8] = 8;
	ihdr[9] = 6;
	const raw = Buffer.alloc((w * 4 + 1) * h);
	for (let y = 0; y < h; y++) rgba.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
	fs.writeFileSync(
		file,
		Buffer.concat([
			Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
			chunk("IHDR", ihdr),
			chunk("IDAT", zlib.deflateSync(raw)),
			chunk("IEND", Buffer.alloc(0)),
		]),
	);
}

const sheet = readPng(sheetPath);
const rows = [
	["eyes", ["Plain", "Wide", "Narrow", "Tired", "Fierce", "Round", "Lashed", "Hollow"]],
	["irisL", ["Plain", "Wide", "Narrow", "Tired", "Fierce", "Round", "Lashed", "Hollow"]],
	["irisR", ["Plain", "Wide", "Narrow", "Tired", "Fierce", "Round", "Lashed", "Hollow"]],
	["mouth", ["Line", "Small", "Smile", "Frown", "Smirk", "Open"]],
	["face", ["Clean", "Scar", "Freckles", "Wrinkles", "CheekScar", "Stubble"]],
];
fs.mkdirSync(outDir, { recursive: true });
let count = 0;
rows.forEach(([prefix, names], row) => {
	names.forEach((name, col) => {
		const size = CELL * SCALE;
		const img = Buffer.alloc(size * size * 4);
		let opaque = 0;
		for (let y = 0; y < size; y++)
			for (let x = 0; x < size; x++) {
				const sx = col * CELL + Math.floor(x / SCALE);
				const sy = row * CELL + Math.floor(y / SCALE);
				const si = (sy * sheet.width + sx) * 4;
				sheet.rgba.copy(img, (y * size + x) * 4, si, si + 4);
				if (sheet.rgba[si + 3] > 0) opaque++;
			}
		if (opaque === 0) return; // pusta komórka (np. Clean) — bez pliku
		writePng(path.join(outDir, `${prefix}_${name}.png`), size, size, img);
		count++;
	});
});
console.log(`wrote ${count} files`);
