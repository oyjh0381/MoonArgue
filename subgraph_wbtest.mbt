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
