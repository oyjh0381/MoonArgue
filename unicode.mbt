///|
/// Checks UTF-16 well-formedness without replacing unpaired surrogates.
/// Identity equality is exact: no case folding or Unicode normalization.
pub fn valid_unicode(text : String) -> Bool {
  let units = text.code_units()
  let mut i = 0
  while i < units.length() {
    let value = units[i].to_int()
    if value >= 0xd800 && value <= 0xdbff {
      if i + 1 >= units.length() {
        return false
      }
      let low = units[i + 1].to_int()
      if low < 0xdc00 || low > 0xdfff {
        return false
      }
      i = i + 2
    } else if value >= 0xdc00 && value <= 0xdfff {
      return false
    } else {
      i = i + 1
    }
  }
  true
}

///|
pub fn validate_identity(name : String) -> Unit raise ArgueError {
  if name.is_empty() {
    raise ArgueError("E_NAME: empty identity")
  }
  if name.length() > 256 {
    raise ArgueError("E_NAME: identity exceeds 256 UTF-16 units")
  }
  if !valid_unicode(name) {
    raise ArgueError("E_UNICODE: unpaired surrogate in identity")
  }
  let mut nonblank = false
  for c in name {
    if c < ' ' || c == '\u007f' {
      raise ArgueError("E_NAME: control character in identity")
    }
    if c != ' ' {
      nonblank = true
    }
  }
  if !nonblank {
    raise ArgueError("E_NAME: blank identity")
  }
}
