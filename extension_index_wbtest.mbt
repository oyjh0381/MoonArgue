///|
fn check_index(
  index : ExtensionIndex,
  expected : Array[Int32],
  n : Int32,
) -> Unit raise {
  assert_eq(index.completion(), Exhaustive)
  assert_eq(index.count(), Some(BigInt::from_int(expected.length())))
  let actual = []
  let baseline = ArgumentSet::from_nodes(
    n,
    Array::makei(n, i => i).filter(i => i % 2 == 0),
  )
  let mut best = None
  let mut minimum = n + 1
  for i in 0..<expected.length() {
    let choice = index.at(BigInt::from_int(i)).unwrap()
    actual.push(set_code(choice))
    let distance = choice.difference(baseline).cardinality() +
      baseline.difference(choice).cardinality()
    if distance < minimum {
      best = Some(set_code(choice))
      minimum = distance
    }
  }
  actual.sort()
  expected.sort()
  assert_eq(actual, expected)
  assert_eq(index.nearest(baseline).map(set_code), best)
  assert_true(index.at(BigInt::from_int(expected.length())) is None)
  for j in 0..<n {
    let hits = expected.filter(mask => (mask & (1 << j)) != 0).length()
    assert_eq(index.support_count(j), Some(BigInt::from_int(hits)))
    let verdicts = if expected.is_empty() {
      (NoExtensions, NoExtensions)
    } else {
      (
        if hits > 0 {
          Yes
        } else {
          No
        },
        if hits == expected.length() {
          Yes
        } else {
          No
        },
      )
    }
    assert_eq(index.acceptance(j), verdicts)
  }
}

///|
test "interleaved components and chained conditions preserve identities" {
  let graph = Framework::new(5, [(0, 3), (3, 0), (1, 4), (4, 1)]).unwrap()
  let index = graph.extension_index(Preferred)
  let empty = ArgumentSet::empty(5)
  let first = index.restrict(ArgumentSet::from_nodes(5, [0]), empty)
  let next = first.restrict(empty, ArgumentSet::from_nodes(5, [1]))
  assert_eq(index.count(), Some(4N))
  assert_eq(first.count(), Some(2N))
  assert_eq(next.at(0N).unwrap().nodes(), [0, 2, 4])
  assert_eq(
    index.nearest(empty).unwrap().nodes(),
    index.at(0N).unwrap().nodes(),
  )
  assert_eq(
    first.restrict(empty, ArgumentSet::from_nodes(5, [0])).count(),
    Some(0N),
  )
  assert_true(rejects(() => ignore(index.at(-1N))))
  assert_true(rejects(() => ignore(index.support_count(5))))
  assert_true(rejects(() => ignore(index.nearest(ArgumentSet::empty(4)))))
  assert_true(
    rejects(() => {
      ignore(index.restrict(empty.with_member(0), empty.with_member(0)))
    }),
  )
}

///|
test "failed local searches hide the entire index and preserve budget reasons" {
  let g = Framework::new(4, [(0, 1), (1, 0), (2, 3), (3, 2)]).unwrap()
  for
    (limits, reason) in [
      ({ ..SearchLimits::default(), max_arguments: 1, }, ArgumentLimit),
      ({ ..SearchLimits::default(), max_steps: 1, }, StepLimit),
      ({ ..SearchLimits::default(), max_extensions: 3, }, ExtensionLimit),
    ] {
    let index = g.extension_index(Preferred, limits~)
    assert_eq(index.completion(), reason)
    assert_true(index.count() is None)
    assert_true(index.support_count(0) is None)
    assert_true(index.at(0N) is None)
    assert_true(index.nearest(ArgumentSet::empty(4)) is None)
    assert_eq(index.acceptance(0), (Unknown, Unknown))
  }
  let cap = { ..SearchLimits::default(), max_arguments: 2, }
  assert_eq(g.solve(Ideal, limits=cap).completion(), ArgumentLimit)
  assert_true(g.solve_components(Ideal, limits=cap).is_exhaustive())
}

///|
test "exact support and random access on a product larger than UInt64" {
  let g = Framework::new(160, Array::makei(160, i => (i, i ^ 1))).unwrap()
  let index = g.extension_index(Preferred)
  let count = 1208925819614629174706176N
  assert_eq(index.count(), Some(count))
  assert_eq(index.support_count(159), Some(count / 2N))
  let last = index.at(count - 1N).unwrap()
  assert_eq(last.nodes(), Array::makei(80, i => 2 * i))
  assert_eq(index.nearest(last).unwrap().nodes(), last.nodes())
  assert_true(g.is_stable(last))
  assert_eq(
    index
    .restrict(ArgumentSet::from_nodes(160, [0, 1]), ArgumentSet::empty(160))
    .count(),
    Some(0N),
  )
}
