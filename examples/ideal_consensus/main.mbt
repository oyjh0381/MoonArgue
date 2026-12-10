///|
fn main raise {
  let model = @argue.NamedFramework::new(
    ["proposal-a", "proposal-b", "shared-safeguard", "invalid-objection"],
    [
      ("proposal-a", "proposal-b"),
      ("proposal-b", "proposal-a"),
      ("proposal-a", "invalid-objection"),
      ("proposal-b", "invalid-objection"),
      ("invalid-objection", "invalid-objection"),
      ("invalid-objection", "shared-safeguard"),
      ("shared-safeguard", "invalid-objection"),
    ],
  )
  let report = model.framework().ideal()
  assert_true(report.basis().is_exhaustive())
  assert_eq(report.extension().unwrap().nodes(), [2])
  assert_eq(model.framework().grounded_set().nodes(), [])
  println(
    "The ideal extension retains a defensible shared safeguard across both preferred choices.",
  )
}
