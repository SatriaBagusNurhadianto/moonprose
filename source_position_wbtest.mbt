///|
test "source positions count CRLF, CR, LF and UTF-16 offsets consistently" {
  let position = SourcePosition::new("A\r\n😀B\rC\nD")
  assert_eq(position.at(0), (1, 1))
  assert_eq(position.at(3), (2, 1))
  assert_eq(position.at(5), (2, 3))
  assert_eq(position.at(7), (3, 1))
  assert_eq(position.at(9), (4, 1))
}

///|
test "spacing character class boundaries are explicit" {
  for code in [0x3005, 0x3007, 0x3400, 0x9FFF, 0xF900, 0x20000, 0x2A6DF] {
    assert_true(han(code))
  }
  for code in [0x3006, 0x3042, 0xAC00, 0x1FFFF, 0x2A6E0] {
    assert_false(han(code))
  }
  for code in [0x41, 0x7A, 0x39] {
    assert_true(latin_or_digit(code))
  }
  for code in [0xFF10, 0xFF19, 0xE9] {
    assert_false(latin_or_digit(code))
  }
}
