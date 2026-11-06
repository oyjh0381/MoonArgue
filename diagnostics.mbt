///|
pub(all) struct GraphSummary {
  arguments : Int32
  attacks : Int32
  self_attacks : Int32
  reciprocal_pairs : Int32
  isolated_arguments : Int32
  unattacked_arguments : Int32
  weak_components : Int32
  strong_components : Int32
  largest_strong_component : Int32
  max_in_degree : Int32
  max_out_degree : Int32
  acyclic : Bool
  off_diagonal_density : Double
}

///|
pub fn Framework::summary(self : Framework) -> GraphSummary {
  let mut self_attacks = 0
  let mut reciprocal = 0
  let mut max_in = 0
  let mut max_out = 0
  let lookup : Map[(Int32, Int32), Bool] = Map([])
  for edge in self.attacks {
    lookup[edge] = true
  }
  for edge in self.attacks {
    if edge.0 == edge.1 {
      self_attacks = self_attacks + 1
    } else if edge.0 < edge.1 && lookup.contains((edge.1, edge.0)) {
      reciprocal = reciprocal + 1
    }
  }
  for node = 0; node < self.size(); node = node + 1 {
    max_in = max_in.max(self.incoming[node].length())
    max_out = max_out.max(self.outgoing[node].length())
  }
  let groups = self.strong_components()
  let mut largest = 0
  for group in groups {
    largest = largest.max(group.length())
  }
  let denominator = self.size().to_double() * (self.size() - 1).to_double()
  {
    arguments: self.size(),
    attacks: self.edge_count(),
    self_attacks,
    reciprocal_pairs: reciprocal,
    isolated_arguments: self.isolated().length(),
    unattacked_arguments: self.unattacked().length(),
    weak_components: self.components().length(),
    strong_components: groups.length(),
    largest_strong_component: largest,
    max_in_degree: max_in,
    max_out_degree: max_out,
    acyclic: self_attacks == 0 && largest <= 1,
    off_diagonal_density: if denominator <= 0.0 {
      0.0
    } else {
      (self.edge_count() - self_attacks).to_double() / denominator
    },
  }
}

///|
pub fn GraphSummary::to_json(self : GraphSummary) -> Json {
  Json::object(
    Map([
      ("arguments", jint(self.arguments)),
      ("attacks", jint(self.attacks)),
      ("selfAttacks", jint(self.self_attacks)),
      ("reciprocalPairs", jint(self.reciprocal_pairs)),
      ("isolatedArguments", jint(self.isolated_arguments)),
      ("unattackedArguments", jint(self.unattacked_arguments)),
      ("weakComponents", jint(self.weak_components)),
      ("strongComponents", jint(self.strong_components)),
      ("largestStrongComponent", jint(self.largest_strong_component)),
      ("maxInDegree", jint(self.max_in_degree)),
      ("maxOutDegree", jint(self.max_out_degree)),
      ("acyclic", Json::boolean(self.acyclic)),
      ("offDiagonalDensity", Json::number(self.off_diagonal_density)),
    ]),
  )
}

///|
pub fn NamedFramework::analysis_json(
  self : NamedFramework,
) -> Json raise ArgueError {
  let strong = []
  for group in self.graph.strong_components() {
    strong.push(jstrings(self.describe(group)))
  }
  let weak = []
  for group in self.graph.components() {
    weak.push(jstrings(self.describe(group)))
  }
  let cycle = match self.graph.cycle_witness() {
    Some(nodes) => jstrings(self.describe(nodes))
    None => Json::null()
  }
  Json::object(
    Map([
      ("summary", self.graph.summary().to_json()),
      ("weakComponents", Json::array(weak)),
      ("strongComponents", Json::array(strong)),
      ("cycleWitness", cycle),
      ("unattacked", jstrings(self.describe(self.graph.unattacked()))),
      ("selfAttacking", jstrings(self.describe(self.graph.self_attacking()))),
      ("grounded", self.graph.grounded_trace().to_json(self)),
    ]),
  )
}
