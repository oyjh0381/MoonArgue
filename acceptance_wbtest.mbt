///|
test "witness and counterexample establish different acceptance notions" {
  let r = Framework::new(2, [(0, 1), (1, 0)]).unwrap().solve(Preferred)
  let q = r.query(0)
  assert_eq(q.credulous(), Yes)
  assert_eq(q.skeptical(), No)
  assert_eq(q.witness().unwrap().nodes(), [0])
  assert_eq(q.counterexample().unwrap().nodes(), [1])
  assert_eq(r.known_union().nodes(), [0, 1])
  assert_eq(r.known_intersection().unwrap().nodes(), [])
}

///|
test "no stable extensions never implies universal acceptance" {
  let r = Framework::new(1, [(0, 0)]).unwrap().solve(Stable)
  assert_eq(r.query(0).credulous(), NoExtensions)
  assert_eq(r.query(0).skeptical(), NoExtensions)
  assert_true(r.known_intersection() is None)
}

///|
test "unfinished searches preserve unknown conclusions" {
  let r = Framework::new(2, [(0, 1), (1, 0)])
    .unwrap()
    .solve(Preferred, limits={
      max_arguments: 2,
      max_steps: 2,
      max_extensions: 10,
    })
  assert_eq(r.query(0).credulous(), Unknown)
  assert_eq(r.query(0).skeptical(), Unknown)
}
