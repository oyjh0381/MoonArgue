///|
fn main raise {
  let bulletin = @argue.NamedFramework::new(
    ["release-date-claim", "correction"],
    [("correction", "release-date-claim")],
  )
  let retraction = @argue.NamedFramework::new(
    ["correction", "correction-retracted"],
    [("correction-retracted", "correction")],
  )
  let combined = @argue.compose_frameworks([bulletin, retraction])
  assert_eq(combined.argument_origins("correction"), [0, 1])
  let model = combined.framework()
  let report = model.framework().solve(@argue.Grounded)
  assert_eq(
    model.query_name(report, "release-date-claim").skeptical(),
    @argue.Yes,
  )
  println(@argue.canonical_json(combined.to_json()))
  println(@argue.canonical_json(report.to_json(model)))
}
