///|
test "source composition preserves explicit identity provenance" {
  let a = NamedFramework::new(["claim", "correction"], [("correction", "claim")])
  let b = NamedFramework::new(["correction", "retraction"], [
    ("retraction", "correction"),
  ])
  let joined = compose_frameworks([a, b])
  assert_eq(joined.framework().names(), ["claim", "correction", "retraction"])
  assert_eq(joined.argument_origins("correction"), [0, 1])
  assert_eq(joined.attack_origins("correction", "claim"), [0])
  let set = ArgumentSet::from_nodes(2, [0])
  assert_true(joined.project(0, joined.lift(0, set)).same_members(set))
  assert_eq(joined.framework().graph.grounded(), [Accepted, Rejected, Accepted])
}
