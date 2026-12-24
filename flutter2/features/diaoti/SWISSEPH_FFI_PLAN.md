# Android high-precision ephemeris plan: Swiss Ephemeris C + Dart FFI

## Goal

Make Android use the same high-precision Swiss Ephemeris calculation quality as desktop, without Chaquopy or Android Python.

The current Chaquopy route is blocked because `pyswisseph` has no matching Android package in the Chaquopy pip environment. The low-precision Dart fallback is not acceptable because the visible chart difference is too large.

The chosen direction is:

```text
Swiss Ephemeris C source
  -> Android NDK native library (.so)
  -> Dart FFI wrapper
  -> PythonEphemeris-compatible Dart service
  -> existing Moira / Zeji callers
```

## Current status snapshot

As of the current worktree:

- Android is routed to the native Swiss Ephemeris FFI path.
- Desktop `PythonEphemeris` is kept for the Python process path, but its default comparison baseline is now aligned to `native/swisseph/ephe`.
- Android emulator verification has proven the native library loads, initializes assets, computes batch results, and matches the aligned desktop baseline to near floating-point noise.
- A repeatable Android regression script now exists at `testdata/verify_android_ffi.py`.

Important nuance:

- The original large drift versus desktop was primarily caused by comparing different ephemeris data sources.
- The current verified parity is against the same packaged Swiss ephemeris asset set used by Android native.
- Reusing the current `python/de421.bsp` directly in the embedded Swiss Ephemeris C path is not yet a working solution.

## Non-goals

- Do not continue depending on Chaquopy for Android.
- Do not try to make `pyswisseph` install through pip on Android.
- Do not use the existing approximate Dart SwissEph fallback as the final Android engine.
- Do not rewrite the whole chart UI or business flow.

## Key decision

Use the Swiss Ephemeris C library directly.

`pyswisseph` is only a Python binding over Swiss Ephemeris C. Android is failing at the Python package layer, not because Swiss Ephemeris itself cannot run on Android. Going directly to C avoids:

- Python runtime packaging
- Android Python wheel compilation
- Chaquopy version constraints
- MethodChannel-only Android bridge lock-in

Dart FFI is preferred over Kotlin JNI because the same FFI shape can later support Windows, Android, iOS, macOS, and Linux with platform-specific native binaries.

## Licensing checkpoint

Before distributing any app containing Swiss Ephemeris code or data, confirm the license path.

Swiss Ephemeris is dual licensed:

- AGPL, if the whole compatible project can comply with AGPL terms.
- Swiss Ephemeris Professional License, if this is closed-source or commercial distribution.

This is not just a technical detail. Treat licensing as a release blocker before public distribution.

## Proposed file layout

```text
diaoti_flutter/
  native/
    swisseph/
      src/                  # Swiss Ephemeris C source files
      include/              # headers
      wrapper/
        diaoti_swisseph.c   # small stable C API for Dart FFI
        diaoti_swisseph.h
      CMakeLists.txt

  android/
    app/
      src/main/
        jniLibs/            # generated .so files, if checked in

  lib/
    services/
      native_ephemeris.dart # Dart FFI service
      python_ephemeris.dart # existing public service, later delegates by platform
    native/
      swisseph_bindings.dart
```

The C wrapper should expose a small project-owned API instead of binding every Swiss Ephemeris function directly. This keeps Dart stable if the native implementation changes.

## Minimum native API

The first C wrapper only needs to match what `compute_chart.py` currently returns.

Suggested API:

```c
int diaoti_compute_batch(
    const char* input_json,
    char* output_json,
    int output_capacity,
    char* error_json,
    int error_capacity
);
```

Input JSON should reuse the existing request format:

```json
[
  {
    "jd_ut": 2461212.25,
    "lat": 39.9,
    "lon": 116.4,
    "mag_shift": 0.0,
    "ayanamsha": 0.0
  }
]
```

Output JSON should reuse the current `MoiraPlanetResult` format:

```json
[
  {
    "longitudes": [],
    "latitudes": [],
    "speeds": [],
    "azimuths": [],
    "ascendant": 0.0,
    "mc": 0.0,
    "houses": []
  }
]
```

This keeps the Dart parser almost unchanged.

Later, if performance or memory becomes an issue, replace JSON with typed structs. Do not start there; JSON makes correctness comparison much faster.

## Native implementation scope

Port the logic from:

```text
python/compute_chart.py
android/app/src/main/python/compute_chart.py
```

Required functions:

- `swe_calc_ut` for Sun, Moon, Mercury, Venus, Mars, Jupiter, Saturn
- `swe_calc_ut(..., SE_TRUE_NODE, ...)` for Rahu/Ketu
- `swe_calc_ut(..., SE_MEAN_APOG, ...)` for Bo
- existing linear formula for Qi
- `swe_azalt` for azimuth
- existing approximate ASC/MC and equal houses logic, unless a later decision switches to Swiss Ephemeris houses

Keep the first version behavior-compatible with `compute_chart.py`. Precision validation should compare against desktop Python output before improving formulas.

## Android build plan

1. Add Swiss Ephemeris C source under `native/swisseph`.
2. Add `diaoti_swisseph.c` wrapper.
3. Add CMake build for Android ABIs.
4. Build at least `arm64-v8a` first.
5. Only add `armeabi-v7a` if there is a real device requirement.
6. Remove `x86_64` from the first milestone unless emulator testing needs it.
7. Load the library from Dart with `DynamicLibrary.open`.

Initial ABI recommendation:

```text
arm64-v8a only
```

This reduces build complexity and matches modern Android devices. Broaden ABI support after the first correct build.

## Dart integration plan

Create `NativeEphemeris` with the same public shape as `PythonEphemeris.computeBatch`.

Then update the existing service routing to:

