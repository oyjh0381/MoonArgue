///|
priv enum RequestOperation {
  SolveRequest
  QueryRequest(String)
  GroundedRequest
  AnalyzeRequest
  ConvertRequest(String)
  AuditRequest(Array[String])
  DefenceRequest(String, Array[String])
  ReachRequest(String, Bool)
  PatchRequest(Array[GraphChange])
  CompareRequest(NamedFramework)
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
  match (fields.get("framework"), fields.get("source")) {
    (Some(value), None) => {
      if fields.contains("inputFormat") {
        raise ArgueError("E_SCHEMA: inputFormat requires source text")
      }
      framework_from_json(value)
    }
    (None, Some(value)) => {
      let source = json_string(value, "source")
      let format = json_string(required(fields, "inputFormat"), "inputFormat")
      parse_framework(source, format)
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
  let allowed = ["version", "operation", "framework", "source", "inputFormat"]
  let has_search = ["solve", "query", "audit", "compare"].contains(
    operation_name,
  )
  if has_search {
    for key in ["semantics", "limits", "strategy"] {
      allowed.push(key)
    }
  }
  match operation_name {
    "query" | "reach" => allowed.push("argument")
    "convert" => allowed.push("outputFormat")
    "audit" => allowed.push("members")
    "defence" => {
      allowed.push("argument")
      allowed.push("members")
    }
    "patch" => allowed.push("changes")
    "compare" => allowed.push("other")
    "solve" | "grounded" | "analyze" => ()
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
    (operation_name == "audit" || operation_name == "compare") {
    raise ArgueError("E_SCHEMA: strategy applies only to solve and query")
  }
  let operation = match operation_name {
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
