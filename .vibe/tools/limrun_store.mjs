// 上架用：在 Limrun 雲端 iPhone 模擬器上拍商品頁截圖的原圖、錄送審影片（多米 2026-11-18：拍照和錄影都用 Limrun）。
// 截圖腳本照 docs/上架文稿.md 第五節（2026-12-25 新介面八張：境界、記一筆、戰場、園子、慶祝、分析、週報、出處）；
// 錄影照同一份文稿第四節送審備註的八個步驟走。
// 模擬器版是 ios.yml 的 artifact「rencan-sim-<建置號>」（Debug 版，認得 -rencanUITest 等啟動參數，
// 參數表在 ios/Rencan/App/UITestSupport.swift 最上面）。不改 app 程式，畫面都靠啟動參數的種子資料。
// 每張另外把要放大的那一塊的位置記到 frames.json、元件樹存 tree-*.json，合成（store_shots.py）照這個算。
// Limrun 以分鐘計費：finally 一定刪這次開的機器，閒置 3 分鐘、最長 20 分鐘自動關。
// 用法：node .vibe/tools/limrun_store.mjs <rencan-sim.zip> <輸出資料夾> [shots|log|celebration|video|ipad，可用逗號串；log、celebration 只重拍那一張；ipad 要單獨跑，開的是 iPad]
// 金鑰：環境變數 LIM_API_KEY，沒有就讀 ~/.lim/config.yaml 的 api-key。模擬器裡只有合成資料。
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join, resolve } from "node:path";
import Limrun, { Ios } from "@limrun/api";

const [zipPath, outDir, onlyArg] = process.argv.slice(2);
const parts = (onlyArg ?? "shots,video").split(",");
if (!zipPath || !outDir) {
  console.error("用法：node limrun_store.mjs <rencan-sim.zip> <輸出資料夾> [shots|log|celebration|video|ipad]");
  process.exit(2);
}
mkdirSync(outDir, { recursive: true });

function apiKey() {
  if (process.env.LIM_API_KEY) return process.env.LIM_API_KEY;
  const configPath = join(homedir(), ".lim", "config.yaml");
  if (!existsSync(configPath)) throw new Error("沒有 LIM_API_KEY，也沒有 ~/.lim/config.yaml");
  const match = readFileSync(configPath, "utf8").match(/api-key:\s*(\S+)/);
  if (!match) throw new Error("~/.lim/config.yaml 裡沒有 api-key");
  return match[1];
}

const BUNDLE = "org.domyweb.rencan";
const LABELS = { project: "rencan", by: "ai-store" };
const lim = new Limrun({ apiKey: apiKey() });
const started = Date.now();
const clock = () => ((Date.now() - started) / 1000).toFixed(1).padStart(6) + "s";
const log = (...items) => console.log(clock(), ...items);
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
const results = [];
function check(name, ok, note = "") {
  results.push({ name, ok, note });
  log(ok ? "PASS" : "FAIL", name, note);
}

let instance = null;
let client = null;
let screen = { width: 402, height: 874 };

