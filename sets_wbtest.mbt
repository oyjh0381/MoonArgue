///|
test "packed sets handle word boundaries and persistent updates" {
  let a = ArgumentSet::from_nodes(65, [0, 31, 32, 64])
  let b = ArgumentSet::from_nodes(65, [31, 63])
  assert_eq(a.cardinality(), 4)
  assert_eq(a.intersection(b).nodes(), [31])
  assert_eq(a.difference(b).nodes(), [0, 32, 64])
  assert_eq(a.union(b).nodes(), [0, 31, 32, 63, 64])
  assert_eq(a.complement().cardinality(), 61)
  assert_true(a.complement().complement().same_members(a))
  assert_true(a.with_member(1).without_member(1).same_members(a))
  assert_true(a.subset_of(a.union(b)))
  assert_eq(ArgumentSet::empty(0).complement().nodes(), [])
}
