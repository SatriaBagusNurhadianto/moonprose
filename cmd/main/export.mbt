///|
/// Reserve a sibling so promotion stays on the destination filesystem.
async fn reserve_export_file(output : String) -> (String, @export_fs.File) {
  let parent = @export_fs.realpath(@path.Path(output).dirname().0)
  let directory = @path.Path(parent)
  let stamp = @async.now()
  for attempt in 0..<32 {
    let name = @path.Path(".moonprose-\{stamp}-\{attempt}.tmp")
    let temporary = directory.join(name).0
    try
      @export_fs.create(
        temporary,
        allow_existing=false,
        permission=0o600,
        sync=Data,
      )
    catch {
      @os_error.OSError(_) as err if err.is_EEXIST() => continue
      err => raise err
    } noraise {
      file => return (temporary, file)
    }
  }
  raise Failure::Failure("Could not reserve a temporary export file")
}

///|
/// The final name becomes visible only after the write succeeds and the handle closes.
async fn write_new_file(output : String, content : String) -> Unit {
  let (temporary, file) = reserve_export_file(output)
  errdefer (@export_fs.remove(temporary) catch { _ => () })
  {
    defer file.close()
    @io.Writer::write(file, @utf8.encode(content))
  }
  @export_fs.rename(temporary, output, replace=false)
}
