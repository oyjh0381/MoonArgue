///|
test "APX facts support comments, forward edges and escaped Unicode identities" {
  let g = parse_apx("% input\natt(a,b). arg(a). arg(b). arg('理由\\'甲').")
  let again = parse_apx(g.to_apx())
  assert_eq(again.names(), ["a", "b", "理由'甲"])
  assert_eq(again.named_edges(), [("a", "b")])
}
