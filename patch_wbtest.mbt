///|
test "ordered patch transactions preserve source and drop incident edges" {
  let original = NamedFramework::new(["a", "b"], [("a", "b")])
  let changes = [RemoveArgument("a"), AddArgument("c"), AddAttack("c", "b")]
  let updated = original.patched(changes_from_json(changes_to_json(changes)))
  assert_eq(original.named_edges(), [("a", "b")])
  assert_eq(updated.names(), ["b", "c"])
  assert_eq(updated.named_edges(), [("c", "b")])
}
