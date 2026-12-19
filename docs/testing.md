# Reproducible validation

MoonArgue 0.2.0 targets MoonBit compiler/Core 1.0.0-rc1+3c0520448,
Node.js 22+ and Python 3.11. The native backend needs a C compiler. Only the
optional external comparison requires a JDK and third-party JARs.

## Project checks

On Windows with MSVC Build Tools run `./tools/check.ps1`. The included
Apache-2.0 adapter normalizes Windows paths for individual compiler tools
and restores process settings at exit. On Linux run the following commands.

```sh
moon fmt --check
moon check --target all --deny-warn
moon test --target all --deny-warn
moon build --target all --deny-warn
moon info
for name in basic configuration alarms knowledge review ideal_consensus semantic_exchange portfolio
do
  moon run examples/$name
done
```

After building on either platform run the following checks.

```sh
python -B tools/count_moonbit.py 4001
python -B tools/verify_cli.py --stress
python -B tools/verify_package.py
```

The unit oracle covers all 531 labelled graphs with 0–3 nodes and 240
four-node samples. The smaller exhaustive set also checks indexed families,
support counts, nearest solutions and restrictions. Python independently
evaluates 200 graphs (seed 463) with seven semantics and two strategies,
giving 2,800 CLI comparisons. Additional probes cover 100,000 arguments,
JSONL failures, all seven APX/TGF and JSON reference results, certificate
round trips, Unicode and large responses.

The package check compares the ZIP contents with the working files and runs
a separate consumer against extracted sources on four backends. This uses
a local workspace and establishes no registry result for the published package.

## Independent solver

Install a JDK 21 with both java and javac on PATH. From the repository root run

```sh
python -B tools/verify_tweety.py --download
```

The first run retrieves seven [TweetyProject 1.29](https://github.com/TweetyProjectTeam/TweetyProject/releases/tag/v1.29)
artifacts from Maven Central and checks all SHA-256 digests. Windows uses
curl.exe. Omit --download to reuse the verified cache. With a Java 21 runtime
only, the harness also accepts the pinned Eclipse ECJ 3.39.0 compiler at
`_build/oracle/ecj.jar`. See [license declarations](../THIRD_PARTY_NOTICES.md).

The fixture generator supplies 13 structural examples and 28 seeded graphs
(seed 202612). It includes the empty graph, self-attacks, odd cycles, disconnected
choices and two consensus graphs that differ by exactly one defence edge.
One has empty grounded and non-empty ideal. The other has a non-empty
preferred intersection but empty ideal. The Java adapter builds DungTheory
objects and calls the seven Simple reasoners directly. No MoonArgue solver
logic is shared with Java.

Each entry in `_build/oracle/comparisons.jsonl` contains its input, node and
edge counts, limits, expected family, response, status and process exit codes.
Families are sorted without removing duplicates. The harness also derives
both acceptance verdicts from the independent family using MoonArgue's
explicit no-extensions convention. An incomplete or different family fails
the run. A missing Java result or unsuccessful compiler/JVM exit aborts it.
A second pass uses batches of at most 64 JSONL requests to reconstruct every
indexed family by rank, test the first unavailable rank, and check support
and nearest distance. The Linux CI job retains the comparison file as an artifact.

The Java batch uses a 512 MiB heap cap. tweety_ns times getModels, and
heap_used_bytes samples the shared JVM heap after each call. elapsed_ns
measures a fresh Node CLI process including startup and I/O. peak_rss_kib
is the process high-water RSS from Node. These measurements have different
scopes and cannot establish a relative speedup.

## Local results for version 0.2.0

Windows, 2026-12-19, moon 0.1.20261126, compiler/Core as above, Node 24.19.0,
Python 3.11.8, Temurin 21.0.8, ECJ 3.39.0. All 70 tests passed on each of Wasm,
Wasm-GC, JS and Native. The eight examples ran. Tweety matched 287 of 287
families on 41 synthetic graphs (0–12 nodes, 0–85 edges), including 25 cases
with zero extensions. No incomplete or failed comparisons. The 1,614 index
requests covered all 1,327 extensions and 287 past-end ranks.
In one run the median Node elapsed time was 74.16 ms, with a maximum peak
RSS of 47,624 KiB. Timings depend on the machine and load.

For a separate scale check, 80 independent pairs yield 2^80 preferred
extensions. The default materializing solver stops at its extension cap.
The index stores 160 local choices and completes in 1,680 charged steps.
This demonstrates the effect of independence. A single hard connected
component can still exhaust its search budget.
