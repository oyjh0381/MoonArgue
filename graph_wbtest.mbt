///|
test "canonical graph snapshots have set semantics" {
  let g = Framework::new(3, [(2, 1), (0, 1), (2, 1)]).unwrap()
  assert_eq(g.edges(), [(0, 1), (2, 1)])
  assert_eq(g.edge_count(), 2)
  assert_eq(g.attackers(1), [0, 2])
  let copy = g.attackers(1)
  copy.clear()
  assert_eq(g.attackers(1), [0, 2])
  assert_eq(g.unattacked(), [0, 2])
  assert_eq(g.transpose().targets(1), [0, 2])
  assert_eq(g.transpose().transpose().edges(), g.edges())
  assert_eq(g.isolated(), [])
  assert_eq(g.self_attacking(), [])
  assert_true(g.has_attack(2, 1))
}
