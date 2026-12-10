///|
#derive(Eq, Debug)
pub(all) enum Semantics {
  Grounded
  Complete
  Preferred
  Stable
  SemiStable
  Stage
  Ideal
}

///|
pub extend Semantics with Eq::{equal, not_equal}

///|
pub extend Semantics with Debug::{to_repr}

///|
pub fn Semantics::name(self : Semantics) -> String {
  match self {
    Grounded => "grounded"
    Complete => "complete"
    Preferred => "preferred"
    Stable => "stable"
    SemiStable => "semi-stable"
    Stage => "stage"
    Ideal => "ideal"
  }
}

///|
pub fn parse_semantics(text : String) -> Semantics raise ArgueError {
  match text {
    "grounded" => Grounded
    "complete" => Complete
    "preferred" => Preferred
    "stable" => Stable
    "semi-stable" => SemiStable
    "stage" => Stage
    "ideal" => Ideal
    _ =>
      raise ArgueError(
        "E_SEMANTICS: expected grounded, complete, preferred, stable, semi-stable, stage or ideal",
      )
  }
}

///|
fn Framework::require_set(
  self : Framework,
  set : ArgumentSet,
) -> Unit raise ArgueError {
  if self.size() != set.capacity {
    raise ArgueError("E_SIZE: argument set belongs to another universe")
  }
}

///|
pub fn Framework::attacked_by(
  self : Framework,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.require_set(set)
  let result = ArgumentSet::empty(self.size())
  for edge in self.attacks {
    if set.member_unchecked(edge.0) {
      result.insert_unchecked(edge.1)
    }
  }
  result
}

///|
pub fn Framework::defended_by(
  self : Framework,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  let attacked = self.attacked_by(set)
  let result = ArgumentSet::empty(self.size())
  for node = 0; node < self.size(); node = node + 1 {
    if self.incoming[node].all(a => attacked.member_unchecked(a)) {
      result.insert_unchecked(node)
    }
  }
  result
}

///|
pub fn Framework::range_of(
  self : Framework,
  set : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  set.union(self.attacked_by(set))
}

///|
pub fn Framework::conflict_free(
  self : Framework,
  set : ArgumentSet,
) -> Bool raise ArgueError {
  self.require_set(set)
  for edge in self.attacks {
    if set.member_unchecked(edge.0) && set.member_unchecked(edge.1) {
      return false
    }
  }
  true
}

///|
pub fn Framework::admissible(
  self : Framework,
  set : ArgumentSet,
) -> Bool raise ArgueError {
  self.conflict_free(set) && set.subset_of(self.defended_by(set))
}

///|
pub fn Framework::is_complete(
  self : Framework,
  set : ArgumentSet,
) -> Bool raise ArgueError {
  self.conflict_free(set) && set.same_members(self.defended_by(set))
}

///|
pub fn Framework::is_stable(
  self : Framework,
  set : ArgumentSet,
) -> Bool raise ArgueError {
  self.conflict_free(set) && self.range_of(set).cardinality() == self.size()
}

///|
pub fn Framework::grounded_set(self : Framework) -> ArgumentSet {
  let result : ArgumentSet = {
    capacity: self.size(),
    words: Array::make((self.size() + 31) / 32, 0U),
  }
  let labels = self.grounded()
  for i = 0; i < self.size(); i = i + 1 {
    if labels[i] == Accepted {
      result.insert_unchecked(i)
    }
  }
  result
}

///|
/// Labelling induced by a conflict-free set; completeness is checked separately.
pub fn Framework::labelling(
  self : Framework,
  set : ArgumentSet,
) -> Array[Label] raise ArgueError {
  if !self.conflict_free(set) {
    raise ArgueError("E_CONFLICT: cannot label from a conflicting set")
  }
  let attacked = self.attacked_by(set)
  Array::makei(self.size(), i => {
    if set.member_unchecked(i) {
      Accepted
    } else if attacked.member_unchecked(i) {
      Rejected
    } else {
      Undecided
    }
  })
}

///|
pub fn Framework::set_from_labels(
  self : Framework,
  labels : Array[Label],
) -> ArgumentSet raise ArgueError {
  if labels.length() != self.size() {
    raise ArgueError("E_SIZE: one label per argument is required")
  }
  let set = ArgumentSet::empty(self.size())
  for i = 0; i < self.size(); i = i + 1 {
    if labels[i] == Accepted {
      set.insert_unchecked(i)
    }
  }
  if self.labelling(set) != labels || !self.is_complete(set) {
    raise ArgueError("E_LABELLING: labels do not satisfy complete semantics")
  }
  set
}
