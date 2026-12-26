///|
priv struct Selection {
  required : ArgumentSet
  forbidden : ArgumentSet
  baseline : ArgumentSet?
  target : Int32?
  rank : BigInt?
}

///|
fn parse_selection(
  model : NamedFramework,
  fields : Map[String, Json],
) -> Selection raise ArgueError {
  fn members(key : String) -> ArgumentSet raise ArgueError {
    match fields.get(key) {
      None => ArgumentSet::empty(model.graph.size())
      Some(value) =>
        ArgumentSet::from_nodes(
          model.graph.size(),
          model.resolve(string_array(value, key)),
        )
    }
  }
  let required = members("required")
  let forbidden = members("forbidden")
  if !required.intersection(forbidden).is_empty() {
    raise ArgueError("E_CONDITION: required and forbidden overlap")
  }
  let baseline = if fields.contains("members") {
    Some(members("members"))
  } else {
    None
  }
  let target = match fields.get("argument") {
    Some(value) => Some(model.require(json_string(value, "argument")))
    None => None
  }
  let rank : BigInt? = match fields.get("rank") {
    None => None
    Some(value) => {
      let text = json_string(value, "rank")
      // 2^100000 has 30103 digits, covering the entire construction domain.
      if text.is_empty() ||
        text.length() > 30103 ||
        (text.length() > 1 && text.has_prefix("0")) {
        raise ArgueError("E_RANK: expected a canonical unsigned decimal rank")
      }
      for c in text {
        if c < '0' || c > '9' {
          raise ArgueError("E_RANK: decimal digits required")
        }
      }
      Some(
        @json.from_json(value) catch {
          _ => raise ArgueError("E_RANK: invalid rank")
        },
      )
    }
  }
  { required, forbidden, baseline, target, rank, }
}

///|
fn exact_count(value : BigInt?) -> Json {
  match value {
    Some(count) => Json::string(count.to_string())
    None => Json::null()
  }
}

///|
fn ExtensionIndex::selection_json(
  self : ExtensionIndex,
  model : NamedFramework,
  options : Selection,
) -> Json raise ArgueError {
  let fields = Map([
    ("semantics", Json::string(self.semantics.name())),
    ("completion", Json::string(self.completion.name())),
    ("steps", jint(self.steps)),
    ("count", exact_count(self.count())),
  ])
  if options.target is Some(node) {
    let (credulous, skeptical) = self.acceptance(node)
    fields["argument"] = Json::string(model.name(node))
    fields["supportCount"] = exact_count(self.support_count(node))
    fields["credulous"] = Json::string(credulous.name())
    fields["skeptical"] = Json::string(skeptical.name())
  }
  if options.rank is Some(rank) {
    fields["extension"] = named_optional_set(model, self.at(rank))
  }
  if options.baseline is Some(baseline) {
    let ties = self.nearest_index(baseline)
    let closest = ties.at(0N)
    fields["memberRank"] = exact_count(self.rank_of(baseline))
    fields["nearestCount"] = exact_count(ties.count())
    if options.target is Some(node) {
      fields["nearestSupportCount"] = exact_count(ties.support_count(node))
    }
    fields["nearest"] = named_optional_set(model, closest)
    fields["changes"] = match closest {
      Some(set) =>
        jint(
          baseline.difference(set).cardinality() +
          set.difference(baseline).cardinality(),
        )
      None => Json::null()
    }
  }
  Json::object(fields)
}
