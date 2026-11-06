///|
test "untrusted extension families cannot forge soundness or completeness" {
  let model = NamedFramework::new(["a", "b"], [("a", "b"), ("b", "a")])
  let missing = model.verify_family(Preferred, [["a"]])
  assert_eq(missing.soundness(), Yes)
  assert_eq(missing.completeness(), No)
  let invalid = model.verify_family(Stable, [["a", "b"]])
  assert_eq(invalid.soundness(), No)
  let correct = model.verify_family(Complete, [[], ["a"], ["b"]])
  assert_eq(correct.soundness(), Yes)
  assert_eq(correct.completeness(), Yes)
  let tiny = model.verify_family(Preferred, [["a"]], limits={
    max_arguments: 2,
    max_steps: 1,
    max_extensions: 10,
  })
  assert_eq(tiny.soundness(), Unknown)
  assert_eq(tiny.completeness(), Unknown)
}
