///|
async test "exports a complete file and cleans up when promotion is refused" {
  let directory = @export_fs.tmpdir(prefix="moonprose-export")
  defer @export_fs.rmdir(directory, recursive=true)
  let output = @path.Path(directory).join(@path.Path("中文.md")).0
  write_new_file(output, "原始内容\r\n")
  let refused = Ok(write_new_file(output, "替换内容")) catch {
    err => Err(err)
  }
  assert_true(refused is Err(_))
  assert_eq(@fs.read_file_to_string(output), "原始内容\r\n")
  assert_eq(@export_fs.readdir(directory, include_hidden=true), ["中文.md"])
}

///|
async test "competing exports produce one complete result" {
  let directory = @export_fs.tmpdir(prefix="moonprose-race")
  defer @export_fs.rmdir(directory, recursive=true)
  let output = @path.Path(directory).join(@path.Path("result.md")).0
  let first = String::make(150000, 'A')
  let second = String::make(150000, 'B')
  let results = @async.all([
    async fn() { Ok(write_new_file(output, first)) catch { err => Err(err) } },
    async fn() { Ok(write_new_file(output, second)) catch { err => Err(err) } },
  ])
  let actual = @fs.read_file_to_string(output)
  match results {
    [Ok(_), Err(_)] => assert_eq(actual, first)
    [Err(_), Ok(_)] => assert_eq(actual, second)
    _ => fail("Expected exactly one successful export")
  }
  assert_eq(@export_fs.readdir(directory, include_hidden=true), ["result.md"])
}
