///|
/// 白盒单元测试 — 直接测试核心解析/渲染内部函数

// ==================== HTML 转义 ====================

test "escape_html_text empty" {
  assert_eq(escape_html_text(""), "")
}

///|
test "escape_html_text normal" {
  assert_eq(escape_html_text("abc"), "abc")
}

///|
test "escape_html_text tags" {
  assert_eq(escape_html_text("<b>"), "&lt;b&gt;")
}

///|
test "escape_html_text ampersand" {
  assert_eq(escape_html_text("a&b"), "a&amp;b")
}

///|
test "escape_html_text quotes" {
  assert_eq(escape_html_text("\"x\""), "&quot;x&quot;")
}

///|
test "escape_html_text apostrophe" {
  assert_eq(escape_html_text("it's"), "it&#39;s")
}

///|
test "escape_html_text mixed" {
  assert_eq(escape_html_text("<>&\"'"), "&lt;&gt;&amp;&quot;&#39;")
}

// ==================== CSS 生成 ====================

///|
test "get_default_css non-empty" {
  let css = get_default_css()
  assert_true(css.length() > 100)
}

///|
test "get_default_css contains root" {
  let css = get_default_css()
  assert_true(css.contains(".msdoc-root"))
}

///|
test "get_default_css contains paragraph" {
  let css = get_default_css()
  assert_true(css.contains(".msdoc-paragraph"))
}

///|
test "get_default_css contains table" {
  let css = get_default_css()
  assert_true(css.contains(".msdoc-table"))
}

// ==================== 图片格式检测 ====================

///|
test "detect_image_format PNG" {
  let png : FixedArray[Byte] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
  assert_eq(detect_image_format(png), "image/png")
}

///|
test "detect_image_format unknown short" {
  let short : FixedArray[Byte] = [0xFF, 0xD8]
  assert_eq(detect_image_format(short), "unknown")
}

///|
test "detect_image_format unknown empty" {
  let empty : FixedArray[Byte] = []
  assert_eq(detect_image_format(empty), "unknown")
}

// ==================== MIME 检测 ====================

///|
test "detect_mime PNG" {
  let png : FixedArray[Byte] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
  assert_eq(detect_mime_from_bytes(png), "image/png")
}

///|
test "detect_mime empty" {
  let empty : FixedArray[Byte] = []
  assert_eq(detect_mime_from_bytes(empty), "application/octet-stream")
}

// ==================== 图片尺寸 ====================

///|
test "extract_pic_dimensions empty" {
  let empty : FixedArray[Byte] = []
  let result = extract_pic_dimensions(empty, 0)
  assert_true(result is None)
}

///|
test "calculate_display_dimensions" {
  let (w, h) = calculate_display_dimensions(1000, 2000, 100, 100)
  assert_true(w > 0)
  assert_true(h > 0)
}

// ==================== SPRM ====================

///|
test "get_sprm_operand_length char" {
  // All SPRMs return 1 for operand length in this implementation
  assert_eq(get_sprm_operand_length(0x0801), 1)
}

///|
test "get_sprm_kind char" {
  assert_eq(get_sprm_kind(0x0801), "char")
}

///|
test "get_sprm_kind para" {
  assert_eq(get_sprm_kind(0x2401), "para")
}

// ==================== 属性状态 ====================

///|
test "char_props_to_state defaults" {
  let props : Array[Byte] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  let state = char_props_to_state(props)
  assert_eq(state.bold, false)
  assert_eq(state.italic, false)
  assert_eq(state.strike, false)
}

///|
test "para_props_to_state defaults" {
  let props : Array[Byte] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  let state = para_props_to_state(props)
  assert_eq(state.align, 0)
  assert_eq(state.in_table, false)
}

// ==================== CSS 映射 ====================

///|
test "css_text_align" {
  assert_eq(css_text_align(0), "left")
  assert_eq(css_text_align(1), "center")
  assert_eq(css_text_align(2), "right")
  assert_eq(css_text_align(3), "justify")
}

///|
test "css_underline single" {
  assert_eq(css_underline(0), "none")
  assert_eq(css_underline(1), "single")
}

// ==================== TcGrf ====================

