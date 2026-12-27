import {readFile, stat} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

function localReferences(text, patterns) {
  const found = [];
  for (const pattern of patterns) {
    for (const match of text.matchAll(pattern)) {
      const value = match[1]?.trim();
      if (value && !/^(?:data:|https?:|blob:|#|\/\/)/i.test(value)) found.push(value);
    }
  }
  return [...new Set(found)];
}

export function referencedBundle(indexHtml) {
  const bundles = new Set([...indexHtml.matchAll(/(?:src|href)=["']\/(src-[a-f0-9]{16})\//g)].map(match => match[1]));
  if (bundles.size !== 1) throw new Error(`index.html must reference exactly one hashed bundle; found ${bundles.size}.`);
  return [...bundles][0];
}

export async function validateDist(distPath) {
  const dist = path.resolve(distPath);
  const html = await readFile(path.join(dist, 'index.html'), 'utf8');
  const bundle = referencedBundle(html);
  const allRefs = localReferences(html, [/\b(?:src|href)=["']([^"']+)["']/g]);
  const queue = [];
  for (const ref of allRefs) {
    const resolved = path.resolve(dist, ref.replace(/^\//, ''));
    if (!resolved.startsWith(dist + path.sep)) throw new Error(`Frontend reference escapes dist: ${ref}`);
    try { await stat(resolved); } catch { throw new Error(`Missing frontend reference: ${ref}`); }
    if (resolved.includes(path.sep + bundle + path.sep) && /\.(?:js|css)$/i.test(resolved)) queue.push(resolved);
  }

  const visited = new Set();
  while (queue.length) {
    const file = queue.pop();
    if (visited.has(file)) continue;
    visited.add(file);
    const content = await readFile(file, 'utf8');
    const refs = localReferences(content, [
      /\bfrom\s*["']([^"']+)["']/g,
      /\bimport\s*["']([^"']+)["']/g,
      /\bimport\s*\(\s*["']([^"']+)["']\s*\)/g,
      /\burl\(\s*["']?([^"')]+)["']?\s*\)/g,
    ]);
    for (const ref of refs) {
      if (ref.startsWith('/')) {
        const resolved = path.resolve(dist, ref.slice(1));
        if (!resolved.startsWith(dist + path.sep)) throw new Error(`Frontend dependency escapes dist: ${ref}`);
        try { await stat(resolved); } catch { throw new Error(`Missing frontend dependency: ${ref}`); }
        if (resolved.includes(path.sep + bundle + path.sep) && /\.(?:js|css)$/i.test(resolved)) queue.push(resolved);
        continue;
      }
      if (!ref.startsWith('.')) continue;
      const resolved = path.resolve(path.dirname(file), decodeURIComponent(ref.split(/[?#]/, 1)[0]));
      if (!resolved.startsWith(path.join(dist, bundle) + path.sep)) throw new Error(`Bundled dependency escapes ${bundle}: ${ref}`);
      try { await stat(resolved); } catch { throw new Error(`Missing bundled dependency: ${path.relative(dist, resolved)}`); }
      if (/\.(?:js|css)$/i.test(resolved)) queue.push(resolved);
    }
  }
  return {bundle, entryCount: allRefs.length, dependencyCount: visited.size};
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const distPath = process.argv[2] || path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../dist');
  const result = await validateDist(distPath);
  console.log(`Frontend bundle verified: ${result.bundle}; ${result.entryCount} entry references; ${result.dependencyCount} JS/CSS dependencies.`);
}
