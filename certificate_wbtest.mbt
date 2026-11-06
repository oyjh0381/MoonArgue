///|
test "grounded certificates round trip and reject circular justifications" {
  let m = NamedFramework::new(["a", "b", "c"], [("a", "b"), ("b", "c")])
  let proof = m.graph.grounded_trace().certificate(m)
  assert_true(certificate_from_json(m, proof.to_json()).check().is_valid())
  let cycle = NamedFramework::new(["a", "b"], [("a", "b"), ("b", "a")])
  let forged = certificate_from_json(
    cycle,
    parse_json_text(
      "{\"version\":1,\"kind\":\"grounded\",\"entries\":[{\"argument\":\"a\",\"label\":\"accepted\",\"round\":1,\"witness\":null},{\"argument\":\"b\",\"label\":\"rejected\",\"round\":1,\"witness\":\"a\"}]}",
    ),
  )
  assert_true(!forged.check().is_valid())
}
