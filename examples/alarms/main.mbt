///|
fn main raise {
  let model = @argue.NamedFramework::new(
    ["sensor-fault", "healthy-probe", "probe-calibration-failed"],
    [
      ("healthy-probe", "sensor-fault"),
      ("probe-calibration-failed", "healthy-probe"),
    ],
  )
  let explanation = model.explain("sensor-fault", @argue.Grounded)
  assert_true(explanation.is_exhaustive())
  println(explanation.to_text())
  let certificate = model.framework().grounded_trace().certificate(model)
  assert_true(
    @argue.certificate_from_json(model, certificate.to_json())
    .check()
    .is_valid(),
  )
  println(@argue.canonical_json(certificate.to_json()))
}
