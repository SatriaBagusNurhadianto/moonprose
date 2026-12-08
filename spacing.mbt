///|
/// A proposed single-space insertion with 1-based line and UTF-16 column.
pub(all) struct SpacingIssue {
  offset : Int32
  line : Int32
  column : Int32
}

///|
fn han(c : Int32) -> Bool {
  (c >= 0x3400 && c <= 0x4DBF) ||
  (c >= 0x4E00 && c <= 0x9FFF) ||
  (c >= 0xF900 && c <= 0xFAFF)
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
  let mut previous_line_start = 0
  let mut cursor = 0
  let mut line = 1
  for range in ranges {
    for i in (range.start + 1)..<range.end {
      let left = source.code_unit_at(i - 1).to_int()
      let right = source.code_unit_at(i).to_int()
      if (han(left) && latin_or_digit(right)) ||
        (latin_or_digit(left) && han(right)) {
        while cursor < i {
          let current = source.code_unit_at(cursor).to_int()
          if current == 10 ||
            (
              current == 13 &&
              (
                cursor + 1 == source.length() ||
                source.code_unit_at(cursor + 1).to_int() != 10
              )
            ) {
            line = line + 1
            previous_line_start = cursor + 1
          }
          cursor = cursor + 1
        }
        found.push({ offset: i, line, column: i - previous_line_start + 1, })
      }
    }
  }
  found
}
