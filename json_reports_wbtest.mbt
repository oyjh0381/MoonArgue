///|
test "named reports encode sound witnesses and key-sorted output" {
  let m = NamedFramework::new(["a", "b"], [("a", "b"), ("b", "a")])
  let value = m.framework().solve(Preferred).to_json(m)
  assert_eq(parse_json_text(canonical_json(value)), value)
  assert_eq(
    canonical_json(Json::object(Map([("z", jint(2)), ("a", jint(1))]))),
    "{\"a\":1,\"z\":2}",
  )
  ignore(m.framework().grounded_trace().to_json(m))
}
