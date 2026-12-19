///|
pub struct IdealReport {
  priv extension : ArgumentSet?
  priv basis : SearchReport
}

///|
pub fn IdealReport::extension(self : IdealReport) -> ArgumentSet? {
  self.extension.map(clone_set)
}

///|
pub fn IdealReport::basis(self : IdealReport) -> SearchReport {
  self.basis
}

///|
/// The greatest admissible subset common to every preferred extension.
/// A truncated preferred search returns None, never a provisional ideal set.
pub fn Framework::ideal(
  self : Framework,
  limits~ : SearchLimits = SearchLimits::default(),
) -> IdealReport raise ArgueError {
  self.ideal_from_basis(self.solve_components(Preferred, limits~))
}

///|
fn Framework::ideal_from_basis(
  self : Framework,
  basis : SearchReport,
) -> IdealReport raise ArgueError {
  if !basis.is_exhaustive() {
    return { extension: None, basis, }
  }
  let family = basis.extensions()
  guard !family.is_empty() else {
    raise ArgueError("E_INTERNAL: exhaustive preferred family cannot be empty")
  }
  let mut common = clone_set(family[0])
  for i in 1..<family.length() {
    common = common.intersection(family[i])
  }
  // Counterattack counts make admissibility elimination linear after search.
  let defended = Array::make(self.size(), 0)
  for edge in self.attacks {
    if common.member_unchecked(edge.0) {
      defended[edge.1] += 1
    }
  }
  let queued = Array::make(self.size(), false)
  let pending = []
  for node in common.nodes() {
    if self.incoming[node].any(attacker => defended[attacker] == 0) {
      queued[node] = true
      pending.push(node)
    }
  }
  let mut next = 0
  while next < pending.length() {
    let removed = pending[next]
    next += 1
    common.erase_unchecked(removed)
    for attacker in self.outgoing[removed] {
      defended[attacker] -= 1
      if defended[attacker] == 0 {
        for victim in self.outgoing[attacker] {
          if common.member_unchecked(victim) && !queued[victim] {
            queued[victim] = true
            pending.push(victim)
          }
        }
      }
    }
  }
  { extension: Some(common), basis, }
}
