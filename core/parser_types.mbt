///| MS-DOC parser type definitions

///| Extracted from parser.mbt for better organization

///|
/// Form field data (text/checkbox/dropdown)
pub struct FormFieldData {
  field_type : String // "text", "checkbox", "dropdown"
  name : String
  default_value : String // text field default
  checked : Bool // checkbox state
  selected_index : Int32 // dropdown selected item
  items : Array[String] // dropdown items
}

///|
/// Render run (text span with formatting)
pub struct RenderRun {
  text : String
  bold : Bool
  italic : Bool
  underline : Int32
  strike : Bool
  double_strike : Bool
  font_size : Int32
  font_family : String
  color : Int32
  highlight : Int32
  superscript : Bool
  subscript : Bool
  href : String
  bold_bi : Bool
  italic_bi : Bool
  small_caps : Bool
  caps : Bool
  outline : Bool
  shadow : Bool
  emboss : Bool
  imprint : Bool
  scale : Int32
  position_half_points : Int32
  rtl : Bool
  is_line_break : Bool
  is_page_break : Bool
  is_image : Bool
  image_data_url : String
  image_width : Int32
  image_height : Int32
  is_attachment : Bool
  attachment_name : String
  form_field : FormFieldData?
  asset_index : Int32 // index into ParseContext.assets, -1 if not an image/attachment
}

///|
/// Chunk render result with asset indices for concurrent image processing
pub struct ChunkResult {
  html : String
  asset_indices : Array[Int32]
}

///|
/// Paragraph info with formatting
pub struct ParagraphInfo {
  cp_start : Int32
  cp_end : Int32
  text : String
  runs : Array[RenderRun]
  style_name : String
  align : Int32
  indent_left : Int32
  indent_right : Int32
  indent_first : Int32
  space_before : Int32
  space_after : Int32
  line_spacing : Int32
  keep_with_next : Bool
  keep_together : Bool
  page_break_before : Bool
  itap : Int32
  table_row_end : Bool
  inner_table_cell : Bool
  inner_table_row_end : Bool
  in_table : Bool
  dtap : Int32
  rtl_para : Bool
  terminator : Byte
  raw_papx : Array[Byte]
  border_top : Int32
  border_left : Int32
  border_bottom : Int32
  border_right : Int32
  outline_level : Int32
  shading : Int32
}

///|
/// Table cell (parser)
pub struct DocTableCell {
  paragraphs : Array[ParagraphInfo]
  meta : TableCellDef?
  col_index : Int32
  colspan : Int32
  rowspan : Int32
  hidden : Bool
}

///|
/// Table row
pub struct TableRow {
  cells : Array[DocTableCell]
  grid_width_twips : Int32
  row_height : Int32
}

///|
/// Table block
pub struct TableBlock {
  rows : Array[TableRow]
  depth : Int32
  table_state : TableState?
}

///|
/// Block - either a paragraph, a table, or trailing attachments
pub enum Block {
  Paragraph(ParagraphInfo)
  Table(TableBlock)
  Attachments(Array[Asset])
}

///|
/// Parse result
pub struct MsDocParseResult {
  text : String
  paragraphs : Array[ParagraphInfo]
  blocks : Array[Block]
  warnings : Array[String]
  assets : Array[Asset]
  meta : ParseMeta?
  fonts : Array[FontInfo]
  styles : Array[StyleInfo]
  textboxes : Array[TextBox]
  headers : Array[HeaderFooter]
  footers : Array[HeaderFooter]
  sections : Array[SectionProperties]
  footnotes : Array[Footnote]
  endnotes : Array[Footnote]
  summary : SummaryInfo?
  comments : Array[Comment]
  raw_data : FixedArray[Byte]
  image_config : ImageProcessorConfig
  image_cache : Map[Int32, Asset]
  content_dedup_cache : Map[String, Asset]
}

///| Deferred parse result with image extraction context

///|
/// Contains both the parse result and the data needed for async image extraction
pub struct DeferredParseResult {
  result : MsDocParseResult
  data_bytes : FixedArray[Byte]
  image_config : ImageProcessorConfig
  image_cache : Map[Int32, Asset]
}