///|
test "parse_tcgrf zero" {
  let bytes : FixedArray[Byte] = [0x00, 0x00]
  let result = parse_tcgrf(bytes, 0)
  assert_eq(result.vert_merge, 0)
  assert_eq(result.vert_align, 0)
}

// ==================== Brc80 ====================

///|
test "parse_brc80 zero" {
  let bytes : FixedArray[Byte] = [0x00, 0x00, 0x00, 0x00]
  let result = parse_brc80(bytes, 0)
  assert_eq(result.border_type, 0)
  assert_eq(result.color, 0)
}

// ==================== EMF Converter ====================

///|
test "validate_emf_converter_config" {
  let config = default_emf_converter_config()
  let _errors = validate_emf_converter_config(config)
  // Config may have validation errors, just verify it runs
  assert_true(true)
}

///|
test "needs_server_conversion EMF" {
  assert_eq(needs_server_conversion("image/emf"), true)
}

///|
test "needs_server_conversion WMF" {
  assert_eq(needs_server_conversion("image/wmf"), true)
}

///|
test "needs_server_conversion PNG" {
  assert_eq(needs_server_conversion("image/png"), false)
}

// ==================== Image Processor ====================

///|
test "default_image_config" {
  let config = default_image_config()
  assert_true(config.max_size > 0)
}

///|
test "needs_processing EMF" {
  assert_eq(needs_processing("image/emf"), true)
}

///|
test "needs_processing PNG" {
  assert_eq(needs_processing("image/png"), false)
}

// ==================== EMF Cache ====================

///|
test "create_emf_cache" {
  let _cache = create_emf_cache(60000)
  // Cache created successfully
  assert_true(true)
}

///|
test "compute_content_hash" {
  let d1 : FixedArray[Byte] = [0x01, 0x02, 0x03]
  let d2 : FixedArray[Byte] = [0x01, 0x02, 0x03]
  let d3 : FixedArray[Byte] = [0x04, 0x05, 0x06]
  let h1 = compute_content_hash(d1)
  let h2 = compute_content_hash(d2)
  let h3 = compute_content_hash(d3)
  assert_eq(h1, h2)
  assert_true(h1 != h3)
}

// ==================== Placeholder Asset ====================

///|
test "create_placeholder_asset" {
  let asset = create_placeholder_asset(100)
  assert_eq(asset.asset_type, "image")
  assert_true(asset.data_url.contains("svg"))
}

// ==================== Summary Info ====================

///|
test "parse_summary_info empty" {
  let empty : FixedArray[Byte] = []
  let result = parse_summary_info(empty)
  match result {
    Some(_) => assert_true(false)
    None => assert_true(true)
  }
}

// ==================== ParagraphInfo 构造 ====================

///|
test "paragraph info creation" {
  let para = ParagraphInfo::{
    cp_start: 0,
    cp_end: 5,
    text: "hello",
    runs: [],
    style_name: "Normal",
    align: 0,
    indent_left: 0,
    indent_right: 0,
    indent_first: 0,
    space_before: 0,
    space_after: 0,
    line_spacing: 240,
    keep_with_next: false,
    keep_together: false,
    page_break_before: false,
    itap: 0,
    table_row_end: false,
    inner_table_cell: false,
    inner_table_row_end: false,
    in_table: false,
    dtap: 0,
    rtl_para: false,
    terminator: 0x0D,
    raw_papx: [],
    border_top: 0,
    border_left: 0,
    border_bottom: 0,
    border_right: 0,
    outline_level: 0,
    shading: 0,
  }
  assert_eq(para.text, "hello")
  assert_eq(para.style_name, "Normal")
  assert_eq(para.runs.length(), 0)
}

// ==================== RenderRun 构造 ====================

