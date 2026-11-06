///|
test "extension audit exposes semantic counterexamples" {
  let g = Framework::new(3, [(0, 1), (1, 0), (0, 2), (2, 0)]).unwrap()
  let empty = ArgumentSet::empty(3)
  assert_eq(g.audit_extension(empty, Complete).verdict(), Yes)
  let preferred = g.audit_extension(empty, Preferred)
  assert_eq(preferred.verdict(), No)
  assert_true(preferred.larger_extension() is Some(_))
  assert_eq(
    g.audit_extension(ArgumentSet::from_nodes(3, [0, 1]), Stable).conflicts(),
    [(0, 1), (1, 0)],
  )
  let cert = g.defence_certificate(ArgumentSet::from_nodes(3, [0]), 0)
  assert_true(cert.is_defended())
  assert_eq(cert.witnesses(), [(1, 0), (2, 0)])
}
