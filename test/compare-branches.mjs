/**
 * compare-branches.mjs — Master vs Stream 分支性能对比测试
 *
 * 用法:
 *   node test/compare-branches.mjs
 *
 * 测试内容:
 *   1. Master 分支: Worker 解析 + 渲染
 *   2. Stream 分支: 流式解析 + 渲染
 *   3. 对比两者性能差异
 */

import { readFileSync, readdirSync, statSync } from 'fs';
import { join, basename } from 'path';
import { execSync } from 'child_process';

// 测试文件目录
const FIXTURES_DIR = join(import.meta.dirname, 'confidential', 'fixtures');

// 获取所有 .doc 测试文件
function getTestFiles() {
  const files = readdirSync(FIXTURES_DIR)
    .filter(f => f.endsWith('.doc'))
    .map(f => {
      const path = join(FIXTURES_DIR, f);
      const stat = statSync(path);
      return { name: f, path, size: stat.size };
    })
    .sort((a, b) => a.size - b.size);
  return files;
}

// 性能统计
function calcStats(times) {
  const sorted = [...times].sort((a, b) => a - b);
  const avg = times.reduce((a, b) => a + b, 0) / times.length;
  const min = sorted[0];
  const max = sorted[sorted.length - 1];
  const median = sorted[Math.floor(sorted.length / 2)];
  const p95 = sorted[Math.floor(sorted.length * 0.95)];
  return { avg, min, max, median, p95 };
}

// 格式化时间
function fmtTime(ms) {
  if (ms < 1) return `${(ms * 1000).toFixed(0)}μs`;
  if (ms < 1000) return `${ms.toFixed(1)}ms`;
  return `${(ms / 1000).toFixed(2)}s`;
}

// 格式化大小
function fmtSize(bytes) {
  if (bytes < 1024) return `${bytes}B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)}KB`;
  return `${(bytes / (1024 * 1024)).toFixed(2)}MB`;
}

// 主测试函数
async function runBenchmark(branch, testFiles) {
  console.log(`\n${'='.repeat(60)}`);
  console.log(`  分支: ${branch}`);
  console.log(`${'='.repeat(60)}\n`);

  // 动态导入当前分支的构建产物
  let parse_ms_doc, render_parsed, count_placeholder_assets, extract_image_with_fallback;
  
  try {
    const module = await import(`../_build/js/release/build/core/core.js`);
    parse_ms_doc = module.parse_ms_doc;
    render_parsed = module.render_parsed;
    count_placeholder_assets = module.count_placeholder_assets;
    extract_image_with_fallback = module.extract_image_with_fallback;
  } catch (err) {
    console.error(`无法加载 ${branch} 分支的构建产物:`, err.message);
    console.log('请确保已运行: moon build --target js --release');
    return null;
  }

  function unwrap(val) {
    return val && val._0 !== undefined ? val._0 : val;
  }

  const results = [];

  for (const file of testFiles) {
    console.log(`测试: ${file.name} (${fmtSize(file.size)})`);
    
    const data = new Uint8Array(readFileSync(file.path));
    
    // Warmup
    try {
      unwrap(parse_ms_doc(data));
    } catch (e) {
      console.log(`  ⚠️  解析失败: ${e.message}`);
      results.push({ file: file.name, size: file.size, error: e.message });
      continue;
    }

    // Benchmark: Parse only (5 iterations)
    const parseTimes = [];
    let parsedResult;
    for (let i = 0; i < 5; i++) {
      const t0 = performance.now();
      parsedResult = unwrap(parse_ms_doc(data));
      const elapsed = performance.now() - t0;
      parseTimes.push(elapsed);
    }

    // Benchmark: Render (5 iterations)
    const renderTimes = [];
    for (let i = 0; i < 5; i++) {
      const t0 = performance.now();
      unwrap(render_parsed(parsedResult));
      const elapsed = performance.now() - t0;
      renderTimes.push(elapsed);
    }

    // Benchmark: Image extraction (if available)
    let imageTimes = [];
    if (parsedResult.assets && parsedResult.assets.length > 0) {
      const placeholderCount = count_placeholder_assets(parsedResult.assets);
      if (placeholderCount > 0) {
        // Extract first image as sample
        for (let i = 0; i < 3; i++) {
          const t0 = performance.now();
          try {
            unwrap(extract_image_with_fallback(parsedResult, 0));
          } catch (e) {
            // Ignore extraction errors
          }
          const elapsed = performance.now() - t0;
          imageTimes.push(elapsed);
        }
      }
    }

    const parseStats = calcStats(parseTimes);
    const renderStats = calcStats(renderTimes);
    const imageStats = imageTimes.length > 0 ? calcStats(imageTimes) : null;

    console.log(`  解析: ${fmtTime(parseStats.avg)} (avg), ${fmtTime(parseStats.min)}-${fmtTime(parseStats.max)}`);
    console.log(`  渲染: ${fmtTime(renderStats.avg)} (avg), ${fmtTime(renderStats.min)}-${fmtTime(renderStats.max)}`);
    if (imageStats) {
      console.log(`  图片: ${fmtTime(imageStats.avg)} (avg), ${parsedResult.assets.length} assets`);
    }
    console.log(`  文本: ${parsedResult.text?.length?.toLocaleString() || 0} chars, ${parsedResult.paragraphs?.length || 0} paragraphs`);
    console.log('');

    results.push({
      file: file.name,
      size: file.size,
      parse: parseStats,
      render: renderStats,
      image: imageStats,
      textLength: parsedResult.text?.length || 0,
      paragraphCount: parsedResult.paragraphs?.length || 0,
      assetCount: parsedResult.assets?.length || 0,
    });
  }

  return results;
}

