///|
/// Weak components in ascending smallest-node order, each internally sorted.
pub fn Framework::components(self : Framework) -> Array[Array[Int32]] {
  let seen = Array::make(self.size(), false)
  let result = []
  for root = 0; root < self.size(); root = root + 1 {
    if seen[root] {
      continue
    }
    let queue = [root]
    seen[root] = true
    let mut head = 0
    while head < queue.length() {
      let node = queue[head]
      head = head + 1
      for neighbor in self.outgoing[node] {
        if !seen[neighbor] {
          seen[neighbor] = true
          queue.push(neighbor)
        }
      }
      for neighbor in self.incoming[node] {
        if !seen[neighbor] {
          seen[neighbor] = true
          queue.push(neighbor)
        }
      }
    }
    queue.sort()
    result.push(queue)
  }
  result
}

///|
/// Iterative Kosaraju decomposition; no recursion even for long chains.
pub fn Framework::strong_components(self : Framework) -> Array[Array[Int32]] {
  let seen = Array::make(self.size(), false)
  let finished = []
  for root = 0; root < self.size(); root = root + 1 {
    if seen[root] {
      continue
    }
    seen[root] = true
    let stack = [(root, 0)]
    while !stack.is_empty() {
      let top = stack.length() - 1
      let (node, next) = stack[top]
      if next >= self.outgoing[node].length() {
        ignore(stack.pop())
        finished.push(node)
      } else {
        stack[top] = (node, next + 1)
        let child = self.outgoing[node][next]
        if !seen[child] {
          seen[child] = true
          stack.push((child, 0))
        }
      }
    }
  }
  seen.fill(false)
  let result = []
  for i = finished.length() - 1; i >= 0; i = i - 1 {
    let root = finished[i]
    if seen[root] {
      continue
    }
    let component = []
    let stack = [root]
    seen[root] = true
    while !stack.is_empty() {
      let node = stack.pop().unwrap()
      component.push(node)
      for child in self.incoming[node] {
        if !seen[child] {
          seen[child] = true
          stack.push(child)
        }
      }
    }
    component.sort()
    result.push(component)
  }
  result.sort_by((a, b) => a[0].compare(b[0]))
  result
}

///|
pub struct Condensation {
  priv groups : Array[Array[Int32]]
  priv membership : Array[Int32]
  priv dag : Framework
}

///|
pub fn Framework::condensation(self : Framework) -> Condensation {
  let groups = self.strong_components()
  let membership = Array::make(self.size(), -1)
  for i = 0; i < groups.length(); i = i + 1 {
    for node in groups[i] {
      membership[node] = i
    }
  }
  let edges = []
  for edge in self.attacks {
    let source = membership[edge.0]
    let target = membership[edge.1]
    if source != target {
      edges.push((source, target))
    }
  }
  { groups, membership, dag: Framework::new(groups.length(), edges).unwrap(), }
}

///|
pub fn Condensation::groups(self : Condensation) -> Array[Array[Int32]] {
  self.groups.map(g => g.copy())
}

///|
pub fn Condensation::component_of(
  self : Condensation,
  node : Int32,
) -> Int32 raise ArgueError {
  if node < 0 || node >= self.membership.length() {
    raise ArgueError("E_NODE: condensation membership outside framework")
  }
  self.membership[node]
}

///|
pub fn Condensation::graph(self : Condensation) -> Framework {
  self.dag
}

///|
pub fn Framework::topological_order(self : Framework) -> Array[Int32]? {
  let counts = Array::makei(self.size(), i => self.incoming[i].length())
  let queue = self.unattacked()
  let mut head = 0
  while head < queue.length() {
    let node = queue[head]
    head = head + 1
    for child in self.outgoing[node] {
      counts[child] = counts[child] - 1
      if counts[child] == 0 {
        queue.push(child)
      }
    }
  }
  if queue.length() == self.size() {
    Some(queue)
  } else {
    None
  }
}

///|
pub fn Framework::is_acyclic(self : Framework) -> Bool {
  self.topological_order() is Some(_)
}
