///|
test "line specs produce sorted unique numbers and accept inclusive ranges" {
  assert_eq(@moonprose.parse_line_spec("1,3-5,10"), Ok([1, 3, 4, 5, 10]))
  assert_eq(
    @moonprose.parse_line_spec(" 5, 3 - 5, 1, 4-6, 5 "),
    Ok([1, 3, 4, 5, 6]),
  )
  assert_eq(
    @moonprose.parse_line_spec("2147483647-2147483647"),
    Ok([2147483647]),
  )
}

///|
test "line specs reject empty items, zero, descending ranges and overflow" {
  for
    spec in [
      "", " ", ",", "1,", ",1", "1,,2", "0", "-1", "+2", "4-3", "2-", "2-3-4", "2x",
      "1\n", "2147483648", "1-2147483647",
    ] {
    guard @moonprose.parse_line_spec(spec) is Err(message) else {
      fail("Expected an error for '\{spec}'")
    }
    assert_true(!message.is_empty())
  }
}

///|
test "diff parser tracks new-side coordinates with renames, context and deletions" {
  let diff = [
    "diff --git a/other.md b/other.md", "--- a/other.md", "+++ b/other.md", "@@ -1 +1,2 @@",
    "-old", "+++ b/docs/topic.md", "+other addition", "@@ -8 +9 @@", "-old", "+more unrelated text",
    "diff --git a/docs/old.md b/docs/topic.md", "rename from docs/old.md", "rename to docs/topic.md",
    "--- a/docs/old.md", "+++ b/docs/topic.md", "@@ -2,4 +2,4 @@ heading", " before",
    "--- removed line starts with hyphens", "+replacement", "-removed", "+++ b/other.md",
    " after", "@@ -10 +9,0 @@", "-deleted", "@@ -20,0 +21,2 @@", "+added", "+unterminated",
    "\\ No newline at end of file",
  ].join("\r\n")
  assert_eq(
    @moonprose.parse_unified_diff_added_lines(diff, ".\\docs\\topic.md"),
    [3, 4, 21, 22],
  )
  assert_eq(
    @moonprose.parse_unified_diff_added_lines(diff, "W:\\repo\\docs\\topic.md"),
    [3, 4, 21, 22],
  )
  assert_eq(@moonprose.parse_unified_diff_added_lines(diff, "other.md"), [
    1, 2, 9,
  ])
  assert_eq(@moonprose.parse_unified_diff_added_lines(diff, "docs/old.md"), [])
  assert_eq(@moonprose.parse_unified_diff_added_lines(diff, "topic.md"), [])
}

///|
test "diff parser handles Git-quoted UTF-8 names and ignores incomplete hunks" {
  let diff = "--- /dev/null\n+++ \"b/docs/\\344\\270\\255\\346\\226\\207 note.md\"\n@@ -0,0 +1,2 @@\n+one\n+two\n@@ -2 +3,2 @@\n-old\n+unfinished\n"
  assert_eq(
    @moonprose.parse_unified_diff_added_lines(diff, "./docs/中文 note.md"),
    [1, 2],
  )
  let only_deleted = "--- a/docs/readme.md\n+++ /dev/null\n@@ -1,2 +0,0 @@\n-one\n-two\n"
  assert_eq(
    @moonprose.parse_unified_diff_added_lines(only_deleted, "docs/readme.md"),
    [],
  )
}
