///|
fn main {
  let args = @env.args()
  if args.length() == 4 && args[1] == "fix" {
    if @fs.path_exists(args[3]) {
      println("Output already exists: \{args[3]}")
      @sys.exit(2)
      return
    }
    try {
      let source = @fs.read_file_to_string(args[2])
      @fs.write_string_to_file(args[3], @moonprose.fix_prose(source))
    } catch {
      _ => {
        println("Cannot read input or write output")
        @sys.exit(2)
      }
    }
  } else if args.length() != 3 || (args[1] != "check" && args[1] != "diff") {
    println("Usage: moon run cmd/main -- {check|diff} FILE.md")
    println("       moon run cmd/main -- fix FILE.md NEW_FILE.md")
    @sys.exit(2)
  } else {
    let path = args[2]
    let source = @fs.read_file_to_string(path) catch {
      _ => {
        println("Cannot read \{path}")
        @sys.exit(2)
        return
      }
    }
    if args[1] == "diff" {
      let patch = @moonprose.prose_diff(source)
      if !patch.is_empty() {
        println(patch[0:patch.length() - 1])
      }
      return
    }
    let issues = @moonprose.check_spacing(source)
    for issue in issues {
      println("\{path}:\{issue.line}:\{issue.column}: missing CJK spacing")
    }
    let terms = @moonprose.check_terminology(source)
    for term in terms {
      println("\{path}:\{term.line}:\{term.column}: use \{term.expected}")
    }
    if !issues.is_empty() || !terms.is_empty() {
      @sys.exit(1)
    }
  }
}
