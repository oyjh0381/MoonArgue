///|
test "shortest paths and influence cones preserve incoming causes" {
  let g = Framework::new(5, [(0, 1), (1, 2), (2, 1), (3, 2)]).unwrap()
  let paths = g.reachability(0)
  assert_eq(paths.path(2), Some([0, 1, 2]))
  assert_eq(paths.distance(4), None)
  assert_eq(g.ancestors(2), [0, 1, 2, 3])
  assert_eq(g.influence_cone(2).original_nodes(), [0, 1, 2, 3])
  assert_eq(g.cycle_witness(), Some([1, 2, 1]))
}
