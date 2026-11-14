# Reproducible validation

Use MoonBit 0.10.20 and Node.js 22+. No third-party registry or Python packages
are needed. Native tests require a C compiler.

```sh
moon fmt --check
moon check --target all --deny-warn
moon test --target all --deny-warn
moon build --target all --deny-warn
moon info
git diff --exit-code
python tools/count_moonbit.py 4001
python tools/verify_cli.py --stress
moon run examples/configuration
moon run examples/alarms
moon run examples/knowledge
moon run examples/review
python tools/verify_package.py
```

On Windows run ./tools/check.ps1 or ./tools/windows/moon.ps1 with the
desired arguments. The included Apache-2.0 path adapter requires MSVC Build
Tools. It normalizes DOS extended paths only at the official compiler/formatter
process boundary, without rewriting sources or replacing installed tools.
Overrides are process-local and restored afterward. Set PATH to MoonBit bin
before using moon.ps1.

The source counter separates production, tests, examples and multiline JS
bindings. Blank/comment-only/structural-only lines and generated interfaces
do not count toward production. Unsupported block-comment syntax is rejected.

The unit suite enumerates every directed graph of 0–3 nodes (531 graphs).
All four semantics are compared with independent direct Boolean definitions;
grounded is also compared with characteristic-function iteration. Regressions
cover odd cycles, preferred maximality, truncation, graph provenance, duplicate
keys, malformed formats, split surrogate pairs and responses larger than the
request limit.

The Python CLI oracle uses seed 463 and generates 200 graphs of 0–6 nodes.
Four semantics and direct/component strategies produce 1,600 comparisons.
Optional stress checks include a 100,000-node graph with one mutual-attack
component. Other checks cover invalid UTF-8, readonly paths with spaces,
large legal responses, JSONL error exits and certificate round trips.

Local verification on 2026-11-14 used moonc 0.10.20+65efd5b93 and Node.js
24.19.0. Check, build and all 55 tests passed on each of the four backends.
All five examples ran successfully. The CLI oracle passed 1,600 comparisons
and the stress checks. The 112-file archive passed extracted-source checking
and execution through an independent offline consumer. The UTF-16 framing
regression exercises every split position, including the middle of a surrogate
pair, to preserve text received across separate chunks.

These are local evidence, not a claim that remote CI has run. No remote or
publishing credentials are configured.
