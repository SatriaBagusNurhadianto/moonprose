///|
test "spacing offsets count emoji as two UTF-16 units, never report code" {
  let hits = @moonprose.check_spacing("📝用Github发布 `用Node20`\n")
  inspect(hits.map(hit => "\{hit.column}").join(","), content="4,10")
}

///|
test "already spaced plain prose and a code-only document are clean" {
  assert_true(
    @moonprose.check_spacing("使用 MoonBit 处理 20 个条目").is_empty(),
  )
  assert_true(@moonprose.check_spacing("```sh\n使用Node20\n```").is_empty())
}
