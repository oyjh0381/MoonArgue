///|
pub struct GroundedCertificate {
  priv model : NamedFramework
  priv labels : Array[Label]
  priv ranks : Array[Int32]
  priv witnesses : Array[Int32?]
}

///|
pub struct CertificateCheck {
  priv model : NamedFramework
  priv issues : Array[(Int32, String)]
  priv truncated : Bool
}

///|
pub fn CertificateCheck::is_valid(self : CertificateCheck) -> Bool {
  self.issues.is_empty()
}

///|
pub fn CertificateCheck::issues(
  self : CertificateCheck,
) -> Array[(Int32, String)] {
  self.issues.copy()
}

///|
pub fn CertificateCheck::to_json(
  self : CertificateCheck,
) -> Json raise ArgueError {
  let issues = []
  for issue in self.issues {
    issues.push(
      Json::object(
        Map([
          ("argument", Json::string(self.model.name(issue.0))),
          ("code", Json::string(issue.1)),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("valid", Json::boolean(self.is_valid())),
      ("issues", Json::array(issues)),
      ("issuesTruncated", Json::boolean(self.truncated)),
    ]),
  )
}

///|
fn parse_label(text : String) -> Label raise ArgueError {
  match text {
    "accepted" => Accepted
    "rejected" => Rejected
    "undecided" => Undecided
    _ => raise ArgueError("E_LABEL: expected accepted, rejected or undecided")
  }
}

///|
pub fn GroundedTrace::certificate(
  self : GroundedTrace,
  model : NamedFramework,
) -> GroundedCertificate raise ArgueError {
  if model.graph.size() != self.graph.size() ||
    model.graph.attacks != self.graph.attacks {
    raise ArgueError("E_FRAMEWORK: certificate identity map differs")
  }
  {
    model,
    labels: self.labels.copy(),
    ranks: self.ranks.copy(),
    witnesses: self.witnesses.copy(),
  }
}

///|
pub fn certificate_from_json(
  model : NamedFramework,
  value : Json,
) -> GroundedCertificate raise ArgueError {
  let fields = json_object(value, "certificate")
  check_fields(fields, ["version", "kind", "entries"])
  ignore(json_int(required(fields, "version"), 1, 1, "certificate version"))
  if json_string(required(fields, "kind"), "certificate kind") != "grounded" {
    raise ArgueError("E_CERTIFICATE: unsupported certificate kind")
  }
  let entries = json_array(required(fields, "entries"), "certificate entries")
  let n = model.graph.size()
  if entries.length() != n {
    raise ArgueError("E_CERTIFICATE: expected one entry for each argument")
  }
  let seen = Array::make(n, false)
  let labels = Array::make(n, Undecided)
  let ranks = Array::make(n, -1)
  let witnesses : Array[Int32?] = Array::make(n, None)
  for entry in entries {
    let item = json_object(entry, "certificate entry")
    check_fields(item, ["argument", "label", "round", "witness"])
    let node = model.require(
      json_string(required(item, "argument"), "certificate argument"),
    )
    if seen[node] {
      raise ArgueError("E_DUPLICATE: repeated certificate argument")
    }
    seen[node] = true
    labels[node] = parse_label(
      json_string(required(item, "label"), "certificate label"),
    )
    ranks[node] = match required(item, "round") {
      Null => -1
      value => json_int(value, 1, n.max(1), "certificate round")
    }
    witnesses[node] = match required(item, "witness") {
      Null => None
      String(name) => Some(model.require(name))
      _ =>
        raise ArgueError(
          "E_CERTIFICATE: witness must be null or an argument identity",
        )
    }
  }
  { model, labels, ranks, witnesses, }
}

///|
pub fn GroundedCertificate::to_json(
  self : GroundedCertificate,
) -> Json raise ArgueError {
  require_renderable(self.model.graph)
  let entries = []
  for i = 0; i < self.labels.length(); i = i + 1 {
    let witness = match self.witnesses[i] {
      Some(node) => Json::string(self.model.name(node))
      None => Json::null()
    }
    entries.push(
      Json::object(
        Map([
          ("argument", Json::string(self.model.name(i))),
          ("label", Json::string(label_name(self.labels[i]))),
          (
            "round",
            joptional_int(
              if self.ranks[i] < 0 {
                None
              } else {
                Some(self.ranks[i])
              },
            ),
          ),
          ("witness", witness),
        ]),
      ),
    )
  }
  Json::object(
    Map([
      ("version", jint(1)),
      ("kind", Json::string("grounded")),
      ("entries", Json::array(entries)),
    ]),
  )
}

///|
/// Checks local labelling rules and strictly decreasing defence ranks.
/// No enumeration is used; successful verification proves grounded, not just
/// complete, because accepted claims cannot be circularly justified.
pub fn GroundedCertificate::check(
  self : GroundedCertificate,
) -> CertificateCheck {
  let graph = self.model.graph
  let issues = []
  let mut truncated = false
  fn issue(node : Int32, code : String) -> Unit {
    if issues.length() < 1000 {
      issues.push((node, code))
    } else {
      truncated = true
    }
  }
  for node = 0; node < graph.size(); node = node + 1 {
    let incoming = graph.incoming[node]
    let any_in = incoming.any(a => self.labels[a] == Accepted)
    let all_out = incoming.all(a => self.labels[a] == Rejected)
    match self.labels[node] {
      Accepted => {
        if !all_out {
          issue(node, "IN_HAS_NON_OUT_ATTACKER")
        }
        if self.ranks[node] < 1 {
          issue(node, "IN_WITHOUT_POSITIVE_RANK")
        }
        if self.witnesses[node] is Some(_) {
          issue(node, "IN_HAS_REJECTION_WITNESS")
        }
        for attacker in incoming {
          if self.ranks[attacker] < 1 ||
            self.ranks[attacker] >= self.ranks[node] {
            issue(node, "DEFENCE_RANK_NOT_DECREASING")
            break
          }
        }
      }
      Rejected => {
        if !any_in {
          issue(node, "OUT_WITHOUT_IN_ATTACKER")
        }
        match self.witnesses[node] {
          None => issue(node, "OUT_WITHOUT_WITNESS")
          Some(witness) => {
            if self.labels[witness] != Accepted || !incoming.contains(witness) {
              issue(node, "INVALID_REJECTION_WITNESS")
            }
            if self.ranks[node] < 1 || self.ranks[node] != self.ranks[witness] {
              issue(node, "REJECTION_RANK_MISMATCH")
            }
          }
        }
      }
      Undecided => {
        if any_in || all_out {
          issue(node, "UNDECIDED_RULE_VIOLATION")
        }
        if self.ranks[node] != -1 || self.witnesses[node] is Some(_) {
          issue(node, "UNDECIDED_HAS_PROOF_RANK")
        }
      }
    }
  }
  { model: self.model, issues, truncated, }
}
