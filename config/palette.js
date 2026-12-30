.pragma library

// Makes a whole palette from one colour. Works in OKLCH, so every hue comes out
// equally light; the numbers are the design's own.

function srgb(l, c, h) {
    const a = c * Math.cos(h * Math.PI / 180), b = c * Math.sin(h * Math.PI / 180);
    const L = Math.pow(l + 0.3963377774 * a + 0.2158037573 * b, 3);
    const M = Math.pow(l - 0.1055613458 * a - 0.0638541728 * b, 3);
    const S = Math.pow(l - 0.0894841775 * a - 1.291485548 * b, 3);
    return [4.0767416621 * L - 3.3077115913 * M + 0.2309699292 * S, -1.2684380046 * L + 2.6097574011 * M - 0.3413193965 * S, -0.0041960863 * L - 0.7034186147 * M + 1.707614701 * S];
}

// Colours a screen cannot show lose strength until it can.
function hexOf(l, c, h) {
    let v = srgb(l, c, h);
    while (c > 0 && v.some(x => x < -0.0005 || x > 1.0005)) {
        c = Math.max(0, c - 0.004);
        v = srgb(l, c, h);
    }
    return "#" + v.map(x => {
        const y = Math.min(1, Math.max(0, x));
        return Math.round(255 * (y <= 0.0031308 ? 12.92 * y : 1.055 * Math.pow(y, 1 / 2.4) - 0.055)).toString(16).padStart(2, "0");
    }).join("");
}

function light(hex) {
    return [1, 3, 5].map(i => {
        const x = parseInt(hex.slice(i, i + 2), 16) / 255;
        return x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4);
    });
}

function contrast(one, other) {
    const [x, y] = [one, other].map(hex => {
        const [r, g, b] = light(hex);
        return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    }).sort((p, q) => q - p);
    return (x + 0.05) / (y + 0.05);
}

function lchOf(hex) {
    const [r, g, b] = light(hex);
    const L = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const M = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const S = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    const p = 1.9779984951 * L - 2.428592205 * M + 0.4505937099 * S;
    const q = 0.0259040371 * L + 0.7827717662 * M - 0.808675766 * S;
    const c = Math.hypot(p, q), grey = c < 0.002;
    return { l: 0.2104542553 * L + 0.793617785 * M - 0.0040720468 * S, c: grey ? 0 : c, h: grey ? 0 : (Math.atan2(q, p) * 180 / Math.PI + 360) % 360 };
}

function mix(one, other, share) {
    return "#" + [1, 3, 5].map(i => Math.round(parseInt(one.slice(i, i + 2), 16) * share + parseInt(other.slice(i, i + 2), 16) * (1 - share)).toString(16).padStart(2, "0")).join("");
}

// Near the usual red, an alert would look like the accent, so it turns yellow.
function rosy(c, h) {
    return c > 0.03 && Math.min(Math.abs(h - 18), 360 - Math.abs(h - 18)) < 40;
}

// The accent is lightened until it reads on the panels.
function darkFrom(hex) {
    let { l, c, h } = lchOf(hex);
    const k = Math.min(1, c / 0.07), solid = hexOf(0.345, 0.036 * k, h), ink = hexOf(0.325, 0.034 * k, h);
    let accent = hex;
    while (Math.min(contrast(accent, solid), contrast(accent, ink)) < 5 && l < 1) {
        l = Math.min(1, l + 0.01);
        accent = hexOf(l, c, h);
    }
    return { solid, ink, accent, field: hexOf(0.3, 0.03 * k, h), ink2: hexOf(0.35, 0.036 * k, h), edge: mix(accent, solid, 0.34), text: "#f7ece2", sub: hexOf(0.88, 0.02 * k, h), dim: hexOf(0.765, 0.034 * k, h), alert: rosy(c, h) ? hexOf(0.87, 0.09, 82) : hexOf(0.85, 0.07, 18), base: hexOf(0.44, 0.05 * k, h) };
}

// By day: pale panels, dark text, and an accent dark enough to read on them.
function lightFrom(hex) {
    const { c, h } = lchOf(hex);
    return day(h, Math.min(1, c / 0.07), lchOf(hex), hex);
}

function day(side, k, colour, hex) {
    let { l, c, h } = colour;
    const solid = hexOf(0.965, 0.013 * k, side), ink = hexOf(0.985, 0.008 * k, side), field = hexOf(0.915, 0.022 * k, side);
    let accent = hex || hexOf(l, c, h);
    while ((Math.min(contrast(accent, solid), contrast(accent, ink)) < 5 || contrast(accent, field) < 4.5) && l > 0) {
        l -= 0.01;
        accent = hexOf(l, c, h);
    }
    return { solid, field, ink, ink2: ink, accent, edge: mix(accent, solid, 0.34), text: hexOf(0.29, 0.042 * k, side), sub: hexOf(0.41, 0.042 * k, side), dim: hexOf(0.46, 0.042 * k, side), alert: rosy(c, h) ? hexOf(0.49, 0.11, 62) : hexOf(0.5, 0.15, 20), base: hexOf(0.8, 0.05 * k, side) };
}

// The colour that stands for a picture: its most vivid one, brought to the
// strength and lightness of an accent. Greys only win when there is nothing else.
function toneOf(hexes) {
    const best = hexes.map(lchOf).filter(x => x.l > 0.25).sort((a, b) => score(b) - score(a))[0];
    return best ? hexOf(Math.min(0.86, Math.max(0.76, best.l)), Math.min(0.11, best.c), best.h) : "";
}

function score(x) {
    return Math.min(0.16, x.c) - Math.abs(x.l - 0.7) * 0.08;
}

function readHex(raw) {
    const m = /^#?([0-9a-f]{3}|[0-9a-f]{6})$/i.exec(raw.trim());
    return m ? "#" + (m[1].length === 3 ? m[1].replace(/./g, "$&$&") : m[1]).toLowerCase() : "";
}

// The colours a terminal has names for, as strong and as light as the rest.
function terminalFrom(palette, dark) {
    const own = lchOf(palette.accent);
    const strength = Math.min(0.13, Math.max(0.07, own.c));
    const out = { black: dark ? mix(palette.field, "#000000", 0.75) : palette.text, white: dark ? palette.sub : palette.edge };
    out.bright_black = palette.dim;
    out.bright_white = dark ? palette.text : palette.solid;
    const hues = { red: 20, yellow: 80, green: 145, cyan: 205, blue: 260, magenta: 325 };
    for (const name in hues) {
        out[name] = hexOf(dark ? 0.78 : 0.48, strength, hues[name]);
        out["bright_" + name] = hexOf(dark ? 0.85 : 0.41, strength, hues[name]);
    }
    return out;
}
