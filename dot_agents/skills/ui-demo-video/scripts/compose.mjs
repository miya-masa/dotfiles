#!/usr/bin/env node
// record.mjs の raw.webm と timeline.json から、字幕・クリックの強調・ズーム・（任意で）チャプター付きのデモ動画を作る。
// 使い方: node compose.mjs <dir> [--gif] [--no-chapter-cards]
// 出力: <dir>/demo.mp4、--gif なら <dir>/demo.gif、chapter があれば <dir>/chapters.txt
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const HYPERFRAMES = "hyperframes@0.8.122";
const args = process.argv.slice(2);
const unknown = args.filter((a) => a.startsWith("--") && !["--gif", "--no-chapter-cards"].includes(a));
const dir = path.resolve(args.find((a) => !a.startsWith("--")) ?? "");
const wantGif = args.includes("--gif");
const chapterCards = !args.includes("--no-chapter-cards");
const tlPath = path.join(dir, "timeline.json");
if (unknown.length || !fs.existsSync(tlPath) || !fs.existsSync(path.join(dir, "raw.webm"))) {
  if (unknown.length) console.error(`知らないオプション: ${unknown.join(" ")}`);
  console.error("usage: node compose.mjs <dir> [--gif] [--no-chapter-cards]  (<dir>/raw.webm と timeline.json が必要)");
  process.exit(2);
}
const tl = JSON.parse(fs.readFileSync(tlPath, "utf8"));
if (tl.failed) {
  console.error(`録画が step ${tl.failed.step} で失敗している（${tl.failed.error}）。steps.json を直して録画し直す`);
  process.exit(1);
}
if (!tl.steps?.length) {
  console.error("timeline.json に手順が無い");
  process.exit(1);
}