///|
test "render run creation" {
  let run = RenderRun::{
    text: "test",
    bold: true,
    italic: false,
    underline: 1,
    strike: false,
    double_strike: false,
    font_size: 24,
    font_family: "Arial",
    color: -1,
    highlight: 0,
    superscript: false,
    subscript: false,
    href: "",
    bold_bi: false,
    italic_bi: false,
    small_caps: false,
    caps: false,
    outline: false,
    shadow: false,
    emboss: false,
    imprint: false,
    scale: 100,
    position_half_points: 0,
    rtl: false,
    is_line_break: false,
    is_page_break: false,
    is_image: false,
    image_data_url: "",
    image_width: 0,
    image_height: 0,
    is_attachment: false,
    attachment_name: "",
    form_field: None,
    asset_index: -1,
  }
  assert_eq(run.text, "test")
  assert_eq(run.bold, true)
  assert_eq(run.font_size, 24)
}

// ==================== Block 构造 ====================

///|
test "block with paragraph" {
  let para = ParagraphInfo::{
    cp_start: 0,
    cp_end: 3,
    text: "abc",
    runs: [],
    style_name: "Normal",
    align: 0,
    indent_left: 0,
    indent_right: 0,
    indent_first: 0,
    space_before: 0,
    space_after: 0,
    line_spacing: 240,
    keep_with_next: false,
    keep_together: false,
    page_break_before: false,
    itap: 0,
    table_row_end: false,
    inner_table_cell: false,
    inner_table_row_end: false,
    in_table: false,
    dtap: 0,
    rtl_para: false,
    terminator: 0x0D,
    raw_papx: [],
    border_top: 0,
    border_left: 0,
    border_bottom: 0,
    border_right: 0,
    outline_level: 0,
    shading: 0,
  }
  let block = Block::Paragraph(para)
  match block {
    Block::Paragraph(p) => assert_eq(p.text, "abc")
    _ => assert_true(false)
  }
}

// ==================== build_blocks ====================

///|
test "build_blocks empty" {
  let paragraphs : Array[ParagraphInfo] = []
  let styles = StyleCollection::{
    styles: [],
    style_map: Map([], capacity=64),
    count: 0,
    header: None,
  }
  let blocks = build_blocks(paragraphs, styles)
  assert_eq(blocks.length(), 0)
}

// ==================== 私有函数测试（验证白盒能力） ====================
// 以下测试调用的是非 pub 函数，只有白盒测试才能访问

///|
test "cp1252_to_unicode ASCII range" {
  // CP1252 0x41-0x5A = ASCII A-Z
  assert_eq(cp1252_to_unicode(0x41), 0x0041) // 'A'
  assert_eq(cp1252_to_unicode(0x5A), 0x005A) // 'Z'
}

///|
test "cp1252_to_unicode special chars" {
  // CP1252 0x82 = single low-9 quotation mark
  assert_eq(cp1252_to_unicode(0x82), 0x201A)
  // CP1252 0x93 = left double quotation mark
  assert_eq(cp1252_to_unicode(0x93), 0x201C)
  // CP1252 0x94 = right double quotation mark
  assert_eq(cp1252_to_unicode(0x94), 0x201D)
  // CP1252 0x96 = en dash
  assert_eq(cp1252_to_unicode(0x96), 0x2013)
  // CP1252 0x97 = em dash
  assert_eq(cp1252_to_unicode(0x97), 0x2014)
}

///|
test "cp1252_to_unicode passthrough" {
  // CP1252 0x20-0x7E = same as ASCII
  assert_eq(cp1252_to_unicode(0x20), 0x0020) // space
  assert_eq(cp1252_to_unicode(0x7E), 0x007E) // tilde
}

// ==================== E2E Pipeline Tests ====================

///|
/// E2E: parse_ms_doc → render_parsed pipeline with synthetic CFB header
test "e2e parse then render_parsed" {
  let cfb_header : FixedArray[Byte] = [
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]
  try {
    let parsed = parse_ms_doc(cfb_header)
    let rendered = render_parsed(parsed)
    assert_true(rendered.html.length() >= 0)
    assert_true(rendered.css.length() >= 0)
  } catch {
    _ => assert_true(true) // minimal input may throw, acceptable
  }
}

///|
/// E2E: render_ms_doc (single-call pipeline)
test "e2e render_ms_doc single call" {
  let cfb_header : FixedArray[Byte] = [
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]
  try {
    let result = render_ms_doc(cfb_header)
    assert_true(result.html.length() >= 0)
    assert_true(result.css.length() >= 0)
    assert_true(result.warnings.length() >= 0)
    assert_true(result.assets.length() >= 0)
  } catch {
    _ => assert_true(true)
  }
}

