// 園子的圖：小人蔘的身體、臉、頭頂、土堆、背景、月亮，全部由這支畫出來，不花錢也不用生圖服務。
// 三層分開出圖，七種土乘十二種身形乘四張臉才不用存三百多張；疊的位置寫在 garden.json。
// 用法：node .vibe/tools/garden_art.mjs                 重畫 ios/Rencan/Resources/Garden/
//       node .vibe/tools/garden_art.mjs --sheet 資料夾   只拿已經出好的圖疊總覽，驗錨點用
// 用電腦裡的 Chrome 或 Edge 轉點陣，找不到時設環境變數 RENCAN_BROWSER 指到執行檔。
import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const OUT = resolve(dirname(fileURLToPath(import.meta.url)), '../../ios/Rencan/Resources/Garden');
const RENDER_TIMEOUT_MS = 180000;
const LINE = '#3a2212';
const GOLD = ['#ffd968', '#eaa92c'];

// 以下座標單位都是身體畫布 240×280 的單位
const BODY = [240, 280];
const FACE = [80, 56];
const TOPPER = [136, 112];
const TOPPER_ROOT = 14;
const MOUND = [270, 92];
const YARD = [390, 844];
// 倒立的頭在下面，拔的時候手抓的是腳那一頭，所以不能拿頭頂的位置來算
const HANDSTAND_PULL_TOP = 48;

// b 身體、l 四肢（路徑與粗細）、f 臉、t 頭頂、d 身上的紋路
const KINDS = {
  legs: [
    { b: '<ellipse cx="120" cy="122" rx="46" ry="48"/>', l: [['M98 158Q72 186 84 214', 52], ['M142 158Q168 186 156 214', 52], ['M84 214L88 248', 28], ['M156 214L152 248', 28], ['M82 122L60 142', 18], ['M158 122L180 142', 18]], f: [120, 116], t: [120, 78], d: 'M74 196Q82 204 92 202M166 196Q158 204 148 202' },
    { b: '<ellipse cx="120" cy="98" rx="44" ry="42"/>', l: [['M106 130L98 250', 20], ['M134 130L142 250', 20], ['M84 104L62 126', 15], ['M156 104L178 126', 15]], f: [120, 94], t: [120, 60], d: 'M92 190L102 191M138 191L148 190' },
    { b: '<ellipse cx="120" cy="146" rx="50" ry="54"/>', l: [['M92 184L46 188L46 246', 30], ['M148 184L194 188L194 246', 30], ['M82 142L46 138', 18], ['M158 142L194 138', 18]], f: [120, 136], t: [120, 96], d: '' },
  ],
  push: [
    { b: '<path d="M120 82C190 74 208 130 176 162C168 198 150 214 120 214C90 214 72 198 64 162C32 130 50 74 120 82Z"/>', l: [['M98 206L96 248', 26], ['M142 206L144 248', 26], ['M54 128Q28 160 50 188', 24], ['M186 128Q212 160 190 188', 24]], f: [120, 112], t: [120, 84], d: 'M70 146Q94 176 120 150Q146 176 170 146M120 150V166' },
    { b: '<ellipse cx="120" cy="166" rx="42" ry="50"/><circle cx="44" cy="92" r="33"/><circle cx="196" cy="92" r="33"/>', l: [['M88 156L56 116', 17], ['M152 156L184 116', 17], ['M74 100L84 84', 16], ['M166 100L156 84', 16], ['M104 208L102 250', 20], ['M136 208L138 250', 20]], f: [120, 158], t: [120, 120], d: 'M32 72V88M46 68V86M194 68V86M208 72V88' },
    { b: '<ellipse cx="120" cy="162" rx="46" ry="54"/><circle cx="62" cy="142" r="36"/><circle cx="178" cy="142" r="36"/>', l: [['M54 168L54 206', 22], ['M186 168L186 206', 22], ['M102 208L100 250', 22], ['M138 208L140 250', 22]], f: [120, 154], t: [120, 112], d: 'M40 130Q46 118 58 116M200 130Q194 118 182 116' },
  ],
  pull: [
    { b: '<path d="M44 104Q120 74 196 104Q196 138 146 214Q120 226 94 214Q44 138 44 104Z"/>', l: [['M48 118Q22 150 44 182', 22], ['M192 118Q218 150 196 182', 22], ['M106 212L102 250', 20], ['M134 212L138 250', 20]], f: [120, 128], t: [120, 90], d: 'M112 186H128M112 198H128' },
    { b: '<ellipse cx="120" cy="142" rx="46" ry="54"/>', l: [['M82 130Q34 166 36 250', 19], ['M158 130Q206 166 204 250', 19], ['M106 190L104 250', 20], ['M134 190L136 250', 20]], f: [120, 134], t: [120, 90], d: '' },
    { b: '<ellipse cx="104" cy="166" rx="44" ry="52"/><circle cx="172" cy="138" r="31"/><circle cx="194" cy="78" r="26"/>', l: [['M138 152L186 152', 40], ['M192 148L194 92', 38], ['M64 160L40 178L62 194', 15], ['M90 208L88 250', 21], ['M120 208L122 250', 21]], f: [104, 156], t: [104, 116], d: 'M154 122Q168 108 182 120M184 68V80M196 64V78' },
  ],
  home: [
    { b: '<circle cx="120" cy="176" r="74"/>', l: [['M94 240L92 252', 24], ['M146 240L148 252', 24], ['M52 172L30 192', 18], ['M188 172L210 192', 18]], f: [120, 160], t: [120, 104], d: 'M112 206Q120 212 128 206' },
    { up: true, b: '<ellipse cx="120" cy="152" rx="44" ry="54"/>', l: [['M90 176L64 248', 20], ['M150 176L176 248', 20], ['M106 108Q104 78 86 56', 20], ['M134 108Q136 78 154 56', 20]], f: [120, 162], t: [120, 204], d: '' },
    { side: true, b: '<ellipse cx="116" cy="196" rx="80" ry="38"/>', l: [['M160 216L164 250L186 250', 18], ['M56 214L26 248', 20], ['M80 224L50 250', 18]], f: [156, 190], t: [182, 168], d: 'M206 152Q212 162 206 168Q200 162 206 152' },
  ],
};

