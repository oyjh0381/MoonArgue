///|
pub struct Subframework {
  priv original_size : Int32
  priv original_nodes : Array[Int32]
  priv local_index : Map[Int32, Int32]
  priv graph : Framework
}

///|
/// Induced subgraph with ascending original identities and explicit lifting.
pub fn Framework::induced(
  self : Framework,
  nodes : Array[Int32],
) -> Subframework raise ArgueError {
  let ordered = nodes.copy()
  ordered.sort()
  let local_index : Map[Int32, Int32] = Map([])
  for i = 0; i < ordered.length(); i = i + 1 {
    self.require_node(ordered[i])
    if local_index.contains(ordered[i]) {
      raise ArgueError("E_DUPLICATE: repeated induced argument")
    }
    local_index[ordered[i]] = i
  }
  let edges = []
  for source in ordered {
    for target in self.outgoing[source] {
      match local_index.get(target) {
        Some(b) => edges.push((local_index[source], b))
        None => ()
      }
    }
  }
  {
    original_size: self.size(),
    original_nodes: ordered,
    local_index,
    graph: Framework::new(ordered.length(), edges).unwrap(),
  }
}

///|
pub fn Subframework::framework(self : Subframework) -> Framework {
  self.graph
}

///|
pub fn Subframework::original_nodes(self : Subframework) -> Array[Int32] {
  self.original_nodes.copy()
}

///|
pub fn Subframework::original(
  self : Subframework,
  node : Int32,
) -> Int32 raise ArgueError {
  self.graph.require_node(node)
  self.original_nodes[node]
}

///|
pub fn Subframework::local_node(
  self : Subframework,
  original : Int32,
) -> Int32? {
  self.local_index.get(original)
}

///|
pub fn Subframework::lift(
  self : Subframework,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.graph.require_set(set)
  ArgumentSet::from_nodes(
    self.original_size,
    set.nodes().map(i => self.original_nodes[i]),
  )
}

///|
pub fn Subframework::project(
  self : Subframework,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  if set.capacity != self.original_size {
    raise ArgueError("E_SIZE: projection source universe differs")
  }
  let result = ArgumentSet::empty(self.graph.size())
  for i = 0; i < self.original_nodes.length(); i = i + 1 {
    if set.member_unchecked(self.original_nodes[i]) {
      result.insert_unchecked(i)
    }
  }
  result
}

///|
pub fn NamedFramework::induced_names(
  self : NamedFramework,
  names : Array[String],
) -> NamedFramework raise ArgueError {
  let part = self.graph.induced(self.resolve(names))
  let local_names = self.describe(part.original_nodes)
  NamedFramework::new(
    local_names,
    part.graph.attacks.map(e => (local_names[e.0], local_names[e.1])),
  )
}

///|
pub fn Framework::without(
  self : Framework,
  nodes : Array[Int32],
) -> Subframework raise ArgueError {
  self.induced(ArgumentSet::from_nodes(self.size(), nodes).complement().nodes())
}

///|
/// Weak components can be solved independently; SCCs generally cannot.
pub fn Framework::solve_components(
  self : Framework,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> SearchReport raise ArgueError {
  limits.validate()
  if semantics == Grounded {
    return self.solve(Grounded, limits~)
  }
  if self.is_stable(self.grounded_set()) {
    return self.solve(semantics, limits~)
  }
  let groups = self.components()
  let mut family = [ArgumentSet::empty(self.size())]
  let forced_nodes = []
  let mut total_steps = 0
  let mut total_leaves = 0
  let mut total_pruned = 0
  let mut completion = Exhaustive
  for group in groups {
    if total_steps >= limits.max_steps {
      completion = StepLimit
      break
    }
    let part = self.induced(group)
    let result = part.graph.solve(semantics, limits={
      max_arguments: limits.max_arguments,
      max_steps: limits.max_steps - total_steps,
      max_extensions: limits.max_extensions,
    })
    let stats = result.stats()
    total_steps = total_steps + stats.steps
    total_leaves = total_leaves + stats.leaves
    total_pruned = total_pruned + stats.conflicts_pruned
    if !result.is_exhaustive() {
      completion = result.completion
      break
    }
    if result.results.is_empty() {
      family = []
      // An exhaustively unsatisfiable component proves no global extension.
      return {
        graph: self,
        semantics,
        completion: Exhaustive,
        results: [],
        statistics: {
          steps: total_steps,
          leaves: total_leaves,
          conflicts_pruned: total_pruned,
        },
      }
    }
    if result.results.length() == 1 {
      if total_steps >= limits.max_steps {
        completion = StepLimit
        break
      }
      for node in result.results[0].nodes() {
        forced_nodes.push(part.original(node))
      }
      total_steps = total_steps + 1
      continue
    }
    let combined = []
    for left in family {
      for right in result.results {
        if total_steps >= limits.max_steps {
          completion = StepLimit
          break
        }
        total_steps = total_steps + 1
        if combined.length() >= limits.max_extensions {
          completion = ExtensionLimit
          break
        }
        combined.push(left.union(part.lift(right)))
      }
      if completion != Exhaustive {
        break
      }
    }
    if completion != Exhaustive {
      break
    }
    family = combined
  }
  // Partial component products are not full-framework extensions.
  if completion != Exhaustive {
    family = []
  } else {
    let forced = ArgumentSet::from_nodes(self.size(), forced_nodes)
    let joined = []
    for candidate in family {
      joined.push(candidate.union(forced))
    }
    family = joined
  }
  {
    graph: self,
    semantics,
    completion,
    results: family,
    statistics: {
      steps: total_steps,
      leaves: total_leaves,
      conflicts_pruned: total_pruned,
    },
  }
}
