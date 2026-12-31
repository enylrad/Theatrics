// Draws the art of the wheel into Media/, one image for each piece of each look. Run it with `npm run art`.
//
// Every image is a formula: for a point, in the units of the wheel, the layers of color that are there. The measures are
// the ones of UI/Theme.lua, so the art and the addon cannot disagree.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { readText } from '../checks/lib.mjs';

const MEDIA_FOLDER = 'Media';

/** Reads a measure of UI/Theme.lua. */
function measure(name) {
    const found = readText('UI/Theme.lua').match(new RegExp(`^ {4}${name} = (\\d+),`, 'm'));
    if (!found) {
        throw new Error(`UI/Theme.lua has no measure ${name}.`);
    }
    return Number(found[1]);
}
const [OUTER, RIM, HUB] = ['OUTER', 'RIM', 'HUB'].map(measure);
const [PLATE_REACH, HUB_REACH, LINE_WIDTH, JEWEL_REACH] = ['PLATE_REACH', 'HUB_REACH', 'LINE_WIDTH', 'JEWEL_REACH'].map(measure);

// The metal around a window of WoW: Forever, from the outside in, so that the wheel goes with the windows of the game.
const METAL = ['#593c10', '#674a23', '#785b35', '#9f7f58', '#7a6245', '#3a2810', '#342109', '#432807', '#402609', '#2a1a08'];
const GOLD = [[0, '#ffe9a0'], [0.5, '#c0922f'], [1, '#7a5310']];
const BLACK = '#000000';
const NIGHT = '#090b10';

const limit = (value) => Math.max(0, Math.min(1, value));
const mix = (from, to, part) => from.map((value, i) => value + (to[i] - value) * part);

/** `#rrggbb` or `#rrggbbaa` as four numbers from 0 to 1. */
function parseColor(text) {
    return [1, 3, 5, 7].map((at) => (at < text.length ? parseInt(text.slice(at, at + 2), 16) / 255 : 1));
}

/** Returns the color of a gradient at each place from 0 to 1. */
function gradient(stops) {
    const list = stops.map(([place, color]) => [place, parseColor(color)]);
    return (place) => {
        const next = list.findIndex(([at]) => at >= place);
        if (next <= 0) {
            return next === 0 ? list[0][1] : list.at(-1)[1];
        }
        const [[from, before], [to, after]] = [list[next - 1], list[next]];
        return mix(before, after, (place - from) / (to - from));
    };
}

// A layer is how far inside its shape a point is, in units and negative outside, and the color it has there.
const plain = (color) => {
    const parsed = parseColor(color);
    return () => parsed;
};
const downwards = (stops, reach) => {
    const colorAt = gradient(stops);
    return (x, y) => colorAt((y / reach + 1) / 2);
};
const outwards = (stops, reach) => {
    const colorAt = gradient(stops);
    return (x, y) => colorAt(Math.sqrt(x * x + y * y) / reach);
};
const disc = (radius, color) => ({ color, inside: (x, y) => radius - Math.sqrt(x * x + y * y) });
const ring = (from, to, color) => ({
    color,
    inside: (x, y) => {
        const distance = Math.sqrt(x * x + y * y);
        return Math.min(distance - from, to - distance);
    },
});
const band = (width, color) => ({ color, inside: (x, y) => width / 2 - Math.abs(y) });
const diamond = (halfWidth, halfHeight, color) => ({
    color,
    inside: (x, y) =>
        (1 - Math.abs(x) / halfWidth - Math.abs(y) / halfHeight) / Math.sqrt(halfWidth ** -2 + halfHeight ** -2),
});
const roundedSquare = (half, corner, color) => ({
    color,
    inside: (x, y) => {
        const [overX, overY] = [Math.abs(x) - half + corner, Math.abs(y) - half + corner];
        const outside = Math.sqrt(Math.max(overX, 0) ** 2 + Math.max(overY, 0) ** 2);
        return corner - outside - Math.min(Math.max(overX, overY), 0);
    },
});

/** A number from 0 to 1 for each pair of whole numbers. It looks random, and is always the same. */
function scatter(x, y) {
    let bits = Math.imul(x, 374761393) + Math.imul(y, 668265263);
    bits = Math.imul(bits ^ (bits >>> 13), 1274126177);
    return ((bits ^ (bits >>> 16)) >>> 0) / 2 ** 32;
}

/** Soft spots of about a unit, from 0 to 1. */
function spots(x, y) {
    const [left, top] = [Math.floor(x), Math.floor(y)];
    const [partX, partY] = [x - left, y - top].map((part) => part * part * (3 - 2 * part));
    const row = (at) => scatter(left, at) + (scatter(left + 1, at) - scatter(left, at)) * partX;
    return row(top) + (row(top + 1) - row(top)) * partY;
}

