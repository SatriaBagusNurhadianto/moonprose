///|
fn main {
  let args = @env.args()
  if args.length() != 3 || args[1] != "check" {
    println("Usage: moon run cmd/main -- check FILE.md")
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
    let issues = @moonprose.check_spacing(source)
    for issue in issues {
      println("\{path}:\{issue.line}:\{issue.column}: missing CJK spacing")
    }
    if !issues.is_empty() {
      @sys.exit(1)
    }
  }
}
