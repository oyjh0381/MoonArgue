///|
fn require_renderable(graph : Framework) -> Unit raise ArgueError {
  if graph.size() > 10000 || graph.edge_count() > 100000 {
    raise ArgueError(
      "E_LIMIT: rendered reports support at most 10000 arguments and 100000 attacks",
    )
  }
}

///|
pub struct GraphDiff {
  priv before : NamedFramework
  priv after : NamedFramework
  priv added_arguments : Array[String]
  priv removed_arguments : Array[String]
  priv added_attacks : Array[(String, String)]
  priv removed_attacks : Array[(String, String)]
}

///|
pub fn NamedFramework::diff(
  self : NamedFramework,
  after : NamedFramework,
) -> GraphDiff {
  let added_arguments = after.names.filter(n => !self.index.contains(n))
  let removed_arguments = self.names.filter(n => !after.index.contains(n))
  let old_edges : Map[(String, String), Bool] = Map([])
  let new_edges : Map[(String, String), Bool] = Map([])
  for edge in self.named_edges() {
    old_edges[edge] = true
  }
  for edge in after.named_edges() {
    new_edges[edge] = true
  }
  {
    before: self,
    after,
    added_arguments,
    removed_arguments,
    added_attacks: after.named_edges().filter(e => !old_edges.contains(e)),
    removed_attacks: self.named_edges().filter(e => !new_edges.contains(e)),
  }
}

///|
pub fn GraphDiff::is_structurally_equal(self : GraphDiff) -> Bool {
  self.added_arguments.is_empty() &&
  self.removed_arguments.is_empty() &&
  self.added_attacks.is_empty() &&
  self.removed_attacks.is_empty()
}

///|
pub fn GraphDiff::changes(self : GraphDiff) -> Array[GraphChange] {
  let changes = []
  for edge in self.removed_attacks {
    changes.push(RemoveAttack(edge.0, edge.1))
  }
  for name in self.removed_arguments {
    changes.push(RemoveArgument(name))
  }
  for name in self.added_arguments {
    changes.push(AddArgument(name))
  }
  for edge in self.added_attacks {
    changes.push(AddAttack(edge.0, edge.1))
  }
  changes
}

///|
pub fn GraphDiff::to_json(self : GraphDiff) -> Json {
  Json::object(
    Map([
      ("sameStructure", Json::boolean(self.is_structurally_equal())),
      ("addedArguments", jstrings(self.added_arguments)),
      ("removedArguments", jstrings(self.removed_arguments)),
      (
        "addedAttacks",
        Json::array(self.added_attacks.map(e => jstrings([e.0, e.1]))),
      ),
      (
        "removedAttacks",
        Json::array(self.removed_attacks.map(e => jstrings([e.0, e.1]))),
      ),
      ("beforeSize", jint(self.before.graph.size())),
      ("afterSize", jint(self.after.graph.size())),
    ]),
  )
}

///|
pub struct RevisionComparison {
  priv delta : GraphDiff
  priv before_result : SearchReport
  priv after_result : SearchReport
}

///|
/// Each revision gets its own work limit; no result is inferred across a rename.
pub fn NamedFramework::compare_revision(
  self : NamedFramework,
  after : NamedFramework,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> RevisionComparison raise ArgueError {
  require_renderable(self.graph)
  require_renderable(after.graph)
  {
    delta: self.diff(after),
    before_result: self.graph.solve_components(semantics, limits~),
    after_result: after.graph.solve_components(semantics, limits~),
  }
}

///|
pub fn RevisionComparison::is_exhaustive(self : RevisionComparison) -> Bool {
  self.before_result.is_exhaustive() && self.after_result.is_exhaustive()
}

///|
pub fn RevisionComparison::diff(self : RevisionComparison) -> GraphDiff {
  self.delta
}

///|
fn optional_verdict(query : Acceptance?, skeptical : Bool) -> Json {
  match query {
    None => Json::null()
    Some(answer) =>
      Json::string(
        if skeptical {
          answer.skeptical.name()
        } else {
          answer.credulous.name()
        },
      )
  }
}

///|
pub fn RevisionComparison::to_json(
  self : RevisionComparison,
) -> Json raise ArgueError {
  let names = self.delta.before.names.copy()
  for name in self.delta.after.names {
    if !self.delta.before.index.contains(name) {
      names.push(name)
    }
  }
  let transitions = []
  for name in names {
    let before = match self.delta.before.find(name) {
      Some(node) => Some(self.before_result.query(node))
      None => None
    }
    let after = match self.delta.after.find(name) {
      Some(node) => Some(self.after_result.query(node))
      None => None
    }
    let bc = optional_verdict(before, false)
    let ac = optional_verdict(after, false)
    let bs = optional_verdict(before, true)
    let ass = optional_verdict(after, true)
    transitions.push(
      Json::object(
        Map([
          ("argument", Json::string(name)),
          ("beforeCredulous", bc),
          ("afterCredulous", ac),
          ("beforeSkeptical", bs),
          ("afterSkeptical", ass),
          ("changed", Json::boolean(bc != ac || bs != ass)),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("diff", self.delta.to_json()),
      ("exhaustive", Json::boolean(self.is_exhaustive())),
      ("beforeCompletion", Json::string(self.before_result.completion.name())),
      ("afterCompletion", Json::string(self.after_result.completion.name())),
      ("acceptanceTransitions", Json::array(transitions)),
    ]),
  )
}