/** Spots of several sizes, each one with its weight, from -0.5 to 0.5. */
const texture = (sizes) => {
    const total = sizes.reduce((sum, [, weight]) => sum + weight, 0);
    return (x, y) => sizes.reduce((sum, [size, weight]) => sum + spots(x / size, y / size) * weight, 0) / total - 0.5;
};
const LEATHER = texture([[26, 1], [9, 0.7], [2.2, 0.8]]);
const WEAR = texture([[14, 1], [3.5, 0.8], [1.1, 0.5]]);

/** Makes a color lighter and darker here and there. */
const rough = (color, pattern, amount) => (x, y) => {
    const [red, green, blue, opacity] = color(x, y);
    const light = 1 + pattern(x, y) * amount;
    return [...[red, green, blue].map((value) => limit(value * light)), opacity];
};

/** A ring of worn metal, as the frame of a window. */
const metalRing = (from, to) => {
    const colorAt = gradient(METAL.map((color, i) => [i / (METAL.length - 1), color]));
    const across = (x, y) => colorAt((to - Math.sqrt(x * x + y * y)) / (to - from));
    return ring(from, to, rough(across, WEAR, 0.7));
};

/** A shadow between two distances, with the opacity that it has at each one. */
const shadow = (from, to, opacityFrom, opacityTo) =>
    ring(from, to, (x, y) => {
        const part = limit((Math.sqrt(x * x + y * y) - from) / (to - from));
        return [0, 0, 0, opacityFrom + (opacityTo - opacityFrom) * part];
    });

const plate = (layers) => ({ width: 512, height: 512, reach: PLATE_REACH, layers });
const lit = (layers) => ({ width: 512, height: 512, reach: OUTER, layers });
const hub = (layers) => ({ width: 256, height: 256, reach: HUB_REACH, layers });
const line = (layers) => ({ width: 8, height: 32, reach: LINE_WIDTH / 2, layers });
const jewel = (layers) => ({ width: 64, height: 64, reach: JEWEL_REACH, layers });
// The border of an icon is drawn as big as its image and shown a bit bigger than the icon, which covers the rest.
const border = (layers) => ({ width: 128, height: 128, reach: 1, layers });
const BORDER_EDGE = 0.98;
const WORN = [[0, '#b08d62'], [0.5, '#785b35'], [1, '#432807']];

