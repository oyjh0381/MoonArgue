///|
/// NoExtensions is deliberately not vacuous skeptical acceptance.
#derive(Eq, Debug)
pub(all) enum Verdict {
  Yes
  No
  Unknown
  NoExtensions
}

///|
pub extend Verdict with Eq::{equal, not_equal}

///|
pub extend Verdict with Debug::{to_repr}

///|
pub fn Verdict::name(self : Verdict) -> String {
  match self {
    Yes => "yes"
    No => "no"
    Unknown => "unknown"
    NoExtensions => "no-extensions"
  }
}

///|
pub struct Acceptance {
  priv graph : Framework
  priv node : Int32
  priv credulous : Verdict
  priv skeptical : Verdict
  priv witness : ArgumentSet?
  priv counterexample : ArgumentSet?
}

///|
pub fn Acceptance::argument(self : Acceptance) -> Int32 {
  self.node
}

///|
pub fn Acceptance::credulous(self : Acceptance) -> Verdict {
  self.credulous
}

///|
pub fn Acceptance::skeptical(self : Acceptance) -> Verdict {
  self.skeptical
}

///|
pub fn Acceptance::witness(self : Acceptance) -> ArgumentSet? {
  self.witness
}

///|
pub fn Acceptance::counterexample(self : Acceptance) -> ArgumentSet? {
  self.counterexample
}

///|
pub fn SearchReport::query(
  self : SearchReport,
  node : Int32,
) -> Acceptance raise ArgueError {
  self.graph.require_node(node)
  let mut witness = None
  let mut counterexample = None
  for extension in self.results {
    if extension.member_unchecked(node) {
      if witness is None {
        witness = Some(extension)
      }
    } else if counterexample is None {
      counterexample = Some(extension)
    }
  }
  let credulous = if witness is Some(_) {
    Yes
  } else if !self.is_exhaustive() {
    Unknown
  } else if self.results.is_empty() {
    NoExtensions
  } else {
    No
  }
  let skeptical = if counterexample is Some(_) {
    No
  } else if !self.is_exhaustive() {
    Unknown
  } else if self.results.is_empty() {
    NoExtensions
  } else {
    Yes
  }
  { graph: self.graph, node, credulous, skeptical, witness, counterexample, }
}

///|
pub fn SearchReport::queries(
  self : SearchReport,
) -> Array[Acceptance] raise ArgueError {
  let result = []
  for node = 0; node < self.graph.size(); node = node + 1 {
    result.push(self.query(node))
  }
  result
}

///|
/// Known extensions only. Completion must be checked before using as a full union.
pub fn SearchReport::known_union(
  self : SearchReport,
) -> ArgumentSet raise ArgueError {
  let mut result = ArgumentSet::empty(self.graph.size())
  for extension in self.results {
    result = result.union(extension)
  }
  result
}

///|
/// Returns None when no extension is known; never returns a vacuous universe.
pub fn SearchReport::known_intersection(
  self : SearchReport,
) -> ArgumentSet? raise ArgueError {
  if self.results.is_empty() {
    return None
  }
  let mut result = self.results[0]
  for i = 1; i < self.results.length(); i = i + 1 {
    result = result.intersection(self.results[i])
  }
  Some(result)
}

///|
pub fn NamedFramework::query_name(
  self : NamedFramework,
  report : SearchReport,
  name : String,
) -> Acceptance raise ArgueError {
  if self.graph.size() != report.graph.size() ||
    self.graph.attacks != report.graph.attacks {
    raise ArgueError("E_FRAMEWORK: report does not belong to named framework")
  }
  report.query(self.require(name))
}