function flatten(node, out = []) {
  if (Array.isArray(node)) {
    for (const item of node) flatten(item, out);
    return out;
  }
  if (!node || typeof node !== "object") return out;
  out.push(node);
  for (const child of node.children ?? []) flatten(child, out);
  return out;
}
const nodes = async () => flatten(await client.elementTree());
const labels = async () => (await nodes()).filter((node) => node.AXLabel).map((node) => node.AXLabel);
async function has(text) {
  return (await labels()).some((label) => label.includes(text));
}
async function waitFor(text, ms = 10000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (await has(text)) return true;
    await sleep(400);
  }
  return false;
}
async function dump(name, limit = 90) {
  const all = (await nodes())
    .filter((node) => node.AXLabel)
    .map((node) => `${node.AXLabel}@${Math.round(node.frame?.x ?? -1)},${Math.round(node.frame?.y ?? -1)}`);
  log(`labels@${name}（${all.length}）:`, JSON.stringify(all.slice(0, limit)));
}
/// 原尺寸截圖（size full＝裝置像素），商品頁合成要用。
async function shot(name) {
  const file = join(outDir, `${name}.png`);
  let image;
  try {
    image = await client.screenshot({ format: "png", size: "full" });
  } catch (error) {
    log("截圖沒回來，再試一次", String(error?.message ?? error).slice(0, 80));
    await sleep(1500);
    image = await client.screenshot({ format: "png", size: "full" });
  }
  writeFileSync(file, Buffer.from(image.base64, "base64"));
  log("截圖", file, `${image.width}×${image.height}`);
}
async function tap(text, { contains = false, wait = 700 } = {}) {
  if (compat) return tapNode(await nodeByLabel(text), wait);
  try {
    await client.tapElement(contains ? { AXLabelContains: text } : { AXLabel: text });
    log("點", JSON.stringify(text));
    await sleep(wait);
    return true;
  } catch (error) {
    log("點不到", JSON.stringify(text), String(error?.message ?? error).slice(0, 140));
    return false;
  }
}
async function findNode(text) {
  return (await nodes()).find((node) => {
    const { children, ...rest } = node;
    return JSON.stringify(rest).includes(text);
  });
}
async function nodeByLabel(text) {
  return (await nodes()).find((node) => node.AXLabel === text && node.frame);
}
async function tapNode(node, wait = 800) {
  const frame = node?.frame;
  if (!frame) return false;
  const x = frame.x + frame.width / 2;
  const y = frame.y + frame.height / 2;
  if (compat) await client.tap(compat.left + x * compat.scale, y * compat.scale);
  else await client.tap(x, y);
  await sleep(wait);
  return true;
}
async function drag(fromX, fromY, toX, toY, steps = 10) {
  const actions = [{ type: "touchDown", x: fromX, y: fromY }];
  for (let step = 1; step <= steps; step += 1) {
    const ratio = step / steps;
    actions.push({ type: "wait", durationMs: 16 });
    actions.push({ type: "touchMove", x: fromX + (toX - fromX) * ratio, y: fromY + (toY - fromY) * ratio });
  }
  actions.push({ type: "wait", durationMs: 150 });
  actions.push({ type: "touchUp", x: toX, y: toY });
  await client.performActions(actions);
  await sleep(800);
}
/// 往下捲 fraction 個螢幕高（0.4 大約捲 40%）；負數往上捲。
const scrollBy = (fraction) =>
  drag(screen.width / 2, screen.height * (0.5 + fraction / 2), screen.width / 2, screen.height * (0.5 - fraction / 2));

async function simctl(args) {
  const execution = client.simctl(args);
  if (typeof execution?.wait === "function") await execution.wait();
}
const fixStatusBar = () =>
  simctl(["status_bar", "booted", "override", "--time", "9:41", "--batteryState", "charged",
    "--batteryLevel", "100", "--wifiBars", "3", "--cellularBars", "4"]);

async function launch(seed, extra = []) {
  try {
    await client.terminateApp(BUNDLE);
  } catch (error) {
    log("關 app（可能本來就沒開）", String(error?.message ?? error).slice(0, 80));
  }
  await sleep(600);
  // 語言固定繁體中文：雲端模擬器預設英文，日期會變成英文寫法
  const args = ["launch", "booted", BUNDLE, "-rencanUITest", "-AppleLanguages", "(zh-Hant-TW)", "-AppleLocale", "zh_TW"];
  if (seed) args.push("-rencanSeed", seed);
  args.push(...extra);
  await simctl(args);
  await sleep(3500);
  log("啟動", seed ?? "（全新）", extra.join(" "));
}

/// 數字欄：點欄位，再一顆一顆點畫面上的數字鍵（typeText 在這台模擬器會變注音）。
async function typeDigits(field, digits) {
  await tapNode(field, 500);
  for (const digit of digits) await tap(digit, { wait: 150 });
  await sleep(300);
}

