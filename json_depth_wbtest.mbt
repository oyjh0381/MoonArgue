///|
test "JSON nesting preflight preserves limits and escaped delimiters" {
  let mut text = "0"
  for _ in 0..<64 {
    text = "[" + text + "]"
  }
  assert_true(json_depth_ok(text, 64))
  assert_false(json_depth_ok("[" + text + "]", 64))
  let escaped_text = Json::array([Json::string("\"[[[{{{")]).stringify()
  assert_true(json_depth_ok(escaped_text, 64))
}

///|
test "request and response parsers retain distinct depth error codes" {
  let mut text = "0"
  for _ in 0..<64 {
    text = "[" + text + "]"
  }
  ignore(parse_json_text(text))
  ignore(parse_response_json(text))
  assert_true(
    try {
      ignore(parse_json_text("[" + text + "]"))
      false
    } catch {
      error => error.code() == "E_JSON"
    },
  )
  assert_true(
    try {
      ignore(parse_response_json("[" + text + "]"))
      false
    } catch {
      error => error.code() == "E_RESPONSE"
    },
  )
}
