///|
fn main raise {
  let model = @argue.NamedFramework::new(
    ["export-request", "default-restriction", "reviewed-exception"],
    [
      ("default-restriction", "export-request"),
      ("reviewed-exception", "default-restriction"),
    ],
  )
  let before = model.framework().solve(@argue.Grounded)
  assert_eq(model.query_name(before, "export-request").skeptical(), @argue.Yes)
  let revised = model.patched([
    @argue.AddArgument("exception-revoked"),
    @argue.AddAttack("exception-revoked", "reviewed-exception"),
  ])
  let after = revised.framework().solve(@argue.Grounded)
  assert_eq(revised.query_name(after, "export-request").credulous(), @argue.No)
  println(
    @argue.canonical_json(
      model.compare_revision(revised, @argue.Grounded).to_json(),
    ),
  )
}
