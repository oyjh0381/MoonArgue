///|
pub(all) struct BuildLimits {
  max_arguments : Int32
  max_attacks : Int32
  max_identity_units : Int32
  max_total_identity_units : Int32
}

///|
pub fn BuildLimits::default() -> BuildLimits {
  {
    max_arguments: 100000,
    max_attacks: 1000000,
    max_identity_units: 256,
    max_total_identity_units: 4000000,
  }
}

///|
pub fn BuildLimits::validate(self : BuildLimits) -> Unit raise ArgueError {
  if self.max_arguments < 0 || self.max_arguments > 100000 {
    raise ArgueError("E_LIMIT: build argument cap must be 0..100000")
  }
  if self.max_attacks < 0 || self.max_attacks > 1000000 {
    raise ArgueError("E_LIMIT: build attack cap must be 0..1000000")
  }
  if self.max_identity_units < 1 || self.max_identity_units > 256 {
    raise ArgueError("E_LIMIT: identity length cap must be 1..256")
  }
  if self.max_total_identity_units < 0 ||
    self.max_total_identity_units > 4000000 {
    raise ArgueError("E_LIMIT: identity aggregate cap must be 0..4000000")
  }
}

///|
pub fn BuildLimits::check(
  self : BuildLimits,
  names : Array[String],
  attack_count : Int32,
) -> Unit raise ArgueError {
  self.validate()
  if names.length() > self.max_arguments ||
    attack_count < 0 ||
    attack_count > self.max_attacks {
    raise ArgueError("E_LIMIT: graph exceeds caller construction budget")
  }
  let mut total = 0
  for name in names {
    if name.length() > self.max_identity_units {
      raise ArgueError("E_LIMIT: identity exceeds caller length budget")
    }
    if name.length() > self.max_total_identity_units - total {
      raise ArgueError("E_LIMIT: identity aggregate budget exhausted")
    }
    total = total + name.length()
    validate_identity(name)
  }
}

///|
pub fn BuildLimits::to_json(self : BuildLimits) -> Json {
  Json::object(
    Map([
      ("maxArguments", jint(self.max_arguments)),
      ("maxAttacks", jint(self.max_attacks)),
      ("maxIdentityUnits", jint(self.max_identity_units)),
      ("maxTotalIdentityUnits", jint(self.max_total_identity_units)),
    ]),
  )
}

///|
pub fn build_limits_from_json(value : Json) -> BuildLimits raise ArgueError {
  let fields = json_object(value, "build limits")
  check_fields(fields, [
    "maxArguments", "maxAttacks", "maxIdentityUnits", "maxTotalIdentityUnits",
  ])
  let defaults = BuildLimits::default()
  fn read(
    key : String,
    minimum : Int32,
    maximum : Int32,
    fallback : Int32,
  ) -> Int32 raise ArgueError {
    match fields.get(key) {
      None => fallback
      Some(v) => json_int(v, minimum, maximum, key)
    }
  }
  let result = {
    max_arguments: read("maxArguments", 0, 100000, defaults.max_arguments),
    max_attacks: read("maxAttacks", 0, 1000000, defaults.max_attacks),
    max_identity_units: read(
      "maxIdentityUnits",
      1,
      256,
      defaults.max_identity_units,
    ),
    max_total_identity_units: read(
      "maxTotalIdentityUnits",
      0,
      4000000,
      defaults.max_total_identity_units,
    ),
  }
  result.validate()
  result
}
