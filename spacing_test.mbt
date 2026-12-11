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

///|
test "spacing handles ideographic marks and Han block boundaries" {
  for han in ["〇", "々", "\u{3400}", "\u{9FFF}", "\u{F900}", "𠮷"] {
    assert_eq(@moonprose.fix_spacing("A\{han}9"), "A \{han} 9")
  }
  for text in ["汉Ａ", "汉９", "汉é", "かなA", "한글A", "😀A"] {
    assert_eq(@moonprose.fix_spacing(text), text)
  }
}

///|
test "spacing before and after a supplementary Han character keeps UTF-16 offsets" {
  let source = "标题\r\n\r\n📝A𠮷9 `B𠮷`\r\n"
  let hits = @moonprose.check_spacing(source)
  assert_eq(hits.map(hit => (hit.offset, hit.line, hit.column)), [
    (9, 3, 4),
    (11, 3, 6),
  ])
  assert_eq(
    @moonprose.fix_spacing(source),
    "标题\r\n\r\n📝A 𠮷 9 `B𠮷`\r\n",
  )
}
