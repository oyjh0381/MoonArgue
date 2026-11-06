///|
pub struct ConditionalReport {
  priv model : Framework
  priv required : ArgumentSet
  priv forbidden : ArgumentSet
  priv family : SearchReport
}

///|
/// Select extensions of the original semantics, then apply hypotheses.
/// In particular this never recomputes preferred semantics on a reduced graph.
pub fn Framework::solve_conditioned(
  self : Framework,
  semantics : Semantics,
  required : ArgumentSet,
  forbidden : ArgumentSet,
  limits~ : SearchLimits = SearchLimits::default(),
) -> ConditionalReport raise ArgueError {
  self.require_set(required)
  self.require_set(forbidden)
  if !required.intersection(forbidden).is_empty() {
    raise ArgueError(
      "E_CONDITION: an argument cannot be both required and forbidden",
    )
  }
  let report = self.solve_components(semantics, limits~)
  let kept = []
  let mut steps = report.statistics.steps
  let mut completion = report.completion
  for extension in report.results {
    if steps >= limits.max_steps && semantics != Grounded {
      completion = StepLimit
      break
    }
    steps = steps + 1
    if required.subset_of(extension) &&
      extension.intersection(forbidden).is_empty() {
      kept.push(extension)
    }
  }
  {
    model: self,
    required: clone_set(required),
    forbidden: clone_set(forbidden),
    family: {
      graph: self,
      semantics,
      completion,
      results: kept,
      statistics: {
        steps,
        leaves: report.statistics.leaves,
        conflicts_pruned: report.statistics.conflicts_pruned,
      },
    },
  }
}

///|
pub fn ConditionalReport::query(
  self : ConditionalReport,
  node : Int32,
) -> Acceptance raise ArgueError {
  self.family.query(node)
}

///|
pub fn ConditionalReport::is_exhaustive(self : ConditionalReport) -> Bool {
  self.family.is_exhaustive()
}

///|
pub fn ConditionalReport::extensions(
  self : ConditionalReport,
) -> Array[ArgumentSet] {
  self.family.extensions()
}

///|
pub fn ConditionalReport::to_json(
  self : ConditionalReport,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.model.size() ||
    model.graph.attacks != self.model.attacks {
    raise ArgueError("E_FRAMEWORK: conditional family and identity map differ")
  }
  Json::object(
    Map([
      ("required", jstrings(model.describe(self.required.nodes()))),
      ("forbidden", jstrings(model.describe(self.forbidden.nodes()))),
      ("conditionedFamily", self.family.to_json(model)),
    ]),
  )
}
