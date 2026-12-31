import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import { readText } from '../checks/lib.mjs';
import { IMAGES, toTga } from './wheel.mjs';

test('every image of Media/ is as the script draws it', () => {
    for (const [name, image] of Object.entries(IMAGES)) {
        assert.ok(readFileSync(`Media/${name}.tga`).equals(toTga(image)), `${name} is old: run npm run art.`);
    }
});

test('the theme names the images there are, and no other', () => {
    const named = [...readText('UI/Theme.lua').matchAll(/MEDIA \.\. "(\w+)"/g)].map((match) => match[1]);
    const files = readdirSync('Media').filter((file) => file.endsWith('.tga')); // the icons are in a folder of their own
    const drawn = files.map((file) => file.replace(/\.tga$/, ''));
    assert.deepEqual(named.sort(), drawn.sort());
});

test('the game only reads images whose sides are powers of two', () => {
    for (const [name, { width, height }] of Object.entries(IMAGES)) {
        for (const side of [width, height]) {
            assert.ok(Number.isInteger(Math.log2(side)), `${name} measures ${side}.`);
        }
    }
});
