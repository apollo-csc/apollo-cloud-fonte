#!/usr/bin/env node
/*
 * Apollo Cloud — gera os arquivos de marca a partir da fonte Satoshi
 * (APOLLO-397, brandbook "Apollo" de 01/11/2026). Mesmo método do ApolloMedia.
 *
 * Regra provisória do brandbook (cap. 17, "Em construção"), até os logos dos
 * apps existirem:
 *   - logo: "Apollo" em Satoshi 700, espaçamento −4%, em `ink` (#0a0a0a) — ou
 *     branco no tema escuro — + "Cloud" na fonte de destaque da marca,
 *     Instrument Serif Italic, 112% do tamanho (como a palavra de destaque do
 *     cap. 05), em azul royal #1638d6 (no escuro, royal-ink #8ea4ff).
 *     Decisão da direção em 17/11/2026: é o desenho do LOGO (imagem), não texto
 *     de interface, por isso a serifa entra mesmo dentro do sistema.
 *   - cor do app (Apollo Cloud = céu #5bb8ff) SÓ no ícone, nunca em botão.
 *   - não desenhar símbolo provisório e não usar os logos verdes antigos.
 *
 * O ícone é o mínimo que a regra permite: o quadrado céu com a inicial "C" em
 * Satoshi 700, preta por cima (`on-color`). Existe porque favicon, menu e PWA
 * PRECISAM de uma peça quadrada; sai quando o designer entregar o oficial.
 *
 * ⚠️ O TEXTO VIRA CONTORNO (path), não <text>: a Satoshi não vai para o Git
 * (licença FFL). Imagem feita com a fonte pode circular (brandbook, cap. 05).
 *
 * Uso:  node gera-marca.js <pasta fontes/ da marca>
 *       (no Drive: 00-apollo/marca/fontes — usa satoshi/desktop/Satoshi-Bold.otf
 *        e instrument-serif/InstrumentSerif-Italic.ttf)
 * Precisa de opentype.js e sharp. Gera em brand/ (ao lado deste arquivo).
 */
const opentype = require('opentype.js');
const sharp = require('sharp');
const fs = require('fs');
const path = require('path');

const FONTES = process.argv[2];
if (!FONTES) { console.error('uso: node gera-marca.js <pasta-das-fontes>'); process.exit(1); }
const carrega = (n) => opentype.parse(fs.readFileSync(path.join(FONTES, n)));
const BOLD = carrega('satoshi/desktop/Satoshi-Bold.otf');
const SERIFA = carrega('instrument-serif/InstrumentSerif-Italic.ttf');

const INK = '#0a0a0a';
const BRANCO = '#ffffff';
const ROYAL = '#1638d6';
const ROYAL_ESCURO = '#8ea4ff'; // royal-ink no tema escuro (tokens.json)
const CEU = '#5bb8ff';
const DIR = __dirname;

// Texto → path, com o espaçamento de −4% do brandbook aplicado letra a letra.
function contorno(fonte, texto, tamanho, x0, base, esp = -0.04 * tamanho) {
  let x = x0, d = '';
  // letra a letra (o stringToGlyphs do opentype.js falha nas ligaduras da Instrument Serif)
  const glifos = Array.from(texto).map((c) => fonte.charToGlyph(c));
  glifos.forEach((g, i) => {
    d += g.getPath(x, base, tamanho).toPathData(2);
    x += (g.advanceWidth / fonte.unitsPerEm) * tamanho;
    if (i < glifos.length - 1) {
      x += (fonte.getKerningValue(g, glifos[i + 1]) / fonte.unitsPerEm) * tamanho + esp;
    }
  });
  return { d, fim: x };
}

// --- Lockup: Apollo (Satoshi 700) + Cloud (Instrument Serif Italic, royal) ---
function lockup(cor, corCloud) {
  const T = 64, BASE = 64;
  const a = contorno(BOLD, 'Apollo', T, 0, BASE);
  const vao = 0.20 * T; // o espaço de palavra, no mesmo tamanho
  // serifa 12% maior (o olho dela é menor), sem o −4% (que é da Satoshi)
  const m = contorno(SERIFA, 'Cloud', T * 1.12, a.fim + vao, BASE, 0);
  const larg = Math.ceil(m.fim + 4);
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${larg} 84" width="${larg}" height="84" role="img" aria-label="Apollo Cloud">` +
    `<path fill="${cor}" d="${a.d}"/><path fill="${corCloud}" d="${m.d}"/></svg>\n`;
}

// --- Ícone: quadrado céu, raio de 22% (radius-lg no tamanho de ícone), C ----
// `sangria`: sem cantos arredondados e sem margem (favicon .ico e PWA "maskable",
// em que o sistema recorta a forma).
function icone(sangria = false) {
  const L = 512, R = sangria ? 0 : Math.round(L * 0.22);
  const T = sangria ? 300 : 340;
  const g = BOLD.charToGlyph('C');
  const caixa = g.getPath(0, 0, T).getBoundingBox();
  // Centro óptico: centraliza pela caixa real do glifo, não pela métrica.
  const x = (L - (caixa.x2 - caixa.x1)) / 2 - caixa.x1;
  const y = (L - (caixa.y2 - caixa.y1)) / 2 - caixa.y1;
  const d = g.getPath(x, y, T).toPathData(2);
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${L} ${L}" width="${L}" height="${L}" role="img" aria-label="Apollo Cloud">` +
    `<rect width="${L}" height="${L}" rx="${R}" fill="${CEU}"/><path fill="${INK}" d="${d}"/></svg>\n`;
}

(async () => {
  const sai = (n, s) => fs.writeFileSync(path.join(DIR, n), s);
  const lk = lockup(INK, ROYAL), lkb = lockup(BRANCO, ROYAL_ESCURO), ic = icone(), icS = icone(true);
  sai('apollo-cloud-lockup.svg', lk);
  sai('apollo-cloud-lockup-branco.svg', lkb);
  sai('apollo-cloud-icone.svg', ic);
  sai('apollo-cloud-icone-sangria.svg', icS);
  // PNGs: o theming do Nextcloud e os e-mails pedem bitmap.
  const png = (svg, opts, nome) => sharp(Buffer.from(svg), { density: 300 }).resize(opts).png().toFile(path.join(DIR, nome));
  await png(lk, { height: 168 }, 'apollo-cloud-lockup.png');          // logo do login / theming
  await png(lkb, { height: 168 }, 'apollo-cloud-lockup-branco.png');  // logo no tema escuro
  await png(ic, { width: 512, height: 512 }, 'apollo-cloud-icone-512.png');           // logoheader, menu
  await png(icS, { width: 512, height: 512 }, 'apollo-cloud-icone-sangria-512.png');  // favicon .ico e PWA
  console.log('gera-marca: lockups (preto e branco), ícone (normal e sangria) em SVG e PNG');
})();
