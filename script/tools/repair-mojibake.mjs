// 按字符级差异修复被有损编码破坏的文本文件（U+FFFD 替换字符）。
//
// 用法：
//   git show <干净版本>:README.md > clean.md
//   node script/tools/repair-mojibake.mjs <待修文件> <干净参照> [--apply]
//
// 不加 --apply 只打印建议（逐行 - 旧 / + 新），加 --apply 才写回。
// 合并规则：只替换含 U+FFFD 的片段为参照版本对应片段，其余内容保持待修文件原样，
// 因此参照版本之后产生的真实内容更新（数字、尺寸等）不会被回退。
// 参照版本中找不到对应行时跳过，需手工处理。
import { readFileSync, writeFileSync } from "node:fs";

const [, , curPath, cleanPath, mode] = process.argv;
const apply = mode === "--apply";

let curRaw = readFileSync(curPath, "utf8");
const hasBom = curRaw.charCodeAt(0) === 0xfeff;
if (hasBom) curRaw = curRaw.slice(1);
const eol = curRaw.includes("\r\n") ? "\r\n" : "\n";
const cur = curRaw.split(/\r?\n/);
const clean = readFileSync(cleanPath, "utf8").replace(/^\uFEFF/, "").split(/\r?\n/);

const key = (s) => s.replace(/[^A-Za-z0-9]/g, "").toLowerCase();

// 字符级 LCS，用于对齐两条相似的行
function lcsChars(a, b) {
  const m = a.length, n = b.length;
  const dp = new Uint16Array((m + 1) * (n + 1));
  for (let i = m - 1; i >= 0; i--) {
    for (let j = n - 1; j >= 0; j--) {
      dp[i * (n + 1) + j] =
        a[i] === b[j]
          ? dp[(i + 1) * (n + 1) + j + 1] + 1
          : Math.max(dp[(i + 1) * (n + 1) + j], dp[i * (n + 1) + j + 1]);
    }
  }
  const pairs = [];
  let i = 0, j = 0;
  while (i < m && j < n) {
    if (a[i] === b[j]) { pairs.push([i, j]); i++; j++; }
    else if (dp[(i + 1) * (n + 1) + j] >= dp[i * (n + 1) + j + 1]) i++;
    else j++;
  }
  return pairs;
}

// 保留 a 的内容，仅把含 U+FFFD 的片段替换为 b 的对应片段
function merge(a, b) {
  const pairs = lcsChars(a, b);
  let out = "", ai = 0, bi = 0;
  for (const [i, j] of pairs) {
    const aGap = a.slice(ai, i), bGap = b.slice(bi, j);
    out += aGap.includes("\uFFFD") ? bGap : aGap;
    out += a[i];
    ai = i + 1; bi = j + 1;
  }
  const aTail = a.slice(ai), bTail = b.slice(bi);
  out += aTail.includes("\uFFFD") ? bTail : aTail;
  return out;
}

const byKey = new Map();
clean.forEach((line, idx) => {
  const k = key(line);
  if (!k) return;
  if (!byKey.has(k)) byKey.set(k, []);
  byKey.get(k).push(idx);
});

let fixed = 0, skipped = 0;
const out = cur.slice();
for (let i = 0; i < cur.length; i++) {
  if (!cur[i].includes("\uFFFD")) continue;
  const cands = byKey.get(key(cur[i])) || [];
  if (cands.length === 0) { skipped++; console.log(`L${i + 1} 无匹配`); continue; }
  // 多个候选时取长度最接近的
  cands.sort((x, y) => Math.abs(clean[x].length - cur[i].length) - Math.abs(clean[y].length - cur[i].length));
  const merged = merge(cur[i], clean[cands[0]]);
  if (merged.includes("\uFFFD")) { skipped++; console.log(`L${i + 1} 合并后仍有损坏`); continue; }
  out[i] = merged;
  fixed++;
  if (!apply) console.log(`L${i + 1}:\n  - ${cur[i]}\n  + ${merged}`);
}

console.log(`\n修复 ${fixed} 行，跳过 ${skipped} 行`);

if (apply) {
  let text = out.join(eol);
  if (hasBom) text = "\uFEFF" + text;
  writeFileSync(curPath, text, "utf8");
  console.log("已写回");
}
