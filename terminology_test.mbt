///|
test "repair casing in prose but not identifiers or markup" {
  let source = "用github和moonbit编写javascript。 `用github` [github](https://github.com)\n\n域名 github.com，路径 docs/github，包 github-cli，名称 github_api。\n"
  let expected = "用 GitHub 和 MoonBit 编写 JavaScript。 `用github` [github](https://github.com)\n\n域名 github.com，路径 docs/github，包 github-cli，名称 github_api。\n"
  inspect(@moonprose.fix_prose(source), content=expected)
  inspect(@moonprose.fix_prose(expected), content=expected)
  inspect(@moonprose.prose_diff(expected), content="")
}

///|
test "a casing-only problem has a real line and UTF-16 column" {
  let issues = @moonprose.check_terminology(
    "无问题\n\n📝 用 github 发布。\n",
  )
  inspect(issues.length(), content="1")
  inspect(issues[0].line, content="3")
  inspect(issues[0].column, content="6")
  inspect(issues[0].expected, content="GitHub")
}
