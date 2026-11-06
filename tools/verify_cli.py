"""Black-box checks using independently implemented mathematical definitions.

Run after `moon build --target js`. No third-party Python packages are needed.
Generated inputs stay in _build. No published solver or copied fixtures are used.
"""
from pathlib import Path
import argparse
import hashlib
import json
import random
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
CLI = ROOT / "_build/js/debug/build/cmd/main/main.js"


def run(arguments, data=None, expected=0):
    data = data.encode("utf-8") if isinstance(data, str) else data
    result = subprocess.run(["node", str(CLI), *arguments], input=data,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            cwd=ROOT, timeout=120)
    if result.returncode != expected:
        raise AssertionError((arguments, result.returncode,
                              result.stdout[:800], result.stderr[:800]))
    return json.loads(result.stdout)


def extensions(n, attacks):
    complete, stable = [], []
    universe = set(range(n))
    for mask in range(1 << n):
        selected = {i for i in range(n) if mask & (1 << i)}
        attacked = {b for a, b in attacks if a in selected}
        if selected & attacked:
            continue
        defended = {i for i in range(n)
                    if all(a in attacked for a, b in attacks if b == i)}
        if selected == defended:
            complete.append(frozenset(selected))
        if selected | attacked == universe:
            stable.append(frozenset(selected))
    preferred = [a for a in complete if not any(a < b for b in complete)]
    grounded = frozenset.intersection(*complete)
    return dict(grounded=[grounded], complete=complete,
                stable=stable, preferred=preferred)


def verify_oracle(graphs):
    random_source = random.Random(463)
    pending = []
    expected = []
    checked = 0

    def flush():
        nonlocal checked
        if not pending:
            return
        envelope = run(["jsonl", "-"], "\n".join(map(json.dumps, pending)))
        rows = list(map(json.loads, envelope["result"]["jsonl"].splitlines()))
        assert len(rows) == len(expected)
        for row, (family, names) in zip(rows, expected):
            assert row["ok"] and row["complete"]
            actual = {frozenset(names.index(x) for x in e)
                      for e in row["result"]["extensions"]}
            assert actual == set(family), (pending[0], actual, family)
        checked += len(rows)
        pending.clear()
        expected.clear()

    for _ in range(graphs):
        n = random_source.randrange(7)
        attacks = [(a, b) for a in range(n) for b in range(n)
                   if random_source.random() < 0.25]
        names = [f"a{i}" for i in range(n)]
        model = dict(arguments=names, attacks=[[names[a], names[b]] for a, b in attacks])
        oracle = extensions(n, attacks)
        for semantics in oracle:
            for strategy in ("direct", "components"):
                pending.append(dict(version=1, operation="solve", framework=model,
                                    semantics=semantics, strategy=strategy))
                expected.append((oracle[semantics], names))
                if len(pending) == 64:
                    flush()
    flush()
    return checked


def boundary_checks(stress):
    run(["request", "-"], b"\xff", expected=1)
    run(["request", "-"], '{"version":1,"version":1}', expected=1)
    run(["jsonl", "-"], "{}\n", expected=1)
    run(["solve", "-", "--format", "tgf"], "a display\n#\n", expected=1)
    model = dict(arguments=["a", "b"], attacks=[["a", "b"], ["b", "a"]])
    request = dict(version=1, operation="solve", framework=model,
                   semantics="preferred", limits=dict(maxSteps=1))
    stopped = run(["request", "-"], json.dumps(request), expected=2)
    assert not stopped["complete"]
    proof_request = dict(version=1, operation="certificate", framework=model)
    certificate = run(["request", "-"], json.dumps(proof_request))["result"]
    proof_request.update(operation="verify-certificate", claim=certificate)
    assert run(["request", "-"], json.dumps(proof_request))["result"]["valid"]
    work = ROOT / "_build/cli-fixtures"
    work.mkdir(parents=True, exist_ok=True)
    fixture = work / "model with spaces.json"
    fixture.write_text(json.dumps(model), encoding="utf-8")
    digest = hashlib.sha256(fixture.read_bytes()).digest()
    run(["query", str(fixture), "--semantics", "preferred", "--argument", "a"])
    assert hashlib.sha256(fixture.read_bytes()).digest() == digest
    # A large but legal response used to produce two JSON documents and exit 1.
    large = work / "large-response.json"
    names = [f"n{i:05d}_" + "x" * 249 for i in range(9000)]
    large.write_text(json.dumps(dict(arguments=names, attacks=[])), encoding="utf-8")
    large_result = run(["solve", str(large), "--semantics", "grounded"])
    assert len(large_result["result"]["acceptance"]) == len(names)
    if stress:
        names = [f"n{i}" for i in range(100000)]
        model = dict(arguments=names, attacks=[[names[-2], names[-1]], [names[-1], names[-2]]])
        large.write_text(json.dumps(model), encoding="utf-8")
        result = run(["query", str(large), "--semantics", "preferred", "--argument", names[-1]])
        assert result["complete"]
        assert result["result"]["acceptance"]["skeptical"] == "no"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--graphs", type=int, default=200)
    parser.add_argument("--stress", action="store_true")
    options = parser.parse_args()
    started = time.perf_counter()
    checked = verify_oracle(options.graphs)
    boundary_checks(options.stress)
    print(json.dumps(dict(oracle_requests=checked, boundary_checks="passed",
                         stress=options.stress, seconds=round(time.perf_counter()-started, 3))))