```text
Android:
  NativeEphemeris via FFI

Windows/Desktop:
  existing Python process path for now

Fallback:
  fail loudly, or use approximate Dart only behind an explicit debug flag
```

Do not silently use the inaccurate Dart fallback in production. If native loading fails, show/log a clear high-precision engine unavailable error.

## Validation plan

Use desktop Python output as the golden reference.

Create a small fixed test set:

- Beijing, current date/time
- Beijing, historical date
- Southern hemisphere city
- high latitude city
- several Julian dates already used in debugging

For each test case compare:

- longitudes
- latitudes
- speeds
- azimuths
- ascendant
- MC
- houses

Acceptance targets:

```text
longitudes: <= 0.001 degree difference
azimuths:   <= 0.01 degree difference initially
houses:     match existing approximate formula unless deliberately changed
```

If azimuth differs, check convention first:

```text
Swiss azimuth: 0 = South, positive westward
App compass:   0 = North, 90 = East, 180 = South, 270 = West
Current conversion: app_az = swiss_az + 180 + mag_shift
```

Current verified interpretation:

- For implementation-parity checks, the desktop Python process should use the same `native/swisseph/ephe` asset path as Android native.
- With that baseline alignment in place, the Android matrix regression now reaches near-zero drift.

## Milestones

### Milestone 1: Native proof of life

- Build Swiss Ephemeris C into Android `.so`.
- Export one test function such as `diaoti_version()`.
- Load it from Dart FFI on Android.
- Confirm `flutter run` can launch and call native code.

Exit condition: Android app can call a native function and display/log a version string.

Status: completed.

Current evidence:

- `NativeEphemerisProbe` logs `loaded diaoti_swisseph: 0.1.0-m1`
- Android debug APK builds and loads the native library successfully

### Milestone 2: Single calculation

- Implement one request calculation in C.
- Return JSON for one time slice.
- Compare against `python/compute_chart.py`.

Exit condition: one golden case matches Python within tolerance.

Status: completed against the aligned `native/swisseph/ephe` desktop baseline.

Current evidence:

- single-case Android diagnostics matched within floating-point noise after baseline alignment
- `python testdata/compare_with_python.py` and Android cold-start diagnostics both agree on the same asset-backed golden values

### Milestone 3: Batch calculation

- Implement batch JSON input/output.
- Wire `NativeEphemeris.computeBatch`.
- Keep existing `MoiraPlanetResult` parser.

Exit condition: existing Moira page can render using FFI result on Android.

Status: completed.

Current evidence:

- `diaoti_compute_batch(...)` returns real batch JSON
- `NativeEphemeris.computeBatch(...)` is wired and exercised in Android runtime
- Android diagnostics log `native library 0.1.0-m1 returned 5 batch result item(s).`

### Milestone 4: Remove Android Chaquopy dependency

- Stop applying Chaquopy for Android if no longer used.
- Remove Android Python source from production path.
- Keep desktop Python path unchanged unless replacing desktop too.

Exit condition: Android debug APK builds without Chaquopy pip tasks.

Status: completed for the Android production path.

Current evidence:

- Android Gradle build no longer depends on Chaquopy for the active path
- Android debug APK builds successfully through the native FFI route

### Milestone 5: Regression suite

- Add golden comparison tests.
- Add a manual Android verification checklist.
- Document expected precision and known differences.

Exit condition: future changes can prove they did not reintroduce large chart drift.

Status: substantially completed, with one remaining extension opportunity.

Current evidence:

- Python golden assets exist for both single-case and matrix comparisons
- manual Android verification checklist exists
- repeatable Android regression script exists: `python testdata/verify_android_ffi.py`
- current emulator run passes with near-zero drift against the aligned baseline

Still worth adding later:

- optional CI integration around the existing one-command wrapper `python testdata/build_and_verify_android_ffi.py`
- optional broader device coverage beyond the current emulator

## Main risks

### License risk

Swiss Ephemeris licensing must be resolved before distribution.

Mitigation: decide AGPL vs professional license before release packaging.

### Ephemeris data files

Swiss Ephemeris may need ephemeris data files for highest precision. Without them it may fall back to lower precision modes.

Mitigation:

- Identify required `.se1` / ephemeris files.
- Package them as Flutter assets or native assets.
- Set ephemeris path explicitly in native code.
- Verify precision against Python with the same data mode.

Current finding:

- packaged `.se1` assets are working and verified
- attempting to reuse the current `python/de421.bsp` directly through `swe_set_jpl_file(...)` fails with `damaged (2)` in the embedded Android path
- if JPL parity is still desired later, a Swiss-Ephemeris-compatible JPL asset must be identified and validated explicitly

### FFI memory safety

JSON buffers and native strings can crash if undersized or freed incorrectly.

Mitigation:

- Start with fixed large output buffers.
- Return clear error when output buffer is too small.
- Later switch to native-allocated result plus explicit free function if needed.

### Numerical mismatch

Porting logic from Python to C can introduce convention mistakes.

Mitigation:

- Port one function at a time.
- Keep golden tests close.
- Compare raw Swiss output before app-specific conversions.

## Recommended next action

The original early-stage recommendation is now obsolete because Milestones 1-4 are already in place.

Recommended next action from the current state:

1. Keep `python testdata/compare_with_python.py` as the local baseline check.
2. Keep `python testdata/verify_android_ffi.py` as the repeatable Android regression proof.
3. For a single local end-to-end command, use `python testdata/build_and_verify_android_ffi.py`.
4. If product requirements still demand JPL-file parity on Android, investigate the correct Swiss-Ephemeris-compatible JPL asset format instead of reusing `de421.bsp` directly.
5. Before release, resolve the Swiss Ephemeris licensing checkpoint explicitly.
