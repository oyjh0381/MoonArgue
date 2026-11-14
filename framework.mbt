///|
/// An argument's grounded status. Undecided does not mean false.
#derive(Eq, Debug)
pub(all) enum Label {
  Accepted
  Rejected
  Undecided
}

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
/// Grounded labelling with linear-time attacker-count propagation.
pub fn Framework::grounded(self : Framework) -> Array[Label] {
  self.grounded_trace().labels()
}
