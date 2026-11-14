///|
test "JSONL framing handles every UTF-16 chunk split including surrogate pairs" {
  let request = "{\"version\":1,\"operation\":\"grounded\",\"framework\":{\"arguments\":[\"理由😀\"],\"attacks\":[]}}\r\n"
  let expected = process_jsonl(request).output()
  for offset = 0; offset <= request.length(); offset = offset + 1 {
    let stream = JsonlFramer::new()
    stream.push(request.unsafe_view(start=0, end=offset).to_owned())
    stream.push(
      request.unsafe_view(start=offset, end=request.length()).to_owned(),
    )
    assert_eq(stream.finish().output(), expected)
  }
}
