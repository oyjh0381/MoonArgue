///|
pub struct FamilyComparison {
  priv graph : Framework
  priv left_semantics : Semantics
  priv right_semantics : Semantics
  priv complete : Bool
  priv common : Array[ArgumentSet]
  priv only_left : Array[ArgumentSet]?
  priv only_right : Array[ArgumentSet]?
}

///|
fn set_key(set : ArgumentSet) -> String {
  set.nodes().map(i => i.to_string()).join(",")
}

///|
pub fn SearchReport::compare_family(
  self : SearchReport,
  other : SearchReport,
) -> FamilyComparison raise ArgueError {
  if self.graph.size() != other.graph.size() ||
    self.graph.attacks != other.graph.attacks {
    raise ArgueError(
      "E_FRAMEWORK: extension families belong to different frameworks",
    )
  }
  let left_keys : Map[String, Bool] = Map([])
  let right_keys : Map[String, Bool] = Map([])
  for extension in self.results {
    left_keys[set_key(extension)] = true
  }
  for extension in other.results {
    right_keys[set_key(extension)] = true
  }
  let complete = self.is_exhaustive() && other.is_exhaustive()
  let common = []
  let only_left = []
  let only_right = []
  for extension in self.results {
    if right_keys.contains(set_key(extension)) {
      common.push(extension)
    } else if complete {
      only_left.push(extension)
    }
  }
  if complete {
    for extension in other.results {
      if !left_keys.contains(set_key(extension)) {
        only_right.push(extension)
      }
    }
  }
  {
    graph: self.graph,
    left_semantics: self.semantics,
    right_semantics: other.semantics,
    complete,
    common,
    only_left: if complete {
      Some(only_left)
    } else {
      None
    },
    only_right: if complete {
      Some(only_right)
    } else {
      None
    },
  }
}

///|
pub fn FamilyComparison::is_exhaustive(self : FamilyComparison) -> Bool {
  self.complete
}

///|
pub fn FamilyComparison::common(self : FamilyComparison) -> Array[ArgumentSet] {
  self.common.copy()
}

///|
pub fn FamilyComparison::left_only(
  self : FamilyComparison,
) -> Array[ArgumentSet]? {
  self.only_left.map(a => a.copy())
}

///|
pub fn FamilyComparison::right_only(
  self : FamilyComparison,
) -> Array[ArgumentSet]? {
  self.only_right.map(a => a.copy())
}

///|
fn named_family(
  model : NamedFramework,
  family : Array[ArgumentSet],
) -> Json raise ArgueError {
  let result = []
  let mut members = 0
  for extension in family {
    model.graph.require_set(extension)
    members = members + extension.cardinality()
    if members > 100000 {
      raise ArgueError("E_LIMIT: family rendering exceeds membership limit")
    }
    result.push(jstrings(model.describe(extension.nodes())))
  }
  Json::array(result)
}

///|
pub fn FamilyComparison::to_json(
  self : FamilyComparison,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: family comparison and identity map differ")
  }
  let left = match self.only_left {
    Some(a) => named_family(model, a)
    None => Json::null()
  }
  let right = match self.only_right {
    Some(a) => named_family(model, a)
    None => Json::null()
  }
  Json::object(
    Map([
      ("leftSemantics", Json::string(self.left_semantics.name())),
      ("rightSemantics", Json::string(self.right_semantics.name())),
      ("exhaustive", Json::boolean(self.complete)),
      ("knownCommon", named_family(model, self.common)),
      ("leftOnly", left),
      ("rightOnly", right),
    ]),
  )
}

///|
pub fn Framework::compare_semantics(
  self : Framework,
  left : Semantics,
  right : Semantics,
  limits~ : SearchLimits = SearchLimits::default(),
) -> FamilyComparison raise ArgueError {
  self
  .solve_components(left, limits~)
  .compare_family(self.solve_components(right, limits~))
}