/// 把鍵盤收起來：點表單標題那一帶的空白處。
async function hideKeyboard() {
  const header = await nodeByLabel("輸入體組成");
  if (header) await tapNode(header, 600);
  else await client.tap(screen.width / 2, screen.height * 0.12);
  await sleep(500);
}

async function waitCelebration(ms) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (await findNode("celebration")) return true;
    await sleep(250);
  }
  return false;
}

/// 慶祝在的話點掉，等它收完。
async function closeCelebration() {
  if (await findNode("celebration")) {
    await client.tap(screen.width / 2, screen.height / 2);
    await sleep(1200);
  }
}

/// 自畫的分段鈕（RencanSegmentedControl）在元件樹裡只看得到外框，照外框等分點第 index 格。
async function tapSegment(title, index, count) {
  const box = await nodeByLabel(title);
  if (!box || index < 0) return false;
  const { x, y, width, height } = box.frame;
  await client.tap(x + (width * (index + 0.5)) / count, y + height / 2);
  await sleep(900);
  return true;
}

// MARK: 用識別碼找元件（2026-12-25 新介面：分頁列、加號、卡片都有 accessibilityIdentifier，元件樹的 AXUniqueId 就是它）

async function nodeById(id) {
  return (await nodes()).find((node) => node.AXUniqueId === id && node.frame);
}
async function waitForId(id, ms = 10000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (await nodeById(id)) return true;
    await sleep(400);
  }
  return false;
}
/// iPad 上的 iPhone 相容模式：元件樹回的是 iPhone 座標（375×667），畫面放大後置中，點之前要換算。
let compat = null;
/// 照識別碼點；元件樹裡有、tapElement 卻點不到時改點它的中心。
async function tapId(id, wait = 900) {
  if (compat) return tapNode(await nodeById(id), wait);
  try {
    await client.tapElement({ AXUniqueId: id });
    log("點 #" + id);
    await sleep(wait);
    return true;
  } catch (error) {
    const node = await nodeById(id);
    if (node) {
      log("點 #" + id + "（照位置）");
      return tapNode(node, wait);
    }
    log("點不到 #" + id, String(error?.message ?? error).slice(0, 140));
    return false;
  }
}
/// 捲到 finder 找到的那個元件上緣落在螢幕高 targetRatio 附近。
async function scrollTo(finder, targetRatio = 0.45, maxTries = 14) {
  for (let index = 0; index < maxTries; index += 1) {
    const node = await finder();
    if (node) {
      const ratio = node.frame.y / screen.height;
      if (Math.abs(ratio - targetRatio) < 0.07) return node;
      await scrollBy(Math.max(-0.5, Math.min(0.5, ratio - targetRatio)));
    } else {
      await scrollBy(0.4);
    }
  }
  return finder();
}
const byId = (id) => () => nodeById(id);
const byLabel = (text) => async () =>
  (await nodes()).find((node) => node.AXLabel?.includes(text) && node.frame && node.frame.height > 0);

/// 把幾個元件在畫面上的位置（點，不是像素）記到 frames.json，合成時要放大哪一塊照這個算。
// 只重拍其中幾張時接著上一趟的紀錄寫，不洗掉別張的
const framesFile = join(outDir, "frames.json");
const frameLog = existsSync(framesFile) ? JSON.parse(readFileSync(framesFile, "utf8")).frames : {};
async function note(shotName, ids) {
  const all = await nodes();
  frameLog[shotName] = {};
  for (const id of ids) {
    const node = all.find((item) => (item.AXUniqueId === id || item.AXLabel === id) && item.frame);
    if (node) frameLog[shotName][id] = node.frame;
  }
  writeFrames();
  log("位置", shotName, JSON.stringify(frameLog[shotName]));
}
/// 沒有識別碼的元件：照字找，用自己取的名字記位置。
async function noteLabels(shotName, wanted) {
  const all = await nodes();
  frameLog[shotName] ??= {};
  for (const [key, text] of Object.entries(wanted)) {
    const node = all.find((item) => item.AXLabel?.includes(text) && !item.AXLabel.includes("、") && item.frame);
    if (node) frameLog[shotName][key] = node.frame;
  }
  writeFrames();
}
function writeFrames() {
  writeFileSync(join(outDir, "frames.json"), JSON.stringify({ screen, frames: frameLog }, null, 1));
}
/// 整棵元件樹存檔（字、識別碼、位置），拍完離線對照用。
async function tree(name) {
  const all = (await nodes())
    .filter((node) => node.AXLabel || node.AXUniqueId)
    .map((node) => ({ label: node.AXLabel, id: node.AXUniqueId, value: node.AXValue, type: node.type, frame: node.frame }));
  writeFileSync(join(outDir, `tree-${name}.json`), JSON.stringify(all, null, 1));
}

