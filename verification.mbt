///|
pub struct FamilyVerification {
  priv model : NamedFramework
  priv semantics : Semantics
  priv soundness : Verdict
  priv completeness : Verdict
  priv invalid_members : Array[Int32]
  priv duplicate_entries : Array[Int32]
  priv missing : Array[ArgumentSet]
  priv completion : Completion
}

///|
pub fn FamilyVerification::soundness(self : FamilyVerification) -> Verdict {
  self.soundness
}

///|
pub fn FamilyVerification::completeness(self : FamilyVerification) -> Verdict {
  self.completeness
}

///|
pub fn FamilyVerification::to_json(
  self : FamilyVerification,
) -> Json raise ArgueError {
  Json::object(
    Map([
      ("semantics", Json::string(self.semantics.name())),
      ("soundness", Json::string(self.soundness.name())),
      ("completeness", Json::string(self.completeness.name())),
      ("verificationCompletion", Json::string(self.completion.name())),
      ("invalidExtensionIndices", jints(self.invalid_members)),
      ("duplicateExtensionIndices", jints(self.duplicate_entries)),
      ("knownMissingExtensions", named_family(self.model, self.missing)),
    ]),
  )
}

///|
/// Treats externally supplied extension lists as claims, not trusted results.
/// Checking each complete/stable/grounded extension is polynomial. Preferred
/// and other maximal/ideal soundness, and exhaustive-family completeness,
/// require bounded recomputation.
pub fn NamedFramework::verify_family(
  self : NamedFramework,
  semantics : Semantics,
  claimed : Array[Array[String]],
  limits~ : SearchLimits = SearchLimits::default(),
) -> FamilyVerification raise ArgueError {
  limits.validate()
  if claimed.length() > limits.max_extensions {
    raise ArgueError("E_LIMIT: too many claimed extensions")
  }
  let sets = []
  let keys : Map[String, Bool] = Map([])
  let duplicates = []
  let invalid = []
  let mut memberships = 0
  for names in claimed {
    memberships = memberships + names.length()
    if memberships > 100000 {
      raise ArgueError("E_LIMIT: too many claimed memberships")
    }
    let set = ArgumentSet::from_nodes(self.graph.size(), self.resolve(names))
    let key = set_key(set)
    if keys.contains(key) {
      duplicates.push(sets.length())
    }
    keys[key] = true
    sets.push(set)
  }
  let reference = self.graph.solve_components(semantics, limits~)
  let reference_keys : Map[String, Bool] = Map([])
  for set in reference.results {
    reference_keys[set_key(set)] = true
  }
  let mut undecidable = false
  for i = 0; i < sets.length(); i = i + 1 {
    let set = sets[i]
    let valid = match semantics {
      Grounded => set.same_members(self.graph.grounded_set())
      Complete => self.graph.is_complete(set)
      Stable => self.graph.is_stable(set)
      Preferred | SemiStable | Stage | Ideal =>
        if !(if semantics == Stage {
            self.graph.conflict_free(set)
          } else {
            self.graph.admissible(set)
          }) {
          false
        } else if reference.is_exhaustive() {
          reference_keys.contains(set_key(set))
        } else {
          undecidable = true
          true
        }
    }
    if !valid {
      invalid.push(i)
    }
  }
  let missing = reference.results.filter(set => !keys.contains(set_key(set)))
  let soundness = if !invalid.is_empty() || !duplicates.is_empty() {
    No
  } else if undecidable {
    Unknown
  } else {
    Yes
  }
  let completeness = if !missing.is_empty() {
    No
  } else if !reference.is_exhaustive() {
    Unknown
  } else {
    Yes
  }
  {
    model: self,
    semantics,
    soundness,
    completeness,
    invalid_members: invalid,
    duplicate_entries: duplicates,
    missing,
    completion: reference.completion,
  }
}

///|
pub fn NamedFramework::verify_family_json(
  self : NamedFramework,
  value : Json,
  limits~ : SearchLimits = SearchLimits::default(),
) -> FamilyVerification raise ArgueError {
  let fields = json_object(value, "family claim")
  check_fields(fields, ["semantics", "extensions"])
  let semantics = parse_semantics(
    json_string(required(fields, "semantics"), "claim semantics"),
  )
  let entries = json_array(required(fields, "extensions"), "claimed extensions")
  if entries.length() > limits.max_extensions {
    raise ArgueError("E_LIMIT: too many claimed extensions")
  }
  let family = []
  for entry in entries {
    family.push(string_array(entry, "claimed members"))
  }
  self.verify_family(semantics, family, limits~)
}
