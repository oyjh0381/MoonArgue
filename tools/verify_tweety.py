"""Cross-check seven full families with isolated TweetyProject 1.29 processes."""
import argparse
import hashlib
import json
import os
import random
import subprocess
import time
from urllib.request import urlopen

from verify_cli import ROOT, CLI, run

CACHE = ROOT / "_build/oracle"
JARS = {
    "arg/dung": "a4d1c8287e0038f04c2275babdf8af87fcbd15c8fb76f12163f897b7e55f3196",
    "commons": "7818d67915a23f4db4186213686aef8b5c215fc69216aeb26e3e6ff908e8d3b5",
    "graphs": "181a3c8dbd1e52d39c3131328b4c9a08be0a8790e0c285b5ab501bfe9737a3fe",
    "math": "57901e265ca377309bf947ed0ed9f117019cbd40ce8467c05ab414599d1bbd0f",
    "logics/commons": "72fa1e374ffbbf7202a943352aa40b1325b363ffcf3a583ac9c8b9ca014491e0",
    "logics/pl": "e06d2b0c3bed0f70778bec58dbbb18428649c8957cf757e7af8220461bb42d53",
    "logics/fol": "8c4bf6bac317a66672ec4cf5c3c77705cefa2a1ae8955a248ad9a3a0845160fa",
}
SEMANTICS = ("grounded", "complete", "preferred", "stable", "semi-stable", "stage", "ideal")
LIMITS = dict(maxArguments=128, maxSteps=1000000, maxExtensions=10000)


def prepare(download):
    CACHE.mkdir(parents=True, exist_ok=True)
    paths = []
    for module, digest in JARS.items():
        path = CACHE / (module.replace("/", "-") + ".jar")
        if download and not path.exists():
            artifact = module.split("/")[-1]
            url = ("https://repo.maven.apache.org/maven2/org/tweetyproject/"
                   f"{module}/1.29/{artifact}-1.29.jar")
            if os.name == "nt":
                # Use the OS trust store on Windows, including managed CA roots.
                data = subprocess.check_output(["curl.exe", "-fsS", "--max-time", "60", url])
            else:
                with urlopen(url, timeout=60) as stream:
                    data = stream.read()
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError(f"Unexpected artifact: {url}")
            path.write_bytes(data)
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Wrong checksum: {path}")
        paths.append(str(path))
    compiler = ["javac", "--release", "17"]
    if (CACHE / "ecj.jar").exists():
        ecj = CACHE / "ecj.jar"
        if hashlib.sha256(ecj.read_bytes()).hexdigest() != (
                "01f5a92ac19bb2b3bf85e295a68f2c73c264369109158b566ce9b490af982948"):
            raise ValueError("Wrong ECJ 3.39.0 checksum")
        compiler = ["java", "-jar", str(ecj), "-17"]
    subprocess.run([*compiler, "-cp", os.pathsep.join(paths), "-d", str(CACHE),
                    str(ROOT / "tools/TweetyOracle.java")], check=True, timeout=60)
    return os.pathsep.join([str(CACHE), *paths])


def cases():
    yield 0, []
    yield 1, []
    yield 1, [(0, 0)]
    yield 2, [(0, 1), (1, 0)]
    for n in (3, 5, 8, 11):
        yield n, [(i, (i + 1) % n) for i in range(n)]
    yield 4, [(0, 2), (0, 3), (1, 1), (1, 3), (2, 0)]
    shared = [(0, 1), (1, 0), (0, 3), (1, 3), (3, 3), (3, 2)]
    yield 4, shared
    yield 4, shared + [(2, 3)]
    yield 12, [(i, i ^ 1) for i in range(12)]
    yield 9, [(0, 1), (1, 0), (2, 3), (3, 4), (4, 2), (5, 5), (6, 7)]
    rng = random.Random(202612)
    for n in range(5, 12):
        for density in (0.14, 0.30, 0.55, 0.76):
            yield n, [(a, b) for a in range(n) for b in range(n) if rng.random() < density]


def canonical(family, n):
    # Preserve multiplicity when comparing. Never silently deduplicate bad output.
    result = sorted(sorted(e) for e in family)
    if any(len(e) != len(set(e)) or any(i not in range(n) for i in e) for e in result):
        raise ValueError("invalid extension")
    if len(set(map(tuple, result))) != len(result):
        raise ValueError("repeated extension")
    return result