const seeStele = (ms = 15000) => waitFor("期人蔘立繪", ms);

/// 分頁列：境界、分析、設定的識別碼是 tab-字；園子是 tab-garden。
async function openTab(name, wait = 1500) {
  const id = name === "園子" ? "tab-garden" : "tab-" + name;
  if (await tapId(id, wait)) return true;
  return tap(name, { wait });
}

/// 記一筆表單上面那排分組（腿、推、拉、居家）。
async function pickGroup(group) {
  if (await tapId("segment-" + group, 700)) return true;
  if (await tap(group, { wait: 700 })) return true;
  return tapSegment("功法分組", ["腿", "推", "拉", "居家"].indexOf(group), 4);
}

/// 體組成表單的數字欄：先照識別碼找，找不到照順序拿文字欄。
async function measureField(id, index) {
  const found = await nodeById(id);
  if (found) return found;
  const fields = (await nodes()).filter((node) => /textfield/i.test(node.type ?? "") && node.frame);
  return fields[index];
}

/// 清掉欄位裡帶進來的舊數字，再打新的。
async function replaceDigits(id, digits) {
  // 先點中間叫出鍵盤，再點靠右邊，游標才會在數字後面，刪除鍵才刪得到
  await tapNode(await nodeById(id), 900);
  const { x, y, width, height } = (await nodeById(id)).frame;
  await client.tap(x + width - 10, y + height / 2);
  await sleep(500);
  for (let index = 0; index < 8; index += 1) {
    const value = (await nodeById(id))?.AXValue ?? "";
    if (!/^[\d.,]+$/.test(value)) break;
    const key = (await nodes()).find((node) => /^(delete|刪除)$/i.test(node.AXLabel ?? "") && node.frame);
    if (!key) {
      log("找不到刪除鍵");
      break;
    }
    await tapNode(key, 150);
  }
  for (const digit of digits) await tap(digit, { wait: 150 });
  await sleep(300);
  log("欄位", id, (await nodeById(id))?.AXValue);
}

/// 第一次量：手動輸入體組成 → 體重、體脂 → 結算境界。回傳有沒有出慶祝。
async function firstMeasure(weight, bodyFat) {
  if (!(await tap("手動輸入體組成", { wait: 1200 }))) await tapId("realm-measure", 1200);
  await waitFor("結算境界", 6000);
  await typeDigits(await measureField("weight", 0), weight);
  await typeDigits(await measureField("bodyfat", 1), bodyFat);
  if (!(await tap("結算境界", { wait: 0 }))) {
    await hideKeyboard();
    await tap("結算境界", { wait: 0 });
  }
  return waitCelebration(8000);
}

// MARK: 商品頁截圖（docs/上架文稿.md 第五節，2026-12-25 新介面八張）

