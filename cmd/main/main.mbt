///|
priv enum Command {
  Check
  Diff
  Fix(String)
}

///|
priv enum LineFilter {
  All
  Lines(Array[Int32])
  ChangedFrom(String)
}

///|
fn parse_args(
  args : Array[String],
) -> Result[(Command, String, LineFilter), String] {
  guard args.length() >= 2 else { return Err("Missing command") }
  let paths : Array[String] = []
  let mut filter = All
  let mut index = 2
  while index < args.length() {
    let arg = args[index]
    index = index + 1
    if !arg.has_prefix("--") {
      paths.push(arg)
      continue
    }
    if arg != "--lines" && arg != "--changed-from" {
      return Err("Unknown option: \{arg}")
    }
    guard filter is All else {
      return Err("Use at most one of --lines and --changed-from")
    }
    guard index < args.length() &&
      !args[index].has_prefix("--") &&
      !args[index].is_empty() else {
      return Err("Missing value for \{arg}")
    }
    let value = args[index]
    index = index + 1
    if arg == "--lines" {
      match @moonprose.parse_line_spec(value) {
        Ok(lines) => filter = Lines(lines)
        Err(message) => return Err(message)
      }
    } else {
      filter = ChangedFrom(value)
    }
  }
  let command = match (args[1], paths.length()) {
    ("check", 1) => Check
    ("diff", 1) => Diff
    ("fix", 2) => Fix(paths[1])
    _ => return Err("Invalid command or number of paths")
  }
  Ok((command, paths[0], filter))
}

///|
fn usage_error(message : String) -> Unit {
  println(message)
  println(
    "Usage: moon run cmd/main -- {check|diff} FILE.md [--lines SPEC | --changed-from DIFF_FILE]",
  )
  println(
    "       moon run cmd/main -- fix FILE.md NEW_FILE.md [--lines SPEC | --changed-from DIFF_FILE]",
  )
  @sys.exit(2)
}

///|
fn diff_target(path : String) -> String {
  // At a Git root, prefer an exact repository-relative match even when the
  // caller used an absolute filename.
  guard @env.current_dir() is Some(cwd) && @fs.path_exists(".git") else {
    return path
  }
  let slash_path = path.replace_all(old="\\", new="/")
  let slash_root = cwd.replace_all(old="\\", new="/")
  let prefix = slash_root.trim_end(chars="/").to_owned() + "/"
  match slash_path[:].strip_prefix(prefix) {
    Some(relative) => relative.to_owned()
    None => path
  }
}

///|
fn main {
  let (command, path, filter) = match parse_args(@env.args()) {
    Ok(options) => options
    Err(message) => {
      usage_error(message)
      return
    }
  }
  if command is Fix(output) && @fs.path_exists(output) {
    println("Output already exists: \{output}")
    @sys.exit(2)
    return
  }
  let source = @utf8.decode(@fs.read_file_to_bytes(path)) catch {
    _ => {
      println("Cannot read \{path}")
      @sys.exit(2)
      return
    }
  }
  let allowed = match filter {
    All => None
    Lines(lines) => Some(lines)
    ChangedFrom(diff_file) => {
      let diff = @utf8.decode(
        @fs.read_file_to_bytes(diff_file),
        ignore_bom=true,
      ) catch {
        _ => {
          usage_error("Cannot read diff file: \{diff_file}")
          return
        }
      }
      Some(@moonprose.parse_unified_diff_added_lines(diff, diff_target(path)))
    }
  }
  match command {
    Check => {
      let issues = match allowed {
        None => @moonprose.check_prose(source)
        Some(lines) => @moonprose.check_prose_lines(source, lines)
      }
      for issue in issues {
        println("\{path}:\{issue.line}:\{issue.column}: \{issue.message}")
      }
      if !issues.is_empty() {
        @sys.exit(1)
      }
    }
    Diff => {
      let patch = match allowed {
        None => @moonprose.prose_diff(source)
        Some(lines) => @moonprose.prose_diff_lines(source, lines)
      }
      if !patch.is_empty() {
        println(patch[0:patch.length() - 1])
      }
    }
    Fix(output) => {
      let fixed = match allowed {
        None => @moonprose.fix_prose(source)
        Some(lines) => @moonprose.fix_prose_lines(source, lines)
      }
      @fs.write_string_to_file(output, fixed) catch {
        _ => {
          println("Cannot write \{output}")
          @sys.exit(2)
        }
      }
    }
  }
}
