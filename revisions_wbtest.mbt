///|
test "revision diff is identity based and replayable despite reordering" {
  let before = NamedFramework::new(["a", "b"], [("a", "b")])
  let reordered = NamedFramework::new(["b", "a"], [("a", "b")])
  assert_true(before.diff(reordered).is_structurally_equal())
  let after = NamedFramework::new(["b", "c"], [("c", "b")])
  let delta = before.diff(after)
  assert_true(
    before.patched(delta.changes()).diff(after).is_structurally_equal(),
  )
  assert_true(before.compare_revision(after, Preferred).is_exhaustive())
  ignore(before.compare_revision(after, Grounded).to_json())
}
