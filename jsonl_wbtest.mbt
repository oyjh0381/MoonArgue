///|
test "JSONL retains per-record errors and closes the session exactly once" {
  let line = "{\"version\":1,\"operation\":\"grounded\",\"framework\":{\"arguments\":[],\"attacks\":[]}}"
  let batch = process_jsonl(line + "\n{}\n")
  assert_eq(batch.records(), 2)
  assert_eq(batch.exit_code(), 1)
  assert_eq(batch.output().split("\n").to_array().length(), 3)
  let session = JsonlSession::new()
  session.push_line(line)
  assert_eq(session.finish().exit_code(), 0)
  let closed = try {
    session.push_line(line)
    false
  } catch {
    _ => true
  }
  assert_true(closed)
}
