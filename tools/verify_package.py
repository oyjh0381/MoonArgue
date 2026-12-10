"""Check a local publish archive and an independent offline path consumer.

Only creates ignored _build artifacts; never pushes or publishes.
"""
from pathlib import Path, PurePosixPath
import json
import os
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
archive = root / "_build/publish/oyjh0381-moonargue-0.1.0.zip"
work = Path(tempfile.mkdtemp(prefix="package-check-", dir=root / "_build"))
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
    assert "LICENSE" in names and "moon.mod" in names
    package.extractall(extracted)
command(["check", "--deny-warn"], extracted)
command(["run", "examples/review"], extracted)
consumer = work / "consumer"
consumer.mkdir()
(consumer / "moon.mod").write_text('name = "oyjh0381/moonargue-consumer"\nversion = "0.0.1"\nimport { "oyjh0381/moonargue@0.1.0" }\n', encoding="utf-8")
(consumer / "moon.pkg").write_text('import { "oyjh0381/moonargue" @argue }\npkgtype(kind: "executable")\n', encoding="utf-8")
(consumer / "main.mbt").write_text('''fn main raise {
  let model = @argue.NamedFramework::new(["a", "b"], [("a", "b"), ("b", "a")])
  let result = model.framework().solve(@argue.Preferred)
  assert_eq(result.extension_count(), 2)
  assert_eq(result.query(0).credulous(), @argue.Yes)
  assert_eq(result.query(0).skeptical(), @argue.No)
  let changed = model.patched([@argue.RemoveAttack("b", "a")])
  assert_true(changed.framework().solve(@argue.Stable).is_exhaustive())
  println("independent package consumer passed")
}
''', encoding="utf-8")
# `moon work init` resolves an enclosing module root even when cwd is here.
# Write this nested workspace so verification cannot alter the repository.
(work / "moon.work").write_text('members = ["./package", "./consumer"]\n',
                                encoding="utf-8")
command(["run", "."], consumer)
print(json.dumps({"archive_files": len(names), "extracted_check": "passed",
                  "independent_consumer": "passed"}))
