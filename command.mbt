///|
pub struct CommandPlan {
  priv display : String?
  priv input : String
  priv auxiliary : String?
  priv auxiliary_format : String
  priv operation : String
  priv fields : Map[String, Json]
}

///|
pub fn cli_help() -> String {
  [
    "MoonArgue 0.2.0 — explicit finite argumentation", "Usage: moonargue <command> <file|-> [options]",
    "Commands: request solve query decide select grounded analyze explain convert audit defence reach",
    "select: --rank DECIMAL (zero-based), --members JSON (nearest baseline), --argument ID (support count)",
    "          patch compare condition compare-semantics certificate verify-certificate verify-family review-labelling jsonl",
    "--format json|apx|tgf       input model format (default json)", "--semantics grounded|complete|preferred|stable|semi-stable|stage|ideal",
    "--argument ID              query, defence or reach target", "--members '[\"ID\"]'       audit/defence argument set as JSON",
    "--max-steps N --max-extensions N --max-arguments N", "--strategy direct|components",
    "--to json|apx|tgf|dot      conversion output format", "--reverse                  reach through incoming attacks",
    "--mode credulous|skeptical targeted decision query", "--required '[\"ID\"]' --forbidden '[\"ID\"]'",
    "--right-semantics NAME    compare original semantic families", "--claim FILE              certificate, family or labelling claim JSON",
    "--build-limits JSON       optional caller construction limits", "--changes FILE             patch transaction JSON",
    "--other FILE --other-format json|apx|tgf", "Exit: 0 completed; 1 invalid input/I/O; 2 incomplete search",
    "No files are rewritten; results go to stdout.",
  ].join("\n")
}

///|
fn decimal_option(text : String) -> Int32 raise ArgueError {
  if text.is_empty() || text.length() > 9 {
    raise ArgueError("E_OPTION: invalid numeric option")
  }
  let mut value = 0
  for c in text {
    if c < '0' || c > '9' {
      raise ArgueError("E_OPTION: decimal digits required")
    }
    value = value * 10 + c.to_int() - '0'.to_int()
  }
  if value > 100000000 {
    raise ArgueError("E_OPTION: numeric option exceeds maximum")
  }
  value
}

