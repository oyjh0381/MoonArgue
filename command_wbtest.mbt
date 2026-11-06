///|
test "portable command planner composes model requests" {
  let p = plan_command([
    "solve", "fixture.apx", "--format", "apx", "--semantics", "stable",
  ])
  assert_eq(p.input_path(), "fixture.apx")
  assert_eq(response_exit_code(p.execute_text("arg(a).", None)), 0)
  assert_true(plan_command(["--help"]).display() is Some(_))
  let stopped = plan_command([
    "solve", "-", "--semantics", "preferred", "--max-steps", "1",
  ])
  assert_eq(
    response_exit_code(
      stopped.execute_text(
        "{\"arguments\":[\"a\",\"b\"],\"attacks\":[[\"a\",\"b\"],[\"b\",\"a\"]]}",
        None,
      ),
    ),
    2,
  )
}
