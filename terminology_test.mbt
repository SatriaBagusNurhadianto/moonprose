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

///|
test "team dictionary overrides casing and respects Markdown and line filters" {
  guard @moonprose.TermDictionary::parse(
      "\u{FEFF}# team terms\r\nOpenAI\r\nGithub\r\n",
    )
    is Ok(dictionary) else {
    fail("Expected a valid dictionary")
  }
  let source = "用 openai 和 GITHUB。\r\n\r\n旧 OPENAI。 `openai` [openai](https://openai.com)"
  assert_eq(
    @moonprose.fix_prose_with(source, dictionary~, allowed_lines=[1]),
    "用 OpenAI 和 Github。\r\n\r\n旧 OPENAI。 `openai` [openai](https://openai.com)",
  )
}

///|
test "team dictionary rejects unsafe and duplicate spellings" {
  for text in ["OpenAI\nopenai", "Open.AI", "Open AI", "5G"] {
    assert_true(@moonprose.TermDictionary::parse(text) is Err(_))
  }
}