def check_selections(graphs, oracle):
    # Ask for every rank plus one past the end, in bounded JSONL batches.
    pending, targets, returned = [], [], {}
    checked = 0

    member_ranks = {}

    def flush():
        nonlocal checked
        envelope = run(["jsonl", "-"], "\n".join(map(json.dumps, pending)))
        rows = list(map(json.loads, envelope["result"]["jsonl"].splitlines()))
        for response, (key, rank, expected) in zip(rows, targets, strict=True):
            if not response["ok"] or not response["complete"]:
                raise ValueError((key, rank, response))
            result = response["result"]
            n = graphs[key[0]][0]
            names = [f"a{i}" for i in range(n)]
            if result["count"] != str(len(expected)) or result["semantics"] != key[1]:
                raise ValueError((key, "count or semantics"))
            if rank < len(expected):
                returned[key].append([names.index(x) for x in result["extension"]])
            elif result["extension"] is not None:
                raise ValueError((key, "rank past end"))
            if rank == 0:
                member_ranks[key] = result["memberRank"]
                if n and result["supportCount"] != str(sum(0 in e for e in expected)):
                    raise ValueError((key, "support"))
                if expected:
                    baseline = set(range(0, n, 2))
                    closest = sorted(names.index(x) for x in result["nearest"])
                    distance = min(len(set(e) ^ baseline) for e in expected)
                    minima = [e for e in expected if len(set(e) ^ baseline) == distance]
                    if result["nearestCount"] != str(len(minima)):
                        raise ValueError((key, "minimum-edit multiplicity"))
                    if n and result["nearestSupportCount"] != str(sum(0 in e for e in minima)):
                        raise ValueError((key, "minimum-edit support"))
                    if (closest not in expected or len(set(closest) ^ baseline) != distance
                            or result["changes"] != distance):
                        raise ValueError((key, "nearest"))
                elif (result["nearest"] is not None or result["changes"] is not None
                      or result["nearestCount"] != "0" or result["memberRank"] is not None):
                    raise ValueError((key, "empty family"))
        checked += len(rows)
        pending.clear()
        targets.clear()

    for key, (_, _, family) in oracle.items():
        i, sem = key
        n, edges = graphs[i]
        names = [f"a{j}" for j in range(n)]
        model = dict(arguments=names, attacks=[[names[a], names[b]] for a, b in edges])
        expected = canonical(family, n)
        returned[key] = []
        for rank in range(len(expected) + 1):
            request = dict(version=1, operation="select", framework=model, semantics=sem, rank=str(rank))
            if rank == 0:
                request["members"] = names[::2]
                if n:
                    request["argument"] = names[0]
            pending.append(request)
            targets.append((key, rank, expected))
            if len(pending) == 64:
                flush()
    if pending:
        flush()
    for key, actual in returned.items():
        n = graphs[key[0]][0]
        members = list(range(0, n, 2))
        rank = str(actual.index(members)) if members in actual else None
        if member_ranks[key] != rank:
            raise ValueError((key, "inverse rank"))
        if canonical(actual, n) != canonical(oracle[key][2], n):
            raise ValueError((key, "ranked family"))
    print(dict(selection_requests=checked, indexed_families=len(returned)))


def verify(classpath):
    graphs = list(cases())
    if len({(n, frozenset(edges)) for n, edges in graphs}) != len(graphs):
        raise ValueError("duplicate graph")
    inputs = [" ".join(map(str, [i, n, len(edges), *(x for edge in edges for x in edge)]))
              for i, (n, edges) in enumerate(graphs)]
    ref = subprocess.run(["java", "-Xmx512m", "-cp", classpath, "TweetyOracle"],
                         input="\n".join(inputs), text=True, capture_output=True, timeout=120)
    if ref.returncode:
        raise RuntimeError((ref.returncode, ref.stderr))
    oracle = {}
    for line in ref.stdout.splitlines():
        i, sem, nanos, heap, family = line.split()
        key = int(i), sem
        if key in oracle:
            raise ValueError("repeated reference result")
        oracle[key] = int(nanos), int(heap), json.loads(family)
    if set(oracle) != {(i, sem) for i in range(len(graphs)) for sem in SEMANTICS}:
        raise ValueError("missing or unexpected reference result")
    stats = dict(matched=0, incomplete=0, failed=0)
    # Node records the high-water RSS of this invocation, including startup.
    launch = "process.on('exit',()=>console.error(process.resourceUsage().maxRSS));require(process.argv[1])"
    with (CACHE / "comparisons.jsonl").open("w", encoding="utf-8") as output:
        for (i, sem), (nanos, heap, family) in oracle.items():
            n, edges = graphs[i]
            names = [f"a{j}" for j in range(n)]
            model = dict(arguments=names, attacks=[[names[a], names[b]] for a, b in edges])
            request = dict(version=1, operation="solve", framework=model, semantics=sem,
                           strategy="components", limits=LIMITS)
            expected = canonical(family, n)
            record = dict(case=i, nodes=n, edges=len(edges), request=request, expected=expected,
                          tweety="1.29", tweety_ns=nanos, heap_used_bytes=heap, java_exit=ref.returncode)
            start = time.perf_counter_ns()
            try:
                p = subprocess.run(["node", "-e", launch, str(CLI), "request", "-"],
                                   input=json.dumps(request), text=True, capture_output=True, timeout=15)
                record.update(elapsed_ns=time.perf_counter_ns()-start, exit=p.returncode,
                              peak_rss_kib=int(p.stderr.strip()))
                answer = json.loads(p.stdout)
                record["response"] = answer
                result = answer["result"]
                actual = canonical([[names.index(a) for a in row] for row in result["extensions"]], n)
                acceptance = []
                for j, name in enumerate(names):
                    hits = sum(j in row for row in expected)
                    acceptance.append(dict(argument=name,
                        credulous=("yes" if hits else "no") if expected else "no-extensions",
                        skeptical=("yes" if hits == len(expected) else "no") if expected else "no-extensions"))
                status = "failed"
                if answer["ok"] and p.returncode == 2 and not answer["complete"]:
                    status = "incomplete"
                elif (answer["ok"] and p.returncode == 0 and answer["complete"]
                      and result["completion"] == "exhaustive" and result["semantics"] == sem
                      and actual == expected and result["acceptance"] == acceptance):
                    status = "matched"
            except (ValueError, KeyError, subprocess.TimeoutExpired) as error:
                status = "failed"
                record["error"] = str(error)
            stats[status] += 1
            print(json.dumps(dict(record, status=status)), file=output, flush=True)
            if status != "matched":
                print(i, sem, status)
    print(dict(graphs=len(graphs), **stats))
    if stats["matched"] != len(graphs) * 7:
        raise SystemExit(1)
    check_selections(graphs, oracle)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--download", action="store_true", help="fetch missing pinned Maven artifacts")
    verify(prepare(parser.parse_args().download))
