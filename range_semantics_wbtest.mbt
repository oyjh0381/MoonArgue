///|
test "stage maximizes range by inclusion rather than cardinality or admissibility" {
  let graph = Framework::new(4, [(0, 1), (1, 1), (2, 0), (3, 0)]).unwrap()
  let report = graph.solve(Stage)
  let masks = report.extensions().map(set_code)
  masks.sort()
  assert_eq(masks, [1, 12])
  // Range {0,1} is smaller than {0,2,3}, but neither contains the other.
  assert_eq(graph.range_of(ArgumentSet::from_nodes(4, [0])).nodes(), [0, 1])
  assert_eq(graph.range_of(ArgumentSet::from_nodes(4, [2, 3])).nodes(), [
    0, 2, 3,
  ])
  assert_false(graph.admissible(ArgumentSet::from_nodes(4, [0])))
  assert_eq(
    graph.audit_extension(ArgumentSet::from_nodes(4, [0]), Stage).verdict(),
    Yes,
  )
  assert_eq(
    graph.audit_extension(ArgumentSet::from_nodes(4, [0]), SemiStable).verdict(),
    No,
  )
}

///|
test "odd attack cycles separate stable semi stable stage and ideal" {
  let graph = Framework::new(3, [(0, 1), (1, 2), (2, 0)]).unwrap()
  assert_eq(graph.solve(Stable).extension_count(), 0)
  assert_eq(graph.solve(SemiStable).extensions().map(set_code), [0])
  assert_eq(graph.solve(Ideal).extensions().map(set_code), [0])
  let stage = graph.solve(Stage).extensions().map(set_code)
  stage.sort()
  assert_eq(stage, [1, 2, 4])
  assert_eq(graph.solve(Stable).query(0).skeptical(), NoExtensions)
  assert_eq(graph.solve(Stage).query(0).credulous(), Yes)
  assert_eq(graph.solve(Stage).query(0).skeptical(), No)
}

///|
test "range maximality truncation never exposes provisional witnesses" {
  let graph = Framework::new(2, [(0, 1), (1, 0)]).unwrap()
  for semantics in [Preferred, SemiStable, Stage, Ideal] {
    for cap in [1, 4, 12] {
      let report = graph.solve(semantics, limits={
        ..SearchLimits::default(),
        max_steps: cap,
      })
      if !report.is_exhaustive() {
        assert_eq(report.extension_count(), 0)
        assert_eq(report.query(0).credulous(), Unknown)
        assert_eq(report.query(0).skeptical(), Unknown)
      }
    }
    let report = graph.solve(semantics, limits={
      ..SearchLimits::default(),
      max_extensions: 1,
    })
    assert_false(report.is_exhaustive())
    assert_eq(report.extension_count(), 0)
    assert_eq(
      graph
      .decide(0, semantics, Credulous, limits={
        ..SearchLimits::default(),
        max_steps: 1,
      })
      .verdict(),
      Unknown,
    )
  }
}

///|
test "new semantics agree across direct components queries audit and family claims" {
  let graph = Framework::new(5, [(0, 1), (1, 0), (2, 3), (3, 4), (4, 2)]).unwrap()
  let model = NamedFramework::new(
    ["a", "b", "c", "d", "e"],
    graph
    .edges()
    .map(e => (["a", "b", "c", "d", "e"][e.0], ["a", "b", "c", "d", "e"][e.1])),
  )
  for semantics in [SemiStable, Stage, Ideal] {
    let direct = graph.solve(semantics)
    let components = graph.solve_components(semantics)
    let a = direct.extensions().map(set_code)
    let b = components.extensions().map(set_code)
    a.sort()
    b.sort()
    assert_eq(a, b)
    let family = direct.extensions().map(set => model.describe(set.nodes()))
    let verification = model.verify_family(semantics, family)
    assert_eq(verification.soundness(), Yes)
    assert_eq(verification.completeness(), Yes)
    for extension in direct.extensions() {
      assert_eq(graph.audit_extension(extension, semantics).verdict(), Yes)
    }
    for node in 0..<5 {
      assert_eq(
        graph.decide(node, semantics, Credulous).verdict(),
        direct.query(node).credulous(),
      )
      assert_eq(
        graph.decide(node, semantics, Skeptical).verdict(),
        direct.query(node).skeptical(),
      )
    }
  }
}

///|
test "stage explanations explicitly report undefended witnesses" {
  let model = NamedFramework::new(["a", "b", "c"], [
    ("a", "b"),
    ("b", "c"),
    ("c", "a"),
  ])
  let explanation = model.explain("a", Stage)
  assert_true(explanation.is_exhaustive())
  let json = json_object(explanation.to_json(), "explanation")
  let defence = json_object(json["witnessDefence"], "defence")
  assert_eq(defence["defended"], Json::boolean(false))
  assert_eq(defence["unanswered"], jstrings(["c"]))
  assert_true(explanation.to_text().contains("Unanswered attacker in witness"))
}

///|
test "seven semantics match independent definitions on four-node graphs with isolated components" {
  let mut entropy = 348271U
  for _ in 0..<240 {
    entropy = entropy ^ (entropy << 13)
    entropy = entropy ^ (entropy >> 17)
    entropy = entropy ^ (entropy << 5)
    let edges = []
    for a in 0..<4 {
      for b in 0..<4 {
        if (entropy & (1U << (a * 4 + b))) != 0U {
          edges.push((a, b))
        }
      }
    }
    let graph = Framework::new(4, edges).unwrap()
    for
      semantics in [
        Grounded,
        Complete,
        Preferred,
        Stable,
        SemiStable,
        Stage,
        Ideal,
      ] {
      let expected = reference_extensions(4, edges, semantics)
      expected.sort()
      let direct = graph.solve(semantics).extensions().map(set_code)
      let components = graph
        .solve_components(semantics)
        .extensions()
        .map(set_code)
      direct.sort()
      components.sort()
      assert_eq(direct, expected)
      assert_eq(components, expected)
    }
  }
}
