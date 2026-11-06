///|
test "empty framework and isolated arguments" {
  assert_eq(Framework::new(0, []).unwrap().grounded(), [])
  assert_eq(Framework::new(2, []).unwrap().grounded(), [Accepted, Accepted])
}

///|
test "defence along a chain" {
  let graph = Framework::new(3, [(0, 1), (1, 2)]).unwrap()
  assert_eq(graph.grounded(), [Accepted, Rejected, Accepted])
}

///|
test "mutual attack and odd cycle remain undecided" {
  assert_eq(Framework::new(2, [(0, 1), (1, 0)]).unwrap().grounded(), [
    Undecided,
    Undecided,
  ])
  assert_eq(Framework::new(3, [(0, 1), (1, 2), (2, 0)]).unwrap().grounded(), [
    Undecided,
    Undecided,
    Undecided,
  ])
}

///|
test "self attack is valid but undecided" {
  assert_eq(Framework::new(1, [(0, 0)]).unwrap().grounded(), [Undecided])
}

///|
test "external unattacked reason resolves a cycle" {
  assert_eq(Framework::new(3, [(0, 1), (1, 0), (2, 0)]).unwrap().grounded(), [
    Rejected,
    Accepted,
    Accepted,
  ])
}

///|
test "invalid inputs and allocation limits" {
  assert_true(Framework::new(-1, []) is Err(_))
  assert_true(Framework::new(100001, []) is Err(_))
  assert_true(Framework::new(0, [(0, 0)]) is Err(_))
  assert_true(Framework::new(1, [(-1, 0)]) is Err(_))
  assert_true(Framework::new(1, [(0, 1)]) is Err(_))
}

///|
test "snapshotted edges and independent result arrays" {
  let edges = [(0, 1)]
  let graph = Framework::new(2, edges).unwrap()
  edges[0] = (1, 0)
  let labels = graph.grounded()
  labels[0] = Undecided
  assert_eq(graph.grounded(), [Accepted, Rejected])
  assert_eq(graph.size(), 2)
}

///|
test "duplicate attacks do not change semantics" {
  assert_eq(Framework::new(2, [(0, 1), (0, 1)]).unwrap().grounded(), [
    Accepted,
    Rejected,
  ])
}
