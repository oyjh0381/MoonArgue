///|
fn line_words(line : String) -> Array[String] {
  let words = []
  let parts = []
  for c in line {
    if c == ' ' || c == '\t' || c == '\r' {
      if !parts.is_empty() {
        words.push(parts.join(""))
        parts.clear()
      }
    } else {
      parts.push(c.to_string())
    }
  }
  if !parts.is_empty() {
    words.push(parts.join(""))
  }
  words
}

///|
fn valid_tgf_id(name : String) -> Bool {
  valid_name(name) &&
  name != "#" &&
  !name.iter().any(c => c == ' ' || c == '\t')
}

///|
/// Strict identity-only TGF. Optional display labels are rejected, not discarded.
pub fn parse_tgf(text : String) -> NamedFramework raise ArgueError {
  if !valid_unicode(text) {
    raise ArgueError("E_UNICODE: unpaired surrogate in TGF source")
  }
  if text.length() > 4000000 {
    raise ArgueError("E_LIMIT: TGF source too large")
  }
  let names = []
  let attacks = []
  let mut separator = false
  let mut line_number = 0
  for view in text.split("\n") {
    line_number = line_number + 1
    let line = view.to_owned()
    let words = line_words(line)
    if words.is_empty() {
      continue
    }
    if words.length() == 1 && words[0] == "#" {
      if separator {
        raise ArgueError("E_TGF: repeated section separator")
      }
      separator = true
      continue
    }
    if !separator {
      if words.length() != 1 || !valid_tgf_id(words[0]) {
        raise ArgueError(
          "E_TGF: expected one identity without display label at line " +
          line_number.to_string(),
        )
      }
      names.push(words[0])
    } else {
      if words.length() != 2 ||
        !valid_tgf_id(words[0]) ||
        !valid_tgf_id(words[1]) {
        raise ArgueError(
          "E_TGF: expected two attack identities at line " +
          line_number.to_string(),
        )
      }
      attacks.push((words[0], words[1]))
    }
    if names.length() > 100000 || attacks.length() > 1000000 {
      raise ArgueError("E_LIMIT: TGF graph too large")
    }
  }
  if !separator {
    raise ArgueError("E_TGF: missing section separator")
  }
  NamedFramework::new(names, attacks)
}

///|
pub fn NamedFramework::to_tgf(self : NamedFramework) -> String raise ArgueError {
  let lines = []
  for name in self.names {
    if !valid_tgf_id(name) {
      raise ArgueError(
        "E_TGF: identity cannot be represented without display labels",
      )
    }
    lines.push(name)
  }
  lines.push("#")
  for edge in self.named_edges() {
    lines.push(edge.0 + " " + edge.1)
  }
  lines.join("\n") + "\n"
}

///|
pub fn parse_framework(
  text : String,
  format : String,
) -> NamedFramework raise ArgueError {
  match format {
    "json" => parse_framework_json(text)
    "apx" => parse_apx(text)
    "tgf" => parse_tgf(text)
    _ => raise ArgueError("E_FORMAT: expected json, apx or tgf")
  }
}

///|
pub fn NamedFramework::serialize(
  self : NamedFramework,
  format : String,
) -> String raise ArgueError {
  match format {
    "json" => canonical_json(self.to_json())
    "apx" => self.to_apx()
    "dot" => self.to_dot()
    "tgf" => self.to_tgf()
    _ => raise ArgueError("E_FORMAT: expected json, apx or tgf")
  }
}
