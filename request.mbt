///|
priv enum RequestOperation {
  SolveRequest
  QueryRequest(String)
  SelectRequest(Selection)
  GroundedRequest
  AnalyzeRequest
  ConvertRequest(String)
  AuditRequest(Array[String])
  DefenceRequest(String, Array[String])
  ReachRequest(String, Bool)
  PatchRequest(Array[GraphChange])
  CompareRequest(NamedFramework)
  ConditionRequest(Array[String], Array[String])
  FamilyCompareRequest(Semantics)
  CertificateRequest
  VerifyCertificateRequest(Json)
  VerifyFamilyRequest(Json)
  ExplainRequest(String)
  DecideRequest(String, QueryMode)
  LabellingRequest(Json)
}

///|
pub struct Request {
  priv model : NamedFramework
  priv operation : RequestOperation
  priv semantics : Semantics
  priv limits : SearchLimits
  priv strategy : String
}

///|
pub fn Request::framework(self : Request) -> NamedFramework {
  self.model
}

///|
pub fn Request::semantics(self : Request) -> Semantics {
  self.semantics
}

///|
pub fn Request::limits(self : Request) -> SearchLimits {
  self.limits
}

///|
fn string_array(
  value : Json,
  context : String,
) -> Array[String] raise ArgueError {
  let result = []
  for item in json_array(value, context) {
    result.push(json_string(item, context))
  }
  result
}

///|
fn request_model(fields : Map[String, Json]) -> NamedFramework raise ArgueError {
  let limits = match fields.get("buildLimits") {
    None => BuildLimits::default()
    Some(value) => build_limits_from_json(value)
  }
  match (fields.get("framework"), fields.get("source")) {
    (Some(value), None) => {
      if fields.contains("inputFormat") {
        raise ArgueError("E_SCHEMA: inputFormat requires source text")
      }
      framework_from_json(value, limits~)
    }
    (None, Some(value)) => {
      let source = json_string(value, "source")
      let format = json_string(required(fields, "inputFormat"), "inputFormat")
      if format == "json" {
        framework_from_json(parse_json_text(source), limits~)
      } else {
        let model = parse_framework(source, format)
        limits.check(model.names, model.graph.edge_count())
        model
      }
    }
    _ =>
      raise ArgueError("E_SCHEMA: provide exactly one of framework and source")
  }
}

///|
fn boolean_field(
  fields : Map[String, Json],
  key : String,
  fallback : Bool,
) -> Bool raise ArgueError {
  match fields.get(key) {
    None => fallback
    Some(True) => true
    Some(False) => false
    _ => raise ArgueError("E_SCHEMA: expected boolean field")
  }
}

