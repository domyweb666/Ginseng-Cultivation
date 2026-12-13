// 上架用：在 Limrun 雲端 iPhone 模擬器上拍商品頁截圖的原圖、錄送審影片（多米 2026-11-18：拍照和錄影都用 Limrun）。
// 截圖腳本照 docs/上架文稿.md 第五節（2026-12-13 第二版：八張）；錄影照同一份文稿第四節送審備註的六個步驟走。
// 模擬器版是檢查線 artifact「rencan-sim-app」（Debug 版，認得 -rencanUITest 等啟動參數）。
// 2026-12-13：不改 app 程式，seed 做不到的畫面用 app 本身的操作補（居家紀錄就在畫面上記幾筆），
// 健康 app 來源列改拍手動輸入體組成表單；小工具在模擬器主畫面試著加，加不上就留 widget-fail 紀錄。
// Limrun 以分鐘計費：finally 一定刪這次開的機器，閒置 3 分鐘、最長 20 分鐘自動關。
// 用法：node .vibe/tools/limrun_store.mjs <rencan-sim.zip> <輸出資料夾> [probe|shots|video|widget，可用逗號串]
// 金鑰：環境變數 LIM_API_KEY，沒有就讀 ~/.lim/config.yaml 的 api-key。模擬器裡只有合成資料。
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join, resolve } from "node:path";
import Limrun, { Ios } from "@limrun/api";

