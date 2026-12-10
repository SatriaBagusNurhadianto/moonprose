///|
pub fn fix_prose(source : String) -> String {
  apply_diagnostics(source, check_prose(source))
}

///|
pub fn fix_prose_lines(source : String, allowed_lines : Array[Int32]) -> String {
  apply_diagnostics(source, check_prose_lines(source, allowed_lines))
}

///|
pub fn fix_prose_with(
  source : String,
  dictionary? : TermDictionary,
  allowed_lines? : Array[Int32],
) -> String {
  apply_diagnostics(
    source,
    check_prose_with(source, dictionary?, allowed_lines?),
  )
}

///|
pub fn prose_diff_with(
  source : String,
  dictionary? : TermDictionary,
  allowed_lines? : Array[Int32],
) -> String {
  diff_sources(source, fix_prose_with(source, dictionary?, allowed_lines?))
}

///|
fn apply_diagnostics(
  source : String,
  diagnostics : Array[Diagnostic],
) -> String {
  if diagnostics.is_empty() {
    return source
  }
  let out = StringBuilder()
  let mut previous = 0
  for issue in diagnostics {
    out.write_string(source[previous:issue.start].to_owned())
    out.write_string(issue.replacement)
    previous = issue.end
  }
  out.write_string(source[previous:].to_owned())
  out.to_string()
}

///|
pub fn prose_diff(source : String) -> String {
  diff_sources(source, fix_prose(source))
}

///|
pub fn prose_diff_lines(
  source : String,
  allowed_lines : Array[Int32],
) -> String {
  diff_sources(source, fix_prose_lines(source, allowed_lines))
}

///|
/// Apply just the verified ASCII-space insertions. Copy all other code units.
pub fn fix_spacing(source : String) -> String {
  let out = StringBuilder()
  let mut previous = 0
  for issue in check_spacing(source) {
    out.write_string(source[previous:issue.offset].to_owned())
    out.write_char(' ')
    previous = issue.offset
  }
  out.write_string(source[previous:].to_owned())
  out.to_string()
}

///|
fn diff_record(
  out : StringBuilder,
  prefix : Char,
  line : String,
  terminated : Bool,
) -> Unit {
  out.write_char(prefix)
  out.write_string(line)
  out.write_char('\n')
  if !terminated {
    out.write_string("\\ No newline at end of file\n")
  }
}

///|
/// Unified diff (zero context) for the spacing rule, which never adds new lines.
pub fn spacing_diff(source : String) -> String {
  diff_sources(source, fix_spacing(source))
}

///|
fn diff_sources(source : String, fixed : String) -> String {
  if fixed == source {
    return ""
  }
  let out = StringBuilder()
  out.write_string("--- before\n+++ after\n")
  let mut before = 0
  let mut after = 0
  let mut line = 1
  while before < source.length() {
    let (before_end, before_next) = line_bounds(source, before)
    let (after_end, after_next) = line_bounds(fixed, after)
    let previous = source[before:before_end].to_owned()
    let current = fixed[after:after_end].to_owned()
    if previous != current {
      out.write_string("@@ -\{line} +\{line} @@\n")
      diff_record(out, '-', previous, before_end != before_next)
      diff_record(out, '+', current, after_end != after_next)
    }
    before = before_next
    after = after_next
    line = line + 1
  }
  out.to_string()
}
