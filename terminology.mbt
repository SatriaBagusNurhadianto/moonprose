///|
pub(all) struct TermIssue {
  start : Int32
  end : Int32
  line : Int32
  column : Int32
  expected : String
}

///|
fn term_boundary(c : Int32) -> Bool {
  han(c) ||
  c == 32 ||
  c == 9 ||
  c == 40 ||
  c == 41 ||
  c == 44 ||
  c == 33 ||
  c == 59 ||
  c == 63 ||
  c == 0x3001 ||
  c == 0x3002 ||
  c == 0xFF0C ||
  c == 0xFF01 ||
  c == 0xFF1F ||
  c == 0xFF08 ||
  c == 0xFF09 ||
  c == 0xFF1A ||
  c == 0xFF1B
}

///|
fn preferred_term(token : String) -> String? {
  match token.to_lower() {
    "github" => Some("GitHub")
    "moonbit" => Some("MoonBit")
    "javascript" => Some("JavaScript")
    "typescript" => Some("TypeScript")
    "macos" => Some("macOS")
    _ => None
  }
}

///|
/// Treat filenames, domains, paths and compound identifiers as whole tokens.
pub fn check_terminology(source : String) -> Array[TermIssue] {
  let found : Array[TermIssue] = []
  let mut cursor = 0
  let mut line_start = 0
  let mut line = 1
  for range in prose_ranges(source) {
    let mut i = range.start
    while i < range.end {
      if term_boundary(source.code_unit_at(i).to_int()) {
        i = i + 1
        continue
      }
      let start = i
      while i < range.end && !term_boundary(source.code_unit_at(i).to_int()) {
        i = i + 1
      }
      let token = source[start:i].to_owned()
      // All supported spellings are ASCII and have the same length as their corrections.
      let expected = match preferred_term(token) {
        Some(expected) if expected != token &&
          expected.length() == token.length() => expected
        _ => continue
      }
      while cursor < start {
        let c = source.code_unit_at(cursor).to_int()
        if c == 10 ||
          (
            c == 13 &&
            (
              cursor + 1 == source.length() ||
              source.code_unit_at(cursor + 1).to_int() != 10
            )
          ) {
          line = line + 1
          line_start = cursor + 1
        }
        cursor = cursor + 1
      }
      found.push({
        start,
        end: i,
        line,
        column: start - line_start + 1,
        expected,
      })
    }
  }
  found
}

///|
pub fn fix_prose(source : String) -> String {
  let terms = check_terminology(source)
  let out = StringBuilder()
  let mut previous = 0
  for issue in terms {
    out.write_string(source[previous:issue.start].to_owned())
    out.write_string(issue.expected)
    previous = issue.end
  }
  out.write_string(source[previous:].to_owned())
  fix_spacing(out.to_string())
}

///|
pub fn prose_diff(source : String) -> String {
  diff_sources(source, fix_prose(source))
}