async function shots() {

  // 1 境界頁：整張立繪貼齊螢幕。元嬰、金丹各拍一張，合成時挑
  for (const [seed, name] of [["realm2", "1-realm-yuanying"], ["realm1", "1-realm-jindan"]]) {
    await launch(seed);
    check(`1 境界頁（${seed}）`, await seeStele());
    await sleep(1200);
    await note(name, ["stele", "realm-sect", "share-card-open", "tab-境界"]);
    await shot(name);
  }

  // 6 分析頁第一層：四張結論卡（demo）。順路留一張 demo 的境界頁
  await launch("demo");
  check("demo 境界頁", await seeStele());
  await sleep(1000);
  await shot("1-realm-demo");
  await openTab("分析");
  check("6 分析頁四張卡", await waitForId("analysis-card-gong", 8000));
  await sleep(800);
  await note("6-analysis", ["analysis-card-gong", "analysis-card-realm", "analysis-card-days"]);
  await tree("6-analysis");
  await shot("6-analysis");

  // 8 計算依據與出處：設定 → 關於 → 計算依據與出處
  await openTab("設定");
  const entry = await scrollTo(byId("about-sources"), 0.5) ?? await scrollTo(byLabel("計算依據與出處"), 0.5);
  check("8 設定頁找到出處那一列", Boolean(entry));
  await sleep(500);
  if (!(await tapId("about-sources", 1500))) await tapNode(entry, 1500);
  check("8 出處頁", (await waitForId("health-sources", 6000)) || (await has("計算依據與出處")));
  await sleep(800);
  await note("8-sources", ["health-sources-disclaimer"]);
  await tree("8-sources");
  await shot("8-sources");

  // 7 週報：境界頁往下捲到週報卡，點開
  await launch("demo");
  await seeStele();
  const card = await scrollTo(byId("realm-weekly-card"), 0.5);
  check("7 境界頁有週報卡", Boolean(card));
  await sleep(600);
  await shot("7a-weekly-card");
  if (card) {
    if (!(await tapId("realm-weekly-card", 1500))) await tapNode(card, 1500);
    check("7 週報", await waitFor("下週一件事", 6000));
    await sleep(900);
    await noteLabels("7-weekly", { nextTitle: "下週一件事", nextBody: "再做一次" });
    await tree("7-weekly");
    await shot("7-weekly");
  }

  await shotLog();

  // 3 戰場：關主滿血、有大招可以丟
  await launch("demo", ["-rencanTower", "boss"]);
  await seeStele();
  await openTab("園子");
  check("3 進戰場", await waitForId("tower-place", 10000));
  await sleep(1500);
  await note("3-tower", ["tower-slot-腿", "tower-slot-推", "tower-slot-拉", "tower-slot-居家", "tower-sleep", "tower-log-button", "tower-tip"]);
  await tree("3-tower");
  await shot("3-tower");

  // 4 園子：8 點（土裡那隻可以拔）與 3 點（院子裡站著拔過的，土裡那隻還在睡）各一張
  for (const [hour, name] of [["8", "4-garden-morning"], ["3", "4-garden-yard"]]) {
    await launch(null, ["-rencanGarden", "-rencanGardenHour", hour]);
    await seeStele();
    await openTab("園子");
    check(`4 園子（${hour} 點）`, await waitForId("garden-title", 10000));
    await sleep(1500);
    await note(name, ["garden-pull", "garden-bed", "garden-tip", "garden-fight", "garden-dex"]);
    await tree(name);
    await shot(name);
  }

  await shotCelebration();
}

/// 2 記一筆修煉：坐馬樁 100 公斤 5 下 3 組（demo 上一筆深蹲就是這組，表單會帶上次的），不按記下。
/// 表單比螢幕高，拍兩張：2-log 是坐馬樁那一排完整露出來，2-log-full 捲到底、預估 1RM 完整，放大的那一塊從這張裁。
async function shotLog() {
  await launch("demo");
  await seeStele();
  await tapId("log-plus", 1300);
  check("2 表單打開", await waitFor("記下", 6000));
  await pickGroup("腿");
  await tap("坐馬樁・深蹲", { wait: 900 });
  // 從左邊的留白拖，不碰滾輪
  const pull = (distance) => drag(7, screen.height * 0.62, 7, screen.height * 0.62 - distance, 14);
  for (let round = 0; round < 4; round += 1) {
    const top = (await nodeByLabel("坐馬樁・深蹲"))?.frame.y;
    log("坐馬樁那一排", top);
    if (top === undefined || (top >= 138 && top <= 156)) break;
    await pull(top - 146);
  }
  await note("2-log", ["lift-preview", "lift-last", "記下", "坐馬樁・深蹲"]);
  await shot("2-log");
  await pull(200);
  check("2 表單有預估 1RM", await has("預估 1RM"));
  await note("2-log-full", ["lift-preview", "記下"]);
  await tree("2-log");
  await shot("2-log-full");
}

