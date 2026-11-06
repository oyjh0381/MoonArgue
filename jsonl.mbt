///|
pub(all) struct JsonlLimits {
  max_records : Int32
  max_line_units : Int32
  max_total_units : Int32
  max_output_units : Int32
  stop_on_error : Bool
}

///|
pub fn JsonlLimits::default() -> JsonlLimits {
  {
    max_records: 100,
    max_line_units: 4000000,
    max_total_units: 16000000,
    max_output_units: 16000000,
    stop_on_error: false,
  }
}

///|
pub fn JsonlLimits::validate(self : JsonlLimits) -> Unit raise ArgueError {
  if self.max_records < 1 || self.max_records > 1000 {
    raise ArgueError("E_LIMIT: JSONL record limit must be 1..1000")
  }
  if self.max_line_units < 1 || self.max_line_units > 4000000 {
    raise ArgueError("E_LIMIT: JSONL line limit must be 1..4000000")
  }
  if self.max_total_units < self.max_line_units ||
    self.max_total_units > 16000000 {
    raise ArgueError("E_LIMIT: JSONL total limit is inconsistent")
  }
  if self.max_output_units < 1 || self.max_output_units > 16000000 {
    raise ArgueError("E_LIMIT: JSONL output limit must be 1..16000000")
  }
}

///|
priv enum SessionState {
  SessionOpen
  SessionFailed
  SessionFinished
}

///|
pub struct JsonlSession {
  priv limits : JsonlLimits
  priv mut state : SessionState
  priv mut lines : Int32
  priv mut input_units : Int32
  priv mut output_units : Int32
  priv mut records : Int32
  priv mut errors : Int32
  priv mut incomplete : Int32
  priv responses : Array[String]
}

///|
pub struct JsonlResult {
  priv output : String
  priv records : Int32
  priv errors : Int32
  priv incomplete : Int32
  priv source_lines : Int32
}

///|
pub fn JsonlSession::new(
  limits~ : JsonlLimits = JsonlLimits::default(),
) -> JsonlSession raise ArgueError {
  limits.validate()
  {
    limits,
    state: SessionOpen,
    lines: 0,
    input_units: 0,
    output_units: 0,
    records: 0,
    errors: 0,
    incomplete: 0,
    responses: [],
  }
}

///|
fn JsonlSession::require_open(self : JsonlSession) -> Unit raise ArgueError {
  match self.state {
    SessionOpen => ()
    SessionFailed =>
      raise ArgueError("E_SESSION: JSONL session failed; discard it")
    SessionFinished =>
      raise ArgueError("E_SESSION: JSONL session already finished")
  }
}

///|
fn JsonlSession::abort(
  self : JsonlSession,
  message : String,
) -> Unit raise ArgueError {
  self.state = SessionFailed
  self.responses.clear()
  raise ArgueError(message)
}

///|
/// Accepts ONE complete physical line. UTF-8 decoding and chunk framing belong
/// to the host; splitting a Unicode scalar across calls is not supported.
/// Output remains private until finish succeeds, even after many accepted lines.
pub fn JsonlSession::push_line(
  self : JsonlSession,
  line : String,
) -> Unit raise ArgueError {
  self.require_open()
  errdefer {
    self.state = SessionFailed
    self.responses.clear()
  }
  self.lines = self.lines + 1
  if line.length() > self.limits.max_line_units {
    self.abort("E_LIMIT: JSONL physical line exceeds limit")
  }
  self.input_units = self.input_units + line.length() + 1
  if self.input_units > self.limits.max_total_units {
    self.abort("E_LIMIT: JSONL aggregate input exceeds limit")
  }
  if line.iter().any(c => c == '\n') {
    self.abort("E_JSONL: push_line accepts exactly one physical line")
  }
  if line.trim().is_empty() {
    return
  }
  if self.records >= self.limits.max_records {
    self.abort("E_LIMIT: JSONL record count exceeds limit")
  }
  let mut rejected = false
  let response = process_request(line) catch {
    error => {
      rejected = true
      error.to_json().stringify()
    }
  }
  if rejected && self.limits.stop_on_error {
    self.abort("E_JSONL: request rejected in fail-fast mode")
  }
  if response.length() > self.limits.max_output_units - self.output_units - 1 {
    self.abort("E_LIMIT: JSONL aggregate output exceeds limit")
  }
  self.records = self.records + 1
  self.output_units = self.output_units + response.length() + 1
  if rejected {
    self.errors = self.errors + 1
  } else if response_exit_code(response) == 2 {
    self.incomplete = self.incomplete + 1
  }
  self.responses.push(response)
}

///|
pub fn JsonlSession::finish(
  self : JsonlSession,
) -> JsonlResult raise ArgueError {
  self.require_open()
  self.state = SessionFinished
  let output = if self.responses.is_empty() {
    ""
  } else {
    self.responses.join("\n") + "\n"
  }
  self.responses.clear()
  {
    output,
    records: self.records,
    errors: self.errors,
    incomplete: self.incomplete,
    source_lines: self.lines,
  }
}

///|
pub fn JsonlResult::output(self : JsonlResult) -> String {
  self.output
}

///|
pub fn JsonlResult::records(self : JsonlResult) -> Int32 {
  self.records
}

///|
pub fn JsonlResult::exit_code(self : JsonlResult) -> Int32 {
  if self.errors > 0 {
    1
  } else if self.incomplete > 0 {
    2
  } else {
    0
  }
}

///|
pub fn JsonlResult::summary(self : JsonlResult) -> Json {
  Json::object(
    Map([
      ("records", jint(self.records)),
      ("errors", jint(self.errors)),
      ("incomplete", jint(self.incomplete)),
      ("sourceLines", jint(self.source_lines)),
      ("exitCode", jint(self.exit_code())),
    ]),
  )
}

///|
pub fn process_jsonl(
  text : String,
  limits~ : JsonlLimits = JsonlLimits::default(),
) -> JsonlResult raise ArgueError {
  limits.validate()
  if text.length() > limits.max_total_units {
    raise ArgueError("E_LIMIT: JSONL source too large")
  }
  let session = JsonlSession::new(limits~)
  // The final empty item after a newline is not an additional physical line.
  let lines = text.split("\n").to_array()
  for i = 0; i < lines.length(); i = i + 1 {
    if i == lines.length() - 1 && lines[i].is_empty() {
      break
    }
    session.push_line(lines[i].to_owned())
  }
  session.finish()
}
