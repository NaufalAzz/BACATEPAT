import assert from 'node:assert/strict';
import {mkdtemp, mkdir, readFile, writeFile, rm} from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {referencedBundle, validateDist} from '../tool/validate-dist.mjs';

const bundle = 'src-0123456789abcdef';
assert.equal(referencedBundle(`<script type="module" src="/${bundle}/app.js"></script>`), bundle);
assert.throws(() => referencedBundle('<script src="/src-0123456789abcdef/app.js"></script><link href="/src-fedcba9876543210/site.css">'), /exactly one hashed bundle/);
const installer = await readFile(new URL('../tool/install-frontend-correction.sh', import.meta.url), 'utf8');
assert.match(installer, /--dry-run\|--install\|--rollback/);
assert.match(installer, /bacatepat-private\/backups\/frontend/);
assert.match(installer, /trap restore_on_failure ERR INT TERM/);
assert.match(installer, /config\.json/);
const packager = await readFile(new URL('../tool/package-frontend-update.ps1', import.meta.url), 'utf8');
assert.match(packager, /install-frontend-correction\.sh/);
assert.match(packager, /WriteAllText\(.*SHA256SUMS/);
assert.doesNotMatch(packager, /foreach \(\$name in @\('index\.html','config\.json'/);

const root = await mkdtemp(path.join(os.tmpdir(), 'bacatepat-dist-check-'));
try {
  const src = path.join(root, bundle);
  await mkdir(src);
  await writeFile(path.join(root, 'index.html'), `<script type="module" src="/${bundle}/app.js"></script>`);
  await writeFile(path.join(src, 'app.js'), `import './child.js';`);
  await writeFile(path.join(src, 'child.js'), 'export const ready = true;');
  assert.deepEqual(await validateDist(root), {bundle, entryCount: 1, dependencyCount: 2});
  await writeFile(path.join(root, 'index.html'), '<script type="module" src="/src-fedcba9876543210/app.js"></script>');
  await assert.rejects(validateDist(root), /Missing frontend reference/);
  await writeFile(path.join(root, 'index.html'), `<script type="module" src="/${bundle}/app.js"></script>`);
  await writeFile(path.join(src, 'app.js'), `import './missing.js';`);
  await assert.rejects(validateDist(root), /Missing bundled dependency/);
} finally {
  await rm(root, {recursive: true, force: true});
}
console.log('Frontend deployment bundle checks passed.');