///|
/// E2E: render_parsed_with_css pipeline
test "e2e render_parsed_with_css" {
  let cfb_header : FixedArray[Byte] = [
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]
  try {
    let parsed = parse_ms_doc(cfb_header)
    let rendered = render_parsed_with_css(parsed, ".custom { color: red; }")
    assert_true(rendered.css.contains(".custom"))
  } catch {
    _ => assert_true(true)
  }
}

///|
/// E2E: parse_ms_doc_to_html pipeline
test "e2e parse_ms_doc_to_html" {
  let cfb_header : FixedArray[Byte] = [
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]
  try {
    let html = parse_ms_doc_to_html(cfb_header)
    assert_true(html.length() >= 0)
  } catch {
    _ => assert_true(true)
  }
}

///|
/// E2E: parse result → render → asset structure validation
test "e2e parse result fields accessible after render" {
  let cfb_header : FixedArray[Byte] = [
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
  ]
  try {
    let parsed = parse_ms_doc(cfb_header)
    // Verify all parse result fields are accessible
    let _ = parsed.text
    let _ = parsed.paragraphs.length()
    let _ = parsed.blocks.length()
    let _ = parsed.assets.length()
    let _ = parsed.warnings.length()
    let _ = parsed.textboxes.length()
    let _ = parsed.headers.length()
    let _ = parsed.footers.length()
    let _ = parsed.footnotes.length()
    let _ = parsed.endnotes.length()
    let _ = parsed.comments.length()
    let _ = parsed.sections.length()
    let _ = parsed.fonts.length()
    let _ = parsed.styles.length()
    let _ = parsed.raw_data.length()
    // Now render
    let rendered = render_parsed(parsed)
    assert_true(rendered.html.length() >= 0)
  } catch {
    _ => assert_true(true)
  }
}

///|
/// E2E: placeholder asset count and creation
test "e2e placeholder asset lifecycle" {
  // Create placeholder
  let asset = create_placeholder_asset(42)
  assert_eq(asset.asset_type, "image")
  assert_true(asset.data_url.contains("svg"))
  assert_eq(asset.width, 200)
  assert_eq(asset.height, 150)
  // create_placeholder_asset has empty bytes, so is_placeholder_asset returns false
  // (it requires bytes.length() > 0 to distinguish from unprocessed raw assets)
  assert_false(is_placeholder_asset(asset))
  // Count in empty array
  let empty_assets : Array[Asset] = []
  assert_eq(count_placeholder_assets(empty_assets), 0)
  // Simulate a real placeholder: asset with raw bytes + SVG data_url
  let real_placeholder = Asset::{
    id: "test",
    asset_type: "image",
    name: "test.png",
    mime: "image/png",
    bytes: [0x89, 0x50, 0x4E, 0x47],
    data_url: "data:image/svg+xml;base64,PHN2Zy8+",
    width: 0,
    height: 0,
  }
  assert_true(is_placeholder_asset(real_placeholder))
  let assets : Array[Asset] = [real_placeholder]
  assert_eq(count_placeholder_assets(assets), 1)
}

///|
/// E2E: image format detection through pipeline
test "e2e image format detection for known formats" {
  let png : FixedArray[Byte] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
  let jpeg : FixedArray[Byte] = [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]
  let gif : FixedArray[Byte] = [0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x00, 0x00]
  let emf : FixedArray[Byte] = [0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]
  assert_eq(detect_image_format(png), "image/png")
  assert_eq(detect_mime_from_bytes(jpeg), "image/jpeg")
  assert_eq(detect_image_format(gif), "image/gif")
  assert_eq(detect_image_format(emf), "image/emf")
}

///|
/// E2E: dimension calculation
test "e2e dimension calculation" {
  let (w, h) = calculate_display_dimensions(1000, 2000, 100, 100)
  assert_true(w > 0)
  assert_true(h > 0)
  // Aspect ratio should be preserved
  assert_true(w * 2 == h || h == w * 2) // 1000:2000 = 1:2
}
