///|
test "DOT escapes display identities and uses safe internal node IDs" {
  let m = NamedFramework::new(["a\";evil", "b\\line"], [("a\";evil", "b\\line")])
  assert_true(m.to_dot().contains("n0 -> n1"))
  assert_true(m.to_dot().contains("a\\\";evil"))
  assert_true(
    m.explain("a\";evil", Grounded).to_text().contains("Credulous: yes"),
  )
}