///| Streaming parse context — holds all parsed data for chunk-based rendering

///|
/// Created by parse_init(), consumed by render_chunk() and render_footer_html()
pub struct ParseContext {
  blocks : Array[Block]
  text : String
  paragraphs : Array[ParagraphInfo]
  textboxes : Array[TextBox]
  headers : Array[HeaderFooter]
  footers : Array[HeaderFooter]
  sections : Array[SectionProperties]
  footnotes : Array[Footnote]
  endnotes : Array[Footnote]
  comments : Array[Comment]
  assets : Array[Asset]
  meta : ParseMeta?
  fonts : Array[FontInfo]
  styles : Array[StyleInfo]
  warnings : Array[String]
  /// Cache for processed image data URLs (asset_index → processed data_url)
  ///| Populated lazily during render_chunk() calls
  image_cache : Map[Int32, String]
  /// Precomputed textbox block indices: block_index → textbox_index (-1 if not a textbox anchor)
  textbox_block_indices : Array[Int32]
}

///|
/// Parse metadata (mirrors JS meta object)
pub struct ParseMeta {
  fib_w_ident : Int32
  fib_n_fib : Int32
  fib_which_tbl_stm : Bool
  fib_complex : Bool
  fib_encrypted : Bool
  ccp_text : Int32
  count_paragraphs : Int32
  count_blocks : Int32
  count_assets : Int32
  count_styles : Int32
  count_fonts : Int32
}

///|
/// Font info for parse result
pub struct FontInfo {
  name : String
  alt_name : String
}

///|
/// Style info for parse result
pub struct StyleInfo {
  istd : Int32
  name : String
  style_type : Int32
  based_on : Int32
  next_style : Int32
}

///|
/// Textbox extracted from textbox subdocument
pub struct TextBox {
  shape_id : Int32
  text : String
  cp_start : Int32
  cp_end : Int32
}

///|
/// Header/Footer content
pub struct HeaderFooter {
  text : String
  story_type : Int32 // 0=even header, 1=odd header, 2=even footer, 3=odd footer, 4=first header, 5=first footer
  section_index : Int32
}

///|
/// Section properties for header/footer control and page layout
pub struct SectionProperties {
  index : Int32
  // Header/Footer control
  has_title_page : Bool // sprmSFTitlePage: first page gets its own header/footer
  header_distance : Int32 // sprmSDyaHdrTop: distance from page top to header (twips, default 720)
  footer_distance : Int32 // sprmSDyaHdrBottom: distance from page bottom to footer (twips, default 720)
  break_type : Int32 // sprmSBkc: section break type (0=continuous, 2=new page)
  // Page layout
  page_width : Int32 // sprmSXaPage: page width in twips (default 12240 = 8.5 inches)
  page_height : Int32 // sprmSYaPage: page height in twips (default 15840 = 11 inches)
  orientation : Int32 // sprmSOrientPage: 0=portrait, 1=landscape
  // Page margins
  margin_top : Int32 // sprmSDyaTop: top margin (twips, default 1440 = 1 inch)
  margin_bottom : Int32 // sprmSDyaBottom: bottom margin (twips, default 1440)
  margin_left : Int32 // sprmSDxaLeft: left margin (twips, default 1800 = 1.25 inches)
  margin_right : Int32 // sprmSDxaRight: right margin (twips, default 1800)
  // Columns
  column_count : Int32 // sprmNBpc: number of columns (default 1)
  column_spacing : Int32 // sprmSClm: space between columns (twips)
}

///|
/// Comment (批注)
pub struct Comment {
  anchor_cp : Int32 // 主文档中锚点 CP 位置
  text : String // 批注文本内容
  author : String // 作者名称
  comment_index : Int32 // 批注序号 (1-based)
  parent_index : Int32 // 父批注索引 (-1 为顶级)
}

///|
/// Footnote/Endnote content
pub struct Footnote {
  text : String
  ref_cp : Int32 // CP position of the reference mark in main document
  note_index : Int32 // 1-based note number
  is_endnote : Bool
}

///|
/// Render result
pub struct RenderResult {
  html : String
  css : String
  warnings : Array[String]
  assets : Array[Asset]
  meta : ParseMeta?
}
