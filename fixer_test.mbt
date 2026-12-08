///|
test "fix keeps protected markup byte-for-byte and is idempotent" {
  let original = "📝用Github发布 `用Node20` [用Github](https://example.org/用Node20)\n\n```sh\n用Node20\n```\n"
  let expected = "📝用 Github 发布 `用Node20` [用Github](https://example.org/用Node20)\n\n```sh\n用Node20\n```\n"
  inspect(@moonprose.fix_spacing(original), content=expected)
  inspect(@moonprose.fix_spacing(expected), content=expected)
  inspect(@moonprose.spacing_diff(expected), content="")
}

///|
test "unified diff is localized and marks an unterminated final line" {
  inspect(
    @moonprose.spacing_diff("用Node20"),
    content="--- before\n+++ after\n@@ -1 +1 @@\n-用Node20\n\\ No newline at end of file\n+用 Node20\n\\ No newline at end of file\n",
  )
}
