///|
test "identity-only TGF preserves nodes, self loops and isolated arguments" {
  let m = parse_tgf("a\r\nb\r\nisolated\r\n#\r\na\tb\r\nb b\r\n")
  assert_eq(parse_tgf(m.to_tgf()).names(), ["a", "b", "isolated"])
  assert_eq(parse_framework(m.serialize("apx"), "apx").named_edges(), [
    ("a", "b"),
    ("b", "b"),
  ])
}

///|
test "TGF round trip preserves non-ASCII whitespace inside exact identities" {
  let model = NamedFramework::new(["a\u00a0", "理由😀"], [
    ("a\u00a0", "理由😀"),
  ])
  let parsed = parse_tgf(model.to_tgf())
  assert_eq(parsed.names(), model.names())
  assert_eq(parsed.named_edges(), model.named_edges())
}
