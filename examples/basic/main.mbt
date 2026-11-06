///|
fn main {
  // A cached reading supports an outage claim, but a live health check rebuts it.
  // A calibration failure in turn rebuts the health-check evidence.
  let names = ["outage claim", "live health check", "calibration failure"]
  let graph = @argue.Framework::new(3, [(1, 0), (2, 1)]).unwrap()
  let labels = graph.grounded()
  for index = 0; index < names.length(); index = index + 1 {
    let status = match labels[index] {
      Accepted => "accepted"
      Rejected => "rejected"
      Undecided => "undecided"
    }
    println(names[index] + ": " + status)
  }
}
