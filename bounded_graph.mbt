///|
/// Raising constructor for callers using the typed validation boundary.
/// Identity-related limits apply only to NamedFramework construction.
pub fn create_framework(
  argument_count : Int32,
  attacks : Array[(Int32, Int32)],
  limits~ : BuildLimits = BuildLimits::default(),
) -> Framework raise ArgueError {
  limits.validate()
  if argument_count < 0 || argument_count > limits.max_arguments {
    raise ArgueError(
      "E_LIMIT: indexed graph exceeds argument construction budget",
    )
  }
  if attacks.length() > limits.max_attacks {
    raise ArgueError(
      "E_LIMIT: indexed graph exceeds attack construction budget",
    )
  }
  match Framework::new(argument_count, attacks) {
    Ok(graph) => graph
    Err(message) => raise ArgueError("E_GRAPH: " + message)
  }
}