/// 5 全螢幕突破慶祝：away（修煉在 40 天前，才不會寫「距上一階 0 天」）再量一筆，從金丹跨到元嬰。
/// 體魄看近三次平均，數字要夠高才會突破；先看表單預覽寫不寫元嬰，不夠就往上加。
/// 煙火 1.9 秒就散完、截圖一來一回要一秒多會錯過，所以錄成原尺寸影片，再用 ffmpeg 取煙火散開的那一格。
async function shotCelebration() {
  await launch("away", ["-rencanHoldCelebration", "-rencanTower", "off"]);
  await seeStele();
  await scrollTo(byId("realm-measure"), 0.5);
  await tapId("realm-measure", 1300);
  await waitFor("結算境界", 6000);
  let crossing = false;
  for (const weight of ["83", "86", "89"]) {
    await replaceDigits("weight", weight);
    await replaceDigits("bodyfat", "13");
    const preview = await nodeById("measurement-preview");
    log("預覽", preview?.AXLabel);
    crossing = Boolean(preview?.AXLabel?.includes("元嬰"));
    if (crossing) break;
  }
  check("5 預覽寫元嬰", crossing);
  await hideKeyboard();
  const submit = await nodeByLabel("結算境界");
  await client.startRecording({ quality: 10, touchIndicators: false });
  await sleep(500);
  const { x, y, width, height } = submit.frame;
  await client.tap(x + width / 2, y + height / 2);
  await sleep(4500);
  check("5 出突破慶祝", (await waitCelebration(5000)) && (await has("突破")));
  await tree("5-celebration");
  await client.stopRecording({ localPath: resolve(outDir, "5-celebration.mp4") });
}

// MARK: iPad 檢查（Apple 上次用 iPad Air 審）：五格分頁各一張，另加第一次打開與戰場

async function ipad() {
  await launch(null);
  await waitFor("人蔘修煉", 10000);
  await sleep(1000);
  await shot("0-第一次打開");
  await launch("demo");
  check("iPad 境界頁", await seeStele());
  await sleep(1000);
  await shot("1-境界");
  await scrollBy(0.5);
  await shot("1-境界-往下捲");
  await openTab("園子");
  check("iPad 園子", await waitForId("garden-title", 10000));
  await sleep(1200);
  await shot("2-園子");
  await tapId("log-plus", 1500);
  check("iPad 記一筆表單", await waitFor("記下", 6000));
  await shot("3-加號-記一筆");
  await tap("取消", { wait: 1200 });
  await openTab("分析");
  check("iPad 分析", await waitForId("analysis-card-gong", 8000));
  await shot("4-分析");
  await openTab("設定");
  await sleep(800);
  await shot("5-設定");
  await scrollBy(0.6);
  await shot("5-設定-往下捲");
  await launch("demo", ["-rencanTower", "boss"]);
  await seeStele();
  await openTab("園子");
  check("iPad 戰場", await waitForId("tower-place", 10000));
  await sleep(1500);
  await shot("6-戰場");
}

// MARK: 送審錄影（docs/上架文稿.md 第四節 HOW TO SEE THE MAIN FEATURES 的八步）

