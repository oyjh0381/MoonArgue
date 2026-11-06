///|
test "proof slices include defence dependencies and expose truncation" {
  let g = Framework::new(5, [(0, 1), (1, 2), (2, 3), (3, 4)]).unwrap()
  let trace = g.grounded_trace()
  assert_eq(trace.proof_slice(4).nodes(), [0, 1, 2, 3, 4])
  assert_true(!trace.proof_slice(4, max_nodes=2).is_complete())
  let model = NamedFramework::new(["a", "b"], [("a", "b"), ("b", "a")])
  ignore(model.explain("a", Preferred).to_json())
}
