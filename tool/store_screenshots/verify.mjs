import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const output = path.resolve('store/play/phone/en-US');
const manifest = JSON.parse(fs.readFileSync(path.join(output, 'manifest.json'), 'utf8'));
assert.equal(manifest.length, 8, 'exactly eight phone screenshots');
assert.deepEqual(
  fs.readdirSync(output).filter((name) => name.endsWith('.png')).sort(),
  manifest.map((entry) => entry.file).sort(),
  'directory contains exactly the eight listed PNGs',
);

for (const [index, entry] of manifest.entries()) {
  assert.equal(entry.file.startsWith(`${index + 1}`.padStart(2, '0') + '-'), true);
  assert.ok(entry.headline.length > 0);
  assert.ok(entry.alt.length > 0 && entry.alt.length <= 140);
  const file = path.join(output, entry.file);
  const bytes = fs.readFileSync(file);
  assert.ok(bytes.length <= 8 * 1024 * 1024, `${entry.file} exceeds 8 MB`);
  assert.equal(bytes.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
  assert.equal(bytes.readUInt32BE(16), 1080, `${entry.file} width`);
  assert.equal(bytes.readUInt32BE(20), 1920, `${entry.file} height`);
  assert.equal(bytes[25], 2, `${entry.file} must be opaque RGB PNG`);
  assert.equal(bytes[24], 8, `${entry.file} must be 8 bits per channel`);
  process.stdout.write(`${entry.file}: 1080x1920 RGB, ${(bytes.length / 1024 / 1024).toFixed(2)} MB\n`);
}
