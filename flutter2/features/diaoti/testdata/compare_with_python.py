import json
import os
import pathlib
import subprocess
import sys


def verify_case(
    root: pathlib.Path,
    payload_name: str,
    expected_name: str,
    ephe_path: pathlib.Path | None = None,
) -> int:
    payload_path = root / "testdata" / payload_name
    expected_path = root / "testdata" / expected_name
    script_path = root / "python" / "compute_chart.py"

    payload = payload_path.read_text(encoding="utf-8")
    expected = json.loads(expected_path.read_text(encoding="utf-8"))

    env = os.environ.copy()
    if ephe_path is not None:
      env["DIAOTI_SWISSEPH_EPHE_PATH"] = str(ephe_path)

    proc = subprocess.run(
        [sys.executable, str(script_path)],
        input=payload,
        text=True,
        capture_output=True,
        env=env,
    )
    if proc.returncode != 0:
        print(proc.stderr)
        return proc.returncode

    actual = json.loads(proc.stdout)
    if actual != expected:
        label = (
            f"{payload_name} with ephe_path={ephe_path}"
            if ephe_path is not None
            else payload_name
        )
        print(f"Python output drift detected for {label}.")
        print("Actual:")
        print(json.dumps(actual, ensure_ascii=False, indent=2))
        print("Expected:")
        print(json.dumps(expected, ensure_ascii=False, indent=2))
        return 1

    label = (
        f"{payload_name} with ephe_path={ephe_path}"
        if ephe_path is not None
        else payload_name
    )
    print(f"Python golden output matches expected JSON for {label}.")
    return 0


def main() -> int:
    root = pathlib.Path(__file__).resolve().parents[1]
    cases = [
        ("python_compare_case.json", "python_compare_case_expected.json", None),
        ("python_compare_matrix.json", "python_compare_matrix_expected.json", None),
        (
            "python_compare_matrix.json",
            "python_compare_matrix_native_ephe_expected.json",
            root / "native" / "swisseph" / "ephe",
        ),
    ]

    for payload_name, expected_name, ephe_path in cases:
        status = verify_case(root, payload_name, expected_name, ephe_path)
        if status != 0:
            return status

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
