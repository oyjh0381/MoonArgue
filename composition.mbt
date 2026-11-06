///|
/// Exact-identity union of explicitly named sources. It never infers whether
/// differently named claims refer to the same real-world assertion.
pub struct ComposedFramework {
  priv model : NamedFramework
  priv mappings : Array[Array[Int32]]
  priv origins : Array[Array[Int32]]
  priv edge_origins : Map[(Int32, Int32), Array[Int32]]
}

///|
pub fn compose_frameworks(
  sources : Array[NamedFramework],
) -> ComposedFramework raise ArgueError {
  if sources.is_empty() || sources.length() > 1000 {
    raise ArgueError("E_LIMIT: composition needs 1..1000 sources")
  }
  let names = []
  let index : Map[String, Int32] = Map([])
  let mappings = []
  let origins : Array[Array[Int32]] = []
  let edges = []
  let edge_origins : Map[(Int32, Int32), Array[Int32]] = Map([])
  let mut input_arguments = 0
  let mut input_edges = 0
  for source_index = 0
      source_index < sources.length()
      source_index = source_index + 1 {
    let source = sources[source_index]
    input_arguments = input_arguments + source.graph.size()
    input_edges = input_edges + source.graph.edge_count()
    if input_arguments > 100000 || input_edges > 1000000 {
      raise ArgueError("E_LIMIT: aggregate composition input too large")
    }
    let mapping = []
    for name in source.names {
      let node = match index.get(name) {
        Some(existing) => existing
        None => {
          let next = names.length()
          index[name] = next
          names.push(name)
          origins.push([])
          next
        }
      }
      origins[node].push(source_index)
      mapping.push(node)
    }
    for edge in source.graph.attacks {
      let mapped = (mapping[edge.0], mapping[edge.1])
      match edge_origins.get(mapped) {
        Some(existing) => existing.push(source_index)
        None => {
          edge_origins[mapped] = [source_index]
          edges.push(mapped)
        }
      }
    }
    mappings.push(mapping)
  }
  let model = NamedFramework::new(
    names,
    edges.map(e => (names[e.0], names[e.1])),
  )
  { model, mappings, origins, edge_origins, }
}

///|
pub fn ComposedFramework::framework(self : ComposedFramework) -> NamedFramework {
  self.model
}

///|
fn ComposedFramework::require_source(
  self : ComposedFramework,
  source : Int32,
) -> Unit raise ArgueError {
  if source < 0 || source >= self.mappings.length() {
    raise ArgueError("E_SOURCE: composition source index outside range")
  }
}

///|
pub fn ComposedFramework::mapping(
  self : ComposedFramework,
  source : Int32,
) -> Array[Int32] raise ArgueError {
  self.require_source(source)
  self.mappings[source].copy()
}

///|
pub fn ComposedFramework::argument_origins(
  self : ComposedFramework,
  name : String,
) -> Array[Int32] raise ArgueError {
  self.origins[self.model.require(name)].copy()
}

///|
pub fn ComposedFramework::attack_origins(
  self : ComposedFramework,
  source : String,
  target : String,
) -> Array[Int32] raise ArgueError {
  let a = self.model.require(source)
  let b = self.model.require(target)
  match self.edge_origins.get((a, b)) {
    Some(origins) => origins.copy()
    None => []
  }
}

///|
/// Identity translation only: a lifted set need not stay admissible after union.
pub fn ComposedFramework::lift(
  self : ComposedFramework,
  source : Int32,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.require_source(source)
  let mapping = self.mappings[source]
  if set.capacity != mapping.length() {
    raise ArgueError("E_SIZE: source set universe differs")
  }
  ArgumentSet::from_nodes(
    self.model.graph.size(),
    set.nodes().map(i => mapping[i]),
  )
}

///|
pub fn ComposedFramework::project(
  self : ComposedFramework,
  source : Int32,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.require_source(source)
  self.model.graph.require_set(set)
  let mapping = self.mappings[source]
  let selected = []
  for i = 0; i < mapping.length(); i = i + 1 {
    if set.member_unchecked(mapping[i]) {
      selected.push(i)
    }
  }
  ArgumentSet::from_nodes(mapping.length(), selected)
}

///|
pub fn ComposedFramework::to_json(
  self : ComposedFramework,
) -> Json raise ArgueError {
  require_renderable(self.model.graph)
  let nodes = []
  for i = 0; i < self.model.names.length(); i = i + 1 {
    nodes.push(
      Json::object(
        Map([
          ("argument", Json::string(self.model.names[i])),
          ("sourceIndices", jints(self.origins[i])),
        ]),
      ),
    )
  }
  let edges = []
  for edge in self.model.graph.attacks {
    edges.push(
      Json::object(
        Map([
          ("source", Json::string(self.model.names[edge.0])),
          ("target", Json::string(self.model.names[edge.1])),
          ("sourceIndices", jints(self.edge_origins[edge])),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("framework", self.model.to_json()),
      ("sourceCount", jint(self.mappings.length())),
      ("argumentOrigins", Json::array(nodes)),
      ("attackOrigins", Json::array(edges)),
    ]),
  )
}
