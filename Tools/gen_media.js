// Generates the theme textures in Media/Textures as uncompressed 32-bit TGA files.
// Run from the repository root: node Tools/gen_media.js
// Shapes are white with an alpha mask so the addon tints them with SetVertexColor; only LogoIcon is colored.
// It also writes docs/logo.png and docs/logo.svg (project page logo, not packaged).
// Rounded rectangles are drawn for 9-slice rendering: the slice margin equals the corner radius.
"use strict";

const fs = require("fs");
const path = require("path");
const zlib = require("zlib");
const EMOTE_GLYPHS = require("./emote_glyphs.js");

const OUT_DIR = path.join(__dirname, "..", "Media", "Textures");
const SAMPLES = 4; // supersampling per axis

// Geometry -------------------------------------------------------------------------------------------

function roundedRectDistance(px, py, x0, y0, x1, y1, r) {
	const cx = (x0 + x1) / 2;
	const cy = (y0 + y1) / 2;
	const qx = Math.abs(px - cx) - ((x1 - x0) / 2 - r);
	const qy = Math.abs(py - cy) - ((y1 - y0) / 2 - r);
	const outside = Math.hypot(Math.max(qx, 0), Math.max(qy, 0));
	return outside + Math.min(Math.max(qx, qy), 0) - r;
}

function segmentDistance(px, py, ax, ay, bx, by) {
	const dx = bx - ax;
	const dy = by - ay;
	const t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)));
	return Math.hypot(px - (ax + t * dx), py - (ay + t * dy));
}

function insidePolygon(px, py, points) {
	let inside = false;
	for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
		const [xi, yi] = points[i];
		const [xj, yj] = points[j];
		if (yi > py !== yj > py && px < ((xj - xi) * (py - yi)) / (yj - yi) + xi) {
			inside = !inside;
		}
	}
	return inside;
}

// Shape predicates in a 24-unit icon space (same coordinates as the design mockups).
const shapes = {
	polygon: (points) => (x, y) => insidePolygon(x, y, points),
	polyline: (points, width) => (x, y) => {
		for (let i = 1; i < points.length; i++) {
			const [ax, ay] = points[i - 1];
			const [bx, by] = points[i];
			if (segmentDistance(x, y, ax, ay, bx, by) <= width / 2) {
				return true;
			}
		}
		return false;
	},
	ring: (cx, cy, r, width) => (x, y) => Math.abs(Math.hypot(x - cx, y - cy) - r) <= width / 2,
	disc: (cx, cy, r) => (x, y) => Math.hypot(x - cx, y - cy) <= r,
	arc: (cx, cy, r, from, to, width) => {
		const points = [];
		for (let i = 0; i <= 24; i++) {
			const a = from + ((to - from) * i) / 24;
			points.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]);
		}
		return shapes.polyline(points, width);
	},
	roundedStroke: (x0, y0, x1, y1, r, width) => (x, y) =>
		Math.abs(roundedRectDistance(x, y, x0, y0, x1, y1, r)) <= width / 2,
	minus: (a, b) => (x, y) => a(x, y) && !b(x, y),
	roundedFill: (x0, y0, x1, y1, r) => (x, y) => roundedRectDistance(x, y, x0, y0, x1, y1, r) <= 0,
};

const STAR = [
	[12, 3], [14.6, 8.6], [20.7, 9.2], [16.1, 13.3], [17.4, 19.3],
	[12, 16.2], [6.6, 19.3], [7.9, 13.3], [3.3, 9.2], [9.4, 8.6],
];

function scaled(points, factor, cx, cy) {
	return points.map(([x, y]) => [cx + (x - 12) * factor, cy + (y - 11.5) * factor]);
}

// The Pantomime mark: a card outline with a star (also drawn as SVG for docs/logo.svg).
const LOGO_CARD = { rect: [5, 2.5, 19, 21.5], radius: 3.5, width: 2.4 };
const LOGO_STAR = scaled(STAR, 0.5, 12, 12);

