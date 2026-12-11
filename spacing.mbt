///|
/// A proposed single-space insertion with 1-based line and UTF-16 column.
pub(all) struct SpacingIssue {
  offset : Int32
  line : Int32
  column : Int32
}

///|
fn han(c : Int32) -> Bool {
  c == 0x3005 ||
  c == 0x3007 ||
  (c >= 0x3400 && c <= 0x4DBF) ||
  (c >= 0x4E00 && c <= 0x9FFF) ||
  (c >= 0xF900 && c <= 0xFAFF) ||
  (c >= 0x20000 && c <= 0x2A6DF)
}

///|
fn latin_or_digit(c : Int32) -> Bool {
  (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || (c >= 48 && c <= 57)
}

///|
pub fn check_spacing(source : String) -> Array[SpacingIssue] {
  spacing_in_ranges(source, prose_ranges(source))
}

///|
fn spacing_in_ranges(
  source : String,
  ranges : Array[ProseRange],
) -> Array[SpacingIssue] {
  let found : Array[SpacingIssue] = []
  let position = SourcePosition::new(source)
  for range in ranges {
    let mut left = 0
    let mut offset = range.start
    for ch in source[range.start:range.end] {
      let right = ch.to_int()
      if (han(left) && latin_or_digit(right)) ||
        (latin_or_digit(left) && han(right)) {
        let (line, column) = position.at(offset)
        found.push({ offset, line, column, })
      }
      left = right
      offset = offset + ch.utf16_len()
    }
  }
  found
}
