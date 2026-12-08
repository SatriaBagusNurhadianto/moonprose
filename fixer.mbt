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
  let previous = source.split("\n").map(line => line.to_owned()).collect()
  let current = fixed.split("\n").map(line => line.to_owned()).collect()
  let out = StringBuilder()
  out.write_string("--- before\n+++ after\n")
  for i in 0..<previous.length() {
    if previous[i] != current[i] {
      let line = i + 1
      let terminated = line < previous.length()
      out.write_string("@@ -\{line} +\{line} @@\n")
      diff_record(out, '-', previous[i], terminated)
      diff_record(out, '+', current[i], terminated)
    }
  }
  out.to_string()
}
