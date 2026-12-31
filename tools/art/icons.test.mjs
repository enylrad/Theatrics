import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import { readText } from '../checks/lib.mjs';

const ICONS_FOLDER = 'Media/Icons';
const ICON_OF_THE_ADDON = 'ADDON';
const TYPES = ['CUSTOM', 'COMMAND', 'MACRO', 'LANGUAGE'];
const SAME_AS_AN_EMOTE = 'HELLO'; // it has the mask of GREET

// Compressed, as the images of the game are: a lot smaller, and with the reduced versions that keep them clean when small.
const FORMAT = 'BLP2';
const COMPRESSED = 2;
const SIDE = 128;
const LARGEST_FILE = 16 * 1024;

test('there is a mask for each emote, each voice and each type, and no other', () => {
    const tokens = [...readText('Core/Actions.lua').matchAll(/^ {4}\{ "([A-Z]+)", "\w+" \},$/gm)].map((match) => match[1]);
    const expected = new Set([...tokens, ...TYPES, ICON_OF_THE_ADDON]);
    expected.delete(SAME_AS_AN_EMOTE);
    const files = readdirSync(ICONS_FOLDER).map((file) => file.replace(/\.blp$/, ''));
    assert.deepEqual(files.sort(), [...expected].sort());
});

test('every icon is a small, compressed square', () => {
    for (const file of readdirSync(ICONS_FOLDER)) {
        const image = readFileSync(`${ICONS_FOLDER}/${file}`);
        assert.equal(image.toString('latin1', 0, 4), FORMAT, file);
        assert.equal(image[8], COMPRESSED, file);
        assert.equal(image[11], 1, `${file} has no reduced versions`);
        assert.deepEqual([image.readUInt32LE(12), image.readUInt32LE(16)], [SIDE, SIDE], file);
        assert.ok(image.length <= LARGEST_FILE, file);
    }
});
