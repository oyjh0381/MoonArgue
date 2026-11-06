///|
test "induced graph maps and independently solved products preserve extensions" {
  let g = Framework::new(5, [(0, 1), (1, 0), (2, 3), (3, 2)]).unwrap()
  let part = g.induced([3, 2])
  assert_eq(part.framework().edges(), [(0, 1), (1, 0)])
  assert_eq(part.original(0), 2)
  assert_eq(part.lift(ArgumentSet::from_nodes(2, [1])).nodes(), [3])
  for sem in [Complete, Stable, Preferred] {
    let direct = g.solve(sem).extensions().map(set_code)
    let product = g.solve_components(sem).extensions().map(set_code)
    direct.sort()
    product.sort()
    assert_eq(direct, product)
  }
}

///|
test "component products never leak partial assignments after truncation" {
  let g = Framework::new(5, [(0, 1), (1, 0), (2, 3), (3, 2)]).unwrap()
  let r = g.solve_components(Stable, limits={
    max_arguments: 5,
    max_steps: 8,
    max_extensions: 100,
  })
  assert_true(!r.is_exhaustive())
  assert_eq(r.extension_count(), 0)
}

///|
test "single-extension component assembly stays inside exact step budget" {
  let g = Framework::new(1, [(0, 0)]).unwrap()
  let search_steps = g.solve(Complete).stats().steps
  let capped = g.solve_components(Complete, limits={
    max_arguments: 1,
    max_steps: search_steps,
    max_extensions: 10,
  })
  assert_eq(capped.completion(), StepLimit)
  assert_eq(capped.stats().steps, search_steps)
  assert_eq(capped.extension_count(), 0)
  let finished = g.solve_components(Complete, limits={
    max_arguments: 1,
    max_steps: search_steps + 1,
    max_extensions: 10,
  })
  assert_true(finished.is_exhaustive())
  assert_eq(finished.stats().steps, search_steps + 1)
  assert_eq(finished.extensions()[0].nodes(), [])
}
