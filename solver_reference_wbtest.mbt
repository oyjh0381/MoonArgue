///|
fn set_code(s : ArgumentSet) -> Int32 {
  let mut code = 0
  for node in s.nodes() {
    code = code | (1 << node)
  }
  code
}

///|
// Direct Boolean definitions, independent of packed sets and production DFS.
fn reference_extensions(
  n : Int32,
  edges : Array[(Int32, Int32)],
  semantics : Semantics,
) -> Array[Int32] {
  let complete = []
  let stable = []
  let conflict_free = []
  let admissible = []
  let ranges : Map[Int32, Int32] = Map([])
  for mask = 0; mask < 1 << n; mask = mask + 1 {
    let selected = Array::makei(n, i => (mask & (1 << i)) != 0)
    let mut conflict = false
    let attacked = Array::make(n, false)
    for e in edges {
      if selected[e.0] {
        attacked[e.1] = true
        if selected[e.1] {
          conflict = true
        }
      }
    }
    let mut range = mask
    for i in 0..<n {
      if attacked[i] {
        range = range | (1 << i)
      }
    }
    ranges[mask] = range
    if !conflict {
      conflict_free.push(mask)
    }
    let defended = Array::make(n, true)
    for e in edges {
      if !attacked[e.0] {
        defended[e.1] = false
      }
    }
    if !conflict &&
      Array::makei(n, i => !selected[i] || defended[i]).all(x => x) {
      admissible.push(mask)
    }
    if !conflict && selected == defended {
      complete.push(mask)
    }
    if !conflict && Array::makei(n, i => selected[i] || attacked[i]).all(x => x) {
      stable.push(mask)
    }
  }
  match semantics {
    Complete => complete
    Stable => stable
    Preferred =>
      complete.filter(a => !complete.any(b => a != b && (a & b) == a))
    Grounded => {
      let mut intersection = (1 << n) - 1
      for c in complete {
        intersection = intersection & c
      }
      [intersection]
    }
    Stage | SemiStable => {
      let family = if semantics == Stage { conflict_free } else { complete }
      family.filter(a => {
        !family.any(b => {
          ranges[a] != ranges[b] && (ranges[a] & ranges[b]) == ranges[a]
        })
      })
    }
    Ideal => {
      let preferred = complete.filter(a => {
        !complete.any(b => a != b && (a & b) == a)
      })
      let mut common = (1 << n) - 1
      for extension in preferred {
        common = common & extension
      }
      let mut ideal = 0
      for mask in admissible {
        if (mask & common) == mask {
          ideal = ideal | mask
        }
      }
      [ideal]
    }
  }
}

///|
test "seven semantics and certificates agree with independent small-graph definitions" {
  for n = 0; n <= 3; n = n + 1 {
    for bits = 0; bits < 1 << (n * n); bits = bits + 1 {
      let edges = []
      for a = 0; a < n; a = a + 1 {
        for b = 0; b < n; b = b + 1 {
          if (bits & (1 << (a * n + b))) != 0 {
            edges.push((a, b))
          }
        }
      }
      let g = Framework::new(n, edges).unwrap()
      assert_true(g.grounded_trace().verify())
      for
        semantics in [
          Grounded,
          Complete,
          Preferred,
          Stable,
          SemiStable,
          Stage,
          Ideal,
        ] {
        let actual = g.solve(semantics).extensions().map(set_code)
        actual.sort()
        let expected = reference_extensions(n, edges, semantics)
        let index = g.extension_index(semantics)
        check_index(index, expected, n)
        if n > 1 {
          let view = index.restrict(
            ArgumentSet::from_nodes(n, [0]),
            ArgumentSet::from_nodes(n, [1]),
          )
          check_index(view, expected.filter(mask => (mask & 3) == 1), n)
          assert_eq(index.count(), Some(BigInt::from_int(expected.length())))
        }
        expected.sort()
        assert_eq(actual, expected)
      }
    }
  }
}

///|
test "preferred means inclusion maximal rather than maximum cardinality" {
  let g = Framework::new(3, [(0, 1), (1, 0), (0, 2), (2, 0)]).unwrap()
  let results = g.solve(Preferred).extensions().map(set_code)
  results.sort()
  assert_eq(results, [1, 6])
}
