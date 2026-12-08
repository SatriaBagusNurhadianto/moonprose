///|
/// Half-open UTF-16 offsets into the original input, not the rendered Markdown.
pub(all) struct ProseRange {
  start : Int32
  end : Int32
}

///|
/// Returns conservative top-level prose ranges. Uncertain syntax stays read-only.
pub fn prose_ranges(source : String) -> Array[ProseRange] {
  let ranges : Array[ProseRange] = []
  let parsed = @markdown.parse(source, wikilinks=true).document
  if (source.has_prefix("---") || source.has_prefix("\u{FEFF}---")) &&
    parsed.frontmatter is None {
    return ranges
  }
  for block in parsed.children {
    let (children, block_span) = match block {
      @markdown.Paragraph(children~, span~, ..) => (children, span)
      _ => continue
    }
    if block_span.from < 0 ||
      block_span.to > source.length() ||
      block_span.from >= block_span.to {
      continue
    }
    let raw = source[block_span.from:block_span.to]
      .trim_end(chars="\r\n")
      .to_owned()
    if raw.has_prefix(" ") ||
      raw.has_prefix("\t") ||
      raw.contains("\n") ||
      raw.contains("\r") {
      continue
    }
    // Inline math and raw HTML are not reliably represented as protected
    // container nodes by every Markdown dialect. Defer the whole block.
    if raw.contains("$") || raw.contains("<") || raw.contains("\\") {
      continue
    }
    for child in children {
      match child {
        @markdown.Text(content~, span~) =>
          if span.from >= 0 &&
            span.to <= raw.length() &&
            span.from < span.to &&
            raw[span.from:span.to].to_owned() == content &&
            !content.contains("://") &&
            !content.contains("www.") &&
            !content.contains("@") &&
            !content.contains("[") &&
            !content.contains("]") &&
            !content.contains("`") {
            ranges.push({
              start: block_span.from + span.from,
              end: block_span.from + span.to,
            })
          }
        _ => ()
      }
    }
  }
  ranges
}
