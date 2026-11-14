///|
#derive(Debug)
pub(all) suberror ArgueError {
  ArgueError(String)
}

///|
pub extend ArgueError with Debug::{to_repr}

///|
fn Framework::require_node(
  self : Framework,
  node : Int32,
) -> Unit raise ArgueError {
  if node < 0 || node >= self.argument_count {
    raise ArgueError("E_NODE: argument index outside framework")
  }
}

///|
pub fn Framework::edges(self : Framework) -> Array[(Int32, Int32)] {
  self.attacks.copy()
}

///|
pub fn Framework::edge_count(self : Framework) -> Int32 {
  self.attacks.length()
}

///|
pub fn Framework::attackers(
  self : Framework,
  node : Int32,
) -> Array[Int32] raise ArgueError {
  self.require_node(node)
  self.incoming[node].copy()
}

///|
pub fn Framework::targets(
  self : Framework,
  node : Int32,
) -> Array[Int32] raise ArgueError {
  self.require_node(node)
  self.outgoing[node].copy()
}

///|
pub fn Framework::has_attack(
  self : Framework,
  source : Int32,
  target : Int32,
) -> Bool raise ArgueError {
  self.require_node(source)
  self.require_node(target)
  self.outgoing[source].contains(target)
}

///|
pub fn Framework::unattacked(self : Framework) -> Array[Int32] {
  let result = []
  for node = 0; node < self.size(); node = node + 1 {
    if self.incoming[node].is_empty() {
      result.push(node)
    }
  }
  result
}

///|
pub fn Framework::self_attacking(self : Framework) -> Array[Int32] {
  let result = []
  for node = 0; node < self.size(); node = node + 1 {
    if self.outgoing[node].contains(node) {
      result.push(node)
    }
  }
  result
}

///|
pub fn Framework::isolated(self : Framework) -> Array[Int32] {
  let result = []
  for node = 0; node < self.size(); node = node + 1 {
    if self.incoming[node].is_empty() && self.outgoing[node].is_empty() {
      result.push(node)
    }
  }
  result
}

///|
pub fn Framework::transpose(self : Framework) -> Framework {
  Framework::new(self.size(), self.attacks.map(e => (e.1, e.0))).unwrap()
}
