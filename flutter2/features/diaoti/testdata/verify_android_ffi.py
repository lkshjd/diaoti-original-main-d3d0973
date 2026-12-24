import argparse
import re
import subprocess
import sys
import time


DEFAULT_PACKAGE = "com.example.diaoti_flutter"
DEFAULT_ACTIVITY = "com.example.diaoti_flutter.MainActivity"
MATRIX_PREFIX = "[NativeEphemerisDiagnostics] matrix ok;"


def run_command(args: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(args, text=True, capture_output=True, check=False)


def require_success(args: list[str]) -> subprocess.CompletedProcess[str]:
    proc = run_command(args)
    if proc.returncode != 0:
        raise RuntimeError(
            f"Command failed: {' '.join(args)}\nstdout:\n{proc.stdout}\nstderr:\n{proc.stderr}"
        )
    return proc


def parse_metric(line: str, name: str) -> float:
    match = re.search(rf"{name}=([0-9.eE+-]+)", line)
    if match is None:
        raise ValueError(f"Missing metric {name!r} in line:\n{line}")
    return float(match.group(1))


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Cold-start the Android app and verify NativeEphemeris matrix diagnostics."
    )
    parser.add_argument("--package", default=DEFAULT_PACKAGE)
    parser.add_argument("--activity", default=DEFAULT_ACTIVITY)
    parser.add_argument("--wait-seconds", type=float, default=8.0)
    parser.add_argument("--max-longitude-diff", type=float, default=1e-9)
    parser.add_argument("--max-latitude-diff", type=float, default=1e-9)
    parser.add_argument("--max-speed-diff", type=float, default=1e-6)
    parser.add_argument("--max-azimuth-diff", type=float, default=1e-9)
    parser.add_argument("--max-asc-diff", type=float, default=1e-9)
    parser.add_argument("--max-mc-diff", type=float, default=1e-9)
    parser.add_argument("--max-house-diff", type=float, default=1e-9)
    args = parser.parse_args()

    component = f"{args.package}/{args.activity}"

    require_success(["adb", "shell", "am", "force-stop", args.package])
    require_success(["adb", "logcat", "-c"])
    launch = require_success(["adb", "shell", "am", "start", "-W", "-n", component])
    print(launch.stdout.strip())

    time.sleep(args.wait_seconds)
    logcat = require_success(["adb", "logcat", "-d"])
    lines = [line for line in logcat.stdout.splitlines() if MATRIX_PREFIX in line]
    if not lines:
      print(logcat.stdout)
      raise RuntimeError("Did not find NativeEphemerisDiagnostics matrix line in logcat output.")

    matrix_line = lines[-1]
    print(matrix_line)

    thresholds = {
        "maxLongitudeDiff": args.max_longitude_diff,
        "maxLatitudeDiff": args.max_latitude_diff,
        "maxSpeedDiff": args.max_speed_diff,
        "maxAzimuthDiff": args.max_azimuth_diff,
        "maxAscDiff": args.max_asc_diff,
        "maxMcDiff": args.max_mc_diff,
        "maxHouseDiff": args.max_house_diff,
    }

    failures: list[str] = []
    for metric, limit in thresholds.items():
        value = parse_metric(matrix_line, metric)
        if value > limit:
            failures.append(f"{metric}={value} exceeds limit {limit}")

    if failures:
        print("Android FFI verification failed:")
        for failure in failures:
            print(f"- {failure}")
        return 1

    print("Android FFI verification passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
