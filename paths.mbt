///|
pub struct Reachability {
  priv graph : Framework
  priv source : Int32
  priv reverse : Bool
  priv distances : Array[Int32]
  priv parents : Array[Int32]
}

///|
pub fn Framework::reachability(
  self : Framework,
  source : Int32,
  reverse~ : Bool = false,
) -> Reachability raise ArgueError {
  self.require_node(source)
  let distances = Array::make(self.size(), -1)
  let parents = Array::make(self.size(), -1)
  let queue = [source]
  distances[source] = 0
  let mut head = 0
  while head < queue.length() {
    let node = queue[head]
    head = head + 1
    let neighbors = if reverse {
      self.incoming[node]
    } else {
      self.outgoing[node]
    }
    for neighbor in neighbors {
      if distances[neighbor] < 0 {
        distances[neighbor] = distances[node] + 1
        parents[neighbor] = node
        queue.push(neighbor)
      }
    }
  }
  { graph: self, source, reverse, distances, parents, }
}

///|
pub fn Reachability::nodes(self : Reachability) -> Array[Int32] {
  let result = []
  for node = 0; node < self.distances.length(); node = node + 1 {
    if self.distances[node] >= 0 {
      result.push(node)
    }
  }
  result
}

///|
pub fn Reachability::distance(
  self : Reachability,
  node : Int32,
) -> Int32? raise ArgueError {
  self.graph.require_node(node)
  if self.distances[node] < 0 {
    None
  } else {
    Some(self.distances[node])
  }
}

///|
/// In reverse mode the returned sequence follows incoming edges from source.
pub fn Reachability::path(
  self : Reachability,
  node : Int32,
) -> Array[Int32]? raise ArgueError {
  self.graph.require_node(node)
  if self.distances[node] < 0 {
    return None
  }
  let reversed = []
  let mut current = node
  while current != self.source {
    reversed.push(current)
    current = self.parents[current]
  }
  reversed.push(self.source)
  let result = []
  for i = reversed.length() - 1; i >= 0; i = i - 1 {
    result.push(reversed[i])
  }
  Some(result)
}

///|
pub fn Framework::ancestors(
  self : Framework,
  node : Int32,
) -> Array[Int32] raise ArgueError {
  self.reachability(node, reverse=true).nodes()
}

///|
pub fn Framework::descendants(
  self : Framework,
  node : Int32,
) -> Array[Int32] raise ArgueError {
  self.reachability(node).nodes()
}

///|
/// A predecessor-closed view for grounded explanations, including the target.
pub fn Framework::influence_cone(
  self : Framework,
  node : Int32,
) -> Subframework raise ArgueError {
  self.induced(self.ancestors(node))
}

///|
pub fn Reachability::to_json(
  self : Reachability,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: reachability belongs to another graph")
  }
  let distances = []
  for node in self.nodes() {
    distances.push(
      Json::object(
        Map([
          ("argument", Json::string(model.name(node))),
          ("distance", jint(self.distances[node])),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("source", Json::string(model.name(self.source))),
      (
        "direction",
        Json::string(if self.reverse { "incoming" } else { "outgoing" }),
      ),
      ("reachable", Json::array(distances)),
    ]),
  )
}

///|
pub fn Framework::cycle_witness(self : Framework) -> Array[Int32]? {
  let colors = Array::make(self.size(), 0)
  for root = 0; root < self.size(); root = root + 1 {
    if colors[root] != 0 {
      continue
    }
    colors[root] = 1
    let stack = [(root, 0)]
    while !stack.is_empty() {
      let top = stack.length() - 1
      let (node, next) = stack[top]
      if next >= self.outgoing[node].length() {
        colors[node] = 2
        ignore(stack.pop())
      } else {
        stack[top] = (node, next + 1)
        let child = self.outgoing[node][next]
        if colors[child] == 0 {
          colors[child] = 1
          stack.push((child, 0))
        } else if colors[child] == 1 {
          let cycle = []
          let mut recording = false
          for frame in stack {
            if frame.0 == child {
              recording = true
            }
            if recording {
              cycle.push(frame.0)
            }
          }
          cycle.push(child)
          return Some(cycle)
        }
      }
    }
  }
  None
}
