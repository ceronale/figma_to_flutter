/**
 * Download Figma frame PNGs into docs/inventario/refs/
 * Uses curl.exe (Windows) to avoid Node TLS issues behind VPN/proxy.
 * Usage: FIGMA_TOKEN=figd_... node tool/figma/download_refs.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '../..');
const OUT = path.join(ROOT, 'docs/inventario/refs');
const CACHE = path.join(ROOT, 'tool/figma/.cache');
const FILE_KEY = process.env.FIGMA_FILE_KEY || 'yWSNfBKvJoN0jneNFSx6Nj';
const TOKEN = process.env.FIGMA_TOKEN;

if (!TOKEN) {
  console.error('Set FIGMA_TOKEN');
  process.exit(1);
}

/** Canonical screens + one PNG per UI state (not every duplicate frame). */
const REFS = [
  { id: '1:709', file: '1-709.png', label: 'negociosActivos/listDefault' },
  { id: '1:1057', file: '1-1057.png', label: 'negociosActivos/filtersExpanded' },
  { id: '1:4582', file: '1-4582.png', label: 'negociosActivos/listWithPagination' },
  { id: '1:7411', file: '1-7411.png', label: 'negociosActivos/bannerRecommend' },
  { id: '1:8153', file: '1-8153.png', label: 'negociosActivos/detailOrExtraPanel' },
  { id: '1:9826', file: '1-9826.png', label: 'negociosActivos/addProspectModal' },
  { id: '1:10247', file: '1-10247.png', label: 'negociosActivos/rowMenuOpen' },
  { id: '1:10650', file: '1-10650.png', label: 'negociosActivos/alertOnRow' },
  { id: '1:11825', file: '1-11825.png', label: 'negociosActivos/addProspectModal-alt' },
  { id: '1:7152', file: '1-7152.png', label: 'resumen/dashboard' },
  { id: '1:7281', file: '1-7281.png', label: 'resumen/dashboard-alt' },
  { id: '1:7763', file: '1-7763.png', label: 'negociosLogrados' },
  { id: '1:12627', file: '1-12627.png', label: 'pipeline/prospecto' },
  { id: '1:12634', file: '1-12634.png', label: 'pipeline/analisis' },
  { id: '1:12643', file: '1-12643.png', label: 'pipeline/negociacion' },
  { id: '1:12650', file: '1-12650.png', label: 'pipeline/logrado' },
  { id: '1:12653', file: '1-12653.png', label: 'pipeline/no-logrado' },
  { id: '1:12660', file: '1-12660.png', label: 'agenda/citas' },
  { id: '1:12835', file: '1-12835.png', label: 'agenda/agendar' },
  { id: '1:13045', file: '1-13045.png', label: 'agenda-or-extra-c' },
  { id: '1:13257', file: '1-13257.png', label: 'agenda-or-extra-d' },
  { id: '1:13583', file: '1-13583.png', label: 'agenda-or-extra-e' },
  { id: '1:13797', file: '1-13797.png', label: 'agenda-or-extra-f' },
];

fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(CACHE, { recursive: true });

function sleepSync(ms) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
}

function curlJson(url, attempt = 1) {
  const tmp = path.join(CACHE, `curl-${Date.now()}.json`);
  try {
    execFileSync(
      'curl.exe',
      ['-sS', '-H', `X-Figma-Token: ${TOKEN}`, url, '-o', tmp],
      { stdio: ['ignore', 'pipe', 'pipe'] },
    );
  } catch (e) {
    if (attempt > 8) throw e;
    console.warn(`curl failed — retry ${attempt}`);
    sleepSync(3000 * attempt);
    return curlJson(url, attempt + 1);
  }
  const text = fs.readFileSync(tmp, 'utf8');
  fs.unlinkSync(tmp);
  const body = JSON.parse(text);
  if (body.status === 429 || body.err === 'Rate limit exceeded') {
    if (attempt > 8) {
      console.warn(`429 giving up batch after ${attempt} attempts`);
      return { images: {}, rateLimited: true };
    }
    const wait = Math.min(180_000, 15_000 * attempt);
    console.warn(`429 — wait ${wait / 1000}s (attempt ${attempt})`);
    sleepSync(wait);
    return curlJson(url, attempt + 1);
  }
  return body;
}

function curlFile(url, dest) {
  execFileSync('curl.exe', ['-sS', '-L', url, '-o', dest], {
    stdio: ['ignore', 'pipe', 'pipe'],
  });
  return fs.statSync(dest).size;
}

const missing = REFS.filter((r) => !fs.existsSync(path.join(OUT, r.file)));
console.log(`Need ${missing.length}/${REFS.length} PNGs`);

const chunkSize = 4;
for (let i = 0; i < missing.length; i += chunkSize) {
  const chunk = missing.slice(i, i + chunkSize);
  const ids = chunk.map((c) => c.id).join(',');
  console.log(`images batch: ${ids}`);
  const data = curlJson(
    `https://api.figma.com/v1/images/${FILE_KEY}?ids=${encodeURIComponent(ids)}&format=png&scale=1`,
  );
  const images = data.images || {};
  for (const ref of chunk) {
    const url = images[ref.id];
    const dest = path.join(OUT, ref.file);
    if (!url) {
      console.warn(`  NO URL for ${ref.id} (${ref.label})`);
      continue;
    }
    const n = curlFile(url, dest);
    console.log(`  OK ${ref.file} (${n} bytes) — ${ref.label}`);
    sleepSync(500);
  }
  sleepSync(2000);
}

const index = REFS.map((r) => {
  const p = path.join(OUT, r.file);
  const ok = fs.existsSync(p);
  return {
    ...r,
    bytes: ok ? fs.statSync(p).size : 0,
    ok,
  };
});
fs.writeFileSync(
  path.join(OUT, 'index.json'),
  JSON.stringify({ fileKey: FILE_KEY, generatedAt: new Date().toISOString(), refs: index }, null, 2),
);
console.log('Wrote docs/inventario/refs/index.json');
console.log(
  `Done: ${index.filter((x) => x.ok).length} present, ${index.filter((x) => !x.ok).length} missing`,
);
