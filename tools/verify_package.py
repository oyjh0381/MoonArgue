"""Check a local publish archive and an independent offline path consumer.

Only creates ignored _build artifacts; never pushes or publishes.
"""
from pathlib import Path, PurePosixPath
import json
import os
import re
import shutil
import subprocess
import tempfile
import zipfile

root = Path(__file__).resolve().parents[1]
moon = shutil.which("moon") or str(Path.home() / ".moon/bin/moon.exe")
environment = os.environ.copy()
if os.name == "nt":
    shims = root / "_build/windows-path-shims"
    for key, name in (("MOONC_OVERRIDE", "moonc.exe"),
                      ("MOONFMT_OVERRIDE", "moonfmt.exe"),
                      ("MOONINFO_OVERRIDE", "mooninfo.exe")):
        if (shims / name).is_file():
            environment[key] = str(shims / name)


def command(arguments, cwd=root):
    result = subprocess.run([moon, *arguments], cwd=cwd, env=environment,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            timeout=120)
    if result.returncode:
        raise RuntimeError(result.stdout.decode(errors="replace") +
                           result.stderr.decode(errors="replace"))


command(["package", "--frozen"])
version = re.search(r'^version = "([0-9.]+)"', (root / "moon.mod").read_text(), re.M)[1]
archive = root / f"_build/publish/oyjh0381-moonargue-{version}.zip"
temporary = tempfile.TemporaryDirectory(prefix="package-check-", dir=root / "_build")
work = Path(temporary.name)
extracted = work / "package"
with zipfile.ZipFile(archive) as package:
    names = package.namelist()
    assert len(names) == len(set(names))
    for name in names:
        parts = PurePosixPath(name.replace("\\", "/")).parts
        assert not name.startswith(("/", "\\")) and ":" not in name
        assert ".." not in parts
        assert not set(parts) & {".git", ".private", "reports", "_build", ".mooncakes"}
        assert not any(word in name for word in ("申报书", "审查报告", "辅助报告", "汇总报告"))
    assert {"LICENSE", "moon.mod", "README.md", "extension_index.mbt", "selection.mbt",
            "tools/windows/NOTICE", "tools/windows/LICENSE"} <= set(names)
    assert all(not path.endswith((".jar", ".class", ".exe", ".dll", ".pyc")) for path in names)
    for name in names:
        assert package.read(name) == (root / name).read_bytes(), name
    package.extractall(extracted)
command(["check", "--target", "all", "--deny-warn"], extracted)
command(["run", "examples/review"], extracted)
command(["run", "examples/portfolio"], extracted)
consumer = work / "consumer"
consumer.mkdir()
(consumer / "moon.mod").write_text(f'name = "oyjh0381/moonargue-consumer"\nversion = "0.0.1"\nimport {{ "oyjh0381/moonargue@{version}" }}\n', encoding="utf-8")
(consumer / "moon.pkg").write_text('import { "oyjh0381/moonargue" @argue }\npkgtype(kind: "executable")\n', encoding="utf-8")
(consumer / "main.mbt").write_text('''fn main raise {
  let model = @argue.NamedFramework::new(["a", "b"], [("a", "b"), ("b", "a")])
  let result = model.framework().solve(@argue.Preferred)
  assert_eq(result.extension_count(), 2)
  assert_eq(result.query(0).credulous(), @argue.Yes)
  assert_eq(result.query(0).skeptical(), @argue.No)
  let index = model.framework().extension_index(@argue.Preferred)
  let a = @argue.ArgumentSet::from_nodes(2, [0])
  assert_eq(index.count(), Some(2N))
  assert_eq(index.support_count(0), Some(1N))
  assert_eq(index.nearest(a).unwrap().nodes(), [0])
  assert_eq(index.rank_of(index.at(1N).unwrap()),Some(1N))
  assert_eq(index.nearest_index(@argue.ArgumentSet::empty(2)).count(),Some(2N))
  assert_eq(index.restrict(a, @argue.ArgumentSet::empty(2)).at(0N).unwrap().nodes(), [0])
  for sem in [@argue.Grounded, @argue.Complete, @argue.Preferred, @argue.Stable,
              @argue.SemiStable, @argue.Stage, @argue.Ideal] {
    assert_eq(model.framework().extension_index(sem).count(),
              Some(BigInt::from_int(model.framework().solve(sem).extension_count())))
  }
  let changed = model.patched([@argue.RemoveAttack("b", "a")])
  assert_true(changed.framework().solve(@argue.Stable).is_exhaustive())
  println("independent package consumer passed")
}
''', encoding="utf-8")
# `moon work init` resolves an enclosing module root even when cwd is here.
# Write this nested workspace so verification cannot alter the repository.
(work / "moon.work").write_text('members = ["./package", "./consumer"]\n',
                                encoding="utf-8")
for backend in ("wasm-gc", "wasm", "js", "native"):
    command(["run", ".", "--target", backend, "--deny-warn"], consumer)
temporary.cleanup()
print(json.dumps({"archive_files": len(names), "extracted_check": "passed",
                  "independent_consumer": "passed"}))
