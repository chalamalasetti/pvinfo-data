// Fetches the official pages behind agency facts that the 12 Dec 2026 fact check
// could not reach, and records what each page says, so the facts can be settled.
// Read-only: plain GETs of public pages; writes one JSON file; touches no database.
// Input:  data/agency-fact-pages-input.json  ({rows: [{id, agency_id, field, claim, urls, look_for, links?}]})
// Output: data/agency-fact-pages.json         (per fact: each URL's status, final URL, title, which words
//                                               were found with a short excerpt, and matching links)
// Usage:  node scripts/agency-fact-pages.mjs [input.json] [output.json]
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {execFileSync} from 'node:child_process';

const input = process.argv[2] || 'data/agency-fact-pages-input.json';
const output = process.argv[3] || 'data/agency-fact-pages.json';
const TIMEOUT_MS = 25000;
const PARALLEL = 3;
const TRIES = 3;
const MAX_BYTES = 8 * 1024 * 1024;
const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36';
const HEADERS = {'user-agent': UA, accept: 'text/html,application/xhtml+xml,application/pdf;q=0.9,*/*;q=0.8',
  'accept-language': 'en;q=0.9,zh;q=0.8,ko;q=0.8,ja;q=0.8,ar;q=0.5,*;q=0.3'};

const sleep = ms => new Promise(r => setTimeout(r, ms));

function charsetOf(contentType, bytes) {
  const fromHeader = /charset=([\w-]+)/i.exec(contentType || '')?.[1];
  if (fromHeader) return fromHeader.toLowerCase();
  const head = bytes.subarray(0, 4096).toString('latin1');
  return (/<meta[^>]+charset=["']?([\w-]+)/i.exec(head)?.[1] || 'utf-8').toLowerCase();
}

function decode(bytes, charset) {
  try { return new TextDecoder(charset === 'gb2312' ? 'gbk' : charset).decode(bytes); }
  catch { return new TextDecoder('utf-8').decode(bytes); }
}

function pdfText(bytes) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'factpdf-'));
  const file = path.join(dir, 'doc.pdf');
  try {
    fs.writeFileSync(file, bytes);
    return execFileSync('pdftotext', ['-l', '20', '-layout', file, '-'], {maxBuffer: 32 * 1024 * 1024}).toString('utf8');
  } catch (e) { return ''; }
  finally { fs.rmSync(dir, {recursive: true, force: true}); }
}

const ENTITIES = {amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' '};
function htmlText(html) {
  return html.replace(/<(script|style|noscript)[\s\S]*?<\/\1>/gi, ' ').replace(/<[^>]+>/g, ' ')
    .replace(/&(#x?[0-9a-f]+|\w+);/gi, (m, e) => e[0] === '#'
      ? String.fromCodePoint(parseInt(e[1].toLowerCase() === 'x' ? e.slice(2) : e.slice(1), e[1].toLowerCase() === 'x' ? 16 : 10))
      : (ENTITIES[e.toLowerCase()] ?? m))
    .replace(/\s+/g, ' ').trim();
}

async function fetchOnce(url) {
  const res = await fetch(url, {headers: HEADERS, redirect: 'follow', signal: AbortSignal.timeout(TIMEOUT_MS)});
  const contentType = (res.headers.get('content-type') || '').trim();
  const buf = Buffer.from(await res.arrayBuffer()).subarray(0, MAX_BYTES);
  const isPdf = /pdf/i.test(contentType) || buf.subarray(0, 5).toString('latin1') === '%PDF-';
  const raw = isPdf ? '' : decode(buf, charsetOf(contentType, buf));
  return {status: res.status, final_url: res.url || url, content_type: contentType.split(';')[0] || null,
    bytes: buf.length, pdf: isPdf, raw, text: isPdf ? pdfText(buf).replace(/\s+/g, ' ').trim() : htmlText(raw)};
}

const cache = new Map();
function fetchPage(url) {
  if (!cache.has(url)) cache.set(url, (async () => {
    let last = null;
    for (let i = 1; i <= TRIES; i++) {
      try {
        const r = await fetchOnce(url);
        if (r.status < 500 && r.status !== 429) return {...r, tries: i};
        last = {...r, tries: i};
      } catch (e) {
        const timeout = e?.name === 'TimeoutError' || e?.name === 'AbortError';
        last = {error: timeout ? 'timeout' : String(e?.cause?.code || e?.message || e).slice(0, 160), tries: i};
      }
      await sleep(3000 * i);
    }
    return last;
  })());
  return cache.get(url);
}

function excerpt(text, word) {
  const i = text.toLowerCase().indexOf(word.toLowerCase());
  if (i < 0) return null;
  return text.slice(Math.max(0, i - 160), i + word.length + 160);
}

function matchingLinks(raw, finalUrl, patterns) {
  const out = new Set();
  for (const m of raw.matchAll(/href\s*=\s*["']([^"'#]+)["']/gi)) {
    let href;
    try { href = new URL(m[1], finalUrl).href; } catch { continue; }
    if (patterns.some(p => new RegExp(p, 'i').test(href))) out.add(href);
  }
  return [...out].slice(0, 40);
}

async function checkRow(row) {
  const pages = [];
  for (const url of row.urls) {
    const p = await fetchPage(url);
    if (p.error) { pages.push({url, ok: false, error: p.error, tries: p.tries}); continue; }
    const found = {};
    for (const w of row.look_for || []) found[w] = excerpt(p.text, w);
    pages.push({url, ok: p.status >= 200 && p.status < 400, status: p.status, final_url: p.final_url,
      redirected: p.final_url !== url, content_type: p.content_type, pdf: p.pdf, bytes: p.bytes, tries: p.tries,
      title: /<title[^>]*>([\s\S]*?)<\/title>/i.exec(p.raw)?.[1]?.replace(/\s+/g, ' ').trim().slice(0, 200) || null,
      text_chars: p.text.length, text_head: p.text.slice(0, 600), found,
      links: row.links ? matchingLinks(p.raw, p.final_url, row.links) : undefined});
  }
  const words = row.look_for || [];
  const any = pages.some(p => p.ok);
  const wordsFound = words.filter(w => pages.some(p => p.found?.[w]));
  return {id: row.id, agency_id: row.agency_id, field: row.field, claim: row.claim,
    reached: any, words_found: wordsFound, words_missing: words.filter(w => !wordsFound.includes(w)), pages};
}

const rows = JSON.parse(fs.readFileSync(input, 'utf8')).rows;
const results = new Array(rows.length);
let next = 0;
await Promise.all(Array.from({length: PARALLEL}, async () => {
  while (next < rows.length) { const i = next++; results[i] = await checkRow(rows[i]); }
}));

const summary = {facts: results.length, reached: results.filter(r => r.reached).length,
  reached_with_all_words: results.filter(r => r.reached && r.words_missing.length === 0).length,
  not_reached: results.filter(r => !r.reached).length};
fs.writeFileSync(output, JSON.stringify({checked_at: new Date().toISOString(), source: input, summary, results}, null, 1) + '\n');
console.log('Agency fact pages:', JSON.stringify(summary));
for (const r of results) {
  const p = r.pages.map(p => p.error || p.status).join(',');
  console.log(`${r.reached ? 'REACHED' : 'NOT REACHED'} #${r.id} ${r.agency_id} ${r.field} [${p}] found: ${r.words_found.join(' | ') || '-'}`);
}