const [zipPath, outDir, onlyArg] = process.argv.slice(2);
const parts = (onlyArg ?? "shots,video").split(",");
if (!zipPath || !outDir) {
  console.error("用法：node limrun_store.mjs <rencan-sim.zip> <輸出資料夾> [probe|shots|video|widget]");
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
  const image = await client.screenshot({ format: "png", size: "full" });
  writeFileSync(file, Buffer.from(image.base64, "base64"));
  log("截圖", file, `${image.width}×${image.height}`);
}
async function tap(text, { contains = false, wait = 700 } = {}) {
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
  await client.tap(frame.x + frame.width / 2, frame.y + frame.height / 2);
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

/// 捲到某個字的那一列落在螢幕高 targetRatio 附近（從上面數）。
async function scrollUntil(text, targetRatio = 0.2, maxTries = 10) {
  for (let index = 0; index < maxTries; index += 1) {
    const node = await nodeByLabel(text) ?? (await nodes()).find((item) => item.AXLabel?.includes(text) && item.frame);
    if (node && node.frame.y < screen.height * (targetRatio + 0.08) && node.frame.y > screen.height * 0.08) return true;
    if (node && node.frame.y <= screen.height * 0.08) {
      await scrollBy(-0.12);
      continue;
    }
    await scrollBy(node && node.frame.y < screen.height ? Math.min(0.5, (node.frame.y / screen.height - targetRatio)) : 0.35);
  }
  return false;
}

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
  const args = ["launch", "booted", BUNDLE, "-rencanUITest"];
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

/// 打開手動輸入體組成，把數字填進前幾欄（不按結算）。
async function fillMeasure(values) {
  if (!(await tap("手動輸入體組成", { contains: true }))) {
    // 量過的話只剩來源列右邊那顆「手動輸入」（左邊同一列的來源字也叫手動輸入，取最右邊那個）
    const button = (await nodes()).filter((node) => node.AXLabel === "手動輸入" && node.frame)
      .sort((a, b) => b.frame.x - a.frame.x)[0];
    await tapNode(button, 500);
  }
  await sleep(1000);
  const fields = (await nodes()).filter((node) => /textfield/i.test(node.type ?? "") && node.frame);
  log("文字欄位數", fields.length);
  for (let index = 0; index < Math.min(fields.length, values.length); index += 1) {
    await typeDigits(fields[index], values[index]);
  }
}

/// 把鍵盤收起來：點表單標題那一帶的空白處。
async function hideKeyboard() {
  const header = await nodeByLabel("輸入體組成");
  if (header) await tapNode(header, 600);
  else await client.tap(screen.width / 2, screen.height * 0.12);
  await sleep(500);
}

/// 量體組成：手動輸入 → 填數字 → 結算境界。回傳有沒有出慶祝畫面。
async function measure(values) {
  await fillMeasure(values);
  if (!(await tap("結算境界", { wait: 0 }))) {
    await hideKeyboard();
    await tap("結算境界", { wait: 0 });
  }
  return waitCelebration(6000);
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

/// 分析頁切段：「境界」「功法」兩顆。先照字點，點不到再用標題下面的位置點。
async function analysisSegment(name) {
  if (await tapSegment("分析類別", name === "功法" ? 1 : 0, 2)) return;
  if (await tap(name, { wait: 1200 })) {
    // 分頁列也有「境界」那一格；點到分頁列就會離開分析頁，這裡確認還在分析頁
    if (await has("分析類別") || await has(name === "功法" ? "功法雷達" : "天梯")) return;
  }
  const title = (await nodes())
    .filter((node) => node.AXLabel === "分析" && node.frame)
    .sort((a, b) => a.frame.y - b.frame.y)[0];
  const segmentY = title ? title.frame.y + title.frame.height + 34 : screen.height * 0.155;
  await client.tap(screen.width * (name === "功法" ? 0.73 : 0.27), segmentY);
  await sleep(1200);
}

/// 記一筆修煉：開表單、選分組與功法；count 是次數要加幾下。save 為 false 時停在表單上。
async function openLift(group, moveLabel, { plusCount = 0, save = true } = {}) {
  if (!(await tap("記一筆修煉", { contains: true, wait: 1000 }))) return false;
  if (group) {
    if (!(await tapSegment("功法分組", ["腿", "推", "拉", "居家"].indexOf(group), 4))) log("找不到分組", group);
  }
  await tap(moveLabel, { wait: 800 });
  for (let index = 0; index < plusCount; index += 1) await tap("次數加", { contains: true, wait: 120 });
  if (!save) return true;
  await tap("記下", { wait: 1500 });
  if (await waitCelebration(2500)) {
    await sleep(1200);
    await closeCelebration();
  }
  await sleep(600);
  return true;
}

// MARK: 試跑（先確認元件樹裡的字，再整批拍）

async function probe() {
  await fixStatusBar();
  await launch("realm2");
  check("probe 境界頁", await waitFor("記一筆修煉"));
  await dump("realm2 境界頁");
  await shot("probe-realm2");
  await launch("demo");
  await waitFor("記一筆修煉");
  await shot("probe-demo");
  await tap("記一筆修煉", { contains: true, wait: 1200 });
  await dump("記一筆表單");
  await tapSegment("功法分組", 3, 4);
  await dump("記一筆表單居家");
  await shot("probe-home-form");
}

// MARK: 商品頁截圖（docs/上架文稿.md 第五節）

async function shots() {
  await fixStatusBar();

  // 1 境界碑：元嬰（realm2），立繪很大；另外留一張 demo 的備用
  await launch("realm2");
  check("1 境界頁（元嬰）", await waitFor("記一筆修煉"));
  await sleep(800);
  await shot("1-realm");

  // 7 分析頁境界段的天梯：同一個元嬰，「你在這裡」落在元嬰
  await tap("分析", { wait: 1500 });
  await analysisSegment("境界");
  check("7 天梯", await scrollUntil("天梯", 0.13));
  await sleep(600);
  await shot("7-ladder");

  // 2 突破慶祝：第一次量測 70／15，煙火散開約 1 秒再截
  await launch("profile", ["-rencanHoldCelebration"]);
  await waitFor("境界馬上算給你看", 10000);
  const celebrated = await measure(["70", "15"]);
  check("2 第一次量測出慶祝", celebrated);
  await sleep(1100);
  await shot("2-celebration");

  await retake();

  // 1 的備用：demo 的境界頁
  await launch("demo");
  await waitFor("記一筆修煉");
  await shot("1b-realm-demo");
}

/// 第 3 到 6 張（第一趟 3、4、5 沒拍對，2026-12-13 拆出來可以單獨重拍）。
async function retake() {
  await fixStatusBar();
  // 3 記一筆修煉表單：坐馬樁、100 公斤、5 下、3 組（demo 上一筆深蹲就是 100×5×3，表單會帶上次的）
  await launch("demo");
  await waitFor("記一筆修煉");
  await openLift("腿", "坐馬樁・深蹲", { save: false });
  check("3 表單有預估 1RM", await has("預估 1RM"));
  await dump("3 記一筆表單");
  await shot("3-log-lift");

  // 4（替代）手動輸入體組成表單：測試模式不碰健康 app，seed 也標不了來源，改拍手打那一頁
  await launch("demo");
  await waitFor("記一筆修煉");
  // 表單會帶上一筆（70.4／14.2），不打字、鍵盤不會跳出來
  await fillMeasure([]);
  check("4 體組成表單", await has("結算境界"));
  await dump("4 體組成表單");
  await shot("4-measure");

  // 5 功法雷達居家那排：demo 沒有居家紀錄，在畫面上記四門居家（不改 app 程式）
  await launch("demo");
  await waitFor("記一筆修煉");
  await openLift("居家", "伏虎式・伏地挺身", { plusCount: 12 });
  await openLift("居家", "蹲山樁・徒手深蹲", { plusCount: 15 });
  await openLift("居家", "拱月橋・臀橋", { plusCount: 10 });
  await openLift("居家", "鯉躍式・仰臥起坐", { plusCount: 8 });
  await tap("分析", { wait: 1500 });
  await analysisSegment("功法");
  check("5 功法段", await has("功法雷達"));
  await scrollUntil("功法雷達", 0.12);
  await tapSegment("雷達看哪一排", 3, 4);
  // 「功法雷達」標題拉到固定的分段鈕下面（y≈135），雷達和四排小表才會一起入鏡
  const radarTitle = await nodeByLabel("功法雷達");
  if (radarTitle) {
    const delta = radarTitle.frame.y - 135;
    await drag(screen.width / 2, screen.height * 0.5 + delta / 2, screen.width / 2, screen.height * 0.5 - delta / 2, 20);
  }
  await sleep(800);
  check("5 雷達切到居家", await has("伏虎式"));
  await dump("5 功法段");
  await shot("5-moves-home");

  // 6 成就頁：同一趟（多了居家紀錄），設定 → 所有成就
  await tap("設定", { wait: 1500 });
  if (!(await tap("所有成就", { contains: true, wait: 1500 }))) {
    const entry = await findNode("achievements-all");
    await tapNode(entry, 1500);
  }
  check("6 所有成就", await has("已拿到"));
  check("6 沒有健康 app 那句", !(await has("沒有健康 app")));
  await dump("6 所有成就");
  await shot("6-achievements");
}

// MARK: 第 8 張：主畫面小工具（模擬器主畫面加小工具；加不上就記下來，合成時改用替代畫面）

async function widget() {
  await fixStatusBar();
  await launch("demo");
  await waitFor("記一筆修煉");
  await sleep(1500);
  await client.performActions([{ type: "buttonDown", button: "home" }, { type: "wait", durationMs: 100 },
    { type: "buttonUp", button: "home" }]);
  await sleep(1500);
  // 主畫面第一頁長按空白處進編輯模式（上次往左滑會滑到 App 資料庫）
  await client.performActions([{ type: "touchDown", x: screen.width / 2, y: screen.height * 0.72 },
    { type: "wait", durationMs: 1800 }, { type: "touchUp", x: screen.width / 2, y: screen.height * 0.72 }]);
  await sleep(1200);
  await dump("主畫面長按");
  await shot("w1-jiggle");
  // 左上角的「編輯」鈕元件樹裡看不到，照位置點
  if (!(await tap("Edit", { wait: 1000 }))) await client.tap(screen.width * 0.12, screen.height * 0.065);
  await sleep(1200);
  await dump("編輯選單");
  await shot("w2-edit-menu");
  if (!(await tap("Add Widget", { contains: true, wait: 2000 }))) await tap("Widget", { contains: true, wait: 2000 });
  await sleep(1000);
  await dump("小工具清單");
  await shot("w3-gallery");
  let found = false;
  for (let index = 0; index < 6 && !found; index += 1) {
    found = await tap("人蔘修煉", { contains: true, wait: 1500 });
    if (!found) await scrollBy(0.4);
  }
  check("8 小工具清單有人蔘修煉", found);
  if (!found) {
    await shot("8-widget-fail");
    return;
  }
  await dump("人蔘修煉小工具");
  await shot("8-widget-gallery-small");
  await drag(screen.width * 0.8, screen.height * 0.45, screen.width * 0.2, screen.height * 0.45);
  await sleep(1000);
  await shot("8-widget-gallery-medium");
  const added = (await tap("Add Widget", { contains: true, wait: 2000 })) || (await tap("加入小工具", { contains: true, wait: 2000 }));
  check("8 加了中尺寸", added);
  await (await tap("Done", { wait: 1000 }) || tap("完成", { wait: 1000 }));
  await sleep(2500);
  await dump("主畫面加完");
  await shot("8-widget-home");
}

// MARK: 送審錄影（docs/上架文稿.md 第四節的六個步驟）

async function video() {
  await fixStatusBar();
  await launch(null);
  await waitFor("開始", 10000);
  await client.startRecording({ quality: 7 });
  log("開始錄影");
  await sleep(1500);

  // 1. 第一次打開：身高加到 175、男、開始
  await dump("第一次打開");
  const heightNow = (await labels()).find((label) => /^\d{3}/.test(label));
  log("身高預設", heightNow);
  await tap("男", { wait: 800 });
  await tap("開始", { wait: 1000 });
  check("錄影：進到境界頁", await waitFor("境界馬上算給你看", 8000));
  await sleep(1500);

  // 2–4. 手動輸入體組成 70／15 → 結算境界 → 全螢幕慶祝，等它自己關
  const celebrated = await measure(["70", "15"]);
  check("錄影：量測出慶祝", celebrated);
  await sleep(5000);
  await closeCelebration();
  await sleep(1500);
  await scrollBy(0.35);
  await sleep(1200);
  await scrollBy(-0.35);
  await sleep(800);

  // 5. 記一筆修煉：坐馬樁 → 重量加兩次 → 記下 → 第一筆修煉的慶祝
  if (await tap("記一筆修煉", { contains: true, wait: 1200 })) {
    await tap("坐馬樁・深蹲", { wait: 900 });
    await tap("重量加 2.5 公斤", { wait: 500 });
    await tap("重量加 2.5 公斤", { wait: 900 });
    await tap("記下", { wait: 0 });
    check("錄影：修煉出慶祝", await waitCelebration(4000));
    await sleep(3500);
    await closeCelebration();
    await sleep(1500);
  } else {
    check("錄影：開記一筆修煉", false);
  }

  // 6. 分析頁：境界段（天梯、FFMI）→ 功法段（雷達）
  await tap("分析", { wait: 2000 });
  await scrollBy(0.4);
  await sleep(1500);
  await scrollBy(0.4);
  await sleep(1500);
  await scrollBy(-0.8);
  await sleep(800);
  await analysisSegment("功法");
  await sleep(1500);
  await scrollBy(0.4);
  await sleep(1500);

  // 6. 設定裡的成就
  await tap("設定", { wait: 2000 });
  if (!(await tap("所有成就", { contains: true, wait: 2500 }))) await tapNode(await findNode("achievements-all"), 2500);
  check("錄影：所有成就", await has("已拿到"));
  await sleep(1500);
  await scrollBy(0.4);
  await sleep(2000);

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
    name: `rencan-store-${Date.now()}.zip`,
    platform: "ios",
    kind: "App",
    ttl: "2h",
  });
  log("資產", asset.name);
  instance = await lim.iosInstances.create({
    wait: true,
    metadata: { labels: LABELS },
    spec: {
      model: "iphone",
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
  if (root) screen = { width: root.frame.width, height: root.frame.height };
  log("螢幕", JSON.stringify(screen));
  if (parts.includes("probe")) await probe();
  if (parts.includes("shots")) await shots();
  if (parts.includes("retake")) await retake();
  if (parts.includes("widget")) await widget();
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
