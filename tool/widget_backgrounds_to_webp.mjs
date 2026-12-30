// Converte os PNGs de `generate_widget_backgrounds_test.dart` em WebP dentro de
// `res/drawable-nodpi`, usando o Edge ou o Chrome instalado.
// Uso: node tool/widget_backgrounds_to_webp.mjs <pasta dos PNGs> [qualidade 0-1]
import { spawn } from 'node:child_process';
import { existsSync, mkdtempSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [dir, quality = '0.82'] = process.argv.slice(2);
if (!dir) throw new Error('Informe a pasta dos PNGs.');
const browser = [
  process.env.MC_BROWSER,
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  '/usr/bin/google-chrome',
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
].find((p) => p && existsSync(p));
if (!browser) throw new Error('Edge ou Chrome não encontrado (defina MC_BROWSER).');

const files = readdirSync(dir).filter((f) => /^widget_sky_\w+\.png$/.test(f));
const page = `<script>(async()=>{for(const n of ${JSON.stringify(files)}){
const i=new Image();i.src='/'+n;await i.decode();const c=document.createElement('canvas');
c.width=i.width;c.height=i.height;c.getContext('2d').drawImage(i,0,0);
const b=await new Promise(r=>c.toBlob(r,'image/webp',${Number(quality)}));
await fetch('/'+n,{method:'POST',body:b});}})()</script>`;

let done = 0;
let total = 0;
const server = createServer((req, res) => {
  const name = req.url.slice(1);
  if (name === '') return res.end(page);
  if (!files.includes(name)) return res.writeHead(404).end();
  if (req.method !== 'POST') return res.end(readFileSync(join(dir, name)));
  const parts = [];
  req.on('data', (d) => parts.push(d)).on('end', () => {
    const bytes = Buffer.concat(parts);
    writeFileSync(
      join('android/app/src/main/res/drawable-nodpi', name.replace('.png', '.webp')),
      bytes,
    );
    total += bytes.length;
    res.end();
    if (++done === files.length) finish(0);
  });
});
let child;
const finish = (code) => {
  console.log(`${done} de ${files.length} imagens, ${(total / 1024).toFixed(0)} KB`);
  child?.kill();
  process.exit(code);
};
setTimeout(() => finish(1), 60000);
server.listen(0, '127.0.0.1', () => {
  child = spawn(browser, [
    '--headless=new',
    '--no-first-run',
    `--user-data-dir=${mkdtempSync(join(tmpdir(), 'mc-webp-'))}`,
    `http://127.0.0.1:${server.address().port}/`,
  ], { stdio: 'ignore' });
});
