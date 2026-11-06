///|
priv struct ApxCursor {
  chars : Array[Char]
  mut position : Int32
}

///|
fn ApxCursor::skip_space(self : ApxCursor) -> Unit {
  while self.position < self.chars.length() {
    let c = self.chars[self.position]
    if c == '%' {
      while self.position < self.chars.length() &&
            self.chars[self.position] != '\n' {
        self.position = self.position + 1
      }
    } else if c == ' ' || c == '\t' || c == '\r' || c == '\n' {
      self.position = self.position + 1
    } else {
      break
    }
  }
}

///|
fn ApxCursor::expect(
  self : ApxCursor,
  expected : Char,
) -> Unit raise ArgueError {
  self.skip_space()
  if self.position >= self.chars.length() ||
    self.chars[self.position] != expected {
    raise ArgueError(
      "E_APX: expected punctuation at scalar offset " +
      self.position.to_string(),
    )
  }
  self.position = self.position + 1
}

///|
fn apx_initial(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_'
}

///|
fn apx_continue(c : Char) -> Bool {
  apx_initial(c) || (c >= '0' && c <= '9')
}

///|
fn ApxCursor::identifier(self : ApxCursor) -> String raise ArgueError {
  self.skip_space()
  if self.position >= self.chars.length() {
    raise ArgueError("E_APX: unexpected end of input")
  }
  let parts = []
  if self.chars[self.position] == '\'' {
    self.position = self.position + 1
    let mut closed = false
    while self.position < self.chars.length() {
      let c = self.chars[self.position]
      self.position = self.position + 1
      if c == '\'' {
        closed = true
        break
      }
      if c == '\\' {
        if self.position >= self.chars.length() {
          raise ArgueError("E_APX: unterminated escape")
        }
        let escaped = self.chars[self.position]
        self.position = self.position + 1
        if escaped != '\\' && escaped != '\'' {
          raise ArgueError(
            "E_APX: only backslash and quote escapes are supported",
          )
        }
        parts.push(escaped.to_string())
      } else {
        if c < ' ' || c == '\u007f' {
          raise ArgueError("E_APX: control character in identity")
        }
        parts.push(c.to_string())
      }
      if parts.length() > 256 {
        raise ArgueError("E_LIMIT: APX identity too long")
      }
    }
    if !closed {
      raise ArgueError("E_APX: unterminated quoted identity")
    }
  } else {
    if !apx_initial(self.chars[self.position]) {
      raise ArgueError("E_APX: expected identifier")
    }
    while self.position < self.chars.length() &&
          apx_continue(self.chars[self.position]) {
      parts.push(self.chars[self.position].to_string())
      self.position = self.position + 1
      if parts.length() > 256 {
        raise ArgueError("E_LIMIT: APX identity too long")
      }
    }
  }
  let name = parts.join("")
  if !valid_name(name) {
    raise ArgueError("E_NAME: invalid APX identity")
  }
  name
}

///|
pub fn parse_apx(text : String) -> NamedFramework raise ArgueError {
  if !valid_unicode(text) {
    raise ArgueError("E_UNICODE: unpaired surrogate in APX source")
  }
  if text.length() > 4000000 {
    raise ArgueError("E_LIMIT: APX source too large")
  }
  let cursor = { chars: text.iter().to_array(), position: 0, }
  let names = []
  let attacks = []
  while true {
    cursor.skip_space()
    if cursor.position == cursor.chars.length() {
      break
    }
    let predicate = cursor.identifier()
    cursor.expect('(')
    let first = cursor.identifier()
    match predicate {
      "arg" => names.push(first)
      "att" => {
        cursor.expect(',')
        attacks.push((first, cursor.identifier()))
      }
      _ => raise ArgueError("E_APX: only arg and att facts are supported")
    }
    cursor.expect(')')
    cursor.expect('.')
    if names.length() > 100000 || attacks.length() > 1000000 {
      raise ArgueError("E_LIMIT: APX graph too large")
    }
  }
  NamedFramework::new(names, attacks)
}

///|
fn quote_apx(name : String) -> String {
  let parts = ["'"]
  for c in name {
    if c == '\\' || c == '\'' {
      parts.push("\\")
    }
    parts.push(c.to_string())
  }
  parts.push("'")
  parts.join("")
}

///|
pub fn NamedFramework::to_apx(self : NamedFramework) -> String {
  let lines = []
  for name in self.names {
    lines.push("arg(" + quote_apx(name) + ").")
  }
  for edge in self.named_edges() {
    lines.push("att(" + quote_apx(edge.0) + "," + quote_apx(edge.1) + ").")
  }
  if lines.is_empty() {
    ""
  } else {
    lines.join("\n") + "\n"
  }
}
