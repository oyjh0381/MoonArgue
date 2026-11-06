///|
fn main raise {
  let model = @argue.NamedFramework::new(
    ["fast-prototype", "security-review", "maintenance-review"],
    [
      ("fast-prototype", "security-review"),
      ("security-review", "fast-prototype"),
      ("fast-prototype", "maintenance-review"),
      ("maintenance-review", "fast-prototype"),
    ],
  )
  let graph = model.framework()
  let report = graph.solve(@argue.Preferred)
  assert_eq(report.extension_count(), 2)
  let target = model.require("security-review")
  assert_eq(report.query(target).credulous(), @argue.Yes)
  assert_eq(report.query(target).skeptical(), @argue.No)
  let selected = graph.solve_conditioned(
    @argue.Preferred,
    @argue.ArgumentSet::from_nodes(graph.size(), [target]),
    @argue.ArgumentSet::empty(graph.size()),
  )
  assert_eq(
    selected.query(model.require("maintenance-review")).skeptical(),
    @argue.Yes,
  )
  println(@argue.canonical_json(report.to_json(model)))
  println(@argue.canonical_json(selected.to_json(model)))
  println(model.to_dot())
}
