///|
/// Each local extension uses the position in nodes, not the global id.
priv struct Factor {
  nodes : Array[Int32]
  choices : Array[ArgumentSet]
}

///|
/// A reusable Cartesian product. An unfinished search retains no local answers.
pub struct ExtensionIndex {
  priv graph : Framework
  priv semantics : Semantics
  priv completion : Completion
  priv steps : Int32
  priv factors : Array[Factor]
  priv total : BigInt?
  priv hits : Array[Int32]
  priv sizes : Array[Int32]
}

///|
fn make_index(
  graph : Framework,
  semantics : Semantics,
  completion : Completion,
  steps : Int32,
  factors : Array[Factor],
) -> ExtensionIndex {
  let hits = Array::make(graph.size(), 0)
  let sizes = Array::make(graph.size(), 0)
  let mut total = 1N
  for factor in factors {
    let n = factor.choices.length()
    if n != 1 {
      total = total * BigInt::from_int(n)
    }
    for node in factor.nodes {
      sizes[node] = n
    }
    for choice in factor.choices {
      for pos in choice.nodes() {
        hits[factor.nodes[pos]] += 1
      }
    }
  }
  {
    graph,
    semantics,
    completion,
    steps,
    factors,
    hits,
    sizes,
    total: if completion == Exhaustive {
      Some(total)
    } else {
      None
    },
  }
}

