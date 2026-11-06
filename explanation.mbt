///|
pub struct ProofSlice {
  priv trace : GroundedTrace
  priv target : Int32
  priv included : Array[Int32]
  priv complete : Bool
}

///|
pub fn GroundedTrace::proof_slice(
  self : GroundedTrace,
  node : Int32,
  max_nodes~ : Int32 = 1000,
) -> ProofSlice raise ArgueError {
  self.graph.require_node(node)
  if max_nodes < 1 || max_nodes > 10000 {
    raise ArgueError("E_LIMIT: proof slice limit must be 1..10000")
  }
  let seen = Array::make(self.graph.size(), false)
  let queue = [node]
  seen[node] = true
  let mut head = 0
  let mut complete = true
  fn add(candidate : Int32) -> Unit {
    if seen[candidate] {
      return
    }
    if queue.length() >= max_nodes {
      complete = false
      return
    }
    seen[candidate] = true
    queue.push(candidate)
  }
  while head < queue.length() {
    let current = queue[head]
    head = head + 1
    match self.labels[current] {
      Accepted =>
        for attacker in self.graph.incoming[current] {
          add(attacker)
        }
      Rejected =>
        match self.witnesses[current] {
          Some(witness) => add(witness)
          None => ()
        }
      Undecided =>
        for attacker in self.graph.incoming[current] {
          if self.labels[attacker] == Undecided {
            add(attacker)
          }
        }
    }
  }
  queue.sort()
  { trace: self, target: node, included: queue, complete, }
}

///|
pub fn ProofSlice::nodes(self : ProofSlice) -> Array[Int32] {
  self.included.copy()
}

///|
pub fn ProofSlice::is_complete(self : ProofSlice) -> Bool {
  self.complete
}

///|
pub fn ProofSlice::to_json(
  self : ProofSlice,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.trace.graph.size() ||
    model.graph.attacks != self.trace.graph.attacks {
    raise ArgueError("E_FRAMEWORK: proof slice and identity map differ")
  }
  let entries = []
  for node in self.included {
    let reason = self.trace.reason(node)
    let witness = match reason.attacking_witness {
      Some(w) => Json::string(model.name(w))
      None => Json::null()
    }
    entries.push(
      Json::object(
        Map([
          ("argument", Json::string(model.name(node))),
          ("label", Json::string(label_name(reason.label))),
          (
            "round",
            joptional_int(
              if reason.round < 0 {
                None
              } else {
                Some(reason.round)
              },
            ),
          ),
          ("witness", witness),
        ]),
      ),
    )
  }
  let part = model.graph.induced(self.included)
  let edges = []
  for edge in part.graph.attacks {
    edges.push(
      jstrings(model.describe([part.original(edge.0), part.original(edge.1)])),
    )
  }
  Json::object(
    Map([
      ("target", Json::string(model.name(self.target))),
      ("complete", Json::boolean(self.complete)),
      ("entries", Json::array(entries)),
      ("attacks", Json::array(edges)),
      (
        "scope",
        Json::string(
          "grounded structural evidence; undecided blockers do not prove factual uncertainty",
        ),
      ),
    ]),
  )
}

///|
pub struct ArgumentExplanation {
  priv model : NamedFramework
  priv target : Int32
  priv result : SearchReport
  priv trace : GroundedTrace
}

///|
pub fn NamedFramework::explain(
  self : NamedFramework,
  name : String,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> ArgumentExplanation raise ArgueError {
  require_renderable(self.graph)
  let target = self.require(name)
  {
    model: self,
    target,
    result: self.graph.solve_components(semantics, limits~),
    trace: self.graph.grounded_trace(),
  }
}

///|
pub fn ArgumentExplanation::is_exhaustive(self : ArgumentExplanation) -> Bool {
  self.result.is_exhaustive()
}

///|
pub fn ArgumentExplanation::to_json(
  self : ArgumentExplanation,
) -> Json raise ArgueError {
  let graph = self.model.graph
  let answer = self.result.query(self.target)
  let attackers = []
  for node in graph.incoming[self.target] {
    attackers.push(
      Json::object(
        Map([
          ("argument", Json::string(self.model.name(node))),
          ("groundedLabel", Json::string(label_name(self.trace.labels[node]))),
        ]),
      ),
    )
  }
  let witness_defence = match answer.witness {
    Some(extension) =>
      graph.defence_certificate(extension, self.target).to_json(self.model)
    None => Json::null()
  }
  let counterexample_label = match answer.counterexample {
    Some(extension) =>
      Json::string(label_name(graph.labelling(extension)[self.target]))
    None => Json::null()
  }
  let mut strong_component = []
  for group in graph.strong_components() {
    if group.contains(self.target) {
      strong_component = group
      break
    }
  }
  Json::object(
    Map([
      ("semantics", Json::string(self.result.semantics.name())),
      ("completion", Json::string(self.result.completion.name())),
      ("acceptance", answer.to_json(self.model)),
      ("directAttackers", Json::array(attackers)),
      (
        "attackedArguments",
        jstrings(self.model.describe(graph.outgoing[self.target])),
      ),
      ("strongComponent", jstrings(self.model.describe(strong_component))),
      ("witnessDefence", witness_defence),
      ("counterexampleLabel", counterexample_label),
      (
        "groundedEvidence",
        self.trace.proof_slice(self.target).to_json(self.model),
      ),
    ]),
  )
}
