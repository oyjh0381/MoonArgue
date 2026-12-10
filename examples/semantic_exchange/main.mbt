///|
fn main raise {
  let model = @argue.NamedFramework::new(["a", "b", "c", "d"], [
    ("a", "c"),
    ("a", "d"),
    ("b", "b"),
    ("b", "d"),
    ("c", "a"),
  ])
  let graph = model.framework()
  assert_eq(graph.solve(@argue.Preferred).extension_count(), 2)
  assert_eq(graph.solve(@argue.SemiStable).extensions()[0].nodes(), [0])
  assert_eq(graph.solve(@argue.Stage).extension_count(), 2)
  assert_eq(graph.solve(@argue.Stable).extension_count(), 0)
  assert_eq(graph.solve(@argue.Ideal).extensions()[0].nodes(), [])
  for semantics in [@argue.SemiStable, @argue.Stage, @argue.Ideal] {
    let report = graph.solve_components(semantics)
    let family = report.extensions().map(s => model.describe(s.nodes()))
    assert_eq(model.verify_family(semantics, family).soundness(), @argue.Yes)
    println(@argue.canonical_json(report.to_json(model)))
  }
  let limited = graph.solve(@argue.Stage, limits={
    ..@argue.SearchLimits::default(),
    max_steps: 1,
  })
  assert_false(limited.is_exhaustive())
  assert_eq(limited.query(0).credulous(), @argue.Unknown)
  println(
    "A search limit is unknown; a complete stable search with zero extensions is no-extensions.",
  )
}