const ICONS = {
	Star: [shapes.polygon(STAR)],
	Speaker: [
		shapes.polygon([[3.5, 9], [8, 9], [13, 4.5], [13, 19.5], [8, 15], [3.5, 15]]),
		shapes.arc(13.85, 12, 4, -0.85, 0.85, 2.4),
		shapes.arc(13.85, 12, 7.5, -0.8, 0.8, 2.2),
	],
	Pulse: [shapes.polyline([[2.5, 12], [7, 12], [10, 5], [14, 19], [17, 12], [21.5, 12]], 2.6)],
	Search: [shapes.ring(10.5, 10.5, 6.5, 2.4), shapes.polyline([[15.5, 15.5], [20.5, 20.5]], 2.8)],
	Close: [shapes.polyline([[6, 6], [18, 18]], 2.6), shapes.polyline([[18, 6], [6, 18]], 2.6)],
	Chevron: [shapes.polyline([[9, 5.5], [15.5, 12], [9, 18.5]], 2.8)],
	Grip: [shapes.polyline([[20, 9], [9, 20]], 2), shapes.polyline([[20, 15], [15, 20]], 2)],
	// Ring with six spokes, like the radial menu it opens.
	Wheel: [
		shapes.ring(12, 12, 8.5, 2.2),
		shapes.disc(12, 12, 2.4),
		...[0, 60, 120, 180, 240, 300].map((deg) => {
			const a = (deg * Math.PI) / 180;
			return shapes.polyline([[12, 12], [12 + 8.5 * Math.sin(a), 12 - 8.5 * Math.cos(a)]], 1.6);
		}),
	],
	Logo: [
		shapes.roundedStroke(...LOGO_CARD.rect, LOGO_CARD.radius, LOGO_CARD.width),
		shapes.polygon(LOGO_STAR),
	],
	// Panel view toggle: four tiles (grid view) and three rows (list view).
	ViewGrid: [
		shapes.roundedFill(4, 4, 11, 11, 1.8),
		shapes.roundedFill(13, 4, 20, 11, 1.8),
		shapes.roundedFill(4, 13, 11, 20, 1.8),
		shapes.roundedFill(13, 13, 20, 20, 1.8),
	],
	ViewList: [
		shapes.roundedFill(4, 5, 7.5, 8.5, 1),
		shapes.roundedFill(4, 10.25, 7.5, 13.75, 1),
		shapes.roundedFill(4, 15.5, 7.5, 19, 1),
		shapes.polyline([[10.5, 6.75], [20, 6.75]], 2.2),
		shapes.polyline([[10.5, 12], [20, 12]], 2.2),
		shapes.polyline([[10.5, 17.25], [20, 17.25]], 2.2),
	],
	// Strip with three slots: the on-screen emote bar.
	Bar: [
		shapes.roundedStroke(2, 6, 22, 18, 3, 2),
		...[7, 12, 17].map((x) => shapes.roundedFill(x - 1.6, 10, x + 1.6, 14, 0.8)),
	],
	Plus: [shapes.polyline([[12, 4.5], [12, 19.5]], 2.6), shapes.polyline([[4.5, 12], [19.5, 12]], 2.6)],
	Check: [shapes.polyline([[5, 12.5], [10, 17.5], [19, 6.5]], 2.8)],
	// Three dots on a line: a sequence of steps.
	Sequence: [
		shapes.polyline([[4, 12], [20, 12]], 1.6),
		shapes.disc(4.5, 12, 2.6),
		shapes.disc(12, 12, 2.6),
		shapes.disc(19.5, 12, 2.6),
	],
	// Tray with an arrow going out (export / import).
	Share: [
		shapes.polyline([[4.5, 13], [4.5, 19.5], [19.5, 19.5], [19.5, 13]], 2.2),
		shapes.polyline([[12, 15], [12, 3.5]], 2.4),
		shapes.polyline([[7.5, 8], [12, 3.5], [16.5, 8]], 2.4),
	],
	// Rounded triangle pointing right: a chain playing.
	Play: [shapes.polygon([[7, 4.5], [19, 12], [7, 19.5]])],

	// Category glyphs (Data/Icons.lua), also the choices for custom emotes. Named Glyph<Name>.
	GlyphHand: [
		...[7.5, 10.5, 13.5, 16.5].map((x, i) => shapes.polyline([[x, 12], [x, i === 0 || i === 3 ? 6 : 4]], 2.6)),
		shapes.polygon([[6.2, 11], [17.8, 11], [17.8, 16], [15, 20.5], [9, 20.5], [6.2, 16.5]]),
		shapes.polyline([[6.5, 16], [4, 12]], 2.6),
	],
	GlyphSmile: [
		shapes.ring(12, 12, 8.5, 2.2),
		shapes.disc(9, 10, 1.5),
		shapes.disc(15, 10, 1.5),
		shapes.arc(12, 12, 4.5, 0.5, Math.PI - 0.5, 2),
	],
	GlyphLaugh: [
		shapes.ring(12, 12, 8.5, 2.2),
		shapes.arc(9, 10.5, 1.8, Math.PI + 0.3, 2 * Math.PI - 0.3, 1.6),
		shapes.arc(15, 10.5, 1.8, Math.PI + 0.3, 2 * Math.PI - 0.3, 1.6),
		shapes.minus(shapes.disc(12, 13, 4.5), (x, y) => y < 13.5),
	],
	GlyphDrop: [shapes.disc(12, 14.5, 5.5), shapes.polygon([[12, 3], [7, 12.5], [17, 12.5]])],
	GlyphHeart: [
		shapes.disc(8.8, 9.5, 4.4),
		shapes.disc(15.2, 9.5, 4.4),
		shapes.polygon([[4.6, 11], [19.4, 11], [12, 20]]),
	],
	GlyphBolt: [shapes.polygon([[13.5, 2.5], [5.5, 13.5], [11.5, 13.5], [10, 21.5], [18.5, 10], [12.5, 10]])],
	GlyphSpark: [
		shapes.polygon([[12, 2.5], [14, 10], [21.5, 12], [14, 14], [12, 21.5], [10, 14], [2.5, 12], [10, 10]]),
	],
	GlyphSeat: [
		shapes.polyline([[7.5, 4], [7.5, 20]], 2.4),
		shapes.polyline([[7.5, 13], [17, 13], [17, 20]], 2.4),
	],
	GlyphShield: [
		shapes.polyline([[12, 3], [19, 6], [19, 12], [12, 21], [5, 12], [5, 6], [12, 3]], 2.2),
		shapes.polyline([[12, 7], [12, 16]], 2),
	],
	GlyphBubble: [
		shapes.roundedStroke(3.5, 4.5, 20.5, 16, 4, 2.2),
		shapes.polygon([[7, 15], [11, 15], [6.5, 20.5]]),
	],
	GlyphMusic: [shapes.disc(8.5, 17.5, 3.3), shapes.polyline([[11.5, 17.5], [11.5, 4], [17.5, 7]], 2.4)],
	GlyphMoon: [shapes.minus(shapes.disc(12, 12, 8.5), shapes.disc(16, 9, 7))],
	GlyphFlag: [
		shapes.polyline([[6, 3.5], [6, 21]], 2.2),
		shapes.polygon([[6, 4], [19, 7.5], [6, 12.5]]),
	],
};

