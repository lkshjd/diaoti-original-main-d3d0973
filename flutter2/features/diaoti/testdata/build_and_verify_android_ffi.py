import pathlib
import shutil
import subprocess
import sys


def require_success(args: list[str], cwd: pathlib.Path) -> None:
    proc = subprocess.run(args, cwd=cwd, text=True, check=False)
    if proc.returncode != 0:
        raise SystemExit(proc.returncode)


def resolve_flutter() -> str:
    flutter = shutil.which("flutter")
    if flutter:
        return flutter
    raise FileNotFoundError(
        "Could not find 'flutter' on PATH. Run this script from an environment where Flutter is available."
    )


def main() -> int:
    root = pathlib.Path(__file__).resolve().parents[1]
    flutter = resolve_flutter()

    require_success(
        [flutter, "build", "apk", "--debug", "-t", "lib/moira/main.dart"],
        root,
    )
    require_success(
        [sys.executable, "testdata/verify_android_ffi.py"],
        root,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
