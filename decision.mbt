///|
#derive(Eq, Debug)
pub(all) enum QueryMode {
  Credulous
  Skeptical
}

///|
pub extend QueryMode with Eq::{equal, not_equal}

///|
pub extend QueryMode with Debug::{to_repr}

///|
pub fn QueryMode::name(self : QueryMode) -> String {
  match self {
    Credulous => "credulous"
    Skeptical => "skeptical"
  }
}

///|
pub fn parse_query_mode(text : String) -> QueryMode raise ArgueError {
  match text {
    "credulous" => Credulous
    "skeptical" => Skeptical
    _ => raise ArgueError("E_QUERY: expected credulous or skeptical")
  }
}

///|
pub struct Decision {
  priv graph : Framework
  priv semantics : Semantics
  priv mode : QueryMode
  priv node : Int32
  priv verdict : Verdict
  priv certificate : ArgumentSet?
  priv completion : Completion
  priv statistics : SearchStats
}

///|
/// Complete/stable queries stop as soon as a witness or counterexample proves
/// the requested statement. Preferred, stage, semi-stable and ideal decisions
/// require a proved family and deliberately do not use candidate early-stop.
pub fn Framework::decide(
  self : Framework,
  node : Int32,
  semantics : Semantics,
  mode : QueryMode,
  limits~ : SearchLimits = SearchLimits::default(),
) -> Decision raise ArgueError {
  self.require_node(node)
  let report = if semantics != Complete && semantics != Stable {
    self.solve_components(semantics, limits~)
  } else {
    self.solve_internal(
      semantics,
      limits~,
      goal=Some((node, mode == Credulous)),
    )
  }
  let answer = report.query(node)
  let verdict = if mode == Credulous {
    answer.credulous
  } else {
    answer.skeptical
  }
  let certificate = if mode == Credulous {
    answer.witness
  } else {
    answer.counterexample
  }
  {
    graph: self,
    semantics,
    mode,
    node,
    verdict,
    certificate,
    completion: report.completion,
    statistics: report.statistics,
  }
}

///|
pub fn Decision::verdict(self : Decision) -> Verdict {
  self.verdict
}

///|
pub fn Decision::certificate(self : Decision) -> ArgumentSet? {
  self.certificate
}

///|
pub fn Decision::is_decisive(self : Decision) -> Bool {
  self.verdict != Unknown
}

///|
pub fn Decision::stats(self : Decision) -> SearchStats {
  self.statistics
}

///|
pub fn Decision::to_json(
  self : Decision,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: decision and identity map differ")
  }
  Json::object(
    Map([
      ("argument", Json::string(model.name(self.node))),
      ("semantics", Json::string(self.semantics.name())),
      ("mode", Json::string(self.mode.name())),
      ("verdict", Json::string(self.verdict.name())),
      ("certificate", named_optional_set(model, self.certificate)),
      ("searchCompletion", Json::string(self.completion.name())),
      ("decisionComplete", Json::boolean(self.is_decisive())),
      ("steps", jint(self.statistics.steps)),
    ]),
  )
}
