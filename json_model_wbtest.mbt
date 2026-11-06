///|
test "strict JSON framework round trip" {
  let g = parse_framework_json(
    "{\"arguments\":[\"a\",\"b\"],\"attacks\":[[\"a\",\"b\"]]}",
  )
  assert_eq(parse_framework_json(g.to_json_text()).named_edges(), [("a", "b")])
  assert_eq(
    search_limits_from_json(SearchLimits::default().to_json()).max_steps,
    1000000,
  )
}