const INK = `stroke="${LINE}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"`;
const THIN = `stroke="${LINE}" stroke-width="3" stroke-linecap="round" fill="none"`;

// 順序跟 GardenTables.soils 一樣。c 身體亮面與暗面、e 土堆、head 頭頂上的東西（根部在 0,0，往上是負的）
const SOILS = [
  { // 菜園：人蔘果
    c: ['#fdf0d6', '#efd8ab'], e: '#6b4626',
    head: `<g fill="#e8513a" ${INK}><circle cx="-11" cy="-46" r="9"/><circle cx="11" cy="-46" r="9"/><circle cx="0" cy="-58" r="9"/><circle cx="0" cy="-38" r="9"/></g>`,
  },
  { // 掃帚：柄朝上、帚毛朝下，倒過來會像火把
    c: ['#dda676', '#b97f4e'], e: '#96612f',
    head: `<g transform="rotate(12 0 -34)"><path ${INK} fill="#a8683a" d="M-4-62V-90H4V-62Z"/><path ${INK} fill="#ffd45e" d="M-9-60H9C11-50 18-42 25-33Q12-27 0-29Q-12-27-25-33C-18-42-11-50-9-60Z"/><path ${THIN} d="M-5-46L-10-35M5-46L10-35M0-46V-36"/><path ${INK} fill="#e8513a" d="M-10-63H10V-54H-10Z"/></g>`,
  },
  { // 水缸：矮胖大口、插一支水瓢；水滴放正中間會像油燈的火
    c: ['#a6d9ea', '#72b0c9'], e: '#48646d',
    head: `<path ${INK} fill="#4f86a8" d="M-26-60C-34-44-24-30-13-30H13C24-30 34-44 26-60Z"/><ellipse ${INK} fill="#c9f1fb" cx="0" cy="-60" rx="27" ry="9"/><path ${INK} fill="#c98a4b" d="M4-60L18-93L27-89L13-58Z"/><path d="M-19-46Q-19-39-12-36" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none" opacity=".7"/><path ${INK} fill="#5cc4ea" d="M-12-94C-6-86-4-83-4-80A8 7 0 0 1-20-80C-20-83-18-86-12-94Z"/>`,
  },
  { // 菜刀：刀面夠大塊，縮小了還看得出是方的
    c: ['#bfe09a', '#8fbb6a'], e: '#5a6432',
    head: `<g transform="rotate(14 0 -34)"><path ${INK} fill="#a8683a" d="M-5-54H6V-32H-5Z"/><path ${INK} fill="#e9f0f3" d="M-26-88H12Q16-88 16-84V-54H-22Q-26-54-26-58Z"/><path d="M-18-82V-61" stroke="#a9bac2" stroke-width="4" stroke-linecap="round"/><circle cx="7" cy="-79" r="3.5" fill="${LINE}"/></g>`,
  },
  { // 鐵鍋：灶火
    c: ['#a19c98', '#7d7874'], e: '#4b4642',
    head: `<path ${INK} fill="#ff8a2b" d="M-17-36C-28-56-8-62-8-82C8-74 4-64 10-58C12-62 13-66 12-70C26-54 22-36 12-31Q-6-26-17-36Z"/><path fill="#ffd75e" d="M-6-36C-10-48 0-50 1-58C10-48 10-38 4-34Z"/>`,
  },
  { // 蒸籠：冒煙的包子
    c: ['#ffffff', '#e4ddcd'], e: '#a98a58',
    head: `<g fill="#fff" ${INK}><path d="M0-32C-16-32-18-48-6-50C-8-62 12-64 12-53C24-52 20-32 0-32Z"/></g><path fill="none" ${INK} d="M-10-66q-7-8 0-15M10-68q7-8 0-15" opacity=".55"/>`,
  },
  { // 醬缸：封口的圓罈，布蓋綁紅繩，肚子貼一張菱形的紙
    c: ['#b4624e', '#87402f'], e: '#47201a',
    head: `<path ${INK} fill="#6e3524" d="M-15-62C-33-55-28-36-15-30H15C28-36 33-55 15-62Z"/><path ${INK} fill="#f6e3b4" d="M-13-74C-13-92 13-92 13-74L24-61Q12-56 0-59Q-12-56-24-61Z"/><path d="M-13-73H13" stroke="#e8513a" stroke-width="5" stroke-linecap="round"/><path fill="#ffb53d" d="M0-52L8-43L0-34L-8-43Z"/>`,
  },
];

