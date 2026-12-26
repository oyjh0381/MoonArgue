///|
fn main raise {
  // Each deployment unit has a mutually exclusive pair of plans.
  let graph = @argue.Framework::new(160, Array::makei(160, i => (i, i ^ 1))).unwrap()
  let all = graph.extension_index(@argue.Preferred)
  let baseline = @argue.ArgumentSet::from_nodes(
    160,
    Array::makei(80, i => i * 2),
  )
  let options = all.restrict(
    @argue.ArgumentSet::from_nodes(160, [1]),
    @argue.ArgumentSet::from_nodes(160, [3]),
  )
  let nearest = options.nearest(baseline).unwrap()
  assert_eq(all.count(), Some(1208925819614629174706176N))
  assert_eq(options.count(), Some(302231454903657293676544N))
  assert_eq(options.support_count(4), Some(151115727451828646838272N))
  assert_eq(options.acceptance(1), (@argue.Yes, @argue.Yes))
  assert_eq(nearest.difference(baseline).nodes(), [1])
  assert_eq(baseline.difference(nearest).nodes(), [0])
  assert_true(graph.is_stable(options.at(0N).unwrap()))
  let rank = options.rank_of(nearest).unwrap()
  assert_eq(options.at(rank).unwrap().nodes(), nearest.nodes())
  assert_eq(options.rank_of(baseline), None)
  // With only two units configured, the other 78 have two equally good choices.
  let partial = @argue.ArgumentSet::from_nodes(160, [1, 2])
  let repairs = options.nearest_index(partial)
  assert_eq(repairs.count(), options.count())
  assert_eq(repairs.support_count(4), options.support_count(4))
  assert_eq(repairs.acceptance(2), (@argue.Yes, @argue.Yes))
  println("Equally close completions: " + repairs.count().unwrap().to_string())
  println("Preferred plans: " + all.count().unwrap().to_string())
  println("After fixing two units: " + options.count().unwrap().to_string())
  println(
    "Nearest plan replaces 0 with 1. Index steps: " + all.steps().to_string(),
  )
}
