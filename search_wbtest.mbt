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