async function video() {
  // 全新狀態、立繪照播；慶祝不帶 -rencanHoldCelebration，跟真機一樣自己會關
  await launch(null, ["-rencanPlayPortrait", "-supportChat.aiConsent.rencan", "NO"]);
  await waitFor("人蔘修煉", 10000);
  await client.startRecording({ quality: 7 });
  log("開始錄影");
  await sleep(2000);

  // 1. 第一次打開：身高加到 175、男、開始
  for (let index = 0; index < 5; index += 1) await tap("身高加一公分", { wait: 250 });
  await tap("男", { wait: 900 });
  await tap("開始", { wait: 1000 });
  check("錄影 1：進到境界頁", await waitFor("還沒開始修煉", 8000));
  await sleep(1800);

  // 2、3. 手動輸入體組成 70／15 → 結算境界 → 全螢幕慶祝，點一下關掉
  check("錄影 2、3：量測出慶祝", await firstMeasure("70", "15"));
  await sleep(3200);
  await closeCelebration();
  check("錄影 3：境界碑出來", await seeStele(8000));
  await sleep(2500);

  // 4. 分頁列中間的加號 → 記一筆修煉，數字照畫面上的，按記下
  await tapId("log-plus", 1500);
  check("錄影 4：記一筆表單", await waitFor("記下", 6000));
  await sleep(1800);
  await tap("記下", { wait: 0 });

  // 5. 第二次慶祝之後自己進戰場；丟兩發大招，去睡覺回園子
  check("錄影 5：修煉出慶祝", await waitCelebration(6000));
  await sleep(3000);
  await closeCelebration();
  const inFight = await waitForId("tower-place", 15000);
  check("錄影 5：自己進戰場", inFight);
  await sleep(2500);
  if (inFight) {
    await tapId("tower-slot-腿", 2600);
    await tapId("tower-slot-腿", 2600);
    await tapId("tower-sleep", 1500);
  }

  // 6. 園子：今天種下的明天早上才能拔；底下的打關主再進一次戰場，返回
  if (!(await waitForId("garden-title", 8000))) await openTab("園子");
  check("錄影 6：園子", await waitForId("garden-title", 8000));
  await sleep(3500);
  if (await tapId("garden-fight", 1500)) {
    check("錄影 6：打關主再進戰場", await waitForId("tower-place", 10000));
    await sleep(2500);
    await tapId("tower-back", 1500);
    await waitForId("garden-title", 8000);
    await sleep(1200);
  }

  // 7. 分析：四張卡
  await openTab("分析", 1200);
  check("錄影 7：分析頁四張卡", await waitForId("analysis-card-gong", 8000));
  await sleep(3500);

  // 8. 回境界頁往下捲：第一天沒有週報卡
  await openTab("境界", 1500);
  await sleep(1200);
  await scrollBy(0.45);
  await sleep(1800);
  await scrollBy(0.45);
  await sleep(2200);
  check("錄影 8：第一天沒有週報卡", !(await nodeById("realm-weekly-card")));

  // 收尾：設定頁往下捲到關於，打開計算依據與出處
  await openTab("設定", 1500);
  await sleep(1500);
  const entry = await scrollTo(byId("about-sources"), 0.5) ?? await scrollTo(byLabel("計算依據與出處"), 0.5);
  await sleep(1200);
  if (entry && ((await tapId("about-sources", 1500)) || (await tapNode(entry, 1500)))) {
    check("錄影：計算依據與出處", (await waitForId("health-sources", 6000)) || (await has("計算依據與出處")));
    await sleep(2500);
    await scrollBy(0.4);
    await sleep(2200);
  }

  // 支援對話的同意框：寫幾個字、按傳送，跳框之後按「先不要」。不准按「同意並傳送」（會真的送到官網）。
  await tap("關閉", { wait: 1200 });
  await scrollTo(byId("settings-support-chat"), 0.45);
  await sleep(800);
  await tapId("settings-support-chat", 1800);
  await tap("回報新問題", { wait: 1800 });
  const input = (await nodes()).find((node) =>
    node.frame && (/寫下你的想法/.test(`${node.AXLabel} ${node.AXValue}`) || /text(field|view|area)/i.test(node.type ?? "")));
  check("錄影：支援對話的輸入框", Boolean(input));
  if (input) {
    await tapNode(input, 1000);
    await client.typeText("test");
    await sleep(1000);
    await tap("傳送", { wait: 1500 });
    check("錄影：同意框", await has("傳送前先跟你說"));
    await tree("consent");
    await sleep(3500);
    check("錄影：按先不要", await tap("先不要", { wait: 1500 }));
    await sleep(1200);
  }

  const file = resolve(outDir, "review-raw.mp4");
  const url = await client.stopRecording({ localPath: file });
  log("錄影存好", file, url ? "（也有下載網址）" : "");
  check("錄影檔存在", existsSync(file));
}

