///|
/// A rejected reason has an accepted attacking witness; undecided has no rank.
pub(all) struct GroundedReason {
  argument : Int32
  label : Label
  round : Int32
  attacking_witness : Int32?
}

///|
pub struct GroundedTrace {
  priv graph : Framework
  priv labels : Array[Label]
  priv ranks : Array[Int32]
  priv witnesses : Array[Int32?]
  priv order : Array[Int32]
}

///|
/// Each vertex is settled once; each directed edge is visited a constant number
/// of times. Time and space are O(V+E), without recursive proof construction.
pub fn Framework::grounded_trace(self : Framework) -> GroundedTrace {
  let labels = Array::make(self.size(), Undecided)
  let ranks = Array::make(self.size(), -1)
  let witnesses : Array[Int32?] = Array::make(self.size(), None)
  let remaining = Array::makei(self.size(), i => self.incoming[i].length())
  let latest = Array::make(self.size(), 0)
  let queue = self.unattacked()
  let order = []
  let mut head = 0
  while head < queue.length() {
    let node = queue[head]
    head = head + 1
    if labels[node] != Undecided {
      continue
    }
    labels[node] = Accepted
    ranks[node] = latest[node] + 1
    order.push(node)
    for target in self.outgoing[node] {
      if labels[target] != Undecided {
        continue
      }
      labels[target] = Rejected
      ranks[target] = ranks[node]
      witnesses[target] = Some(node)
      order.push(target)
      for defended in self.outgoing[target] {
        remaining[defended] = remaining[defended] - 1
        latest[defended] = latest[defended].max(ranks[target])
        if remaining[defended] == 0 && labels[defended] == Undecided {
          queue.push(defended)
        }
      }
    }
  }
  { graph: self, labels, ranks, witnesses, order, }
}

///|
pub fn GroundedTrace::labels(self : GroundedTrace) -> Array[Label] {
  self.labels.copy()
}

///|
pub fn GroundedTrace::settlement_order(self : GroundedTrace) -> Array[Int32] {
  self.order.copy()
}

///|
pub fn GroundedTrace::reason(
  self : GroundedTrace,
  node : Int32,
) -> GroundedReason raise ArgueError {
  self.graph.require_node(node)
  {
    argument: node,
    label: self.labels[node],
    round: self.ranks[node],
    attacking_witness: self.witnesses[node],
  }
}

///|
/// One defending accepted witness for each attacker of an accepted argument.
pub fn GroundedTrace::defence(
  self : GroundedTrace,
  node : Int32,
) -> Array[(Int32, Int32)] raise ArgueError {
  self.graph.require_node(node)
  if self.labels[node] != Accepted {
    raise ArgueError(
      "E_PROOF: defence certificate requires an accepted argument",
    )
  }
  let result = []
  for attacker in self.graph.incoming[node] {
    match self.witnesses[attacker] {
      Some(defender) => result.push((attacker, defender))
      None => raise ArgueError("E_PROOF: missing grounded defence witness")
    }
  }
  result
}

///|
pub fn GroundedTrace::verify(self : GroundedTrace) -> Bool raise ArgueError {
  let accepted = self.graph.set_from_labels(self.labels)
  if !self.graph.is_complete(accepted) {
    return false
  }
  for node = 0; node < self.graph.size(); node = node + 1 {
    match self.labels[node] {
      Undecided =>
        if self.ranks[node] != -1 || self.witnesses[node] is Some(_) {
          return false
        }
      Rejected => {
        let witness = match self.witnesses[node] {
          Some(i) => i
          None => return false
        }
        if self.labels[witness] != Accepted ||
          !self.graph.outgoing[witness].contains(node) ||
          self.ranks[witness] != self.ranks[node] {
          return false
        }
      }
      Accepted => {
        if self.ranks[node] < 1 || self.witnesses[node] is Some(_) {
          return false
        }
        for attacker in self.graph.incoming[node] {
          if self.labels[attacker] != Rejected ||
            self.ranks[attacker] >= self.ranks[node] {
            return false
          }
        }
      }
    }
  }
  true
}
