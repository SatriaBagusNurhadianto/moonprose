///|
/// Walks monotonically increasing UTF-16 offsets once for a set of diagnostics.
priv struct SourcePosition {
  source : String
  mut cursor : Int32
  mut line_start : Int32
  mut line : Int32
}

///|
fn SourcePosition::new(source : String) -> SourcePosition {
  { source, cursor: 0, line_start: 0, line: 1, }
}

///|
fn SourcePosition::at(self : SourcePosition, offset : Int32) -> (Int32, Int32) {
  while self.cursor < offset {
    let current = self.source.code_unit_at(self.cursor)
    if current == '\n' ||
      (
        current == '\r' &&
        (
          self.cursor + 1 == self.source.length() ||
          self.source.code_unit_at(self.cursor + 1) != '\n'
        )
      ) {
      self.line = self.line + 1
      self.line_start = self.cursor + 1
    }
    self.cursor = self.cursor + 1
  }
  (self.line, offset - self.line_start + 1)
}
