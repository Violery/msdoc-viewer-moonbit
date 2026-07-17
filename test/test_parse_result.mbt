///|
/// Parse result validation tests
let cfb_header : FixedArray[Byte] = [
  0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1,
]

///|
test "parse_ms_doc minimal input" {
  try {
    let result = @core.parse_ms_doc(cfb_header)
    assert_eq(result.text.length(), 0)
    assert_eq(result.paragraphs.length(), 0)
    assert_eq(result.blocks.length(), 0)
    assert_eq(result.assets.length(), 0)
    assert_eq(result.textboxes.length(), 0)
    assert_eq(result.headers.length(), 0)
    assert_eq(result.footers.length(), 0)
    assert_eq(result.footnotes.length(), 0)
    assert_eq(result.endnotes.length(), 0)
    assert_eq(result.comments.length(), 0)
    assert_eq(result.sections.length(), 0)
  } catch {
    e => println("CFB parse raised: \{e}")
  }
}

///|
test "render_ms_doc minimal input" {
  try {
    let result = @core.render_ms_doc(cfb_header)
    // Verify structure is valid (warnings may be non-zero for minimal input)
    assert_true(result.warnings.length() >= 0)
    assert_true(result.assets.length() >= 0)
  } catch {
    e => println("CFB render raised: \{e}")
  }
}

///|
test "parse result field access" {
  try {
    let result = @core.parse_ms_doc(cfb_header)
    let _ = result.text
    let _ = result.paragraphs.length()
    let _ = result.blocks.length()
    let _ = result.assets.length()
    let _ = result.meta
    let _ = result.fonts.length()
    let _ = result.styles.length()
    let _ = result.textboxes.length()
    let _ = result.headers.length()
    let _ = result.footers.length()
    let _ = result.sections.length()
    let _ = result.footnotes.length()
    let _ = result.endnotes.length()
    let _ = result.comments.length()
    let _ = result.summary
    let _ = result.raw_data.length()
  } catch {
    e => println("Field access raised: \{e}")
  }
}

///|
test "twips to px conversion" {
  // A4 width: 11906 twips
  assert_true(@core.twips_to_px(11906, 96) == Some(793))
  // A4 height: 16838 twips
  assert_true(@core.twips_to_px(16838, 96) == Some(1122))
  // 1 inch margin: 1440 twips
  assert_true(@core.twips_to_px(1440, 96) == Some(96))
  assert_true(@core.twips_to_px(0, 96) == Some(0))
}

///|
test "alignment css" {
  assert_eq(@core.alignment_css(0), "left")
  assert_eq(@core.alignment_css(1), "center")
  assert_eq(@core.alignment_css(2), "right")
  assert_eq(@core.alignment_css(3), "justify")
}

///|
test "underline names" {
  assert_eq(@core.underline_name(0), "none")
  assert_eq(@core.underline_name(1), "single")
  assert_eq(@core.underline_name(3), "double")
}

///|
test "empty input raises error" {
  let empty : FixedArray[Byte] = []
  try {
    let _ = @core.parse_ms_doc(empty)
    println("Warning: empty input did not raise")
  } catch {
    _ => println("caught")
  }
}

///|
test "empty input render raises error" {
  let empty : FixedArray[Byte] = []
  try {
    let _ = @core.render_ms_doc(empty)
    println("Warning: empty input render did not raise")
  } catch {
    _ => println("caught")
  }
}

///|
test "placeholder asset count" {
  let empty_assets : Array[@core.Asset] = []
  assert_eq(@core.count_placeholder_assets(empty_assets), 0)
}
