///|
test "semantic family comparison distinguishes common and unproven differences" {
  let g = Framework::new(2, [(0, 1), (1, 0)]).unwrap()
  let diff = g.compare_semantics(Complete, Preferred)
  assert_eq(diff.common().length(), 2)
  assert_eq(diff.left_only().unwrap().map(s => s.nodes()), [[]])
  assert_eq(diff.right_only().unwrap().length(), 0)
  let partial = g.compare_semantics(Complete, Preferred, limits={
    max_arguments: 2,
    max_steps: 1,
    max_extensions: 10,
  })
  assert_true(partial.left_only() is None)
  assert_true(!partial.is_exhaustive())
}