///|
pub fn request_from_json(value : Json) -> Request raise ArgueError {
  let fields = json_object(value, "request")
  ignore(json_int(required(fields, "version"), 1, 1, "version"))
  let operation_name = json_string(required(fields, "operation"), "operation")
  let allowed = [
    "version", "operation", "framework", "source", "inputFormat", "buildLimits",
  ]
  let has_search = [
    "solve", "query", "audit", "compare", "condition", "compare-semantics", "explain",
    "decide", "select",
  ].contains(operation_name)
  if has_search {
    for key in ["semantics", "limits", "strategy"] {
      allowed.push(key)
    }
  }
  match operation_name {
    "select" =>
      for key in ["argument", "required", "forbidden", "members", "rank"] {
        allowed.push(key)
      }
    "decide" => {
      allowed.push("argument")
      allowed.push("mode")
    }
    "explain" => allowed.push("argument")
    "review-labelling" => allowed.push("claim")
    "condition" => {
      allowed.push("required")
      allowed.push("forbidden")
    }
    "compare-semantics" => allowed.push("rightSemantics")
    "verify-family" => {
      allowed.push("claim")
      allowed.push("limits")
    }
    "verify-certificate" => allowed.push("claim")
    "query" | "reach" => allowed.push("argument")
    "convert" => allowed.push("outputFormat")
    "audit" => allowed.push("members")
    "defence" => {
      allowed.push("argument")
      allowed.push("members")
    }
    "patch" => allowed.push("changes")
    "compare" => allowed.push("other")
    "solve" | "grounded" | "analyze" | "certificate" => ()
    _ => raise ArgueError("E_OPERATION: unsupported operation")
  }
  if operation_name == "reach" {
    allowed.push("reverse")
  }
  check_fields(fields, allowed)
  let model = request_model(fields)
  let semantics = match fields.get("semantics") {
    None => Grounded
    Some(value) => parse_semantics(json_string(value, "semantics"))
  }
  let limits = match fields.get("limits") {
    None => SearchLimits::default()
    Some(value) => search_limits_from_json(value)
  }
  let strategy = match fields.get("strategy") {
    None => "components"
    Some(value) => json_string(value, "strategy")
  }
  if strategy != "direct" && strategy != "components" {
    raise ArgueError("E_STRATEGY: expected direct or components")
  }
  if fields.contains("strategy") &&
    operation_name != "solve" &&
    operation_name != "query" {
    raise ArgueError("E_SCHEMA: strategy applies only to solve and query")
  }
  let operation = match operation_name {
    "select" => SelectRequest(parse_selection(model, fields))
    "decide" =>
      DecideRequest(
        json_string(required(fields, "argument"), "argument"),
        parse_query_mode(json_string(required(fields, "mode"), "mode")),
      )
    "explain" =>
      ExplainRequest(json_string(required(fields, "argument"), "argument"))
    "review-labelling" => LabellingRequest(required(fields, "claim"))
    "condition" =>
      ConditionRequest(
        string_array(required(fields, "required"), "required"),
        string_array(required(fields, "forbidden"), "forbidden"),
      )
    "compare-semantics" =>
      FamilyCompareRequest(
        parse_semantics(
          json_string(required(fields, "rightSemantics"), "rightSemantics"),
        ),
      )
    "certificate" => CertificateRequest
    "verify-certificate" => VerifyCertificateRequest(required(fields, "claim"))
    "verify-family" => VerifyFamilyRequest(required(fields, "claim"))
    "solve" => SolveRequest
    "query" =>
      QueryRequest(json_string(required(fields, "argument"), "argument"))
    "grounded" => GroundedRequest
    "analyze" => AnalyzeRequest
    "convert" =>
      ConvertRequest(
        json_string(required(fields, "outputFormat"), "outputFormat"),
      )
    "audit" =>
      AuditRequest(string_array(required(fields, "members"), "members"))
    "defence" =>
      DefenceRequest(
        json_string(required(fields, "argument"), "argument"),
        string_array(required(fields, "members"), "members"),
      )
    "reach" =>
      ReachRequest(
        json_string(required(fields, "argument"), "argument"),
        boolean_field(fields, "reverse", false),
      )
    "patch" => PatchRequest(changes_from_json(required(fields, "changes")))
    "compare" => CompareRequest(framework_from_json(required(fields, "other")))
    _ => raise ArgueError("E_OPERATION: unsupported operation")
  }
  { model, operation, semantics, limits, strategy, }
}

///|
pub fn parse_request(text : String) -> Request raise ArgueError {
  request_from_json(parse_json_text(text))
}

///|
fn execution(payload : Json, complete : Bool) -> Json {
  Json::object(
    Map([
      ("version", jint(1)),
      ("ok", Json::boolean(true)),
      ("complete", Json::boolean(complete)),
      ("result", payload),
    ]),
  )
}

