///|
test "named identity mapping survives caller mutations" {
  let names = ["cache", "probe", "calibration"]
  let g = NamedFramework::new(names, [
    ("probe", "cache"),
    ("calibration", "probe"),
  ])
  names[0] = "changed"
  assert_eq(g.name(0), "cache")
  assert_eq(g.require("probe"), 1)
  assert_eq(g.resolve(["calibration", "cache"]), [0, 2])
  assert_eq(g.describe([2, 0]), ["calibration", "cache"])
  assert_eq(g.renamed(["a", "b", "c"]).named_edges(), [("b", "a"), ("c", "b")])
}
