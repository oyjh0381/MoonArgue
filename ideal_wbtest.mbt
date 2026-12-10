///|
test "ideal agrees with an exhaustive independent admissible-subset definition" {
  for n in 0..<4 {
    for bits in 0..<(1 << (n * n)) {
      let edges = []
      for a in 0..<n {
        for b in 0..<n {
          if (bits & (1 << (a * n + b))) != 0 {
            edges.push((a, b))
          }
        }
      }
      let graph = Framework::new(n, edges).unwrap()
      let result = graph.ideal()
      assert_true(result.basis().is_exhaustive())
      let actual = result.extension().unwrap()
      let family = reference_extensions(n, edges, Preferred)
      let mut common = (1 << n) - 1
      for extension in family {
        common = common & extension
      }
      let mut expected = 0
      for mask in 0..<(1 << n) {
        if (mask & common) != mask {
          continue
        }
        let attacked = Array::make(n, false)
        let mut conflict = false
        for (a, b) in edges {
          if (mask & (1 << a)) != 0 {
            attacked[b] = true
            if (mask & (1 << b)) != 0 {
              conflict = true
            }
          }
        }
        let mut defended = true
        for (a, b) in edges {
          if (mask & (1 << b)) != 0 && !attacked[a] {
            defended = false
          }
        }
        if !conflict && defended {
          expected = expected | mask
        }
      }
      assert_eq(set_code(actual), expected)
      assert_true(graph.admissible(actual))
    }
  }
}

///|
test "ideal withholds a conclusion when preferred enumeration is truncated" {
  let graph = Framework::new(2, [(0, 1), (1, 0)]).unwrap()
  let limited = graph.ideal(limits={ ..SearchLimits::default(), max_steps: 1, })
  assert_false(limited.basis().is_exhaustive())
  assert_true(limited.extension() is None)
  assert_eq(graph.ideal().extension().unwrap().nodes(), [])
}

///|
test "ideal distinguishes defensible consensus from skeptical preferred membership" {
  // a/b are alternative defenders of c against the self-attacking d.
  let graph = Framework::new(4, [(0, 1), (1, 0), (0, 3), (1, 3), (3, 3), (3, 2)]).unwrap()
  assert_eq(graph.grounded_set().nodes(), [])
  // c is skeptically preferred, but cannot defend itself against d.
  assert_eq(graph.ideal().extension().unwrap().nodes(), [])
  let defended = Framework::new(4, [
    (0, 1),
    (1, 0),
    (0, 3),
    (1, 3),
    (3, 3),
    (3, 2),
    (2, 3),
  ]).unwrap()
  assert_eq(defended.grounded_set().nodes(), [])
  assert_eq(defended.ideal().extension().unwrap().nodes(), [2])
}
