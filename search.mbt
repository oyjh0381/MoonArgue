///|
/// Deterministic work limits; a step is a DFS transition or leaf predicate.
pub(all) struct SearchLimits {
  max_arguments : Int32
  max_steps : Int32
  max_extensions : Int32
}

///|
pub fn SearchLimits::default() -> SearchLimits {
  { max_arguments: 128, max_steps: 1000000, max_extensions: 10000, }
}

///|
pub fn SearchLimits::validate(self : SearchLimits) -> Unit raise ArgueError {
  if self.max_arguments < 0 || self.max_arguments > 256 {
    raise ArgueError("E_LIMIT: max_arguments must be in 0..256")
  }
  if self.max_steps < 1 || self.max_steps > 100000000 {
    raise ArgueError("E_LIMIT: max_steps must be in 1..100000000")
  }
  if self.max_extensions < 1 || self.max_extensions > 100000 {
    raise ArgueError("E_LIMIT: max_extensions must be in 1..100000")
  }
}

///|
#derive(Eq, Debug)
pub(all) enum Completion {
  Exhaustive
  ArgumentLimit
  StepLimit
  ExtensionLimit
  WitnessFound
}

///|
pub extend Completion with Eq::{equal, not_equal}

///|
pub extend Completion with Debug::{to_repr}

///|
pub fn Completion::name(self : Completion) -> String {
  match self {
    Exhaustive => "exhaustive"
    ArgumentLimit => "argument-limit"
    StepLimit => "step-limit"
    ExtensionLimit => "extension-limit"
    WitnessFound => "witness-found"
  }
}

///|
pub(all) struct SearchStats {
  steps : Int32
  leaves : Int32
  conflicts_pruned : Int32
}

///|
pub struct SearchReport {
  priv graph : Framework
  priv semantics : Semantics
  priv completion : Completion
  priv results : Array[ArgumentSet]
  priv statistics : SearchStats
}

///|
pub fn SearchReport::framework(self : SearchReport) -> Framework {
  self.graph
}

///|
pub fn SearchReport::semantics(self : SearchReport) -> Semantics {
  self.semantics
}

///|
pub fn SearchReport::completion(self : SearchReport) -> Completion {
  self.completion
}

///|
pub fn SearchReport::is_exhaustive(self : SearchReport) -> Bool {
  self.completion == Exhaustive
}

///|
pub fn SearchReport::stats(self : SearchReport) -> SearchStats {
  self.statistics
}

///|
pub fn SearchReport::extensions(self : SearchReport) -> Array[ArgumentSet] {
  self.results.copy()
}

///|
pub fn SearchReport::extension_count(self : SearchReport) -> Int32 {
  self.results.length()
}

///|
fn clone_set(set : ArgumentSet) -> ArgumentSet {
  { capacity: set.capacity, words: set.words.copy(), }
}

///|
fn Framework::can_include(
  self : Framework,
  set : ArgumentSet,
  node : Int32,
) -> Bool {
  if self.outgoing[node].contains(node) {
    return false
  }
  !self.incoming[node].any(i => set.member_unchecked(i)) &&
  !self.outgoing[node].any(i => set.member_unchecked(i))
}

///|
/// Iterative conflict-pruned enumeration; no call-stack growth with graph depth.
/// Maximality-based results are withheld until their complete candidate family
/// and the required inclusion comparisons have been checked.
fn Framework::solve_internal(
  self : Framework,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
  goal~ : (Int32, Bool)? = None,
) -> SearchReport raise ArgueError {
  limits.validate()
  if semantics == Ideal {
    let report = self.ideal_from_basis(self.solve(Preferred, limits~))
    return {
      graph: self,
      semantics,
      completion: report.basis().completion(),
      results: match report.extension() {
        Some(set) => [set]
        None => []
      },
      statistics: report.basis().stats(),
    }
  }
  if semantics == Grounded {
    return {
      graph: self,
      semantics,
      completion: Exhaustive,
      results: [self.grounded_set()],
      statistics: { steps: 0, leaves: 1, conflicts_pruned: 0, },
    }
  }
  let grounded = self.grounded_set()
  if self.is_stable(grounded) {
    return {
      graph: self,
      semantics,
      completion: Exhaustive,
      results: [grounded],
      statistics: { steps: 0, leaves: 1, conflicts_pruned: 0, },
    }
  }
  if self.size() > limits.max_arguments {
    return {
      graph: self,
      semantics,
      completion: ArgumentLimit,
      results: [],
      statistics: { steps: 0, leaves: 0, conflicts_pruned: 0, },
    }
  }
  let phases = Array::make(self.size(), 0)
  let selected = ArgumentSet::empty(self.size())
  let candidates : Array[ArgumentSet] = []
  let mut depth = 0
  let mut steps = 0
  let mut leaves = 0
  let mut pruned = 0
  let mut completion = Exhaustive
  while depth >= 0 {
    if steps >= limits.max_steps {
      completion = StepLimit
      break
    }
    steps = steps + 1
    if depth == self.size() {
      leaves = leaves + 1
      let qualifies = match semantics {
        Stable => self.is_stable(selected)
        Complete | Preferred | SemiStable => self.is_complete(selected)
        Stage => true // Enumeration already prunes conflicts and self-attacks.
        Grounded | Ideal => false
      }
      if qualifies {
        if candidates.length() >= limits.max_extensions {
          completion = ExtensionLimit
          break
        }
        candidates.push(clone_set(selected))
        match goal {
          Some((node, included)) =>
            if selected.member_unchecked(node) == included {
              completion = WitnessFound
              break
            }
          None => ()
        }
      }
      depth = depth - 1
    } else if phases[depth] == 0 {
      phases[depth] = 1
      depth = depth + 1
      if depth < self.size() {
        phases[depth] = 0
      }
    } else if phases[depth] == 1 {
      phases[depth] = 2
      if self.can_include(selected, depth) {
        selected.insert_unchecked(depth)
        depth = depth + 1
        if depth < self.size() {
          phases[depth] = 0
        }
      } else {
        pruned = pruned + 1
      }
    } else {
      selected.erase_unchecked(depth)
      phases[depth] = 0
      depth = depth - 1
    }
  }
  let maximal_semantics = semantics == Preferred ||
    semantics == SemiStable ||
    semantics == Stage
  let mut results = if !maximal_semantics {
    candidates
  } else if completion != Exhaustive {
    []
  } else {
    let comparisons = if semantics == Preferred {
      candidates
    } else {
      candidates.map(set => self.range_of(set))
    }
    let maximal = []
    for index, candidate in candidates {
      let mut dominated = false
      for other in comparisons {
        if steps >= limits.max_steps {
          completion = StepLimit
          break
        }
        steps = steps + 1
        if !comparisons[index].same_members(other) &&
          comparisons[index].subset_of(other) {
          dominated = true
          break
        }
      }
      if !dominated {
        maximal.push(candidate)
      }
      if completion != Exhaustive {
        break
      }
    }
    maximal
  }
  if maximal_semantics && completion != Exhaustive {
    results = []
  }
  {
    graph: self,
    semantics,
    completion,
    results,
    statistics: { steps, leaves, conflicts_pruned: pruned, },
  }
}

///|
pub fn Framework::solve(
  self : Framework,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> SearchReport raise ArgueError {
  self.solve_internal(semantics, limits~)
}
