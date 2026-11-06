///|
test "hypotheses select original preferred extensions without redefining maximality" {
  let g = Framework::new(3, [(0, 1), (1, 0), (0, 2), (2, 0)]).unwrap()
  let r = g.solve_conditioned(
    Preferred,
    ArgumentSet::from_nodes(3, [1]),
    ArgumentSet::empty(3),
  )
  assert_eq(r.extensions().map(s => s.nodes()), [[1, 2]])
  assert_eq(r.query(2).skeptical(), Yes)
  let impossible = g.solve_conditioned(
    Stable,
    ArgumentSet::from_nodes(3, [0, 1]),
    ArgumentSet::empty(3),
  )
  assert_true(impossible.is_exhaustive())
  assert_eq(impossible.query(0).credulous(), NoExtensions)
}