async function aliveOfOurs() {
  const selector = Object.entries(LABELS).map(([key, value]) => `${key}=${value}`).join(",");
  const listed = await lim.iosInstances.list({ labelSelector: selector });
  const items = Array.isArray(listed) ? listed : (listed.items ?? listed.data ?? listed.body ?? []);
  return items.filter((item) => !item.metadata?.terminatedAt && item.status?.state !== "terminated");
}

try {
  const asset = await lim.assets.getOrUpload({
    path: zipPath,
    name: process.env.LIM_ASSET_NAME ?? `rencan-store-${Date.now()}.zip`,
    platform: "ios",
    kind: "App",
    ttl: "2h",
  });
  log("資產", asset.name);
  instance = await lim.iosInstances.create({
    wait: true,
    metadata: { labels: LABELS },
    spec: {
      model: parts.includes("ipad") ? "ipad" : "iphone",
      inactivityTimeout: "3m",
      hardTimeout: "20m",
      initialAssets: [
        { kind: "App", source: "AssetName", assetName: asset.name, launchMode: "RelaunchIfRunning" },
      ],
    },
  });
  log("模擬器", instance.metadata?.id, instance.status?.state);
  client = await Ios.createInstanceClient({
    apiUrl: instance.status.apiUrl,
    token: instance.status.token,
    logLevel: "none",
  });
  log("裝置", JSON.stringify(client.deviceInfo ?? {}));
  await sleep(3000);
  const root = (await nodes()).find((node) => node.frame?.width > 300 && node.frame?.height > 600);
  // iPad 上跑的是 iPhone 相容模式，元件樹回的是 iPhone 的大小，拖曳要用整塊 iPad 的
  const device = client.deviceInfo;
  if (parts.includes("ipad") && device?.screenWidth) {
    screen = { width: device.screenWidth, height: device.screenHeight };
    const app = root?.frame ?? { width: 375, height: 667 };
    const scale = screen.height / app.height;
    compat = { scale, left: (screen.width - app.width * scale) / 2 };
  }
  else if (root) screen = { width: root.frame.width, height: root.frame.height };
  log("螢幕", JSON.stringify(screen));
  await fixStatusBar();
  await simctl(["ui", "booted", "appearance", "light"]);
  if (parts.includes("shots")) await shots();
  if (parts.includes("log")) await shotLog();
  if (parts.includes("celebration")) await shotCelebration();
  if (parts.includes("ipad")) await ipad();
  if (parts.includes("video")) await video();
} catch (error) {
  log("中斷：", error?.stack ?? String(error));
  check("整趟跑完", false, String(error?.message ?? error).slice(0, 200));
} finally {
  if (instance) {
    try {
      await lim.iosInstances.delete(instance.metadata.id);
      log("模擬器已刪", instance.metadata.id);
    } catch (error) {
      log("刪模擬器失敗，請到 console.limrun.com 手動刪：", instance.metadata?.id, error?.message);
    }
  }
  const left = await aliveOfOurs();
  for (const item of left) {
    await lim.iosInstances.delete(item.metadata.id);
    log("補刪殘留的模擬器", item.metadata.id);
  }
  log(`帶 by=ai-store 標籤還活著的模擬器：${left.length} 台（已全數刪除）`);
  log(`整趟 ${((Date.now() - started) / 60000).toFixed(1)} 分鐘`);
  console.log("\n結果：");
  for (const result of results) {
    console.log(`  ${result.ok ? "過  " : "沒過"} ${result.name}${result.note ? "｜" + result.note : ""}`);
  }
}
// 連線逾時過的話 node 會掛著不結束，機器都刪了就直接收掉
process.exit(0);
