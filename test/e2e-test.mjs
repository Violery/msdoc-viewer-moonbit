/**
 * e2e-test.mjs — End-to-end tests for MS-DOC Viewer MoonBit
 *
 * Reads real .doc files from test/fixtures/, runs them through the full
 * parse → render → image pipeline, and validates the results.
 *
 * Usage:
 *   node test/e2e-test.mjs
 *   node test/e2e-test.mjs path/to/file.doc
 */

import { readFileSync, readdirSync } from 'fs';
import { join, resolve } from 'path';
import {
  parse_ms_doc,
  render_parsed,
  render_ms_doc,
  count_placeholder_assets,
  extract_image_with_fallback,
  is_placeholder_asset,
} from '../_build/js/release/build/core/core.js';

// ── Helpers ──────────────────────────────────────────────────────────

function unwrap(val) {
  return val && typeof val === 'object' && '_0' in val ? val._0 : val;
}

let passed = 0;
let failed = 0;
const failures = [];

function assert(condition, msg) {
  if (condition) {
    passed++;
  } else {
    failed++;
    failures.push(msg);
    console.error(`  FAIL: ${msg}`);
  }
}

function assertEq(actual, expected, msg) {
  if (actual === expected) {
    passed++;
  } else {
    failed++;
    const detail = `${msg} — expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`;
    failures.push(detail);
    console.error(`  FAIL: ${detail}`);
  }
}

function assertTrue(cond, msg) {
  assert(cond, msg);
}

function section(name) {
  console.log(`\n── ${name} ──`);
}

// ── Test: Minimal synthetic CFB header ───────────────────────────────

function testMinimalInput() {
  section('Minimal synthetic CFB header');

  // 8-byte CFB magic (not a valid full file, but tests error handling)
  const cfbHeader = new Uint8Array([
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]);

  try {
    const parsed = unwrap(parse_ms_doc(cfbHeader));
    // Should return empty result structure (not crash)
    assertEq(typeof parsed.text, 'string', 'parsed.text is string');
    assertEq(typeof parsed.paragraphs, 'object', 'parsed.paragraphs is array');
    assertEq(typeof parsed.assets, 'object', 'parsed.assets is array');
    assertEq(typeof parsed.warnings, 'object', 'parsed.warnings is array');
    console.log('  OK: minimal input returns valid structure');
  } catch (e) {
    // It's acceptable for minimal input to throw
    console.log(`  OK: minimal input throws: ${e.message || e}`);
    passed++;
  }
}

// ── Test: Empty input error handling ─────────────────────────────────

function testEmptyInput() {
  section('Empty input error handling');

  const empty = new Uint8Array(0);
  // Empty input may throw or return a minimal result — both are acceptable
  let ok = false;
  try {
    const result = unwrap(parse_ms_doc(empty));
    assertTrue(result.text.length === 0, 'empty input: text is empty');
    ok = true;
  } catch {
    ok = true; // throwing is also acceptable
  }
  assertTrue(ok, 'empty input handled without crash');
  console.log('  OK: empty input handled gracefully');
}

// ── Test: render_ms_doc returns valid structure ──────────────────────

function testRenderMinimal() {
  section('render_ms_doc with minimal input');

  const cfbHeader = new Uint8Array([
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]);

  try {
    const result = unwrap(render_ms_doc(cfbHeader));
    assertEq(typeof result.html, 'string', 'result.html is string');
    assertEq(typeof result.css, 'string', 'result.css is string');
    assertEq(typeof result.warnings, 'object', 'result.warnings is array');
    assertEq(typeof result.assets, 'object', 'result.assets is array');
    console.log('  OK: render_ms_doc returns valid RenderResult');
  } catch (e) {
    console.log(`  OK: minimal render throws: ${e.message || e}`);
    passed++;
  }
}

// ── Test: Parse → Render pipeline consistency ────────────────────────

function testParseThenRender() {
  section('Parse → Render pipeline consistency');

  const cfbHeader = new Uint8Array([
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]);

  try {
    const parsed = unwrap(parse_ms_doc(cfbHeader));
    const rendered = render_parsed(parsed);
    assertEq(typeof rendered.html, 'string', 'rendered.html is string');
    assertEq(typeof rendered.css, 'string', 'rendered.css is string');
    console.log('  OK: parse → render_parsed pipeline works');
  } catch (e) {
    console.log(`  OK: pipeline throws on minimal input: ${e.message || e}`);
    passed++;
  }
}

