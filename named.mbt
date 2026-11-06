///|
/// Stable insertion-ordered identities paired with a finite attack graph.
pub struct NamedFramework {
  priv names : Array[String]
  priv index : Map[String, Int32]
  priv graph : Framework
}

///|
fn valid_name(name : String) -> Bool {
  if !valid_unicode(name) {
    return false
  }
  if name.is_empty() || name.length() > 256 {
    return false
  }
  let mut meaningful = false
  for c in name {
    if c < ' ' || c == '\u007f' {
      return false
    }
    if c != ' ' {
      meaningful = true
    }
  }
  meaningful
}

///|
pub fn NamedFramework::new(
  names : Array[String],
  attacks : Array[(String, String)],
  limits~ : BuildLimits = BuildLimits::default(),
) -> NamedFramework raise ArgueError {
  limits.check(names, attacks.length())
  if names.length() > 100000 || attacks.length() > 1000000 {
    raise ArgueError("E_LIMIT: graph size exceeds construction limits")
  }
  let index : Map[String, Int32] = Map([])
  for i = 0; i < names.length(); i = i + 1 {
    let name = names[i]
    if !valid_name(name) {
      raise ArgueError(
        "E_NAME: identity must be nonblank, printable and at most 256 UTF-16 units",
      )
    }
    if index.contains(name) {
      raise ArgueError("E_DUPLICATE: repeated argument identity")
    }
    index[name] = i
  }
  let edges = []
  for edge in attacks {
    let source = match index.get(edge.0) {
      Some(n) => n
      None => raise ArgueError("E_ENDPOINT: unknown attack source")
    }
    let target = match index.get(edge.1) {
      Some(n) => n
      None => raise ArgueError("E_ENDPOINT: unknown attack target")
    }
    edges.push((source, target))
  }
  let graph = match Framework::new(names.length(), edges) {
    Ok(g) => g
    Err(message) => raise ArgueError(message)
  }
  { names: names.copy(), index, graph, }
}

///|
pub fn NamedFramework::framework(self : NamedFramework) -> Framework {
  self.graph
}

///|
pub fn NamedFramework::names(self : NamedFramework) -> Array[String] {
  self.names.copy()
}

///|
pub fn NamedFramework::find(self : NamedFramework, name : String) -> Int32? {
  self.index.get(name)
}

///|
pub fn NamedFramework::require(
  self : NamedFramework,
  name : String,
) -> Int32 raise ArgueError {
  match self.find(name) {
    Some(i) => i
    None => raise ArgueError("E_NODE: unknown argument identity")
  }
}

///|
pub fn NamedFramework::name(
  self : NamedFramework,
  node : Int32,
) -> String raise ArgueError {
  self.graph.require_node(node)
  self.names[node]
}

///|
pub fn NamedFramework::resolve(
  self : NamedFramework,
  names : Array[String],
) -> Array[Int32] raise ArgueError {
  let result = []
  let seen : Map[Int32, Bool] = Map([])
  for name in names {
    let node = self.require(name)
    if seen.contains(node) {
      raise ArgueError("E_DUPLICATE: repeated member in argument set")
    }
    seen[node] = true
    result.push(node)
  }
  result.sort()
  result
}

///|
pub fn NamedFramework::describe(
  self : NamedFramework,
  nodes : Array[Int32],
) -> Array[String] raise ArgueError {
  let result = []
  for node in nodes {
    result.push(self.name(node))
  }
  result
}

///|
pub fn NamedFramework::named_edges(
  self : NamedFramework,
) -> Array[(String, String)] {
  self.graph.attacks.map(e => (self.names[e.0], self.names[e.1]))
}

///|
/// Rename without changing graph structure; requires another unique valid list.
pub fn NamedFramework::renamed(
  self : NamedFramework,
  names : Array[String],
) -> NamedFramework raise ArgueError {
  if names.length() != self.names.length() {
    raise ArgueError("E_SIZE: renaming must preserve argument count")
  }
  NamedFramework::new(
    names,
    self.graph.attacks.map(e => (names[e.0], names[e.1])),
  )
}
