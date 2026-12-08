///|
fn pieces(source : String) -> Array[String] {
  @moonprose.prose_ranges(source).map(range => {
    source[range.start:range.end].to_owned()
  })
}

///|
test "mixed emoji text uses source slices and skips inline code and links" {
  let source = "📝用Github发布 `用Node20` [用Github](https://example.org/用Node20)"
  inspect(pieces(source).join("|"), content="📝用Github发布 | ")
}

///|
test "fences, metadata, math and bare URLs are not eligible" {
  let source = "---\ntitle: 用Node20\n---\n\n```md\n用Node20\n```\n\n用$公式Node20$\n\n网址https://example.org/用Node20\n\n正文Node20"
  inspect(pieces(source).join("|"), content="正文Node20")
}

///|
test "prose after protected independent blocks" {
  inspect(
    pieces("---\ntitle: 用Node20\n---\n\n正文Node20\n").join("|"),
    content="正文Node20",
  )
  inspect(
    pieces("```md\n用Node20\n```\n\n正文Node20\n").join("|"),
    content="正文Node20",
  )
  inspect(
    pieces("用$公式Node20$\n\n正文Node20\n").join("|"),
    content="正文Node20",
  )
  inspect(
    pieces("网址https://example.org/用Node20\n\n正文Node20\n").join("|"),
    content="正文Node20",
  )
}