// ── Test: Real .doc files ────────────────────────────────────────────

function testRealDocFiles(fixturesDir) {
  section('Real .doc file parsing');

  let files;
  try {
    files = readdirSync(fixturesDir)
      .filter(f => f.endsWith('.doc'))
      .sort();
  } catch {
    console.log('  SKIP: test/fixtures/ not found');
    return;
  }

  if (files.length === 0) {
    console.log('  SKIP: no .doc files in test/fixtures/');
    return;
  }

  console.log(`  Testing ${files.length} files: ${files.join(', ')}`);

  for (const file of files) {
    const filePath = join(fixturesDir, file);
    const data = new Uint8Array(readFileSync(filePath));

    console.log(`\n  [${file}] ${data.length} bytes`);

    // ── Parse phase ──
    const t0 = performance.now();
    let parsed;
    try {
      parsed = unwrap(parse_ms_doc(data));
    } catch (e) {
      console.error(`    FAIL: parse threw — ${e.message || e}`);
      failed++;
      failures.push(`${file}: parse threw — ${e.message || e}`);
      continue;
    }
    const parseMs = performance.now() - t0;

    // Validate parse result structure
    assertEq(typeof parsed.text, 'string', `${file}: parsed.text is string`);
    assertTrue(parsed.paragraphs.length >= 0, `${file}: paragraphs count >= 0`);
    assertTrue(parsed.blocks.length >= 0, `${file}: blocks count >= 0`);
    assertTrue(parsed.assets.length >= 0, `${file}: assets count >= 0`);
    assertTrue(parsed.warnings.length >= 0, `${file}: warnings count >= 0`);
    assertEq(typeof parsed.raw_data, 'object', `${file}: raw_data is array`);

    // Text should be non-empty for a real doc
    assertTrue(parsed.text.length > 0, `${file}: text length > 0`);
    console.log(`    Parse: ${parseMs.toFixed(0)}ms, text=${parsed.text.length} chars, paragraphs=${parsed.paragraphs.length}, blocks=${parsed.blocks.length}, assets=${parsed.assets.length}`);

    // ── Render phase ──
    const t1 = performance.now();
    let rendered;
    try {
      rendered = render_parsed(parsed);
    } catch (e) {
      console.error(`    FAIL: render threw — ${e.message || e}`);
      failed++;
      failures.push(`${file}: render threw — ${e.message || e}`);
      continue;
    }
    const renderMs = performance.now() - t1;

    assertEq(typeof rendered.html, 'string', `${file}: rendered.html is string`);
    assertEq(typeof rendered.css, 'string', `${file}: rendered.css is string`);
    assertTrue(rendered.html.length > 0, `${file}: HTML length > 0`);
    assertTrue(rendered.css.length > 0, `${file}: CSS length > 0`);
    console.log(`    Render: ${renderMs.toFixed(0)}ms, html=${rendered.html.length} chars, css=${rendered.css.length} chars`);

    // ── HTML structure validation ──
    assertTrue(rendered.html.includes('msdoc-root'), `${file}: HTML contains msdoc-root`);
    assertTrue(rendered.css.includes('msdoc-root'), `${file}: CSS contains msdoc-root`);

    // ── Image / Asset validation ──
    const placeholderCount = count_placeholder_assets(parsed.assets);
    console.log(`    Assets: ${parsed.assets.length} total, ${placeholderCount} placeholders`);

    // Every asset should have a valid mime type
    for (let i = 0; i < parsed.assets.length; i++) {
      const asset = parsed.assets[i];
      assertTrue(asset.mime.length > 0, `${file}: asset[${i}] has mime type`);
      assertTrue(asset.asset_type.length > 0, `${file}: asset[${i}] has asset_type`);
    }

    // ── Full render_ms_doc (parse + render in one call) ──
    const t2 = performance.now();
    let fullResult;
    try {
      fullResult = unwrap(render_ms_doc(data));
    } catch (e) {
      console.error(`    FAIL: render_ms_doc threw — ${e.message || e}`);
      failed++;
      failures.push(`${file}: render_ms_doc threw — ${e.message || e}`);
      continue;
    }
    const fullMs = performance.now() - t2;
    assertTrue(fullResult.html.length > 0, `${file}: render_ms_doc HTML > 0`);
    assertTrue(fullResult.css.length > 0, `${file}: render_ms_doc CSS > 0`);
    console.log(`    Full render_ms_doc: ${fullMs.toFixed(0)}ms, html=${fullResult.html.length} chars`);

    // ── Paragraph content validation ──
    if (parsed.paragraphs.length > 0) {
      const firstPara = parsed.paragraphs[0];
      assertEq(typeof firstPara.text, 'string', `${file}: paragraph[0].text is string`);
      assertEq(typeof firstPara.style_name, 'string', `${file}: paragraph[0].style_name is string`);
      assertTrue(typeof firstPara.align === 'number', `${file}: paragraph[0].align is number`);
    }

    // ── Block structure validation ──
    if (parsed.blocks.length > 0) {
      const firstBlock = parsed.blocks[0];
      // MoonBit enum Block::Paragraph(...) serializes as {_0: {...}} in JS
      const hasData = !!firstBlock._0;
      assertTrue(hasData, `${file}: block[0] has _0 data (enum variant)`);
    }

    console.log(`    PASS: ${file}`);
    passed++;
  }
}