const KIND_LIST = Object.entries(KINDS).flatMap(([group, list]) => list.map((kind, slot) => ({ code: group + slot, ...kind })));

function svg([width, height], inner, viewBox = `0 0 ${width} ${height}`) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="${viewBox}">${inner}</svg>`;
}

function body(kind, [light, shade], isGold) {
  const limbs = (add, color) => kind.l.map(([d, w]) => `<path d="${d}" stroke="${color}" stroke-width="${w + add}"/>`).join('');
  const round = 'fill="none" stroke-linecap="round" stroke-linejoin="round"';
  const sparkle = '<g fill="#fff"><path d="M44 60l5 12 12 5-12 5-5 12-5-12-12-5 12-5zM202 196l4 9 9 4-9 4-4 9-4-9-9-4 9-4z"/></g>';
  return svg(BODY, `<g ${round}>${limbs(12, LINE)}<g fill="${LINE}" stroke="${LINE}" stroke-width="12">${kind.b}</g>${limbs(0, shade)}</g><g fill="${shade}">${kind.b}</g>`
    + `<clipPath id="c">${kind.b}</clipPath><g clip-path="url(#c)"><g fill="${light}" transform="translate(-7 -8)">${kind.b}</g></g><g ${round} transform="translate(-2 0)">${limbs(-6, light)}</g>`
    + (kind.d && `<path d="${kind.d}" fill="none" stroke="${LINE}" stroke-width="4" stroke-linecap="round" opacity=".7"/>`) + (isGold ? sparkle : ''));
}

function topper(soil) {
  const [w, h] = TOPPER;
  return svg(TOPPER, `<path d="M0 6V-34" ${INK} fill="none"/><path fill="#7da23c" ${INK} d="M0-8C-14-34-44-32-58-14C-42-2-18 0 0-8ZM0-8C14-34 44-32 58-14C42-2 18 0 0-8Z"/><path d="M-10-12Q-28-20-46-15M10-12Q28-20 46-15" stroke="#58772a" stroke-width="3" fill="none"/>${soil.head}`,
    `${-w / 2} ${TOPPER_ROOT - h} ${w} ${h}`);
}

const FACE_INK = `stroke="${LINE}" stroke-width="4.5" stroke-linecap="round" fill="none"`;
const FACES = [
  `<path d="M-25-2H-9M9-2H25" ${FACE_INK}/><path fill="${LINE}" d="M-22-2h10a5 6 0 0 1-10 0zM12-2h10a5 6 0 0 1-10 0z"/><path d="M-5 13H6" ${FACE_INK}/>`,
  `<path d="M-25 1Q-17-7-9 1M9 1Q17-7 25 1M-7 10Q0 18 7 10" ${FACE_INK}/>`,
  `<path d="M-26-9L-10-3M26-9L10-3M-6 15Q0 9 6 15" ${FACE_INK}/><g fill="${LINE}"><circle cx="-16" cy="3" r="4.5"/><circle cx="16" cy="3" r="4.5"/></g>`,
  `<g fill="#fff" stroke="${LINE}" stroke-width="4"><circle cx="-16" cy="0" r="9"/><circle cx="16" cy="0" r="9"/></g><g fill="${LINE}"><circle cx="-14" cy="1" r="3.6"/><circle cx="14" cy="1" r="3.6"/><ellipse cx="0" cy="16" rx="4" ry="5"/></g>`,
];
const face = (features) => svg(FACE, `<g fill="#f29a7d" opacity=".65"><ellipse cx="-28" cy="11" rx="8" ry="5"/><ellipse cx="28" cy="11" rx="8" ry="5"/></g>${features}`,
  `${-FACE[0] / 2} ${-FACE[1] / 2} ${FACE[0]} ${FACE[1]}`);

const mound = (soil) => svg(MOUND, `<path fill="${soil.e}" stroke="#2f1a0a" stroke-width="6" stroke-linejoin="round" d="M8 78Q30 30 76 34Q96 12 134 20Q176 8 198 34Q244 32 262 78Q135 96 8 78Z"/><g fill="#0002"><ellipse cx="80" cy="60" rx="14" ry="7"/><ellipse cx="188" cy="56" rx="16" ry="7"/><ellipse cx="134" cy="70" rx="18" ry="7"/></g><path d="M60 46Q72 38 86 42M172 38Q184 34 196 42" stroke="#fff4" stroke-width="5" fill="none" stroke-linecap="round"/>`);

const yard = () => svg(YARD, `<defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#7cc3dc"/><stop offset="1" stop-color="#e9f3cf"/></linearGradient><linearGradient id="soil" x2="0" y2="1"><stop stop-color="#9a6a3c"/><stop offset="1" stop-color="#5a3719"/></linearGradient></defs>
<path fill="url(#sky)" d="M0 0h390v470H0z"/><g fill="#fff" opacity=".85"><path d="M36 196a22 22 0 0 1 40-12 18 18 0 0 1 30 12zM262 158a24 24 0 0 1 44-12 20 20 0 0 1 32 12z"/></g>
<path fill="#8fb96b" d="M0 360Q90 280 190 340T390 310V560H0z"/><path fill="#6c9c4c" d="M0 420Q120 360 230 410T390 390V600H0z"/>
<g stroke="#4b3218" stroke-width="4" fill="#c69258" stroke-linejoin="round"><path d="M-8 432h406v14H-8zM-8 470h406v14H-8z"/>${[14, 74, 134, 194, 254, 314, 374].map((x) => `<path d="M${x - 9} 506V424l9-12 9 12v82z"/>`).join('')}</g>
<path fill="url(#soil)" d="M0 500Q195 484 390 500V844H0z"/><g fill="none" stroke="#4d2f15" stroke-width="5" opacity=".45" stroke-linecap="round"><path d="M-10 560Q195 540 400 560M-10 626Q195 604 400 626M-10 704Q195 680 400 704"/></g>
<g fill="#86ab45" stroke="#4a6424" stroke-width="3"><path d="M10 512q-6-20 4-26 6 10 2 26zM22 514q4-20 16-20-2 14-12 22zM364 512q-6-18 2-24 8 10 4 24zM346 514q-12-12-6-20 10 6 10 20z"/></g>`);

const moon = () => svg(YARD, `<path fill="#fff3c4" d="M306 132a38 38 0 1 0 32 52a32 32 0 0 1-32-52z"/>${[[60, 130], [110, 210], [180, 120], [228, 230], [40, 280], [350, 262]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="3" fill="#fff"/>`).join('')}`);

// 一張圖一個工作：canvas 大小、底色、要疊的圖（x y 是左上角，rotate 繞 pivot 轉）
const single = (name, source, [w, h], scale, quality) => ({ name, width: w * scale, height: h * scale, type: 'image/webp', quality,
  layers: [{ source, x: 0, y: 0, w: w * scale, h: h * scale }] });

function artJobs() {
  const quality = 0.92; // 瀏覽器的無損檔大一倍多，全部加起來會超過 3 MB
  const jobs = KIND_LIST.flatMap((kind) => [
    ...SOILS.map((soil, i) => single(`body-${kind.code}-${i}.webp`, body(kind, soil.c, false), BODY, 2, quality)),
    single(`body-${kind.code}-gold.webp`, body(kind, GOLD, true), BODY, 2, quality),
  ]);
  FACES.forEach((features, i) => jobs.push(single(`face-${i}.webp`, face(features), FACE, 3, quality)));
  SOILS.forEach((soil, i) => {
    jobs.push(single(`top-${i}.webp`, topper(soil), TOPPER, 3, quality));
    jobs.push(single(`mound-${i}.webp`, mound(soil), MOUND, 3, quality));
  });
  jobs.push(single('yard.webp', yard(), YARD, 3, quality));
  jobs.push(single('moon.webp', moon(), YARD, 3, quality));
  return jobs;
}

function manifest() {
  const kinds = Object.fromEntries(KIND_LIST.map((kind) => [kind.code, {
    face: kind.f, faceTurned: Boolean(kind.up), top: kind.t,
    topRotation: kind.up ? 180 : kind.side ? 28 : 0, topScale: kind.up ? 0.62 : 0.9,
    pullTop: kind.up ? HANDSTAND_PULL_TOP : kind.t[1],
  }]));
  return { unit: { faceSize: FACE, topperSize: TOPPER, topperRoot: TOPPER_ROOT, mound: MOUND }, kinds };
}

// ---- 總覽：只讀出好的檔，跟 app 走同一條疊法 ----
const fileSource = (name) => `data:image/webp;base64,${readFileSync(join(OUT, name)).toString('base64')}`;

function stack(info, code, soil, faceIndex, isGold, x, y, scale) {
  const { unit, kinds } = info;
  const k = kinds[code];
  const [fw, fh] = unit.faceSize;
  const [tw, th] = [unit.topperSize[0] * k.topScale, unit.topperSize[1] * k.topScale];
  const at = (px, py) => ({ x: x + px * scale, y: y + py * scale });
  const pivot = (p) => [x + p[0] * scale, y + p[1] * scale];
  return [
    { source: fileSource(`body-${code}-${isGold ? 'gold' : soil}.webp`), ...at(0, 0), w: BODY[0] * scale, h: BODY[1] * scale },
    { source: fileSource(`top-${soil}.webp`), ...at(k.top[0] - tw / 2, k.top[1] + unit.topperRoot * k.topScale - th), w: tw * scale, h: th * scale, rotate: k.topRotation, pivot: pivot(k.top) },
    { source: fileSource(`face-${faceIndex}.webp`), ...at(k.face[0] - fw / 2, k.face[1] - fh / 2), w: fw * scale, h: fh * scale, rotate: k.faceTurned ? 180 : 0, pivot: pivot(k.face) },
  ];
}

function sheetJobs() {
  const info = JSON.parse(readFileSync(join(OUT, 'garden.json'), 'utf8'));
  const codes = Object.keys(info.kinds);
  const cell = [150, 185];
  const all = { name: 'garden-sheet.png', width: codes.length * cell[0], height: 8 * cell[1], type: 'image/png', background: '#cfe0b4', layers: [] };
  for (let row = 0; row < 8; row += 1) {
    codes.forEach((code, column) => {
      const isGold = row === 7;
      all.layers.push(...stack(info, code, isGold ? column % 7 : row, (row + column) % 4, isGold, column * cell[0] + 9, row * cell[1] + 24, 0.55));
    });
  }
  const parts = { name: 'garden-parts.png', width: 1960, height: 1500, type: 'image/png', background: '#cfe0b4', layers: [] };
  const [tw, th] = info.unit.topperSize;
  for (let i = 0; i < 7; i += 1) {
    parts.layers.push({ source: fileSource(`top-${i}.webp`), x: i * 280 + 4, y: 10, w: tw * 2, h: th * 2 });
    parts.layers.push({ source: fileSource(`mound-${i}.webp`), x: i * 280 + 5, y: 250, w: 270, h: 92 });
    // 園子裡實際的大小：40 點寬，三倍螢幕與一倍各一次
    parts.layers.push(...stack(info, 'legs0', i, i % 4, false, i * 280 + 40, 390, 0.5));
    parts.layers.push(...stack(info, 'legs0', i, i % 4, false, i * 280 + 190, 460, 40 / 240));
  }
  for (let i = 0; i < 4; i += 1) parts.layers.push({ source: fileSource(`face-${i}.webp`), x: 1000 + (i % 2) * 300, y: 620 + Math.floor(i / 2) * 220, w: 240, h: 168 });
  parts.layers.push({ source: fileSource('yard.webp'), x: 20, y: 600, w: 390, h: 844 }, { source: fileSource('yard.webp'), x: 450, y: 600, w: 390, h: 844 }, { source: fileSource('moon.webp'), x: 450, y: 600, w: 390, h: 844 });
  return [all, parts];
}

// ---- 瀏覽器轉點陣：頁面自己來拿工作、畫完送回來，不靠截圖才能保住透明 ----
const PAGE = `<!doctype html><script type="module">
const cache = new Map();
const load = (source) => { if (!cache.has(source)) { const image = new Image(); image.src = source.startsWith('data:') ? source : 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(source); cache.set(source, image.decode().then(() => image)); } return cache.get(source); };
try {
  for (const job of await (await fetch('/jobs')).json()) {
    const canvas = Object.assign(document.createElement('canvas'), { width: job.width, height: job.height });
    const pen = canvas.getContext('2d');
    pen.imageSmoothingQuality = 'high';
    if (job.background) { pen.fillStyle = job.background; pen.fillRect(0, 0, job.width, job.height); }
    for (const layer of job.layers) {
      const image = await load(layer.source);
      pen.save();
      if (layer.rotate) { pen.translate(...layer.pivot); pen.rotate(layer.rotate * Math.PI / 180); pen.translate(-layer.pivot[0], -layer.pivot[1]); }
      pen.drawImage(image, layer.x, layer.y, layer.w, layer.h);
      pen.restore();
    }
    const blob = await new Promise((done) => canvas.toBlob(done, job.type, job.quality));
    if (!blob || blob.type !== job.type) throw new Error('轉檔失敗 ' + job.name);
    await fetch('/save?name=' + job.name, { method: 'POST', body: blob });
  }
  await fetch('/done', { method: 'POST' });
} catch (error) { await fetch('/failed', { method: 'POST', body: String(error) }); }
</script>`;

function findBrowser() {
  const found = [process.env.RENCAN_BROWSER, 'C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/usr/bin/google-chrome', '/usr/bin/chromium'].find((path) => path && existsSync(path));
  if (!found) throw new Error('找不到 Chrome 或 Edge，請設 RENCAN_BROWSER');
  return found;
}

async function readBody(request) {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  return Buffer.concat(chunks);
}

async function render(jobs, folder) {
  mkdirSync(folder, { recursive: true });
  const names = new Set(jobs.map((job) => job.name));
  const saved = new Set();
  const profile = mkdtempSync(join(tmpdir(), 'garden-art-'));
  let browser;
  let timer;
  const server = createServer();
  try {
    await new Promise((done, fail) => {
      timer = setTimeout(() => fail(new Error('瀏覽器太久沒畫完')), RENDER_TIMEOUT_MS);
      server.on('request', async (request, response) => {
        const url = new URL(request.url, 'http://127.0.0.1');
        const content = await readBody(request);
        if (url.pathname === '/save') {
          const name = url.searchParams.get('name');
          if (names.has(name)) { writeFileSync(join(folder, name), content); saved.add(name); }
        }
        const isPage = url.pathname === '/';
        response.setHeader('Content-Type', isPage ? 'text/html; charset=utf-8' : 'application/json');
        response.end(isPage ? PAGE : url.pathname === '/jobs' ? JSON.stringify(jobs) : '{}');
        if (url.pathname === '/failed') fail(new Error(content.toString()));
        if (url.pathname === '/done') done();
      });
      server.listen(0, '127.0.0.1', () => {
        browser = spawn(findBrowser(), ['--headless=new', '--disable-gpu', '--no-first-run', `--user-data-dir=${profile}`, `http://127.0.0.1:${server.address().port}/`], { stdio: 'ignore' });
        browser.on('error', fail);
      });
    });
    if (saved.size !== names.size) throw new Error(`少了 ${names.size - saved.size} 張`);
  } finally {
    clearTimeout(timer);
    server.closeAllConnections();
    server.close();
    if (browser?.pid && browser.exitCode === null) {
      const closed = new Promise((done) => browser.once('exit', done));
      browser.kill();
      await closed;
    }
    rmSync(profile, { recursive: true, force: true, maxRetries: 20, retryDelay: 250 });
  }
}

const sheetFlag = process.argv.indexOf('--sheet');
if (sheetFlag > 0) {
  const folder = process.argv[sheetFlag + 1];
  if (!folder) throw new Error('--sheet 後面要接資料夾');
  await render(sheetJobs(), resolve(folder));
  console.log(`總覽放在 ${resolve(folder)}`);
} else {
  await render(artJobs(), OUT);
  writeFileSync(join(OUT, 'garden.json'), `${JSON.stringify(manifest(), null, 2)}\n`);
  const files = readdirSync(OUT);
  const bytes = files.reduce((sum, name) => sum + statSync(join(OUT, name)).size, 0);
  console.log(`${files.length} 個檔，${(bytes / 1024 / 1024).toFixed(2)} MB`);
}
