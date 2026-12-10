///|
pub struct ExtensionAudit {
  priv graph : Framework
  priv semantics : Semantics
  priv verdict : Verdict
  priv members : ArgumentSet
  priv conflicts : Array[(Int32, Int32)]
  priv undefended : Array[(Int32, Int32)]
  priv omitted : Array[Int32]
  priv uncovered : Array[Int32]
  priv larger : ArgumentSet?
}

///|
pub fn ExtensionAudit::verdict(self : ExtensionAudit) -> Verdict {
  self.verdict
}

///|
pub fn ExtensionAudit::conflicts(
  self : ExtensionAudit,
) -> Array[(Int32, Int32)] {
  self.conflicts.copy()
}

///|
pub fn ExtensionAudit::undefended(
  self : ExtensionAudit,
) -> Array[(Int32, Int32)] {
  self.undefended.copy()
}

///|
pub fn ExtensionAudit::omitted_defended(self : ExtensionAudit) -> Array[Int32] {
  self.omitted.copy()
}

///|
pub fn ExtensionAudit::uncovered(self : ExtensionAudit) -> Array[Int32] {
  self.uncovered.copy()
}

///|
pub fn ExtensionAudit::larger_extension(self : ExtensionAudit) -> ArgumentSet? {
  self.larger
}

///|
pub fn Framework::audit_extension(
  self : Framework,
  members : ArgumentSet,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> ExtensionAudit raise ArgueError {
  self.require_set(members)
  limits.validate()
  let attacked = self.attacked_by(members)
  let defended = self.defended_by(members)
  let conflicts = []
  let undefended = []
  let omitted = []
  let uncovered = []
  for edge in self.attacks {
    if members.member_unchecked(edge.0) && members.member_unchecked(edge.1) {
      conflicts.push(edge)
    }
    if members.member_unchecked(edge.1) && !attacked.member_unchecked(edge.0) {
      undefended.push((edge.1, edge.0))
    }
  }
  for node = 0; node < self.size(); node = node + 1 {
    if defended.member_unchecked(node) && !members.member_unchecked(node) {
      omitted.push(node)
    }
    if !attacked.member_unchecked(node) && !members.member_unchecked(node) {
      uncovered.push(node)
    }
  }
  let mut larger = None
  let verdict = match semantics {
    Grounded => if members.same_members(self.grounded_set()) { Yes } else { No }
    Complete =>
      if conflicts.is_empty() && undefended.is_empty() && omitted.is_empty() {
        Yes
      } else {
        No
      }
    Stable =>
      if conflicts.is_empty() && uncovered.is_empty() {
        Yes
      } else {
        No
      }
    Preferred =>
      if !conflicts.is_empty() || !undefended.is_empty() {
        No
      } else {
        let report = self.solve(Preferred, limits~)
        if !report.is_exhaustive() {
          Unknown
        } else {
          let mut exact = false
          for candidate in report.results {
            if candidate.same_members(members) {
              exact = true
            } else if members.subset_of(candidate) && larger is None {
              larger = Some(candidate)
            }
          }
          if exact {
            Yes
          } else {
            No
          }
        }
      }
    Stage | SemiStable | Ideal => {
      let basic = if semantics == Stage {
        conflicts.is_empty()
      } else {
        conflicts.is_empty() && undefended.is_empty() && omitted.is_empty()
      }
      if !basic {
        No
      } else {
        let report = self.solve_components(semantics, limits~)
        if report.results.any(set => set.same_members(members)) {
          Yes
        } else if report.is_exhaustive() {
          No
        } else {
          Unknown
        }
      }
    }
  }
  {
    graph: self,
    semantics,
    verdict,
    members: clone_set(members),
    conflicts,
    undefended,
    omitted,
    uncovered,
    larger,
  }
}

///|
pub fn ExtensionAudit::to_json(
  self : ExtensionAudit,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: audit and identity map differ")
  }
  model.graph.require_set(self.members)
  let conflicts = []
  for edge in self.conflicts {
    conflicts.push(jstrings(model.describe([edge.0, edge.1])))
  }
  let undefended = []
  for pair in self.undefended {
    undefended.push(
      Json::object(
        Map([
          ("member", Json::string(model.name(pair.0))),
          ("unansweredAttacker", Json::string(model.name(pair.1))),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("semantics", Json::string(self.semantics.name())),
      ("verdict", Json::string(self.verdict.name())),
      ("members", jstrings(model.describe(self.members.nodes()))),
      ("internalAttacks", Json::array(conflicts)),
      ("undefendedMembers", Json::array(undefended)),
      ("omittedDefended", jstrings(model.describe(self.omitted))),
      ("outsideRange", jstrings(model.describe(self.uncovered))),
      ("largerExtension", named_optional_set(model, self.larger)),
    ]),
  )
}

///|
pub struct DefenceCertificate {
  priv graph : Framework
  priv members : ArgumentSet
  priv node : Int32
  priv pairs : Array[(Int32, Int32)]
  priv unanswered : Array[Int32]
}

///|
pub fn Framework::defence_certificate(
  self : Framework,
  members : ArgumentSet,
  node : Int32,
) -> DefenceCertificate raise ArgueError {
  self.require_set(members)
  self.require_node(node)
  let pairs = []
  let unanswered = []
  for attacker in self.incoming[node] {
    let mut defender = None
    for candidate in self.incoming[attacker] {
      if members.member_unchecked(candidate) {
        defender = Some(candidate)
        break
      }
    }
    match defender {
      Some(d) => pairs.push((attacker, d))
      None => unanswered.push(attacker)
    }
  }
  { graph: self, members: clone_set(members), node, pairs, unanswered, }
}

///|
pub fn DefenceCertificate::is_defended(self : DefenceCertificate) -> Bool {
  self.unanswered.is_empty()
}

///|
pub fn DefenceCertificate::witnesses(
  self : DefenceCertificate,
) -> Array[(Int32, Int32)] {
  self.pairs.copy()
}

///|
pub fn DefenceCertificate::unanswered(
  self : DefenceCertificate,
) -> Array[Int32] {
  self.unanswered.copy()
}

///|
pub fn DefenceCertificate::to_json(
  self : DefenceCertificate,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: defence certificate and identity map differ")
  }
  let pairs = []
  for pair in self.pairs {
    pairs.push(
      Json::object(
        Map([
          ("attacker", Json::string(model.name(pair.0))),
          ("defender", Json::string(model.name(pair.1))),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("argument", Json::string(model.name(self.node))),
      ("members", jstrings(model.describe(self.members.nodes()))),
      ("defended", Json::boolean(self.is_defended())),
      ("witnesses", Json::array(pairs)),
      ("unanswered", jstrings(model.describe(self.unanswered))),
    ]),
  )
}