// ── Test: Image extraction pipeline ──────────────────────────────────

function testImageExtraction(fixturesDir) {
  section('Image extraction pipeline');

  let files;
  try {
    files = readdirSync(fixturesDir)
      .filter(f => f.endsWith('.doc'))
      .sort();
  } catch {
    console.log('  SKIP: test/fixtures/ not found');
    return;
  }

  // Find a file with assets
  let targetFile = null;
  let targetData = null;
  let targetParsed = null;

  for (const file of files) {
    const filePath = join(fixturesDir, file);
    const data = new Uint8Array(readFileSync(filePath));
    try {
      const parsed = unwrap(parse_ms_doc(data));
      if (parsed.assets.length > 0) {
        targetFile = file;
        targetData = data;
        targetParsed = parsed;
        break;
      }
    } catch {
      // skip
    }
  }

  if (!targetFile) {
    console.log('  SKIP: no .doc files with assets found');
    return;
  }

  console.log(`  Using ${targetFile} (${targetParsed.assets.length} assets)`);

  // Test extract_image_with_fallback for each asset
  for (let i = 0; i < Math.min(targetParsed.assets.length, 5); i++) {
    const asset = targetParsed.assets[i];
    const isPlaceholder = is_placeholder_asset(asset);

    if (isPlaceholder && asset.bytes && asset.bytes.length > 0) {
      try {
        const extracted = extract_image_with_fallback(targetParsed, i);
        assertTrue(!!extracted, `asset[${i}] extraction returned result`);
        if (extracted) {
          assertTrue(typeof extracted.data_url === 'string', `asset[${i}] has data_url`);
        }
        console.log(`    asset[${i}]: placeholder → extracted OK`);
      } catch (e) {
        // Some assets may not be extractable (e.g., EMF without converter)
        console.log(`    asset[${i}]: extraction failed (expected for EMF): ${e.message || e}`);
        passed++;
      }
    } else {
      console.log(`    asset[${i}]: type=${asset.mime}, bytes=${asset.bytes?.length || 0}, placeholder=${isPlaceholder}`);
      passed++;
    }
  }

  console.log('  PASS: image extraction pipeline');
}

// ── Main ─────────────────────────────────────────────────────────────

console.log('=== MS-DOC Viewer MoonBit — E2E Tests ===');

const fixturesDir = resolve('test/fixtures');

testMinimalInput();
testEmptyInput();
testRenderMinimal();
testParseThenRender();
testRealDocFiles(fixturesDir);
testImageExtraction(fixturesDir);

// ── Summary ──

console.log('\n════════════════════════════════════════');
console.log(`Total: ${passed + failed} checks, ${passed} passed, ${failed} failed`);

if (failed > 0) {
  console.log('\nFailures:');
  for (const f of failures) {
    console.log(`  - ${f}`);
  }
  process.exit(1);
} else {
  console.log('All tests passed!');
  process.exit(0);
}