// Rasterizing ----------------------------------------------------------------------------------------

/** Returns alpha (0..1) per pixel for a coverage test on pixel-space coordinates. */
function rasterize(size, covers) {
	const alpha = new Float64Array(size * size);
	for (let y = 0; y < size; y++) {
		for (let x = 0; x < size; x++) {
			let hits = 0;
			for (let sy = 0; sy < SAMPLES; sy++) {
				for (let sx = 0; sx < SAMPLES; sx++) {
					if (covers(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES)) {
						hits++;
					}
				}
			}
			alpha[y * size + x] = hits / (SAMPLES * SAMPLES);
		}
	}
	return alpha;
}

function iconCoverage(size, parts) {
	const scale = 24 / size;
	return (x, y) => parts.some((covers) => covers(x * scale, y * scale));
}

/** Writes an uncompressed 32-bit TGA (bottom-left origin). pixel(x, y) returns [r, g, b, a] in 0..255. */
function writeTga(name, size, pixel) {
	const header = Buffer.alloc(18);
	header[2] = 2; // uncompressed true-color
	header.writeUInt16LE(size, 12);
	header.writeUInt16LE(size, 14);
	header[16] = 32;
	header[17] = 8; // 8 alpha bits, bottom-left origin
	const body = Buffer.alloc(size * size * 4);
	for (let row = 0; row < size; row++) {
		const y = size - 1 - row;
		for (let x = 0; x < size; x++) {
			const [r, g, b, a] = pixel(x, y);
			const offset = (row * size + x) * 4;
			body[offset] = b;
			body[offset + 1] = g;
			body[offset + 2] = r;
			body[offset + 3] = a;
		}
	}
	fs.writeFileSync(path.join(OUT_DIR, name + ".tga"), Buffer.concat([header, body]));
}

