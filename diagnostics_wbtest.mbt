///|
test "summary handles loops, empty universes and reciprocal attacks" {
  let g = Framework::new(3, [(0, 1), (1, 0), (2, 2)]).unwrap()
  let summary = g.summary()
  assert_eq(summary.reciprocal_pairs, 1)
  assert_eq(summary.self_attacks, 1)
  assert_eq(summary.largest_strong_component, 2)
  assert_true(!summary.acyclic)
  assert_true(Framework::new(0, []).unwrap().summary().acyclic)
}
