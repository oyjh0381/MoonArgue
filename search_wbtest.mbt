///|
test "mutual attack separates grounded complete and maximal extensions" {
  let g = Framework::new(2, [(0, 1), (1, 0)]).unwrap()
  assert_eq(g.solve(Grounded).extensions().map(s => s.nodes()), [[]])
  assert_eq(g.solve(Complete).extensions().map(s => s.nodes()), [[], [1], [0]])
  assert_eq(g.solve(Preferred).extensions().map(s => s.nodes()), [[1], [0]])
  assert_eq(g.solve(Stable).extensions().map(s => s.nodes()), [[1], [0]])
  assert_true(g.solve(Complete).is_exhaustive())
}

///|
test "odd attack cycle has no stable extension and empty graph has one" {
  let g = Framework::new(3, [(0, 1), (1, 2), (2, 0)]).unwrap()
  assert_eq(g.solve(Stable).extension_count(), 0)
  assert_eq(g.solve(Preferred).extensions().map(s => s.nodes()), [[]])
  assert_eq(
    Framework::new(0, [])
    .unwrap()
    .solve(Stable)
    .extensions()
    .map(s => s.nodes()),
    [[]],
  )
}

///|
test "truncation is explicit and preferred candidates are withheld" {
  let g = Framework::new(2, [(0, 1), (1, 0)]).unwrap()
  let tiny = { max_arguments: 2, max_steps: 100, max_extensions: 1, }
  assert_eq(g.solve(Complete, limits=tiny).completion(), ExtensionLimit)
  let preferred = g.solve(Preferred, limits=tiny)
  assert_eq(preferred.completion(), ExtensionLimit)
  assert_eq(preferred.extension_count(), 0)
  let stopped = g.solve(Stable, limits={
    max_arguments: 2,
    max_steps: 1,
    max_extensions: 10,
  })
  assert_eq(stopped.completion(), StepLimit)
}

///|
test "legal but over-budget components do not turn into input errors" {
  let g = Framework::new(3, [(1, 2), (2, 1)]).unwrap()
  let limits = { ..SearchLimits::default(), max_arguments: 1, }
  for sem in [Complete, Preferred, Stable, SemiStable, Stage, Ideal] {
    for result in [g.solve(sem, limits~), g.solve_components(sem, limits~)] {
      assert_eq(result.completion(), ArgumentLimit)
      assert_eq(result.extension_count(), 0)
      assert_eq(result.query(1).skeptical(), Unknown)
    }
    assert_eq(g.decide(1, sem, Credulous, limits~).verdict(), Unknown)
  }
  assert_true(g.solve(Grounded, limits~).is_exhaustive())
  assert_true(
    rejects(() => {
      ignore(g.solve(Preferred, limits={ ..limits, max_arguments: 257, }))
    }),
  )
}
