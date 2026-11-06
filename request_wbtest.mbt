///|
test "request pipeline exposes incomplete search and structured input errors" {
  let request = "{\"version\":1,\"operation\":\"query\",\"framework\":{\"arguments\":[\"a\",\"b\"],\"attacks\":[[\"a\",\"b\"],[\"b\",\"a\"]]},\"semantics\":\"preferred\",\"argument\":\"a\"}"
  let response = json_object(
    parse_json_text(process_request(request)),
    "response",
  )
  assert_eq(response["ok"], Json::boolean(true))
  assert_eq(response["complete"], Json::boolean(true))
  let error = json_object(
    parse_json_text(process_request_safe("{\"version\":1,\"version\":1}")),
    "error",
  )
  assert_eq(error["ok"], Json::boolean(false))
}
