///|
/// An argument's grounded status. Undecided does not mean false.
pub enum Label {
  Accepted
  Rejected
  Undecided
} derive(Eq, Debug)

///|
pub extend Label with Eq::{equal, not_equal}

///|
pub extend Label with Debug::{to_repr}

///|
/// A finite directed attack graph. Indices are in [0, argument_count).
/// Construction snapshots the edges so later caller mutations cannot affect it.
pub struct Framework {
  priv argument_count : Int32
  priv attacks : Array[(Int32, Int32)]
  priv incoming : Array[Array[Int32]]
  priv outgoing : Array[Array[Int32]]
}

///|
/// Self attacks and duplicate edges are allowed and have set semantics.
/// Limits bound allocations; exhaustive solvers will need separate work budgets.
pub fn Framework::new(
  argument_count : Int32,
  attacks : Array[(Int32, Int32)],
) -> Result[Framework, String] {
  if argument_count < 0 || argument_count > 100000 {
    return Err("argument count must be between 0 and 100000")
  }
  if attacks.length() > 1000000 {
    return Err("attack count exceeds 1000000")
  }
  for edge in attacks {
    if edge.0 < 0 ||
      edge.0 >= argument_count ||
      edge.1 < 0 ||
      edge.1 >= argument_count {
      return Err("attack endpoint outside argument range")
    }
  }
  let ordered = attacks.copy()
  ordered.sort()
  let unique : Array[(Int32, Int32)] = []
  let incoming = Array::makei(argument_count, _ => [])
  let outgoing = Array::makei(argument_count, _ => [])
  for edge in ordered {
    if unique.is_empty() || unique[unique.length() - 1] != edge {
      unique.push(edge)
      incoming[edge.1].push(edge.0)
      outgoing[edge.0].push(edge.1)
    }
  }
  Ok({ argument_count, attacks: unique, incoming, outgoing, })
}

///|
pub fn Framework::size(self : Framework) -> Int32 {
  self.argument_count
}

///|
/// Baseline grounded labelling by repeated source elimination.
/// Each round accepts all undecided nodes with no non-rejected attacker,
/// then rejects their targets. Cycles without an external defence stay undecided.
/// Worst-case time O(V * (V + E)); working space O(V).
pub fn Framework::grounded(self : Framework) -> Array[Label] {
  let labels = Array::make(self.argument_count, Undecided)
  while true {
    let blocked = Array::make(self.argument_count, false)
    for edge in self.attacks {
      if labels[edge.0] != Rejected {
        blocked[edge.1] = true
      }
    }
    let mut changed = false
    for node = 0; node < self.argument_count; node = node + 1 {
      if labels[node] == Undecided && !blocked[node] {
        labels[node] = Accepted
        changed = true
      }
    }
    if !changed {
      break
    }
    for edge in self.attacks {
      if labels[edge.0] == Accepted {
        labels[edge.1] = Rejected
      }
    }
  }
  labels
}
