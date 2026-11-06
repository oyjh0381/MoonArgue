///|
pub(all) enum GraphChange {
  AddArgument(String)
  RemoveArgument(String)
  AddAttack(String, String)
  RemoveAttack(String, String)
}

///|
/// Ordered, all-or-nothing edit transaction. Removing a node removes its edges.
/// Strict preconditions catch stale updates; additions/removals are not no-ops.
pub fn NamedFramework::patched(
  self : NamedFramework,
  changes : Array[GraphChange],
) -> NamedFramework raise ArgueError {
  if changes.length() > 10000 {
    raise ArgueError("E_LIMIT: too many graph changes")
  }
  let names = self.names.copy()
  let present : Map[String, Bool] = Map([])
  let edges : Map[(String, String), Bool] = Map([])
  for name in names {
    present[name] = true
  }
  for edge in self.named_edges() {
    edges[edge] = true
  }
  for change in changes {
    match change {
      AddArgument(name) => {
        if !valid_name(name) {
          raise ArgueError("E_NAME: invalid added argument")
        }
        if present.contains(name) {
          raise ArgueError("E_PATCH: argument already exists")
        }
        if present.length() >= 100000 {
          raise ArgueError("E_LIMIT: too many arguments after patch")
        }
        present[name] = true
        // A removed and reintroduced identity moves to the end exactly once.
        for i = names.length() - 1; i >= 0; i = i - 1 {
          if names[i] == name {
            ignore(names.remove(i))
          }
        }
        names.push(name)
      }
      RemoveArgument(name) => {
        if !present.contains(name) {
          raise ArgueError("E_PATCH: removing unknown argument")
        }
        ignore(present.remove(name))
        let removed = []
        for edge in edges.keys() {
          if edge.0 == name || edge.1 == name {
            removed.push(edge)
          }
        }
        for edge in removed {
          ignore(edges.remove(edge))
        }
      }
      AddAttack(source, target) => {
        if !present.contains(source) || !present.contains(target) {
          raise ArgueError("E_ENDPOINT: patch attack uses unknown argument")
        }
        if edges.contains((source, target)) {
          raise ArgueError("E_PATCH: attack already exists")
        }
        if edges.length() >= 1000000 {
          raise ArgueError("E_LIMIT: too many attacks after patch")
        }
        edges[(source, target)] = true
      }
      RemoveAttack(source, target) => {
        if !edges.contains((source, target)) {
          raise ArgueError("E_PATCH: removing unknown attack")
        }
        ignore(edges.remove((source, target)))
      }
    }
  }
  let retained = names.filter(name => present.contains(name))
  NamedFramework::new(retained, edges.keys().to_array())
}

///|
pub fn changes_from_json(value : Json) -> Array[GraphChange] raise ArgueError {
  let entries = json_array(value, "changes")
  if entries.length() > 10000 {
    raise ArgueError("E_LIMIT: too many changes")
  }
  let result = []
  for entry in entries {
    let fields = json_object(entry, "change")
    let operation = json_string(
      required(fields, "operation"),
      "change operation",
    )
    match operation {
      "add-argument" | "remove-argument" => {
        check_fields(fields, ["operation", "argument"])
        let name = json_string(required(fields, "argument"), "change argument")
        result.push(
          if operation == "add-argument" {
            AddArgument(name)
          } else {
            RemoveArgument(name)
          },
        )
      }
      "add-attack" | "remove-attack" => {
        check_fields(fields, ["operation", "source", "target"])
        let source = json_string(required(fields, "source"), "change source")
        let target = json_string(required(fields, "target"), "change target")
        result.push(
          if operation == "add-attack" {
            AddAttack(source, target)
          } else {
            RemoveAttack(source, target)
          },
        )
      }
      _ => raise ArgueError("E_PATCH: unknown change operation")
    }
  }
  result
}

///|
pub fn changes_to_json(changes : Array[GraphChange]) -> Json {
  let result = []
  for change in changes {
    result.push(
      match change {
        AddArgument(name) =>
          Json::object(
            Map([
              ("operation", Json::string("add-argument")),
              ("argument", Json::string(name)),
            ]),
          )
        RemoveArgument(name) =>
          Json::object(
            Map([
              ("operation", Json::string("remove-argument")),
              ("argument", Json::string(name)),
            ]),
          )
        AddAttack(a, b) =>
          Json::object(
            Map([
              ("operation", Json::string("add-attack")),
              ("source", Json::string(a)),
              ("target", Json::string(b)),
            ]),
          )
        RemoveAttack(a, b) =>
          Json::object(
            Map([
              ("operation", Json::string("remove-attack")),
              ("source", Json::string(a)),
              ("target", Json::string(b)),
            ]),
          )
      },
    )
  }
  Json::array(result)
}