// 对比结果
function compareResults(masterResults, streamResults) {
  console.log(`\n${'='.repeat(60)}`);
  console.log('  综合对比: Master vs Stream');
  console.log(`${'='.repeat(60)}\n`);

  console.log('文件大小 | Master 解析 | Stream 解析 | 差异 | Master 渲染 | Stream 渲染 | 差异');
  console.log('-'.repeat(100));

  for (let i = 0; i < masterResults.length; i++) {
    const m = masterResults[i];
    const s = streamResults.find(r => r.file === m.file);
    if (!s || s.error) continue;

    const parseDiff = ((s.parse.avg - m.parse.avg) / m.parse.avg * 100).toFixed(1);
    const renderDiff = ((s.render.avg - m.render.avg) / m.render.avg * 100).toFixed(1);
    const parseIcon = parseDiff < -5 ? '🟢' : parseDiff > 5 ? '🔴' : '🟡';
    const renderIcon = renderDiff < -5 ? '🟢' : renderDiff > 5 ? '🔴' : '🟡';

    console.log(
      `${fmtSize(m.size).padStart(8)} | ` +
      `${fmtTime(m.parse.avg).padStart(10)} | ` +
      `${fmtTime(s.parse.avg).padStart(10)} | ` +
      `${parseIcon} ${parseDiff > 0 ? '+' : ''}${parseDiff}%`.padStart(8) + ' | ' +
      `${fmtTime(m.render.avg).padStart(10)} | ` +
      `${fmtTime(s.render.avg).padStart(10)} | ` +
      `${renderIcon} ${renderDiff > 0 ? '+' : ''}${renderDiff}%`.padStart(8)
    );
  }

  // 汇总统计
  const validMaster = masterResults.filter(r => !r.error);
  const validStream = streamResults.filter(r => !r.error);

  if (validMaster.length > 0 && validStream.length > 0) {
    const avgParseMaster = validMaster.reduce((s, r) => s + r.parse.avg, 0) / validMaster.length;
    const avgParseStream = validStream.reduce((s, r) => s + r.parse.avg, 0) / validStream.length;
    const avgRenderMaster = validMaster.reduce((s, r) => s + r.render.avg, 0) / validMaster.length;
    const avgRenderStream = validStream.reduce((s, r) => s + r.render.avg, 0) / validStream.length;

    console.log('\n=== 汇总 ===');
    console.log(`平均解析时间: Master ${fmtTime(avgParseMaster)} vs Stream ${fmtTime(avgParseStream)}`);
    console.log(`平均渲染时间: Master ${fmtTime(avgRenderMaster)} vs Stream ${fmtTime(avgRenderStream)}`);
    console.log(`解析性能差异: ${((avgParseStream - avgParseMaster) / avgParseMaster * 100).toFixed(1)}%`);
    console.log(`渲染性能差异: ${((avgRenderStream - avgRenderMaster) / avgRenderMaster * 100).toFixed(1)}%`);
  }
}

// 主流程
async function main() {
  console.log('MS-DOC Viewer 性能对比测试');
  console.log('Master (Worker) vs Stream (Streaming)\n');

  const testFiles = getTestFiles();
  console.log(`找到 ${testFiles.length} 个测试文件:`);
  testFiles.forEach(f => console.log(`  - ${f.name} (${fmtSize(f.size)})`));

  // 测试 Master 分支
  console.log('\n>>> 切换到 Master 分支...');
  execSync('git checkout master', { stdio: 'inherit' });
  console.log('>>> 构建 Master 分支...');
  execSync('moon build --target js --release', { stdio: 'inherit', timeout: 300000 });
  
  const masterResults = await runBenchmark('master', testFiles);

  // 测试 Stream 分支
  console.log('\n>>> 切换到 Stream 分支...');
  execSync('git checkout feature/streaming-parse-render', { stdio: 'inherit' });
  console.log('>>> 构建 Stream 分支...');
  execSync('moon build --target js --release', { stdio: 'inherit', timeout: 300000 });
  
  const streamResults = await runBenchmark('stream', testFiles);

  // 对比结果
  if (masterResults && streamResults) {
    compareResults(masterResults, streamResults);
  }

  // 切换回 master
  console.log('\n>>> 切换回 Master 分支...');
  execSync('git checkout master', { stdio: 'inherit' });

  console.log('\n✅ 测试完成');
}

main().catch(err => {
  console.error('测试失败:', err);
  process.exit(1);
});
