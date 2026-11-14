///|
fn rejects(action : () -> Unit raise ArgueError) -> Bool {
  try {
    action()
    false
  } catch {
    _ => true
  }
}

///|
test "invalid identities, endpoints and construction budgets are rejected" {
  assert_true(rejects(() => ignore(NamedFramework::new(["a", "a"], []))))
  assert_true(rejects(() => ignore(NamedFramework::new([" "], []))))
  assert_true(
    rejects(() => ignore(NamedFramework::new(["a"], [("a", "missing")]))),
  )
  assert_true(rejects(() => ignore(ArgumentSet::from_nodes(1, [0, 0]))))
  assert_true(
    rejects(() => ignore(ArgumentSet::empty(2).union(ArgumentSet::empty(3)))),
  )
  let cap = {
    max_arguments: 1,
    max_attacks: 0,
    max_identity_units: 1,
    max_total_identity_units: 1,
  }
  assert_true(
    rejects(() => ignore(NamedFramework::new(["aa"], [], limits=cap))),
  )
  assert_true(rejects(() => ignore(create_framework(2, [], limits=cap))))
}

///|
test "strict format parsers reject unknown declarations and lossy labels" {
  for
    text in [
      "arg(a)", "arg(a). arg(a).", "att(a,b).", "support(a,b).", "arg('unterminated).",
      "arg('a\\n').",
    ] {
    assert_true(rejects(() => ignore(parse_apx(text))))
  }
  for
    text in [
      "a\n", "a display-label\n#\n", "a\n#\n#\n", "a\n#\na missing\n", "a\n#\na a label\n",
    ] {
    assert_true(rejects(() => ignore(parse_tgf(text))))
  }
  let lone = "😀".unsafe_view(start=0, end=1).to_owned()
  assert_true(!valid_unicode(lone))
  assert_true(rejects(() => ignore(parse_apx("arg('" + lone + "')."))))
  assert_true(rejects(() => ignore(parse_tgf(lone + "\n#\n"))))
}

///|
test "reports refuse same-size identity maps belonging to another attack graph" {
  let a = NamedFramework::new(["a", "b"], [("a", "b")])
  let b = NamedFramework::new(["a", "b"], [("b", "a")])
  let set = ArgumentSet::from_nodes(2, [0])
  assert_true(
    rejects(() => ignore(a.graph.solve(Grounded).query(0).to_json(b))),
  )
  assert_true(
    rejects(() => ignore(a.graph.audit_extension(set, Complete).to_json(b))),
  )
  assert_true(
    rejects(() => ignore(a.graph.defence_certificate(set, 0).to_json(b))),
  )
}

///|
test "large legal responses use the response bound instead of request bound" {
  let text = "x".repeat(4000001)
  let response = canonical_json(execution(Json::string(text), true))
  assert_eq(response_exit_code(response), 0)
  assert_true(rejects(() => ignore(parse_json_text(response))))
}

///|
test "JSONL input errors retain exit code one and resource failure latches closed" {
  let plan = plan_command(["jsonl", "-"])
  assert_eq(response_exit_code(plan.execute_text("{}\n", None)), 1)
  let limits = {
    max_records: 1,
    max_line_units: 2,
    max_total_units: 20,
    max_output_units: 1000,
    stop_on_error: false,
  }
  let stream = JsonlFramer::new(limits~)
  stream.push("{}\n")
  assert_true(rejects(() => stream.push("long")))
  assert_true(rejects(() => ignore(stream.finish())))
}

///|
test "malformed numeric, request and CLI options never silently coerce" {
  for
    text in [
      "{}", "{\"version\":1,\"version\":1}", "{\"version\":1.5,\"operation\":\"solve\"}",
    ] {
    assert_eq(response_exit_code(process_request_safe(text)), 1)
  }
  assert_true(
    rejects(() => ignore(plan_command(["solve", "-", "--max-steps", "-1"]))),
  )
  assert_true(
    rejects(() => {
      ignore(
        plan_command([
          "solve", "-", "--semantics", "stable", "--semantics", "complete",
        ]),
      )
    }),
  )
  assert_true(
    rejects(() => ignore(plan_command(["request", "-", "--format", "json"]))),
  )
  assert_true(
    rejects(() => {
      ignore(search_limits_from_json(parse_json_text("{\"maxSteps\":1.5}")))
    }),
  )
}