function writeMask(name, size, alpha) {
	writeTga(name, size, (x, y) => [255, 255, 255, Math.round(alpha[y * size + x] * 255)]);
}

// Textures -------------------------------------------------------------------------------------------

fs.mkdirSync(OUT_DIR, { recursive: true });

// Rounded fills and 1 px outlines. Texture size = 4 * radius, slice margins = radius.
for (const radius of [4, 8, 16]) {
	const size = radius * 4;
	const distance = (x, y) => roundedRectDistance(x, y, 0, 0, size, size, radius);
	writeMask("Round" + radius + "Fill", size, rasterize(size, (x, y) => distance(x, y) <= 0));
	writeMask("Round" + radius + "Line", size, rasterize(size, (x, y) => distance(x, y) <= 0 && distance(x, y) >= -1));
}

// Antialiased disc, scaled freely (wheel backdrop, center, dots).
writeMask("Circle", 128, rasterize(128, (x, y) => Math.hypot(x - 64, y - 64) <= 64));

// Soft drop shadow for 9-slice with margins of 24: a rounded rect inset 20 px, Gaussian falloff outside.
{
	const size = 64;
	const sigma = 7;
	writeTga("Shadow", size, (x, y) => {
		const d = roundedRectDistance(x + 0.5, y + 0.5, 20, 20, size - 20, size - 20, 12);
		const a = d <= 0 ? 1 : Math.exp(-(d * d) / (2 * sigma * sigma));
		return [0, 0, 0, Math.round(a * 255)];
	});
}

for (const [name, parts] of Object.entries(ICONS)) {
	writeMask(name, 32, rasterize(32, iconCoverage(32, parts)));
}

// Emote glyphs: one per token, named Glyph_<TOKEN> (Tools/emote_glyphs.js).
for (const [token, parts] of Object.entries(EMOTE_GLYPHS)) {
	writeMask("Glyph_" + token, 32, rasterize(32, iconCoverage(32, parts)));
}

// Colored logo: mint mark on a slate rounded square (corner radius 14/64 of the size).
const LOGO_SLATE = [0x18, 0x1d, 0x24];
const LOGO_MINT = [0x5f, 0xe3, 0xc0];
const LOGO_CORNER = 14 / 64;

