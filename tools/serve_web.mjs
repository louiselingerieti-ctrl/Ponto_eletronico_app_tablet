// Serve um build web (padrão build/web) com os MESMOS headers do site
// publicado, lidos de deploy/Caddyfile (bloco "header { ... }" e Cache-Control
// dos arquivos de entrada). Para testar localmente sem Caddy/Docker.
//
//   PORT=8080 PONTO_API_ORIGIN=http://localhost:3100 node tools/serve_web.mjs build/web
import { createServer } from 'node:http';
import { createReadStream, existsSync, readFileSync, statSync } from 'node:fs';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(process.argv[2] ?? 'build/web');
const port = Number(process.env.PORT ?? 8080);

/** Troca {$VAR:padrão} como o Caddy. */
const env = (s) => s.replace(/\{\$(\w+)(?::([^}]*))?\}/g, (_, k, d) => process.env[k] ?? d ?? '');

export function caddyHeaders(text) {
  const block = text.match(/\n\theader \{\n([\s\S]*?)\n\t\}/);
  if (!block) throw new Error('Caddyfile sem bloco header { }');
  const headers = {};
  for (const line of block[1].split('\n')) {
    const m = line.trim().match(/^([A-Za-z-]+)\s+"(.*)"$/);
    if (m) headers[m[1]] = env(m[2]);
  }
  const entry = text.match(/@entry path (.+)\n/)[1].trim().split(/\s+/);
  return { headers, entry };
}

const { headers, entry } = caddyHeaders(readFileSync(join(here, '..', 'deploy', 'Caddyfile'), 'utf8').replace(/\r\n/g, '\n'));
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf', '.onnx': 'application/octet-stream', '.txt': 'text/plain', '.frag': 'application/octet-stream', '.bin': 'application/octet-stream' };

createServer((req, res) => {
  const url = new URL(req.url, 'http://x');
  for (const [k, v] of Object.entries(headers)) res.setHeader(k, v);
  if (entry.includes(url.pathname)) res.setHeader('Cache-Control', 'no-cache');
  let file = join(root, decodeURIComponent(url.pathname));
  if (!file.startsWith(root)) return void res.writeHead(403).end();
  if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html');
  if (!existsSync(file)) return void res.writeHead(404).end();
  res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' });
  createReadStream(file).pipe(res);
}).listen(port, () => console.log(`terminal web em http://localhost:${port} (headers de deploy/Caddyfile)`));