// --- 尺と演出の既定値（秒） ---
const W = 1920, H = 1080;
const TITLE = tl.title ? 3.0 : 0, OUTRO = tl.title ? 3.0 : 0;
const TRIM = 0.3; // 録画冒頭の空白
const LEAD = 0.15; // 記録時刻より演出を早める量（遷移の前に波紋が見えるように）
const ZIN = 0.8, ZOUT = 0.8, ZS = 1.25;
const CARD = 2.5, CUT_BEFORE = 1.0; // 見出しカードの長さ、章の最初の操作の何秒前で切るか
const f = (n) => n.toFixed(2);
const esc = (s) => String(s ?? "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

// 録画を 1920x1080 に収める（16:9 以外は黒帯）
const vw = tl.viewport?.width ?? 1280, vh = tl.viewport?.height ?? 720;
const K = Math.min(W / vw, H / vh);
const OX = (W - vw * K) / 2, OY = (H - vh * K) / 2;

// チャプター: 最初の章は（どの手順に付いていても）動画の先頭から始まり、カードを挟まない
const chapters = tl.steps
  .map((s) => s.chapter && { title: s.chapter, cut: s.t - CUT_BEFORE })
  .filter(Boolean)
  .map((c, i) => (i === 0 ? { ...c, cut: null } : c));
const cuts = chapterCards ? chapters.map((c) => c.cut).filter((c) => c != null) : [];
const comp = (r) => TITLE + (r - TRIM) + CARD * cuts.filter((c) => c <= r).length;
const at = (t) => comp(t) - LEAD;
const vEnd = comp(tl.end);
const total = +(vEnd + OUTRO).toFixed(3);

const bounds = [TRIM, ...cuts, tl.end];
const videos = bounds.slice(0, -1).map((b, i) => {
  const len = bounds[i + 1] - b;
  return `<video id="v${i}" class="clip" data-start="${f(comp(b))}" data-duration="${f(len)}" data-media-start="${f(b)}" src="assets/clip.mp4" muted playsinline></video>`;
});

const css = [], open = [], close = [], marks = [], caps = [], cards = [], labels = [], chapterTimes = [];
chapters.forEach((c, i) => {
  const hasCard = chapterCards && c.cut != null;
  const cardStart = hasCard ? comp(c.cut) - CARD : null;
  const next = chapters[i + 1];
  const nextStart = next ? (chapterCards ? comp(next.cut) - CARD : comp(next.cut)) : vEnd;
  const start = i === 0 ? 0 : hasCard ? cardStart : comp(c.cut);
  chapterTimes.push({ title: c.title, start, end: next ? nextStart : total });
  if (hasCard) {
    cards.push(`<div id="chapter-card-${i + 1}" class="clip card chapter" data-start="${f(cardStart)}" data-duration="${CARD}"><span class="cno">Chapter ${i + 1} / ${chapters.length}</span><h1>${esc(c.title)}</h1></div>`);
  }
  const ls = hasCard ? cardStart + CARD : c.cut == null ? TITLE : comp(c.cut);
  labels.push(`<div id="chapter-label-${i + 1}" class="clip label" data-start="${f(ls)}" data-duration="${f(nextStart - ls)}"><span class="lno">${i + 1} / ${chapters.length}</span>${esc(c.title)}</div>`);
});

const firstChapter = tl.steps.findIndex((s) => s.chapter);
const capList = tl.intro_caption ? [{ start: TITLE + 0.3, html: esc(tl.intro_caption) }] : [];
tl.steps.forEach((s, i) => {
  const b = { x: OX + s.box.x * K, y: OY + s.box.y * K, w: s.box.width * K, h: s.box.height * K };
  const cx = b.x + b.w / 2, cy = b.y + b.h / 2;
  const t = at(s.t);
  const nextStep = tl.steps[i + 1];
  let next = nextStep ? at(nextStep.t) : vEnd;
  // 次の手順の前に見出しカードが入るなら、ズームと字幕はカードの手前で終える
  if (nextStep?.chapter && chapterCards && i + 1 !== firstChapter) next = Math.min(next, comp(nextStep.t - CUT_BEFORE) - CARD);
  if (s.zoom) {
    const start = t - ZIN, dur = Math.max(ZIN + ZOUT + 0.4, next - start - 0.1);
    const p1 = (ZIN / dur) * 100, p2 = 100 - (ZOUT / dur) * 100;
    css.push(`@keyframes z${i}{0%{transform:scale(1)}${f(p1)}%{transform:scale(${ZS})}${f(p2)}%{transform:scale(${ZS})}100%{transform:scale(1)}}
#z${i}{position:absolute;inset:0;transform-origin:${f(cx)}px ${f(cy)}px;animation:z${i} ${f(dur)}s cubic-bezier(.45,0,.25,1) ${f(start)}s both}`);
    open.push(`<div id="z${i}">`);
    close.push(`</div>`);
  }
  css.push(`#h${i}{position:absolute;left:${f(b.x - 8)}px;top:${f(b.y - 8)}px;width:${f(b.w + 16)}px;height:${f(b.h + 16)}px;border:4px solid #B4E433;border-radius:10px;opacity:0;animation:hl 2s ease-in-out ${f(t - 0.5)}s both}`);
  marks.push(`<div id="h${i}"></div>`);
  if (s.action !== "hover") {
    css.push(`#r${i}{position:absolute;left:${f(cx - 45)}px;top:${f(cy - 45)}px;width:90px;height:90px;border-radius:50%;border:6px solid #4C96FF;opacity:0;animation:rp 1s ease-out ${f(t)}s both}`);
    marks.push(`<div id="r${i}"></div>`);
  }
  if (s.caption) capList.push({ start: Math.max(TITLE, t - 0.6), end: next - 0.3, html: `<span class="no">${i + 1}</span>${esc(s.caption)}` });
});
// 字幕は次の字幕の 0.1 秒前で消す（重ならない）
capList.forEach((c, i) => {
  const nextStart = i + 1 < capList.length ? capList[i + 1].start - 0.1 : vEnd - 0.2;
  const end = Math.min(c.end ?? nextStart, nextStart);
  if (end - c.start > 0.3) caps.push(`<div id="cap-${i}" class="clip cap" data-start="${f(c.start)}" data-duration="${f(end - c.start)}">${c.html}</div>`);
});

const titleCard = (id, start) =>
  tl.title ? `<div id="${id}" class="clip card" data-start="${f(start)}" data-duration="${TITLE}"><h1>${esc(tl.title)}</h1>${tl.subtitle ? `<p>${esc(tl.subtitle)}</p>` : ""}</div>` : "";
const html = `<!doctype html>
<html lang="ja"><head><meta charset="UTF-8" /><meta name="viewport" content="width=${W}, height=${H}" />
<style>
@font-face{font-family:"Noto Sans CJK JP";src:local("Noto Sans CJK JP")}
*{margin:0;padding:0;box-sizing:border-box}
html,body{width:${W}px;height:${H}px;overflow:hidden;background:#000;font-family:"Noto Sans CJK JP",sans-serif}
#root{position:relative;width:100%;height:100%}
.clip{position:absolute;inset:0}
#stage{position:absolute;inset:0;overflow:hidden}
video{position:absolute;left:${f(OX)}px;top:${f(OY)}px;width:${f(vw * K)}px;height:${f(vh * K)}px}
@keyframes rp{0%{opacity:0;transform:scale(.3)}1%{opacity:1;transform:scale(.3)}100%{opacity:0;transform:scale(1.7)}}
@keyframes hl{0%{opacity:0}20%{opacity:1}75%{opacity:1}100%{opacity:0}}
@keyframes fin{from{opacity:0;transform:translateY(16px)}to{opacity:1;transform:none}}
@keyframes cin{from{opacity:0;transform:translate(-50%,12px)}to{opacity:1;transform:translate(-50%,0)}}
@keyframes lin{from{opacity:0;transform:translateX(-12px)}to{opacity:1;transform:none}}
.card{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:28px;color:#f4f4f5;background:#22242C;z-index:3}
.card h1{font-size:76px;font-weight:700;animation:fin .8s ease-out .3s both}
.card p{font-size:34px;color:#9aa3b2;animation:fin .8s ease-out .8s both}
.chapter .cno{font-size:30px;font-weight:700;letter-spacing:.08em;color:#B4E433;animation:fin .6s ease-out .1s both}
.chapter h1{font-size:68px}
.label{top:auto;left:24px;right:auto;bottom:24px;display:flex;align-items:center;gap:14px;padding:12px 22px;border-radius:12px;background:rgba(15,16,20,.85);color:#fff;font-size:26px;font-weight:500;z-index:2;animation:lin .4s ease-out both}
.label .lno{color:#B4E433;font-weight:700}
.cap{top:auto;bottom:56px;left:50%;right:auto;transform:translateX(-50%);display:flex;align-items:center;gap:20px;padding:20px 36px;border-radius:16px;background:rgba(15,16,20,.9);color:#fff;font-size:40px;font-weight:500;white-space:nowrap;z-index:2;animation:cin .4s ease-out both;box-shadow:0 8px 32px rgba(0,0,0,.4)}
.cap .no{display:inline-flex;align-items:center;justify-content:center;min-width:52px;height:52px;border-radius:26px;background:#4C96FF;font-size:30px;font-weight:700}
${css.join("\n")}
</style></head>
<body>
<div id="root" data-composition-id="main" data-no-timeline data-start="0" data-duration="${total}" data-width="${W}" data-height="${H}">
  ${titleCard("intro", 0)}
  <div id="stage">
    ${open.join("")}
      ${videos.join("\n      ")}
      ${marks.join("\n      ")}
    ${close.join("")}
  </div>
  ${labels.join("\n  ")}
  ${caps.join("\n  ")}
  ${cards.join("\n  ")}
  ${titleCard("outro", vEnd)}
</div>
</body></html>
`;

// --- HyperFrames プロジェクトを組み立ててレンダリング ---
for (const o of ["demo.mp4", "demo.gif", "chapters.txt"]) fs.rmSync(path.join(dir, o), { force: true });
const work = path.join(dir, ".compose");
fs.rmSync(work, { recursive: true, force: true });
fs.mkdirSync(path.join(work, "assets"), { recursive: true });
fs.writeFileSync(path.join(work, "hyperframes.json"), JSON.stringify({ paths: { blocks: "compositions", components: "compositions/components", assets: "assets" } }, null, 2));
fs.writeFileSync(path.join(work, "index.html"), html);
const run = (cmd, a, opts = {}) => execFileSync(cmd, a, { stdio: ["ignore", "inherit", "inherit"], ...opts });
run("ffmpeg", ["-v", "error", "-y", "-i", path.join(dir, "raw.webm"), "-vf", "fps=30", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-movflags", "+faststart", path.join(work, "assets/clip.mp4")]);
const env = { ...process.env, HYPERFRAMES_NO_TELEMETRY: "1", HYPERFRAMES_SKIP_SKILLS: "1" };
const body = path.join(work, "body.mp4");
// レンダリング前に重なり・コントラストなどを検証する（error があれば止める。warning は通す）
try {
  run("npx", ["--yes", HYPERFRAMES, "check"], { cwd: work, env });
} catch (e) {
  if (typeof e.status !== "number") throw e; // npx が起動できない等。check の指摘ではない
  console.error(`hyperframes check が非 0 で終了した。上の出力が check の指摘なら steps.json の字幕や compose.mjs を直し、npx の取得失敗ならネットワークを確かめて再実行する（検証した HTML は ${work}）`);
  process.exit(1);
}
run("npx", ["--yes", HYPERFRAMES, "render", "--fps", "30", "--video-frame-format", "png", "-o", body], { cwd: work, env });

const out = path.join(dir, "demo.mp4");
if (chapterTimes.length) {
  const ms = (s) => Math.round(s * 1000);
  const meta = [";FFMETADATA1", ...chapterTimes.flatMap((c) => ["[CHAPTER]", "TIMEBASE=1/1000", `START=${ms(c.start)}`, `END=${ms(c.end)}`, `title=${c.title.replace(/([=;#\\\n])/g, "\\$1")}`])].join("\n");
  fs.writeFileSync(path.join(work, "chapters.ffmeta"), meta + "\n");
  run("ffmpeg", ["-v", "error", "-y", "-i", body, "-i", path.join(work, "chapters.ffmeta"), "-map_metadata", "1", "-map_chapters", "1", "-c", "copy", "-movflags", "+faststart", out]);
  const ts = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}`;
  fs.writeFileSync(path.join(dir, "chapters.txt"), chapterTimes.map((c) => `${ts(c.start)} ${c.title}`).join("\n") + "\n");
} else {
  fs.copyFileSync(body, out);
}
if (wantGif) {
  run("ffmpeg", ["-v", "error", "-y", "-i", out, "-vf", "fps=10,scale=800:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4", path.join(dir, "demo.gif")]);
}
console.error(`完成: ${out}（${total.toFixed(1)} 秒${chapterTimes.length ? `、${chapterTimes.length} 章` : ""}）`);
