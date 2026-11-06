///|
test "targeted decisions can be conclusive without enumerating the entire family" {
  let g = Framework::new(4, [(0, 1), (1, 0), (2, 3), (3, 2)]).unwrap()
  for sem in [Complete, Stable, Preferred, Grounded] {
    for node = 0; node < 4; node = node + 1 {
      let full = g.solve(sem).query(node)
      assert_eq(g.decide(node, sem, Credulous).verdict(), full.credulous())
      assert_eq(g.decide(node, sem, Skeptical).verdict(), full.skeptical())
    }
  }
  let decision = g.decide(0, Stable, Skeptical)
  assert_eq(decision.completion, WitnessFound)
  assert_eq(decision.verdict(), No)
  assert_true(decision.is_decisive())
}
