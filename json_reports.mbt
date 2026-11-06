///|
fn label_name(label : Label) -> String {
  match label {
    Accepted => "accepted"
    Rejected => "rejected"
    Undecided => "undecided"
  }
}

///|
fn require_report_model(
  model : NamedFramework,
  report : SearchReport,
) -> Unit raise ArgueError {
  if model.graph.size() != report.graph.size() ||
    model.graph.attacks != report.graph.attacks {
    raise ArgueError(
      "E_FRAMEWORK: result and identity map have different graphs",
    )
  }
}

///|
fn named_optional_set(
  model : NamedFramework,
  set : ArgumentSet?,
) -> Json raise ArgueError {
  match set {
    Some(s) => jstrings(model.describe(s.nodes()))
    None => Json::null()
  }
}

///|
pub fn Acceptance::to_json(
  self : Acceptance,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: acceptance and identity map differ")
  }
  Json::object(
    Map([
      ("argument", Json::string(model.name(self.node))),
      ("credulous", Json::string(self.credulous.name())),
      ("skeptical", Json::string(self.skeptical.name())),
      ("witness", named_optional_set(model, self.witness)),
      ("counterexample", named_optional_set(model, self.counterexample)),
    ]),
  )
}

///|
pub fn SearchReport::to_json(
  self : SearchReport,
  model : NamedFramework,
) -> Json raise ArgueError {
  require_report_model(model, self)
  require_renderable(self.graph)
  let extensions = []
  let mut emitted = 0
  for extension in self.results {
    emitted = emitted + extension.cardinality()
    if emitted > 100000 {
      raise ArgueError("E_LIMIT: report exceeds 100000 extension memberships")
    }
    extensions.push(jstrings(model.describe(extension.nodes())))
  }
  let queries = []
  for node = 0; node < self.graph.size(); node = node + 1 {
    let answer = self.query(node)
    queries.push(
      Json::object(
        Map([
          ("argument", Json::string(model.name(node))),
          ("credulous", Json::string(answer.credulous.name())),
          ("skeptical", Json::string(answer.skeptical.name())),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("semantics", Json::string(self.semantics.name())),
      ("completion", Json::string(self.completion.name())),
      ("extensions", Json::array(extensions)),
      ("acceptance", Json::array(queries)),
      (
        "statistics",
        Json::object(
          Map([
            ("steps", jint(self.statistics.steps)),
            ("leaves", jint(self.statistics.leaves)),
            ("conflictsPruned", jint(self.statistics.conflicts_pruned)),
          ]),
        ),
      ),
    ]),
  )
}

///|
pub fn GroundedTrace::to_json(
  self : GroundedTrace,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: grounded trace and identity map differ")
  }
  let reasons = []
  require_renderable(self.graph)
  for node = 0; node < self.graph.size(); node = node + 1 {
    let witness = match self.witnesses[node] {
      Some(w) => Json::string(model.name(w))
      None => Json::null()
    }
    let defence = []
    if self.labels[node] == Accepted {
      for pair in self.defence(node) {
        defence.push(
          Json::object(
            Map([
              ("attacker", Json::string(model.name(pair.0))),
              ("defender", Json::string(model.name(pair.1))),
            ]),
          ),
        )
      }
    }
    reasons.push(
      Json::object(
        Map([
          ("argument", Json::string(model.name(node))),
          ("label", Json::string(label_name(self.labels[node]))),
          (
            "round",
            joptional_int(
              if self.ranks[node] < 0 {
                None
              } else {
                Some(self.ranks[node])
              },
            ),
          ),
          ("attackingWitness", witness),
          ("defence", Json::array(defence)),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("labels", Json::array(reasons)),
      ("settlementOrder", jints(self.order)),
    ]),
  )
}

///|
/// Deterministic key-sorted JSON, with resource guards for direct API callers.
/// This is a project interchange format, not RFC 8785 canonicalization.
pub fn canonical_json(value : Json) -> String raise ArgueError {
  let mut visited = 0
  fn encode(value : Json, depth : Int32) -> String raise ArgueError {
    visited = visited + 1
    if depth > 64 || visited > 1000000 {
      raise ArgueError("E_LIMIT: JSON output exceeds structural budget")
    }
    let result = match value {
      Object(fields) => {
        let keys = fields.keys().to_array()
        keys.sort()
        let parts = []
        let mut units = 2
        for key in keys {
          if !valid_unicode(key) {
            raise ArgueError("E_UNICODE: unpaired surrogate in JSON key")
          }
          let part = Json::string(key).stringify() +
            ":" +
            encode(fields[key], depth + 1)
          units = units + part.length() + 1
          if units > 16000000 {
            raise ArgueError(
              "E_LIMIT: JSON output exceeds sixteen million UTF-16 units",
            )
          }
          parts.push(part)
        }
        "{" + parts.join(",") + "}"
      }
      Array(items) => {
        let parts = []
        let mut units = 2
        for item in items {
          let part = encode(item, depth + 1)
          units = units + part.length() + 1
          if units > 16000000 {
            raise ArgueError(
              "E_LIMIT: JSON output exceeds sixteen million UTF-16 units",
            )
          }
          parts.push(part)
        }
        "[" + parts.join(",") + "]"
      }
      Number(n, ..) => {
        if n != n || n > 1.7976931348623157e308 || n < -1.7976931348623157e308 {
          raise ArgueError("E_JSON: nonfinite output number")
        }
        Json::number(n).stringify()
      }
      String(s) => {
        if !valid_unicode(s) {
          raise ArgueError("E_UNICODE: unpaired surrogate in JSON string")
        }
        value.stringify()
      }
      _ => value.stringify()
    }
    if result.length() > 16000000 {
      raise ArgueError("E_LIMIT: JSON output too large")
    }
    result
  }
  encode(value, 0)
}
