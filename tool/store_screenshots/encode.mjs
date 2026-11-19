import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const [input, output] = process.argv.slice(2);
if (!input || !output) throw new Error('Usage: node encode.mjs input.rgba output.png');

const width = 1080;
const height = 1920;
const rgba = fs.readFileSync(input);
if (rgba.length !== width * height * 4) throw new Error('Unexpected raw image size');

const rows = Buffer.alloc(height * (1 + width * 3));
for (let y = 0; y < height; y++) {
  const dst = y * (1 + width * 3);
  rows[dst] = 0;
  for (let x = 0; x < width; x++) {
    const src = (y * width + x) * 4;
    if (rgba[src + 3] !== 255) throw new Error(`Transparent pixel at ${x},${y}`);
    const pixel = dst + 1 + x * 3;
    rows[pixel] = rgba[src];
    rows[pixel + 1] = rgba[src + 1];
    rows[pixel + 2] = rgba[src + 2];
  }
}

function crc32(bytes) {
  let crc = 0xffffffff;
  for (const byte of bytes) {
    crc ^= byte;
    for (let i = 0; i < 8; i++) crc = (crc >>> 1) ^ (crc & 1 ? 0xedb88320 : 0);
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const name = Buffer.from(type, 'ascii');
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length);
  const payload = Buffer.concat([name, data]);
  const check = Buffer.alloc(4);
  check.writeUInt32BE(crc32(payload));
  return Buffer.concat([length, payload, check]);
}

const header = Buffer.alloc(13);
header.writeUInt32BE(width, 0);
header.writeUInt32BE(height, 4);
header[8] = 8;
header[9] = 2;
const png = Buffer.concat([
  Buffer.from('89504e470d0a1a0a', 'hex'),
  chunk('IHDR', header),
  chunk('IDAT', zlib.deflateSync(rows, { level: 9 })),
  chunk('IEND', Buffer.alloc(0)),
]);
fs.mkdirSync(path.dirname(output), { recursive: true });
fs.writeFileSync(output, png);
process.stdout.write(`${output}: ${png.length} bytes\n`);
