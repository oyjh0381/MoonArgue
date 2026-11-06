///|
pub struct LabellingAudit {
  priv graph : Framework
  priv labels : Array[Label]
  priv violations : Array[(Int32, String)]
}

///|
/// Checks the three biconditional complete-labelling rules at every vertex.
pub fn Framework::audit_labelling(
  self : Framework,
  labels : Array[Label],
) -> LabellingAudit raise ArgueError {
  if labels.length() != self.size() {
    raise ArgueError("E_SIZE: one label per argument is required")
  }
  let violations = []
  for node = 0; node < self.size(); node = node + 1 {
    let any_in = self.incoming[node].any(a => labels[a] == Accepted)
    let all_out = self.incoming[node].all(a => labels[a] == Rejected)
    match labels[node] {
      Accepted =>
        if !all_out {
          violations.push((node, "IN_WITH_NON_OUT_ATTACKER"))
        }
      Rejected =>
        if !any_in {
          violations.push((node, "OUT_WITHOUT_IN_ATTACKER"))
        }
      Undecided =>
        if any_in || all_out {
          violations.push((node, "INVALID_UNDECIDED"))
        }
    }
  }
  { graph: self, labels: labels.copy(), violations, }
}

///|
pub fn LabellingAudit::is_complete(self : LabellingAudit) -> Bool {
  self.violations.is_empty()
}

///|
pub fn LabellingAudit::is_stable(self : LabellingAudit) -> Bool {
  self.is_complete() && !self.labels.contains(Undecided)
}

///|
pub fn LabellingAudit::is_grounded(self : LabellingAudit) -> Bool {
  self.labels == self.graph.grounded()
}

///|
pub fn LabellingAudit::violations(
  self : LabellingAudit,
) -> Array[(Int32, String)] {
  self.violations.copy()
}

///|
pub fn LabellingAudit::arguments_with_label(
  self : LabellingAudit,
  label : Label,
) -> ArgumentSet {
  let result : ArgumentSet = {
    capacity: self.graph.size(),
    words: Array::make((self.graph.size() + 31) / 32, 0U),
  }
  for i = 0; i < self.labels.length(); i = i + 1 {
    if self.labels[i] == label {
      result.insert_unchecked(i)
    }
  }
  result
}

///|
pub fn LabellingAudit::extension(
  self : LabellingAudit,
) -> ArgumentSet raise ArgueError {
  if !self.is_complete() {
    raise ArgueError(
      "E_LABELLING: incomplete labels do not define a complete extension",
    )
  }
  self.arguments_with_label(Accepted)
}

///|
pub fn labelling_from_json(
  model : NamedFramework,
  value : Json,
) -> LabellingAudit raise ArgueError {
  let entries = json_array(value, "labelling")
  if entries.length() != model.graph.size() {
    raise ArgueError("E_SIZE: one labelling entry per argument is required")
  }
  let seen = Array::make(model.graph.size(), false)
  let labels = Array::make(model.graph.size(), Undecided)
  for entry in entries {
    let fields = json_object(entry, "labelling entry")
    check_fields(fields, ["argument", "label"])
    let node = model.require(
      json_string(required(fields, "argument"), "labelling argument"),
    )
    if seen[node] {
      raise ArgueError("E_DUPLICATE: repeated labelling argument")
    }
    seen[node] = true
    labels[node] = parse_label(
      json_string(required(fields, "label"), "labelling label"),
    )
  }
  model.graph.audit_labelling(labels)
}

///|
pub fn LabellingAudit::to_json(
  self : LabellingAudit,
  model : NamedFramework,
) -> Json raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: labelling and identity map differ")
  }
  require_renderable(self.graph)
  let entries = []
  let violations = []
  for i = 0; i < self.labels.length(); i = i + 1 {
    entries.push(
      Json::object(
        Map([
          ("argument", Json::string(model.name(i))),
          ("label", Json::string(label_name(self.labels[i]))),
        ]),
      ),
    )
  }
  for violation in self.violations {
    violations.push(
      Json::object(
        Map([
          ("argument", Json::string(model.name(violation.0))),
          ("code", Json::string(violation.1)),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("complete", Json::boolean(self.is_complete())),
      ("stable", Json::boolean(self.is_stable())),
      ("grounded", Json::boolean(self.is_grounded())),
      ("labelling", Json::array(entries)),
      ("violations", Json::array(violations)),
    ]),
  )
}
