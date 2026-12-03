// Gera os ícones do app (Android) a partir da marca da Casa do Futuro, o mesmo
// vetor do portal (public/brand-mark.svg). Rodar de novo só se a marca mudar:
//   node tools/make_launcher_icons.mjs <caminho do sharp>
// (o sharp vem do node_modules do backend; o app não depende de Node).
import { mkdirSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join } from 'node:path';

const sharp = createRequire(import.meta.url)(process.argv[2] ?? 'sharp');
const res = join(import.meta.dirname, '..', 'android', 'app', 'src', 'main', 'res');

const DISC = '#FF5A1F';
const mark = `<path d="M88 50 L153 50 L153 73 L90 73 L90 120 L153 120 L153 143 L69 143 L69 62 Z" fill="#111214"/>
  <path d="M71 140 L92 140 L71 185 Z" fill="#FFFFFF"/>`;
// Ícone clássico (Android < 8): o disco laranja com a marca, fundo transparente.
const legacy = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 240"><circle cx="120" cy="120" r="116" fill="${DISC}"/>${mark}</svg>`;
// Ícone adaptável (Android 8+): fundo laranja + a marca dentro da área segura
// (66 de 108 dp). A caixa 240 da marca vira 72 dp centrados em 108.
const foreground = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108"><g transform="translate(18 18) scale(0.3)">${mark}</g></svg>`;

const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
for (const [name, k] of Object.entries(densities)) {
  const dir = join(res, `mipmap-${name}`);
  await sharp(Buffer.from(legacy), { density: 72 * k * 48 / 240 * 5 }).resize(48 * k, 48 * k).png().toFile(join(dir, 'ic_launcher.png'));
  await sharp(Buffer.from(foreground), { density: 72 * k * 5 }).resize(108 * k, 108 * k).png().toFile(join(dir, 'ic_launcher_foreground.png'));
}

mkdirSync(join(res, 'mipmap-anydpi-v26'), { recursive: true });
writeFileSync(
  join(res, 'mipmap-anydpi-v26', 'ic_launcher.xml'),
  `<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
`,
);
writeFileSync(
  join(res, 'values', 'ic_launcher_colors.xml'),
  `<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">${DISC}</color>
</resources>
`,
);
console.log('ícones gerados em', res);
