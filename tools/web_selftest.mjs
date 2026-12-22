// Autoteste da versão web do terminal em navegadores de verdade (Chrome e WebKit/Safari).
//
//   flutter build web -t test_web/selftest_main.dart --no-web-resources-cdn -o build/selftest
//   PLAYWRIGHT_FROM=<pasta com node_modules/@playwright/test> node tools/web_selftest.mjs build/selftest
//
// Serve o build com os mesmos headers do site (COOP/COEP, wasm) e duas rotas de teste:
// /selftest/echo (eco do pedido, com Date e x-request-id) e /selftest/slow (não responde).
// Sai com código 1 se algum navegador falhar.
import { createServer } from 'node:http';
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(process.argv[2] ?? 'build/selftest');
// Foto do autoteste da detecção (tools/fetch_web_assets.sh --selftest).
const facePhoto = resolve(dirname(fileURLToPath(import.meta.url)), '..', 'test_web', 'assets', 'face-nasa.jpg');
if (!existsSync(facePhoto)) throw new Error('Falta a foto do autoteste: rode tools/fetch_web_assets.sh --selftest');
const from = process.env.PLAYWRIGHT_FROM;
if (!from) throw new Error('Defina PLAYWRIGHT_FROM (pasta que tem node_modules/@playwright/test, ex.: o portal).');
const { chromium, webkit } = createRequire(join(resolve(from), 'package.json'))('@playwright/test');

const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf', '.onnx': 'application/octet-stream', '.txt': 'text/plain' };
const server = createServer((req, res) => {
  const url = new URL(req.url, 'http://x');
  res.setHeader('Cross-Origin-Opener-Policy', 'same-origin');
  res.setHeader('Cross-Origin-Embedder-Policy', 'require-corp');
  res.setHeader('Cross-Origin-Resource-Policy', 'same-origin');
  if (url.pathname === '/selftest/echo') {
    let body = '';
    req.on('data', (c) => (body += c));
    req.on('end', () => {
      res.writeHead(201, { 'content-type': 'application/json', 'x-request-id': 'req-selftest' });
      res.end(JSON.stringify({ method: req.method, auth: req.headers.authorization ?? null, cookie: req.headers.cookie ?? null, body }));
    });
    return;
  }
  if (url.pathname === '/selftest/face.jpg') {
    res.writeHead(200, { 'content-type': 'image/jpeg', 'cache-control': 'no-store' });
    return void createReadStream(facePhoto).pipe(res);
  }
  if (url.pathname === '/selftest/slow') return void setTimeout(() => res.end('tarde'), 10_000);
  let file = join(root, decodeURIComponent(url.pathname));
  if (!file.startsWith(root)) return void res.writeHead(403).end();
  if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html');
  if (!existsSync(file)) return void res.writeHead(404).end();
  res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream', 'cache-control': 'no-store' });
  createReadStream(file).pipe(res);
});
await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
const base = `http://127.0.0.1:${server.address().port}/`;

let failed = 0;
for (const [name, launch] of [
  // Câmera falsa do Chrome (padrão de teste, sem rosto) e permissão já concedida.
  ['Chrome', () => chromium.launch({ channel: 'chrome', args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream'] })],
  ['WebKit (Safari)', () => webkit.launch()],
]) {
  let browser;
  try {
    browser = await launch();
    const page = await (await browser.newContext()).newPage();
    const logs = [];
    page.on('console', (m) => logs.push(`[${m.type()}] ${m.text()}`));
    page.on('pageerror', (e) => logs.push(`[pageerror] ${e.message}`));
    await page.goto(base);
    await page.waitForFunction(() => typeof window.pontoSelftest === 'string', null, { timeout: 120_000 });
    const out = JSON.parse(await page.evaluate(() => window.pontoSelftest));
    console.log(`\n== ${name} — ${out.userAgent}`);
    for (const r of out.results) console.log(`${r.ok ? '  ok ' : '  FALHOU'}  ${r.name}${r.ok ? ` (${r.ms} ms)` : `\n      ${r.error}\n      ${String(r.stack).replace(/\n/g, '\n      ')}`}`);
    if (out.failed) {
      failed += out.failed;
      console.log(logs.slice(-15).join('\n'));
    }
  } catch (e) {
    failed++;
    console.log(`\n== ${name}: não rodou — ${e.message}`);
  } finally {
    await browser?.close();
  }
}
server.close();
console.log(failed === 0 ? '\nAUTOTESTE WEB: tudo ok' : `\nAUTOTESTE WEB: ${failed} falha(s)`);
process.exit(failed === 0 ? 0 : 1);
