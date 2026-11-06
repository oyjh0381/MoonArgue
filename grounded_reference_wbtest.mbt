///|
// Independent specification: iterate Dung's characteristic function from empty.
// This deliberately does not use the implementation's source elimination.
fn reference_grounded(n : Int32, edges : Array[(Int32, Int32)]) -> Array[Label] {
  let mut accepted = Array::make(n, false)
  while true {
    let attacked = Array::make(n, false)
    for edge in edges {
      if accepted[edge.0] {
        attacked[edge.1] = true
      }
    }
    let defended = Array::make(n, true)
    for edge in edges {
      if !attacked[edge.0] {
        defended[edge.1] = false
      }
    }
    if accepted == defended {
      let labels = Array::make(n, Undecided)
      for node = 0; node < n; node = node + 1 {
        if accepted[node] {
          labels[node] = Accepted
        } else if attacked[node] {
          labels[node] = Rejected
        }
      }
      return labels
    }
    accepted = defended
  }
  []
}

///|
test "all 531 directed graphs of up to three nodes match fixed-point semantics" {
  let mut checked = 0
  for n = 0; n <= 3; n = n + 1 {
    let graph_count = 1 << (n * n)
    for bits = 0; bits < graph_count; bits = bits + 1 {
      let edges : Array[(Int32, Int32)] = []
      for source = 0; source < n; source = source + 1 {
        for target = 0; target < n; target = target + 1 {
          if (bits & (1 << (source * n + target))) != 0 {
            edges.push((source, target))
          }
        }
      }
      let actual = Framework::new(n, edges).unwrap().grounded()
      assert_eq(actual, reference_grounded(n, edges))
      checked = checked + 1
    }
  }
  assert_eq(checked, 531)
}