///|
pub fn Request::execute(self : Request) -> Json raise ArgueError {
  let model = self.model
  match self.operation {
    SelectRequest(options) => {
      let index = model.graph
        .extension_index(self.semantics, limits=self.limits)
        .restrict(options.required, options.forbidden)
      execution(
        index.selection_json(model, options),
        index.completion == Exhaustive,
      )
    }
    DecideRequest(name, mode) => {
      let decision = model.graph.decide(
        model.require(name),
        self.semantics,
        mode,
        limits=self.limits,
      )
      execution(decision.to_json(model), decision.is_decisive())
    }
    ExplainRequest(name) => {
      let explanation = model.explain(name, self.semantics, limits=self.limits)
      execution(explanation.to_json(), explanation.is_exhaustive())
    }
    LabellingRequest(value) =>
      execution(labelling_from_json(model, value).to_json(model), true)
    ConditionRequest(yes, no) => {
      let required = ArgumentSet::from_nodes(
        model.graph.size(),
        model.resolve(yes),
      )
      let forbidden = ArgumentSet::from_nodes(
        model.graph.size(),
        model.resolve(no),
      )
      let report = model.graph.solve_conditioned(
        self.semantics,
        required,
        forbidden,
        limits=self.limits,
      )
      execution(report.to_json(model), report.is_exhaustive())
    }
    FamilyCompareRequest(right) => {
      let comparison = model.graph.compare_semantics(
        self.semantics,
        right,
        limits=self.limits,
      )
      execution(comparison.to_json(model), comparison.is_exhaustive())
    }
    CertificateRequest =>
      execution(model.graph.grounded_trace().certificate(model).to_json(), true)
    VerifyCertificateRequest(value) =>
      execution(certificate_from_json(model, value).check().to_json(), true)
    VerifyFamilyRequest(value) => {
      let verification = model.verify_family_json(value, limits=self.limits)
      execution(
        verification.to_json(),
        verification.soundness != Unknown &&
        verification.completeness != Unknown,
      )
    }
    SolveRequest | QueryRequest(_) => {
      let report = if self.strategy == "direct" {
        model.graph.solve(self.semantics, limits=self.limits)
      } else {
        model.graph.solve_components(self.semantics, limits=self.limits)
      }
      let payload = match self.operation {
        QueryRequest(name) => {
          let query = report.query(model.require(name))
          Json::object(
            Map([
              ("semantics", Json::string(self.semantics.name())),
              ("completion", Json::string(report.completion.name())),
              ("acceptance", query.to_json(model)),
            ]),
          )
        }
        _ => report.to_json(model)
      }
      execution(payload, report.is_exhaustive())
    }
    GroundedRequest =>
      execution(model.graph.grounded_trace().to_json(model), true)
    AnalyzeRequest => execution(model.analysis_json(), true)
    ConvertRequest(format) =>
      execution(
        Json::object(
          Map([
            ("format", Json::string(format)),
            ("source", Json::string(model.serialize(format))),
          ]),
        ),
        true,
      )
    AuditRequest(names) => {
      let audit = model.graph.audit_extension(
        ArgumentSet::from_nodes(model.graph.size(), model.resolve(names)),
        self.semantics,
        limits=self.limits,
      )
      execution(audit.to_json(model), audit.verdict != Unknown)
    }
    DefenceRequest(name, names) => {
      let set = ArgumentSet::from_nodes(
        model.graph.size(),
        model.resolve(names),
      )
      execution(
        model.graph.defence_certificate(set, model.require(name)).to_json(model),
        true,
      )
    }
    ReachRequest(name, reverse) =>
      execution(
        model.graph.reachability(model.require(name), reverse~).to_json(model),
        true,
      )
    PatchRequest(changes) => execution(model.patched(changes).to_json(), true)
    CompareRequest(other) => {
      let compared = model.compare_revision(
        other,
        self.semantics,
        limits=self.limits,
      )
      execution(compared.to_json(), compared.is_exhaustive())
    }
  }
}

///|
pub fn process_request(text : String) -> String raise ArgueError {
  canonical_json(parse_request(text).execute())
}

///|
pub fn ArgueError::message(self : ArgueError) -> String {
  match self {
    ArgueError(message) => message
  }
}

///|
pub fn ArgueError::code(self : ArgueError) -> String {
  let parts = self.message().split(":").to_array()
  if parts.is_empty() {
    "E_INTERNAL"
  } else {
    parts[0].to_owned()
  }
}

///|
pub fn ArgueError::to_json(self : ArgueError) -> Json {
  Json::object(
    Map([
      ("version", jint(1)),
      ("ok", Json::boolean(false)),
      ("complete", Json::boolean(false)),
      (
        "error",
        Json::object(
          Map([
            ("code", Json::string(self.code())),
            ("message", Json::string(self.message())),
          ]),
        ),
      ),
    ]),
  )
}

///|
/// Convenience boundary for CLI hosts; it returns JSON on expected input errors.
pub fn process_request_safe(text : String) -> String {
  process_request(text) catch {
    error => error.to_json().stringify()
  }
}
