///|
test "components preserve cycles and condensation is acyclic" {
  let g = Framework::new(6, [(0, 1), (1, 0), (1, 2), (2, 3), (3, 2), (4, 4)]).unwrap()
  assert_eq(g.components(), [[0, 1, 2, 3], [4], [5]])
  assert_eq(g.strong_components(), [[0, 1], [2, 3], [4], [5]])
  let c = g.condensation()
  assert_eq(c.component_of(3), 1)
  assert_eq(c.graph().edges(), [(0, 1)])
  assert_true(c.graph().is_acyclic())
  assert_true(!g.is_acyclic())
  assert_eq(Framework::new(0, []).unwrap().strong_components(), [])
}
