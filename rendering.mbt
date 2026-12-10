///|
fn dot_quote(text : String) -> String {
  let buffer = StringBuilder()
  buffer.write_string("\"")
  for c in text {
    if c == '\\' || c == '"' {
      buffer.write_string("\\")
    }
    buffer.write_char(c)
  }
  buffer.write_string("\"")
  buffer.to_string()
}

///|
fn render_dot(
  model : NamedFramework,
  labels : Array[Label],
  title : String,
) -> String raise ArgueError {
  require_renderable(model.graph)
  if labels.length() != model.graph.size() {
    raise ArgueError("E_SIZE: DOT labels do not match graph")
  }
  let lines = [
    "digraph MoonArgue {",
    "  graph [label=" + dot_quote(title) + ", labelloc=t];",
    "  node [style=filled, shape=box];",
  ]
  for i = 0; i < model.names.length(); i = i + 1 {
    let color = match labels[i] {
      Accepted => "#bbf7d0"
      Rejected => "#fecaca"
      Undecided => "#fef08a"
    }
    let label = model.names[i] + " (" + label_name(labels[i]) + ")"
    lines.push(
      "  n" +
      i.to_string() +
      " [label=" +
      dot_quote(label) +
      ", fillcolor=" +
      dot_quote(color) +
      "];",
    )
  }
  for edge in model.graph.attacks {
    lines.push("  n" + edge.0.to_string() + " -> n" + edge.1.to_string() + ";")
  }
  lines.push("}")
  let output = lines.join("\n") + "\n"
  if output.length() > 16000000 {
    raise ArgueError("E_LIMIT: DOT output too large")
  }
  output
}

///|
pub fn NamedFramework::to_dot(self : NamedFramework) -> String raise ArgueError {
  render_dot(self, self.graph.grounded(), "grounded labelling")
}

///|
pub fn NamedFramework::extension_dot(
  self : NamedFramework,
  extension : ArgumentSet,
) -> String raise ArgueError {
  if !self.graph.is_complete(extension) {
    raise ArgueError(
      "E_EXTENSION: DOT extension must satisfy complete semantics",
    )
  }
  render_dot(
    self,
    self.graph.labelling(extension),
    "complete extension labelling",
  )
}

///|
pub fn ProofSlice::to_dot(
  self : ProofSlice,
  model : NamedFramework,
) -> String raise ArgueError {
  if model.graph.size() != self.trace.graph.size() ||
    model.graph.attacks != self.trace.graph.attacks {
    raise ArgueError("E_FRAMEWORK: proof DOT identity map differs")
  }
  let names = model.describe(self.included)
  let partial = model.induced_names(names)
  let labels = self.included.map(i => self.trace.labels[i])
  render_dot(
    partial,
    labels,
    if self.complete {
      "grounded evidence slice"
    } else {
      "TRUNCATED grounded evidence slice"
    },
  )
}

///|
fn quoted_names(
  model : NamedFramework,
  set : ArgumentSet?,
) -> String raise ArgueError {
  match set {
    None => "unavailable"
    Some(s) => "{" + model.describe(s.nodes()).map(dot_quote).join(", ") + "}"
  }
}

///|
pub fn ArgumentExplanation::to_text(
  self : ArgumentExplanation,
) -> String raise ArgueError {
  let answer = self.result.query(self.target)
  let reason = self.trace.reason(self.target)
  let lines = [
    "Argument: " + dot_quote(self.model.name(self.target)),
    "Semantics: " + self.result.semantics.name(),
    "Search: " + self.result.completion.name(),
    "Credulous: " + answer.credulous.name(),
    "Skeptical: " + answer.skeptical.name(),
    "Witness extension: " + quoted_names(self.model, answer.witness),
    "Counterexample extension: " +
    quoted_names(self.model, answer.counterexample),
    "Grounded label: " + label_name(reason.label),
  ]
  if reason.round >= 0 {
    lines.push("Grounded round: " + reason.round.to_string())
  }
  if reason.attacking_witness is Some(w) {
    lines.push("Accepted attacker: " + dot_quote(self.model.name(w)))
  }
  for attacker in self.model.graph.incoming[self.target] {
    lines.push(
      "Attacker: " +
      dot_quote(self.model.name(attacker)) +
      " [grounded " +
      label_name(self.trace.labels[attacker]) +
      "]",
    )
  }
  if answer.witness is Some(extension) {
    let defence = self.model.graph.defence_certificate(extension, self.target)
    for pair in defence.pairs {
      lines.push(
        "Defence: " +
        dot_quote(self.model.name(pair.1)) +
        " attacks " +
        dot_quote(self.model.name(pair.0)),
      )
    }
    for attacker in defence.unanswered {
      lines.push(
        "Unanswered attacker in witness: " +
        dot_quote(self.model.name(attacker)),
      )
    }
  }
  lines.push(
    "Interpretation is relative to the supplied attack graph, not factual truth.",
  )
  let result = lines.join("\n") + "\n"
  if result.length() > 16000000 {
    raise ArgueError("E_LIMIT: explanation text too large")
  }
  result
}

///|
pub fn NamedFramework::grounded_text(
  self : NamedFramework,
) -> String raise ArgueError {
  require_renderable(self.graph)
  let trace = self.graph.grounded_trace()
  let lines = ["Grounded labelling"]
  for i = 0; i < self.names.length(); i = i + 1 {
    let reason = trace.reason(i)
    let rank = if reason.round < 0 { "none" } else { reason.round.to_string() }
    lines.push(
      dot_quote(self.names[i]) +
      " : " +
      label_name(reason.label) +
      ", round=" +
      rank,
    )
  }
  lines.join("\n") + "\n"
}
