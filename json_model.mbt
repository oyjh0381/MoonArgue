///|
fn json_object(
  value : Json,
  context : String,
) -> Map[String, Json] raise ArgueError {
  match value {
    Object(fields) => fields
    _ => raise ArgueError("E_SCHEMA: object required at " + context)
  }
}

///|
fn json_array(value : Json, context : String) -> Array[Json] raise ArgueError {
  match value {
    Array(items) => items
    _ => raise ArgueError("E_SCHEMA: array required at " + context)
  }
}

///|
fn json_string(value : Json, context : String) -> String raise ArgueError {
  match value {
    String(text) => text
    _ => raise ArgueError("E_SCHEMA: string required at " + context)
  }
}

///|
fn json_int(
  value : Json,
  minimum : Int32,
  maximum : Int32,
  context : String,
) -> Int32 raise ArgueError {
  match value {
    Number(number, ..) => {
      if !(number >= minimum.to_double() && number <= maximum.to_double()) {
        raise ArgueError("E_SCHEMA: numeric value outside range at " + context)
      }
      let integer = number.to_int()
      if integer.to_double() != number {
        raise ArgueError("E_SCHEMA: integer required at " + context)
      }
      integer
    }
    _ => raise ArgueError("E_SCHEMA: number required at " + context)
  }
}

///|
fn required(fields : Map[String, Json], key : String) -> Json raise ArgueError {
  match fields.get(key) {
    Some(value) => value
    None => raise ArgueError("E_SCHEMA: missing field " + key)
  }
}

///|
fn check_fields(
  fields : Map[String, Json],
  allowed : Array[String],
) -> Unit raise ArgueError {
  for key in fields.keys() {
    if !allowed.contains(key) {
      raise ArgueError("E_SCHEMA: unknown object field")
    }
  }
}

///|
fn jint(number : Int32) -> Json {
  Json::number(number.to_double())
}

///|
fn jstrings(items : Array[String]) -> Json {
  Json::array(items.map(Json::string))
}

///|
fn jints(items : Array[Int32]) -> Json {
  Json::array(items.map(jint))
}

///|
fn joptional_int(value : Int32?) -> Json {
  match value {
    Some(n) => jint(n)
    None => Json::null()
  }
}

///|
pub fn parse_json_text(text : String) -> Json raise ArgueError {
  if text.length() > 4000000 {
    raise ArgueError("E_LIMIT: JSON source exceeds four million UTF-16 units")
  }
  guard json_depth_ok(text, 64) else {
    raise ArgueError("E_JSON: JSON nesting exceeds 64")
  }
  @json.parse(text, reject_duplicate_keys=true) catch {
    _ =>
      raise ArgueError("E_JSON: malformed, duplicate-key or over-nested JSON")
  }
}

///|
/// Responses may be larger than requests; keep this boundary separate.
pub fn parse_response_json(text : String) -> Json raise ArgueError {
  if text.length() > 16000000 {
    raise ArgueError("E_LIMIT: response exceeds sixteen million UTF-16 units")
  }
  guard json_depth_ok(text, 64) else {
    raise ArgueError("E_RESPONSE: response JSON nesting exceeds 64")
  }
  @json.parse(text, reject_duplicate_keys=true) catch {
    _ => raise ArgueError("E_RESPONSE: malformed response JSON")
  }
}

///|
pub fn framework_from_json(
  value : Json,
  limits~ : BuildLimits = BuildLimits::default(),
) -> NamedFramework raise ArgueError {
  limits.validate()
  let fields = json_object(value, "framework")
  check_fields(fields, ["arguments", "attacks"])
  let arguments = json_array(required(fields, "arguments"), "arguments")
  let attacks = json_array(required(fields, "attacks"), "attacks")
  if arguments.length() > limits.max_arguments ||
    attacks.length() > limits.max_attacks {
    raise ArgueError("E_LIMIT: framework arrays exceed construction limits")
  }
  let names = []
  for argument in arguments {
    names.push(json_string(argument, "argument identity"))
  }
  let edges = []
  for attack in attacks {
    let pair = json_array(attack, "attack pair")
    if pair.length() != 2 {
      raise ArgueError(
        "E_SCHEMA: attack pair must contain exactly two identities",
      )
    }
    edges.push(
      (
        json_string(pair[0], "attack source"),
        json_string(pair[1], "attack target"),
      ),
    )
  }
  NamedFramework::new(names, edges, limits~)
}

///|
pub fn parse_framework_json(text : String) -> NamedFramework raise ArgueError {
  framework_from_json(parse_json_text(text))
}

///|
pub fn NamedFramework::to_json(self : NamedFramework) -> Json {
  let attacks = self.named_edges().map(e => jstrings([e.0, e.1]))
  Json::object(
    Map([("arguments", jstrings(self.names)), ("attacks", Json::array(attacks))]),
  )
}

///|
pub fn NamedFramework::to_json_text(self : NamedFramework) -> String {
  self.to_json().stringify()
}

///|
pub fn search_limits_from_json(value : Json) -> SearchLimits raise ArgueError {
  let fields = json_object(value, "limits")
  check_fields(fields, ["maxArguments", "maxSteps", "maxExtensions"])
  let defaults = SearchLimits::default()
  let max_arguments = match fields.get("maxArguments") {
    Some(v) => json_int(v, 0, 256, "maxArguments")
    None => defaults.max_arguments
  }
  let max_steps = match fields.get("maxSteps") {
    Some(v) => json_int(v, 1, 100000000, "maxSteps")
    None => defaults.max_steps
  }
  let max_extensions = match fields.get("maxExtensions") {
    Some(v) => json_int(v, 1, 100000, "maxExtensions")
    None => defaults.max_extensions
  }
  { max_arguments, max_steps, max_extensions, }
}

///|
pub fn SearchLimits::to_json(self : SearchLimits) -> Json {
  Json::object(
    Map([
      ("maxArguments", jint(self.max_arguments)),
      ("maxSteps", jint(self.max_steps)),
      ("maxExtensions", jint(self.max_extensions)),
    ]),
  )
}
