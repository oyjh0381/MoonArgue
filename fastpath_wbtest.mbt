///|
test "fully grounded large graphs avoid exponential search and exact-node cap" {
  let edges = Array::makei(9999, i => (i, i + 1))
  let g = Framework::new(10000, edges).unwrap()
  for sem in [Complete, Preferred, Stable, SemiStable, Stage, Ideal] {
    let r = g.solve(sem, limits={
      max_arguments: 1,
      max_steps: 1,
      max_extensions: 1,
    })
    assert_true(r.is_exhaustive())
    assert_eq(r.extension_count(), 1)
    assert_eq(r.extensions()[0].cardinality(), 5000)
  }
}
