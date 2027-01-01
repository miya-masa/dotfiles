#!/usr/bin/env node
// steps.json の手順を agent-browser で実行しながら録画し、各手順の時刻・要素の座標を timeline.json に残す。
// 使い方: node record.mjs <dir>   （<dir>/steps.json を読み、<dir>/raw.webm と <dir>/timeline.json を書く）
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const dir = path.resolve(process.argv[2] ?? "");
if (!process.argv[2] || !fs.existsSync(path.join(dir, "steps.json"))) {
  console.error("usage: node record.mjs <dir>  (<dir>/steps.json が必要)");
  process.exit(2);
}
for (const cmd of ["agent-browser", "ffmpeg"]) {
  try {
    execFileSync("sh", ["-c", `command -v ${cmd}`], { stdio: "ignore" });
  } catch {
    console.error(`${cmd} が見つからない`);
    process.exit(2);
  }
}

const spec = JSON.parse(fs.readFileSync(path.join(dir, "steps.json"), "utf8"));
const ACTIONS = ["click", "type", "hover", "select"];
const viewport = { width: 1280, height: 720, ...spec.viewport };
const errors = [];
if (!spec.url) errors.push("url がない");
if (!Array.isArray(spec.steps) || spec.steps.length === 0) errors.push("steps が空");
(spec.steps ?? []).forEach((s, i) => {
  const n = `step ${i + 1}`;
  if (!ACTIONS.includes(s.action)) errors.push(`${n}: action は ${ACTIONS.join(" / ")} のどれか`);
  if (!s.sel) errors.push(`${n}: sel がない`);
  if ((s.action === "type" || s.action === "select") && !s.value) errors.push(`${n}: ${s.action} には value が要る`);
  if (s.wait != null && !(s.wait >= 0)) errors.push(`${n}: wait は 0 以上の ms`);
});
if (errors.length) {
  console.error(errors.join("\n"));
  process.exit(2);
}

// Claude の sandbox 外で呼ぶ前提。Chrome は userns 制限下で起動できるよう --no-sandbox で起動する。
process.env.AGENT_BROWSER_SESSION = "ui-demo-video";
const ab = (...args) => execFileSync("agent-browser", ["--args", "--no-sandbox", ...args], { encoding: "utf8" }).trim();
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const box = (sel) => {
  let r;
  try {
    r = JSON.parse(ab("--json", "get", "box", sel));
  } catch {
    r = { success: false };
  }
  if (!r.success) throw new Error(`要素が見つからない: ${sel}`);
  const { x, y, width, height } = r.data;
  return { x, y, width, height };
};

const close = () => {
  try {
    ab("close");
  } catch {}
};
// 直前の実行のセッションが閉じきる前だと接続に失敗するので、数回やり直す
const retry = (fn) => {
  for (let n = 1; ; n++) {
    try {
      return fn();
    } catch (e) {
      if (n >= 4) throw e;
      sleep(1500);
    }
  }
};

for (const f of ["raw.webm", "timeline.json"]) fs.rmSync(path.join(dir, f), { force: true });
try {
  retry(() => ab("set", "viewport", String(viewport.width), String(viewport.height)));
  retry(() => ab("open", spec.url));
  sleep(2000);
  ab("record", "start", path.join(dir, "raw.webm"));
} catch (e) {
  close();
  console.error(`録画を始められない（${spec.url}）: ${String(e.message ?? e).split("\n")[0]}`);
  process.exit(1);
}
const t0 = Date.now();
const now = () => (Date.now() - t0) / 1000;
const steps = [];
let failed = null;
try {
  sleep(spec.intro_hold ?? 5000);
  for (const [i, s] of spec.steps.entries()) {
    try {
      if (s.scroll) {
        ab("scrollintoview", s.sel);
        sleep(1200);
      }
      const b = box(s.sel);
      const t = now();
      if (s.action === "click") ab("click", s.sel);
      else if (s.action === "hover") ab("hover", s.sel);
      else if (s.action === "select") ab("select", s.sel, s.value);
      else if (s.action === "type") {
        ab("click", s.sel);
        for (const ch of s.value) {
          ab("keyboard", "type", ch);
          sleep(160);
        }
      }
      sleep(s.wait ?? 4500);
      if (s.expect) {
        const url = ab("get", "url");
        if (!url.includes(s.expect)) throw new Error(`expect "${s.expect}" が URL に無い: ${url}`);
      }
      steps.push({ t, action: s.action, caption: s.caption ?? "", zoom: !!s.zoom, chapter: s.chapter, box: b });
      console.error(`step ${i + 1} ok`);
    } catch (e) {
      failed = { step: i + 1, error: String(e.message ?? e).split("\n")[0] };
      break;
    }
  }
} finally {
  const end = now();
  try {
    ab("record", "stop");
  } catch {}
  const { title, subtitle, intro_caption } = spec;
  const timeline = { viewport, end, title, subtitle, intro_caption, steps, ...(failed && { failed }) };
  fs.writeFileSync(path.join(dir, "timeline.json"), JSON.stringify(timeline, null, 1));
  close();
}
if (failed) {
  console.error(`step ${failed.step} で停止: ${failed.error}（そこまでの録画は raw.webm）`);
  process.exit(1);
}
console.error(`録画完了: ${path.join(dir, "raw.webm")}`);
