///|
/// Text-chunk framing preserves UTF-16 code units, including scalar boundaries
/// split between calls. Byte decoding remains the host's responsibility.
pub struct JsonlFramer {
  priv session : JsonlSession
  priv buffer : StringBuilder
  priv limits : JsonlLimits
  priv mut state : SessionState
  priv mut pending_units : Int32
  priv mut input_units : Int32
}

///|
pub fn JsonlFramer::new(
  limits~ : JsonlLimits = JsonlLimits::default(),
) -> JsonlFramer raise ArgueError {
  {
    session: JsonlSession::new(limits~),
    buffer: StringBuilder(),
    limits,
    state: SessionOpen,
    pending_units: 0,
    input_units: 0,
  }
}

///|
fn JsonlFramer::require_open(self : JsonlFramer) -> Unit raise ArgueError {
  match self.state {
    SessionOpen => ()
    SessionFailed => raise ArgueError("E_SESSION: JSONL framer failed")
    SessionFinished =>
      raise ArgueError("E_SESSION: JSONL framer already finished")
  }
}

///|
fn JsonlFramer::append_view(
  self : JsonlFramer,
  view : StringView,
) -> Unit raise ArgueError {
  if view.length() > self.limits.max_line_units - self.pending_units {
    raise ArgueError("E_LIMIT: pending JSONL line exceeds limit")
  }
  self.pending_units = self.pending_units + view.length()
  self.buffer.write_view(view)
}

///|
fn JsonlFramer::push_impl(
  self : JsonlFramer,
  chunk : String,
) -> Unit raise ArgueError {
  if chunk.length() > self.limits.max_total_units - self.input_units {
    raise ArgueError("E_LIMIT: JSONL chunk total exceeds limit")
  }
  self.input_units = self.input_units + chunk.length()
  let units = chunk.code_units()
  let mut begin = 0
  for i = 0; i < units.length(); i = i + 1 {
    if units[i].to_int() == 10 {
      // Preserve raw UTF-16 units until a full line can be validated. Both
      // offsets come from the code-unit scan, so they are in bounds.
      self.append_view(chunk.unsafe_view(start=begin, end=i))
      self.session.push_line(self.buffer.to_string())
      self.buffer.reset()
      self.pending_units = 0
      begin = i + 1
    }
  }
  if begin < chunk.length() {
    self.append_view(chunk.unsafe_view(start=begin, end=units.length()))
  }
}

///|
pub fn JsonlFramer::push(
  self : JsonlFramer,
  chunk : String,
) -> Unit raise ArgueError {
  self.require_open()
  errdefer {
    self.state = SessionFailed
    self.buffer.reset()
    self.session.responses.clear()
  }
  self.push_impl(chunk)
}

///|
pub fn JsonlFramer::finish(self : JsonlFramer) -> JsonlResult raise ArgueError {
  self.require_open()
  errdefer {
    self.state = SessionFailed
    self.buffer.reset()
    self.session.responses.clear()
  }
  if self.pending_units > 0 {
    self.session.push_line(self.buffer.to_string())
  }
  self.buffer.reset()
  self.pending_units = 0
  let result = self.session.finish()
  self.state = SessionFinished
  result
}
