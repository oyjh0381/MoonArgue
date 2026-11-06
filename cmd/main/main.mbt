///|
extern "js" fn host_args() -> String =
  #| () => JSON.stringify(process.argv.slice(2))

///|
// Host-only byte I/O; the model, command parser and every decision are MoonBit.
extern "js" fn host_read(path : String) -> String =
  #| (path) => {
  #|   const fs = require('node:fs');
  #|   let fd, owned = false;
  #|   try {
  #|     if (path === '-') fd = 0;
  #|     else {
  #|       fd = fs.openSync(path, 'r'); owned = true;
  #|       const stat = fs.fstatSync(fd);
  #|       if (!stat.isFile() || stat.size > 16000000) throw new Error('input limit');
  #|     }
  #|     const pieces = []; let total = 0;
  #|     for (;;) {
  #|       const part = Buffer.allocUnsafe(65536);
  #|       const n = fs.readSync(fd, part, 0, part.length, null);
  #|       if (!n) break;
  #|       total += n;
  #|       if (total > 16000000) throw new Error('input limit');
  #|       pieces.push(part.subarray(0,n));
  #|     }
  #|     const text = new TextDecoder('utf-8', {fatal:true,ignoreBOM:true}).decode(Buffer.concat(pieces));
  #|     return JSON.stringify({text});
  #|   } catch (_) { return JSON.stringify({error:true}); }
  #|   finally { if (owned) fs.closeSync(fd); }
  #| }

///|
extern "js" fn host_exit(code : Int32) -> Unit =
  #| (code) => { process.exitCode = code; }

///|
fn read_document(path : String) -> String raise @argue.ArgueError {
  let envelope = @json.parse(
    host_read(path),
    max_nesting_depth=8,
    reject_duplicate_keys=true,
  ) catch {
    _ => raise @argue.ArgueError("E_IO: malformed host envelope")
  }
  match envelope {
    Object(fields) =>
      match fields.get("text") {
        Some(String(text)) => text
        _ =>
          raise @argue.ArgueError(
            "E_IO: unreadable, oversized or invalid UTF-8 input",
          )
      }
    _ => raise @argue.ArgueError("E_IO: invalid host response")
  }
}

///|
fn run() -> Unit raise @argue.ArgueError {
  let args : Array[String] = @json.from_json(
    @argue.parse_json_text(host_args()),
  ) catch {
    _ => raise @argue.ArgueError("E_OPTION: invalid host arguments")
  }
  let plan = @argue.plan_command(args)
  match plan.display() {
    Some(text) => println(text)
    None => {
      let primary = read_document(plan.input_path())
      let auxiliary = match plan.auxiliary_path() {
        Some(path) => Some(read_document(path))
        None => None
      }
      let response = plan.execute_text(primary, auxiliary)
      let code = @argue.response_exit_code(response)
      println(response)
      host_exit(code)
    }
  }
}

///|
fn main {
  run() catch {
    error => {
      println(error.to_json().stringify())
      host_exit(1)
    }
  }
}
