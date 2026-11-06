///|
test "set predicates distinguish defence, completeness and stability" {
  let g = Framework::new(3, [(0, 1), (1, 2)]).unwrap()
  let s = ArgumentSet::from_nodes(3, [0, 2])
  assert_true(g.admissible(s))
  assert_true(g.is_complete(s))
  assert_true(g.is_stable(s))
  assert_eq(g.defended_by(s).nodes(), [0, 2])
  assert_eq(g.range_of(s).nodes(), [0, 1, 2])
  assert_eq(g.set_from_labels(g.labelling(s)).nodes(), [0, 2])
  assert_true(!g.is_complete(ArgumentSet::from_nodes(3, [0])))
  let odd = Framework::new(3, [(0, 1), (1, 2), (2, 0)]).unwrap()
  assert_true(odd.is_complete(ArgumentSet::empty(3)))
  assert_true(!odd.is_stable(ArgumentSet::empty(3)))
}