/** Every image, by the name of its file. */
export const IMAGES = {
    ForeverPlate: plate([
        shadow(OUTER + RIM, OUTER + RIM + 6, 0.8, 0),
        disc(OUTER + 1, rough(outwards([[0.36, '#120b05'], [0.7, '#23160b'], [1, '#150d06']], OUTER), LEATHER, 1.3)),
        shadow(OUTER - 9, OUTER, 0, 0.75),
        ring(OUTER - 0.5, OUTER + 1, plain(BLACK)),
        metalRing(OUTER, OUTER + RIM + 1),
    ]),
    // As a card that is chosen in the game: a gold light that comes from the edge.
    ForeverLit: lit([
        ring(HUB, OUTER, outwards([[0.36, '#7a4a0a30'], [0.72, '#c07c0c70'], [0.93, '#f8b400b8'], [1, '#ffd24ae0']], OUTER)),
        ring(OUTER - 2, OUTER - 0.5, plain('#ffe9a0')),
        ring(HUB + 4.5, HUB + 5.7, plain('#f0d341c0')),
    ]),
    ForeverLitEdge: line([band(1.6, plain('#ffd24ac0'))]),
    ForeverHub: hub([
        shadow(HUB + 4, HUB + 6, 0.8, 0),
        disc(HUB, rough(outwards([[0, '#1a1009'], [1, '#090603']], HUB), LEATHER, 1)),
        shadow(HUB - 6, HUB, 0, 0.7),
        metalRing(HUB - 0.5, HUB + 4.5),
    ]),
    ForeverLine: line([band(4, plain('#000000b0')), band(1.6, plain('#5d4322'))]),
    ForeverJewel: jewel([
        diamond(8, 8, plain(BLACK)),
        diamond(6.6, 6.6, downwards([[0, '#c9a574'], [0.5, '#7a5b34'], [1, '#33210c']], 6.6)),
        diamond(3.2, 3.2, plain('#4a3216')),
    ]),
    ForeverSquare: border([
        roundedSquare(BORDER_EDGE, 0.16, plain(BLACK)),
        roundedSquare(0.95, 0.14, downwards(WORN, 1)),
        roundedSquare(0.885, 0.1, plain(BLACK)),
    ]),
    ForeverRound: border([
        disc(BORDER_EDGE, plain(BLACK)),
        disc(0.95, downwards(WORN, 1)),
        disc(0.885, plain(BLACK)),
    ]),

    GamePlate: plate([
        disc(OUTER + RIM, plain(NIGHT)),
        ring(OUTER + RIM - 2.75, OUTER + RIM - 0.25, downwards(GOLD, OUTER + RIM)),
        disc(OUTER, outwards([[0.3, '#12151d'], [1, '#2b303d']], OUTER)),
        ring(OUTER - 0.5, OUTER + 0.5, plain('#c0922f')),
    ]),
    GameLit: lit([
        ring(HUB, OUTER, outwards([[0.36, '#1d3b6633'], [1, '#4f93e6']], OUTER)),
        ring(OUTER - 4, OUTER, plain('#bfe0ff')),
    ]),
    GameHub: hub([
        disc(HUB + 3, plain(NIGHT)),
        disc(HUB + 1, plain('#0e1016')),
        ring(HUB - 0.25, HUB + 2.25, downwards(GOLD, HUB + 2.25)),
    ]),
    GameLine: line([band(1.4, plain('#c0922f88'))]),
    GameJewel: jewel([diamond(8.4, 9.4, downwards(GOLD, 9.4)), diamond(5.6, 6.6, plain('#4f93e6'))]),
    GameSquare: border([roundedSquare(BORDER_EDGE, 0.18, downwards(GOLD, 1))]),
    GameRound: border([disc(BORDER_EDGE, downwards(GOLD, 1))]),

    LightPlate: {
        width: 128, // it is only a soft shadow, that says the same with fewer pixels
        height: 128,
        reach: PLATE_REACH,
        layers: [disc(PLATE_REACH, outwards([[0.3, '#06070cc7'], [0.75, '#06070c80'], [1, '#06070c00']], PLATE_REACH))],
    },
    LightLit: lit([
        ring(HUB + 4, OUTER, outwards([[0.38, '#ffe9a899'], [1, '#ffe9a800']], OUTER)),
        ring(HUB + 3, HUB + 9, plain('#ffe9a8')),
    ]),
    LightHub: hub([disc(HUB, plain('#0b0d14d9')), ring(HUB - 1, HUB, plain('#ffffff55'))]),
    LightSquare: border([roundedSquare(BORDER_EDGE, 0.12, plain('#ffffffe0'))]),
    LightRound: border([disc(BORDER_EDGE, plain('#ffffffe0'))]),

    Half: { width: 512, height: 8, reach: 1, layers: [{ color: plain('#ffffff'), inside: (x) => x }] },
    // The shape of a soft icon: a disc that goes away softly towards its edge.
    Fade: {
        width: 128,
        height: 128,
        reach: 1,
        layers: [disc(1, outwards([[0.72, '#ffffff'], [0.86, '#ffffffa8'], [1, '#ffffff00']], 1))],
    },
};

/** Returns the points of an image as rows of blue, green, red and opacity, from the bottom up, as a TGA keeps them. */
function paint({ width, height, reach, layers }) {
    const pixels = Buffer.alloc(width * height * 4);
    const unit = (reach * 2) / height;
    const unitX = Math.min(unit, (reach * 2) / width);
    for (let row = 0; row < height; row++) {
        const y = (height - row - 0.5) * unit - reach;
        for (let column = 0; column < width; column++) {
            const x = (column + 0.5) * unitX - (width * unitX) / 2;
            let [red, green, blue, opacity] = [0, 0, 0, 0];
            for (const { color, inside } of layers) {
                const cover = limit(inside(x, y) / unitX + 0.5);
                if (cover > 0) {
                    const top = color(x, y);
                    const added = top[3] * cover;
                    const total = added + opacity * (1 - added);
                    if (total > 0) {
                        [red, green, blue] = mix([red, green, blue], top, added / total);
                    }
                    opacity = total;
                }
            }
            pixels.set([blue, green, red, opacity].map((value) => Math.round(value * 255)), (row * width + column) * 4);
        }
    }
    return pixels;
}

const TRUE_COLOR = 2; // without compression, the kind of TGA that the client surely reads
const BITS = 32;
const OPACITY_BITS = 8;

/** Returns an image as the bytes of a TGA. */
export function toTga(image) {
    const header = Buffer.alloc(18);
    header[2] = TRUE_COLOR;
    header.writeUInt16LE(image.width, 12);
    header.writeUInt16LE(image.height, 14);
    header[16] = BITS;
    header[17] = OPACITY_BITS;
    return Buffer.concat([header, paint(image)]);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
    mkdirSync(MEDIA_FOLDER, { recursive: true });
    for (const [name, image] of Object.entries(IMAGES)) {
        writeFileSync(join(MEDIA_FOLDER, `${name}.tga`), toTga(image));
    }
    console.log(`art: ${Object.keys(IMAGES).length} images drawn in ${MEDIA_FOLDER}.`);
}
