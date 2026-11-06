///|
test "labelling audit distinguishes complete from grounded and stable" {
  let g = Framework::new(2, [(0, 1), (1, 0)]).unwrap()
  let one = g.audit_labelling([Accepted, Rejected])
  assert_true(one.is_complete())
  assert_true(one.is_stable())
  assert_true(!one.is_grounded())
  assert_eq(one.extension().nodes(), [0])
  assert_true(g.audit_labelling([Undecided, Undecided]).is_grounded())
  assert_true(!g.audit_labelling([Accepted, Accepted]).is_complete())
}