///|
pub fn plan_command(args : Array[String]) -> CommandPlan raise ArgueError {
  let fields : Map[String, Json] = Map([])
  if args.is_empty() ||
    (args.length() == 1 && (args[0] == "--help" || args[0] == "--version")) {
    return {
      display: Some(
        if args.is_empty() || args[0] == "--help" {
          cli_help()
        } else {
          "MoonArgue 0.2.0"
        },
      ),
      input: "",
      auxiliary: None,
      auxiliary_format: "json",
      operation: "",
      fields,
    }
  }
  let operation = args[0]
  if ![
      "request", "solve", "query", "grounded", "analyze", "convert", "audit", "defence",
      "reach", "patch", "compare", "condition", "compare-semantics", "certificate",
      "verify-certificate", "verify-family", "review-labelling", "explain", "decide",
      "jsonl", "select",
    ].contains(operation) {
    raise ArgueError("E_OPTION: unknown command")
  }
  let mut input = "-"
  let mut i = 1
  if i < args.length() && (!args[i].has_prefix("--") || args[i] == "-") {
    input = args[i]
    i = i + 1
  }
  fields["version"] = jint(1)
  fields["operation"] = Json::string(operation)
  fields["inputFormat"] = Json::string("json")
  let limits : Map[String, Json] = Map([])
  let seen : Map[String, Bool] = Map([])
  let mut auxiliary = None
  let mut auxiliary_format = "json"
  while i < args.length() {
    let option = args[i]
    if seen.contains(option) {
      raise ArgueError("E_OPTION: repeated option")
    }
    seen[option] = true
    i = i + 1
    if option == "--reverse" {
      fields["reverse"] = Json::boolean(true)
      continue
    }
    if i >= args.length() {
      raise ArgueError("E_OPTION: missing option value")
    }
    let value = args[i]
    i = i + 1
    match option {
      "--format" => fields["inputFormat"] = Json::string(value)
      "--semantics" => fields["semantics"] = Json::string(value)
      "--strategy" => fields["strategy"] = Json::string(value)
      "--argument" => fields["argument"] = Json::string(value)
      "--rank" => fields["rank"] = Json::string(value)
      "--members" => fields["members"] = parse_json_text(value)
      "--required" => fields["required"] = parse_json_text(value)
      "--forbidden" => fields["forbidden"] = parse_json_text(value)
      "--right-semantics" => fields["rightSemantics"] = Json::string(value)
      "--mode" => fields["mode"] = Json::string(value)
      "--build-limits" => fields["buildLimits"] = parse_json_text(value)
      "--to" => fields["outputFormat"] = Json::string(value)
      "--max-steps" => limits["maxSteps"] = jint(decimal_option(value))
      "--max-extensions" =>
        limits["maxExtensions"] = jint(decimal_option(value))
      "--max-arguments" => limits["maxArguments"] = jint(decimal_option(value))
      "--changes" | "--other" | "--claim" => {
        if auxiliary is Some(_) {
          raise ArgueError("E_OPTION: auxiliary file specified twice")
        }
        if (option == "--changes" && operation != "patch") ||
          (option == "--other" && operation != "compare") ||
          (
            option == "--claim" &&
            !["verify-certificate", "verify-family", "review-labelling"].contains(
              operation,
            )
          ) {
          raise ArgueError("E_OPTION: auxiliary file does not match command")
        }
        auxiliary = Some(value)
      }
      "--other-format" => auxiliary_format = value
      _ => raise ArgueError("E_OPTION: unknown option")
    }
  }
  if (operation == "request" || operation == "jsonl") && !seen.is_empty() {
    raise ArgueError("E_OPTION: request command accepts no overrides")
  }
  if seen.contains("--other-format") && operation != "compare" {
    raise ArgueError("E_OPTION: other-format requires compare")
  }
  if [
      "patch", "compare", "verify-certificate", "verify-family", "review-labelling",
    ].contains(operation) &&
    auxiliary is None {
    raise ArgueError("E_OPTION: auxiliary file is required")
  }
  if auxiliary == Some("-") && input == "-" {
    raise ArgueError("E_OPTION: stdin cannot supply two documents")
  }
  if !limits.is_empty() {
    fields["limits"] = Json::object(limits)
  }
  { display: None, input, auxiliary, auxiliary_format, operation, fields, }
}

///|
pub fn CommandPlan::display(self : CommandPlan) -> String? {
  self.display
}

///|
pub fn CommandPlan::input_path(self : CommandPlan) -> String {
  self.input
}

///|
pub fn CommandPlan::auxiliary_path(self : CommandPlan) -> String? {
  self.auxiliary
}

///|
pub fn CommandPlan::execute_text(
  self : CommandPlan,
  primary : String,
  auxiliary : String?,
) -> String raise ArgueError {
  if self.display is Some(message) {
    return message
  }
  if self.operation == "request" {
    return process_request(primary)
  }
  if self.operation == "jsonl" {
    let result = process_jsonl(primary)
    let envelope = execution(
      Json::object(
        Map([
          ("jsonl", Json::string(result.output())),
          ("summary", result.summary()),
        ]),
      ),
      result.incomplete == 0 && result.errors == 0,
    )
    let fields = json_object(envelope, "JSONL response")
    fields["ok"] = Json::boolean(result.errors == 0)
    return canonical_json(Json::object(fields))
  }
  let fields = self.fields.copy()
  fields["source"] = Json::string(primary)
  match (self.auxiliary, auxiliary) {
    (None, None) => ()
    (Some(_), Some(text)) =>
      if self.operation == "patch" {
        fields["changes"] = parse_json_text(text)
      } else if ["verify-certificate", "verify-family", "review-labelling"].contains(
          self.operation,
        ) {
        fields["claim"] = parse_json_text(text)
      } else {
        fields["other"] = parse_framework(text, self.auxiliary_format).to_json()
      }
    _ => raise ArgueError("E_IO: missing or unexpected auxiliary document")
  }
  canonical_json(request_from_json(Json::object(fields)).execute())
}

///|
pub fn response_exit_code(text : String) -> Int32 raise ArgueError {
  let fields = json_object(parse_response_json(text), "response")
  match required(fields, "ok") {
    False => 1
    True =>
      match required(fields, "complete") {
        True => 0
        False => 2
        _ => raise ArgueError("E_RESPONSE: complete must be boolean")
      }
    _ => raise ArgueError("E_RESPONSE: ok must be boolean")
  }
}
