///|
priv enum Command {
  Check(ReportFormat)
  Diff
  Fix(String)
}

///|
priv enum ReportFormat {
  Text
  Json
}

///|
priv enum LineFilter {
  All
  Lines(Array[Int32])
  ChangedFrom(String, require_target~ : Bool)
}

///|
fn parse_args(
  args : Array[String],
) -> Result[(Command, String, LineFilter, String?, Bool), String] {
  guard args.length() >= 2 else { return Err("Missing command") }
  let paths : Array[String] = []
  let mut filter = All
  let mut format : ReportFormat? = None
  let mut dictionary : String? = None
  let mut headings = false
  let mut require_target = false
  let mut index = 2
  while index < args.length() {
    let arg = args[index]
    index = index + 1
    if !arg.has_prefix("--") {
      paths.push(arg)
      continue
    }
    match arg {
      "--format" | "--json" => {
        guard args[1] == "check" else {
          return Err("\{arg} is only available for check")
        }
        guard format is None else {
          return Err("Use at most one of --format and --json")
        }
        if arg == "--json" {
          format = Some(Json)
          continue
        }
      }
      "--lines" | "--changed-from" => {
        guard filter is All else {
          return Err("Use at most one of --lines and --changed-from")
        }
      }
      "--headings" => {
        guard args[1] == "check" else {
          return Err("--headings is only available for check")
        }
        guard !headings else { return Err("Use at most one --headings") }
        headings = true
        continue
      }
      "--require-target" => {
        guard !require_target else {
          return Err("Use at most one --require-target")
        }
        require_target = true
        continue
      }
      "--dict" => {
        guard dictionary is None else { return Err("Use at most one --dict") }
      }
      _ => return Err("Unknown option: \{arg}")
    }
    guard index < args.length() &&
      !args[index].has_prefix("--") &&
      !args[index].is_empty() else {
      return Err("Missing value for \{arg}")
    }
    let value = args[index]
    index = index + 1
    match arg {
      "--lines" =>
        match @moonprose.parse_line_spec(value) {
          Ok(lines) => filter = Lines(lines)
          Err(message) => return Err(message)
        }
      "--format" =>
        format = match value {
          "text" => Some(Text)
          "json" => Some(Json)
          _ => return Err("Invalid format '\{value}': expected text or json")
        }
      "--dict" => dictionary = Some(value)
      _ => filter = ChangedFrom(value, require_target=false)
    }
  }
  if require_target {
    guard filter is ChangedFrom(diff_file, ..) else {
      return Err("--require-target requires --changed-from")
    }
    filter = ChangedFrom(diff_file, require_target=true)
  }
  let command = match (args[1], paths.length()) {
    ("check", 1) => Check(format.unwrap_or(Text))
    ("diff", 1) => Diff
    ("fix", 2) => Fix(paths[1])
    _ => return Err("Invalid command or number of paths")
  }
  Ok((command, paths[0], filter, dictionary, headings))
}

///|
async fn report_error(message : String) -> Unit {
  @io.Writer::write(@stdio.stderr, @utf8.encode(message + "\n"))
}

///|
async fn usage_error(message : String) -> Unit {
  await report_error(message)
  await report_error(
    "Usage: moon run cmd/main -- check FILE.md [--lines SPEC | --changed-from DIFF_FILE [--require-target]] [--dict FILE] [--headings] [--format text|json | --json]",
  )
  await report_error(
    "       moon run cmd/main -- diff FILE.md [--lines SPEC | --changed-from DIFF_FILE [--require-target]] [--dict FILE]",
  )
  await report_error(
    "       moon run cmd/main -- fix FILE.md NEW_FILE.md [--lines SPEC | --changed-from DIFF_FILE [--require-target]] [--dict FILE]",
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
fn patch_path(path : String) -> String? {
  guard @env.current_dir() is Some(cwd) else { return None }
  let separator = @path.sep.to_string()
  let slash_path = path.replace_all(old=separator, new="/")
  // Collapsing '..' may select a different file if it follows a symlink.
  guard !slash_path.split("/").any(part => part == "..") else { return None }
  let relative = @path.Path(path).relative(base=@path.Path(cwd))
  let target = relative.0.replace_all(old=separator, new="/")
  guard !relative.is_absolute() && !target.has_prefix("../") else {
    return None
  }
  Some(target)
}

///|
async fn main {
  let (command, path, filter, dictionary_file, headings) = match
    parse_args(@env.args()) {
    Ok(options) => options
    Err(message) => {
      await usage_error(message)
      return
    }
  }
  if command is Fix(output) && @fs.path_exists(output) {
    await report_error("Output already exists: \{output}")
    @sys.exit(2)
    return
  }
  let source = @utf8.decode(@fs.read_file_to_bytes(path)) catch {
    _ => {
      await report_error("Cannot read \{path}")
      @sys.exit(2)
      return
    }
  }
  let allowed = match filter {
    All => None
    Lines(lines) => Some(lines)
    ChangedFrom(diff_file, require_target~) => {
      let diff = @utf8.decode(
        @fs.read_file_to_bytes(diff_file),
        ignore_bom=true,
      ) catch {
        _ => {
          await usage_error("Cannot read diff file: \{diff_file}")
          return
        }
      }
      let target = diff_target(path)
      let parsed = if require_target {
        @moonprose.parse_unified_diff_added_lines_for_target(diff, target)
      } else {
        @moonprose.parse_unified_diff_added_lines_strict(diff, target)
      }
      match parsed {
        Ok(lines) => Some(lines)
        Err(message) => {
          await report_error("Invalid diff file '\{diff_file}': \{message}")
          @sys.exit(2)
          return
        }
      }
    }
  }
  let dictionary = match dictionary_file {
    None => None
    Some(path) => {
      let content = @utf8.decode(@fs.read_file_to_bytes(path), ignore_bom=true) catch {
        _ => {
          await usage_error("Cannot read dictionary: \{path}")
          return
        }
      }
      match @moonprose.TermDictionary::parse(content) {
        Ok(dictionary) => Some(dictionary)
        Err(message) => {
          await usage_error("Invalid dictionary '\{path}': \{message}")
          return
        }
      }
    }
  }
  match command {
    Check(format) => {
      let issues = @moonprose.check_prose_with(
        source,
        dictionary?,
        allowed_lines?=allowed,
        headings~,
      )
      match format {
        Text =>
          for issue in issues {
            println("\{path}:\{issue.line}:\{issue.column}: \{issue.message}")
          }
        Json => println(@moonprose.format_diagnostics_json(path, issues))
      }
      if !issues.is_empty() {
        @sys.exit(1)
      }
    }
    Diff => {
      let patch = match patch_path(path) {
        Some(path) =>
          @moonprose.prose_diff_for_path(
            source,
            path,
            dictionary?,
            allowed_lines?=allowed,
          )
        None =>
          @moonprose.prose_diff_with(
            source,
            dictionary?,
            allowed_lines?=allowed,
          )
      }
      if !patch.is_empty() {
        // Write binary UTF-8 so the terminal does not translate diff line endings.
        @io.Writer::write(@stdio.stdout, @utf8.encode(patch))
      }
    }
    Fix(output) => {
      let fixed = @moonprose.fix_prose_with(
        source,
        dictionary?,
        allowed_lines?=allowed,
      )
      write_new_file(output, fixed) catch {
        _ => {
          await report_error("Cannot write \{output}")
          @sys.exit(2)
        }
      }
    }
  }
}