///|
/// Solve each weak component once. No attack crosses components, so defence,
/// inclusion maximality and range maximality all factor independently.
/// Ideal also factors since both preferred intersection and admissibility do.
pub fn Framework::extension_index(
  self : Framework,
  semantics : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> ExtensionIndex raise ArgueError {
  limits.validate()
  let grounded = self.grounded_set()
  if semantics == Grounded || self.is_stable(grounded) {
    return make_index(self, semantics, Exhaustive, 0, [
      { nodes: Array::makei(self.size(), i => i), choices: [grounded], },
    ])
  }
  let factors = []
  let mut steps = 0
  let mut stored = 0
  for nodes in self.components() {
    if steps >= limits.max_steps {
      return make_index(self, semantics, StepLimit, steps, [])
    }
    let part = self.induced(nodes)
    let report = part.graph.solve(semantics, limits={
      ..limits,
      max_steps: limits.max_steps - steps,
    })
    steps += report.statistics.steps
    if !report.is_exhaustive() {
      return make_index(self, semantics, report.completion, steps, [])
    }
    let choices = report.results
    if choices.is_empty() {
      // One empty local family certifies that the global product is empty.
      return make_index(self, semantics, Exhaustive, steps, [
        { nodes, choices, },
      ])
    }
    if choices.length() > 1 {
      stored += choices.length()
      if stored > limits.max_extensions {
        return make_index(self, semantics, ExtensionLimit, steps, [])
      }
    }
    if steps == limits.max_steps {
      return make_index(self, semantics, StepLimit, steps, [])
    }
    steps += 1
    factors.push({ nodes, choices, })
  }
  make_index(self, semantics, Exhaustive, steps, factors)
}

///|
pub fn ExtensionIndex::completion(self : ExtensionIndex) -> Completion {
  self.completion
}

///|
pub fn ExtensionIndex::steps(self : ExtensionIndex) -> Int32 {
  self.steps
}

///|
/// None = unproved. Zero = no solutions. One may represent the empty extension.
pub fn ExtensionIndex::count(self : ExtensionIndex) -> BigInt? {
  self.total
}

///|
/// Exact number of extensions containing the argument, without enumeration.
pub fn ExtensionIndex::support_count(
  self : ExtensionIndex,
  node : Int32,
) -> BigInt? raise ArgueError {
  self.graph.require_node(node)
  guard self.total is Some(total) else { return None }
  if total == 0N || self.hits[node] == 0 {
    return Some(0N)
  }
  Some(
    total /
    BigInt::from_int(self.sizes[node]) *
    BigInt::from_int(self.hits[node]),
  )
}

///|
pub fn ExtensionIndex::acceptance(
  self : ExtensionIndex,
  node : Int32,
) -> (Verdict, Verdict) raise ArgueError {
  self.graph.require_node(node)
  guard self.total is Some(total) else { return (Unknown, Unknown) }
  if total == 0N {
    return (NoExtensions, NoExtensions)
  }
  (
    if self.hits[node] > 0 {
      Yes
    } else {
      No
    },
    if self.hits[node] == self.sizes[node] {
      Yes
    } else {
      No
    },
  )
}

///|
/// Retain original extensions, without re-solving or changing the attack graph.
pub fn ExtensionIndex::restrict(
  self : ExtensionIndex,
  required : ArgumentSet,
  forbidden : ArgumentSet,
) -> ExtensionIndex raise ArgueError {
  self.graph.require_set(required)
  self.graph.require_set(forbidden)
  if !required.intersection(forbidden).is_empty() {
    raise ArgueError("E_CONDITION: required and forbidden overlap")
  }
  if self.completion != Exhaustive ||
    self.total == Some(0N) ||
    (required.is_empty() && forbidden.is_empty()) {
    return self
  }
  let selected = []
  for factor in self.factors {
    let yes = []
    let no = []
    for pos, node in factor.nodes {
      if required.member_unchecked(node) {
        yes.push(pos)
      }
      if forbidden.member_unchecked(node) {
        no.push(pos)
      }
    }
    if yes.is_empty() && no.is_empty() {
      selected.push(factor)
      continue
    }
    let choices = factor.choices.filter(s => {
      yes.all(i => s.member_unchecked(i)) && !no.any(i => s.member_unchecked(i))
    })
    selected.push({ nodes: factor.nodes, choices, })
  }
  make_index(self.graph, self.semantics, Exhaustive, self.steps, selected)
}

///|
fn Factor::append(self : Factor, choice : Int32, into : ArgumentSet) -> Unit {
  for pos in self.choices[choice].nodes() {
    into.insert_unchecked(self.nodes[pos])
  }
}

///|
/// Zero-based mixed-radix lookup. The last component changes fastest.
pub fn ExtensionIndex::at(
  self : ExtensionIndex,
  rank : BigInt,
) -> ArgumentSet? raise ArgueError {
  if rank < 0N {
    raise ArgueError("E_RANK: negative rank")
  }
  guard self.total is Some(total) && rank < total else { return None }
  let result = ArgumentSet::empty(self.graph.size())
  let mut offset = rank
  for i = self.factors.length() - 1; i >= 0; i = i - 1 {
    let factor = self.factors[i]
    if factor.choices.length() == 1 || offset == 0N {
      factor.append(0, result)
    } else {
      let width = BigInt::from_int(factor.choices.length())
      factor.append((offset % width).to_int(), result)
      offset = offset / width
    }
  }
  Some(result)
}

///|
/// Inverse of at() within this filtered index. None means no match on an
/// exhaustive index. Inspect completion() to distinguish an unfinished search.
pub fn ExtensionIndex::rank_of(
  self : ExtensionIndex,
  candidate : ArgumentSet,
) -> BigInt? raise ArgueError {
  self.graph.require_set(candidate)
  guard self.total is Some(total) && total > 0N else { return None }
  let mut rank = 0N
  for factor in self.factors {
    let mut digit = -1
    for index, choice in factor.choices {
      let mut same = true
      for pos, node in factor.nodes {
        if choice.member_unchecked(pos) != candidate.member_unchecked(node) {
          same = false
          break
        }
      }
      if same {
        digit = index
        break
      }
    }
    if digit < 0 {
      return None
    }
    if factor.choices.length() > 1 {
      rank = rank * BigInt::from_int(factor.choices.length()) +
        BigInt::from_int(digit)
    }
  }
  Some(rank)
}

///|
/// Distances add over disjoint factors. Retain the original order on ties.
fn Factor::minima(self : Factor, baseline : ArgumentSet, all : Bool) -> Factor {
  if self.choices.length() <= 1 {
    return self
  }
  let mut minimum = self.nodes.length() + 1
  let choices = []
  for choice in self.choices {
    let mut distance = 0
    for pos, node in self.nodes {
      if choice.member_unchecked(pos) != baseline.member_unchecked(node) {
        distance += 1
        if distance > minimum {
          break
        }
      }
    }
    if distance < minimum {
      minimum = distance
      choices.clear()
      choices.push(choice)
    } else if all && distance == minimum {
      choices.push(choice)
    }
  }
  { nodes: self.nodes, choices, }
}

///|
/// A reusable index of every minimum-edit solution, including ties.
/// Further restrictions filter these minima without re-optimizing.
pub fn ExtensionIndex::nearest_index(
  self : ExtensionIndex,
  baseline : ArgumentSet,
) -> ExtensionIndex raise ArgueError {
  self.graph.require_set(baseline)
  guard self.total is Some(total) && total > 0N else { return self }
  let factors = self.factors.map(factor => factor.minima(baseline, true))
  make_index(self.graph, self.semantics, Exhaustive, self.steps, factors)
}

///|
/// First local minima give the lowest mixed-radix rank on ties.
pub fn ExtensionIndex::nearest(
  self : ExtensionIndex,
  baseline : ArgumentSet,
) -> ArgumentSet? raise ArgueError {
  self.graph.require_set(baseline)
  guard self.total is Some(total) && total > 0N else { return None }
  let result = ArgumentSet::empty(self.graph.size())
  for factor in self.factors {
    factor.minima(baseline, false).append(0, result)
  }
  Some(result)
}
