#!/usr/bin/env node
/**
 * Fingerprint top-level frames → regenerate docs/inventario/estados-negocios-activos.md hints.
 * Usage: FIGMA_TOKEN=figd_... node tool/figma/fingerprint.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '../..');
const FILE_KEY = process.env.FIGMA_FILE_KEY || 'yWSNfBKvJoN0jneNFSx6Nj';
const TOKEN = process.env.FIGMA_TOKEN;

if (!TOKEN) {
  console.error('Set FIGMA_TOKEN');
  process.exit(1);
}

async function figma(pathname) {
  const res = await fetch(`https://api.figma.com/v1${pathname}`, {
    headers: { 'X-Figma-Token': TOKEN },
  });
  const body = await res.json();
  if (!res.ok) throw new Error(`${res.status} ${JSON.stringify(body)}`);
  return body;
}

function fingerprint(doc) {
  const instances = {};
  const texts = [];
  let auto = 0;
  function walk(n) {
    if (n.layoutMode) auto++;
    if (n.type === 'INSTANCE') instances[n.name] = (instances[n.name] || 0) + 1;
    if (n.type === 'TEXT' && n.characters) {
      texts.push(n.characters.replace(/\s+/g, ' ').trim());
    }
    for (const c of n.children || []) walk(c);
  }
  walk(doc);
  const uniq = [...new Set(texts)];
  const chips = uniq.filter(
    (t) =>
      /análisis|Negociación|Prospecto|No logrado|captación|Agendado|pre aprob|espera|contactar|asignar|Referido|logrado|Añadir/i.test(
        t,
      ) && t.length < 55,
  );
  const instKeys = Object.keys(instances).sort();
  const h = doc.absoluteBoundingBox
    ? Math.round(doc.absoluteBoundingBox.height)
    : 0;
  const coarse = JSON.stringify({ inst: instKeys, chips: [...new Set(chips)].sort(), h });
  return { instances, chips: [...new Set(chips)], uniqCount: uniq.length, auto, h, coarse, sample: uniq.slice(0, 8) };
}

function guessState(fp) {
  const keys = Object.keys(fp.instances);
  if (keys.includes('Banner te recomendamos')) return 'bannerRecommend';
  if (keys.includes('Alerta-gradiente-24x24')) return 'alertOnRow';
  if ((fp.instances['Buscador/Top'] || 0) >= 5 || fp.chips.some((c) => /Añadir prospecto/i.test(c))) {
    return 'addProspectModal';
  }
  if (keys.includes('Opciones') && !keys.includes('Elemento tabla')) return 'rowMenuOpen';
  if (keys.includes('Elemento tabla') || fp.chips.includes('Monto logrado')) return 'negociosLogradosTable';
  if (fp.sample.some((t) => t === 'Total Clientes') || fp.chips.includes('Negocio logrado')) {
    return 'dashboardResumen';
  }
  if (keys.includes('Mes') || keys.includes('colapsable') || (fp.instances.buscador || 0) >= 4) {
    return 'filtersExpanded';
  }
  if (fp.h > 1080) return 'detailOrExtraPanel';
  return 'listDefault';
}

const file = await figma(`/files/${FILE_KEY}?depth=2`);
const page = file.document.children[0];
const frames = (page.children || []).filter((c) => c.type === 'FRAME' || c.type === 'INSTANCE');
const ids = frames.map((f) => f.id);

const batches = [];
for (let i = 0; i < ids.length; i += 8) batches.push(ids.slice(i, i + 8));

const nodes = {};
for (const batch of batches) {
  const data = await figma(`/files/${FILE_KEY}/nodes?ids=${encodeURIComponent(batch.join(','))}&depth=8`);
  Object.assign(nodes, data.nodes || {});
  await new Promise((r) => setTimeout(r, 1200));
}

const rows = [];
for (const f of frames) {
  const doc = nodes[f.id]?.document;
  if (!doc) {
    rows.push({ id: f.id, name: f.name, error: true });
    continue;
  }
  const fp = fingerprint(doc);
  rows.push({ id: f.id, name: f.name, state: guessState(fp), ...fp });
}

const byState = {};
for (const r of rows) {
  const k = r.state || 'unknown';
  (byState[k] = byState[k] || []).push(r);
}

const outDir = path.join(ROOT, 'docs/inventario');
fs.mkdirSync(outDir, { recursive: true });
fs.writeFileSync(path.join(outDir, 'fingerprint.json'), JSON.stringify({ fileKey: FILE_KEY, rows, byState }, null, 2));

const lines = [
  '# Inventario auto (fingerprint)',
  '',
  `File \`${FILE_KEY}\`. Generado por \`tool/figma/fingerprint.mjs\`.`,
  '',
  '| Estado sugerido | Count | Node IDs (refs) |',
  '|---|---|---|',
];
for (const [state, list] of Object.entries(byState).sort((a, b) => b[1].length - a[1].length)) {
  const refs = list
    .slice(0, 6)
    .map((x) => `\`${x.id}\``)
    .join(', ');
  const more = list.length > 6 ? ` (+${list.length - 6})` : '';
  lines.push(`| \`${state}\` | ${list.length} | ${refs}${more} |`);
}
lines.push('', 'Ver también `estados-negocios-activos.md` (curado).', '');
fs.writeFileSync(path.join(outDir, 'fingerprint.md'), lines.join('\n'));
console.log(`Wrote ${rows.length} frames → docs/inventario/fingerprint.{json,md}`);
