///|
// Keep the documented limit before allocating a Json tree. The Core parser
// validates full syntax; this preflight only counts unquoted containers.
fn json_depth_ok(text : String, maximum : Int32) -> Bool {
  let mut depth = 0
  let mut quoted = false
  let mut escaped = false
  for c in text {
    if quoted {
      if escaped {
        escaped = false
      } else if c == '\\' {
        escaped = true
      } else if c == '"' {
        quoted = false
      }
    } else if c == '"' {
      quoted = true
    } else if c == '[' || c == '{' {
      depth += 1
      if depth > maximum {
        return false
      }
    } else if c == ']' || c == '}' {
      depth -= 1
    }
  }
  true
}