/** Returns pixel(x, y) -> [r, g, b, a] for the colored logo at `size` px. */
function logoPixels(size) {
	const background = rasterize(size, (x, y) => roundedRectDistance(x, y, 0, 0, size, size, size * LOGO_CORNER) <= 0);
	const mark = rasterize(size, (x, y) => ICONS.Logo.some((covers) => covers(x * (24 / size), y * (24 / size))));
	return (x, y) => {
		const i = y * size + x;
		const m = mark[i] * background[i];
		const rgb = LOGO_SLATE.map((c, k) => Math.round(c * (1 - m) + LOGO_MINT[k] * m));
		return [...rgb, Math.round(background[i] * 255)];
	};
}

// Addon Compartment icon (also the TOC IconTexture).
writeTga("LogoIcon", 64, logoPixels(64));

console.log("Textures written to " + OUT_DIR);

// Project page logo (CurseForge, Wago, GitHub): docs/ is not packaged (.pkgmeta ignores it). -----------

const DOCS_DIR = path.join(__dirname, "..", "docs");

function crc32(buffer) {
	let crc = 0xffffffff;
	for (const byte of buffer) {
		crc ^= byte;
		for (let k = 0; k < 8; k++) {
			crc = crc & 1 ? (crc >>> 1) ^ 0xedb88320 : crc >>> 1;
		}
	}
	return (crc ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
	const length = Buffer.alloc(4);
	length.writeUInt32BE(data.length);
	const typeAndData = Buffer.concat([Buffer.from(type, "ascii"), data]);
	const crc = Buffer.alloc(4);
	crc.writeUInt32BE(crc32(typeAndData));
	return Buffer.concat([length, typeAndData, crc]);
}

/** Writes an 8-bit RGBA PNG (top-left origin). pixel(x, y) returns [r, g, b, a] in 0..255. */
function writePng(file, size, pixel) {
	const header = Buffer.alloc(13);
	header.writeUInt32BE(size, 0);
	header.writeUInt32BE(size, 4);
	header[8] = 8; // bit depth
	header[9] = 6; // RGBA
	const raw = Buffer.alloc(size * (size * 4 + 1));
	for (let y = 0; y < size; y++) {
		const rowStart = y * (size * 4 + 1); // each row starts with filter type 0
		for (let x = 0; x < size; x++) {
			const [r, g, b, a] = pixel(x, y);
			raw.set([r, g, b, a], rowStart + 1 + x * 4);
		}
	}
	const signature = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
	fs.writeFileSync(
		file,
		Buffer.concat([
			signature,
			pngChunk("IHDR", header),
			pngChunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
			pngChunk("IEND", Buffer.alloc(0)),
		])
	);
}

/** Same logo as a scalable SVG, built from the same geometry (24-unit space scaled to `size`). */
function logoSvg(size) {
	const s = size / 24;
	const hex = (rgb) => "#" + rgb.map((c) => c.toString(16).padStart(2, "0")).join("").toUpperCase();
	const n = (value) => Number(value.toFixed(2));
	const [x0, y0, x1, y1] = LOGO_CARD.rect;
	const star = LOGO_STAR.map(([x, y]) => n(x * s) + "," + n(y * s)).join(" ");
	return [
		`<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">`,
		`  <rect width="${size}" height="${size}" rx="${n(size * LOGO_CORNER)}" fill="${hex(LOGO_SLATE)}"/>`,
		`  <rect x="${n(x0 * s)}" y="${n(y0 * s)}" width="${n((x1 - x0) * s)}" height="${n((y1 - y0) * s)}"` +
			` rx="${n(LOGO_CARD.radius * s)}" fill="none" stroke="${hex(LOGO_MINT)}"` +
			` stroke-width="${n(LOGO_CARD.width * s)}"/>`,
		`  <polygon points="${star}" fill="${hex(LOGO_MINT)}"/>`,
		"</svg>",
		"",
	].join("\n");
}

fs.mkdirSync(DOCS_DIR, { recursive: true });
writePng(path.join(DOCS_DIR, "logo.png"), 512, logoPixels(512));
fs.writeFileSync(path.join(DOCS_DIR, "logo.svg"), logoSvg(512));
console.log("Logo written to " + DOCS_DIR);
