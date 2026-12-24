# SwissEph FFI Status

## Current state

- The Android debug APK builds and includes the `native/swisseph/ephe` assets.
- `NativeEphemerisRuntime` unpacks those assets and calls `diaoti_init(ephe_path)`.
- `diaoti_compute_batch(...)` now uses real Swiss Ephemeris C code and returns batch JSON.
- Android emulator validation confirms the native library loads, initializes assets, computes the matrix cases inside a real app process, and matches the aligned desktop baseline to near floating-point noise.

## Latest emulator evidence

Captured on Android emulator `emulator-5554`:

- `[NativeEphemerisProbe] loaded diaoti_swisseph: 0.1.0-m1`
- `[NativeEphemerisDiagnostics] matrix ok; maxLongitudeDiff=5.684341886080801e-13 case=reykjavik maxLatitudeDiff=4.884981308350689e-15 case=beijing_j2000 maxSpeedDiff=1.448721320858326e-10 case=sydney maxAzimuthDiff=4.547473508864641e-13 case=beijing_current maxAscDiff=2.2737367544323206e-13 case=shanghai_shifted maxMcDiff=5.115907697472721e-13 case=beijing_current maxHouseDiff=5.115907697472721e-13 case=sydney`

These deltas are measured against the desktop Python process forced onto the same `native/swisseph/ephe` asset set used by Android native.

## Current regression evidence

Python golden inputs and expected outputs now include:

- `python_compare_case.json` / `python_compare_case_expected.json`
- `python_compare_matrix.json` / `python_compare_matrix_expected.json`

The matrix covers:

- Beijing current-style golden case
- Beijing historical epoch case (`JD 2451545.0`)
- southern hemisphere case (Sydney)
- high-latitude case (Reykjavik)
- non-zero `mag_shift` and `ayanamsha` case (Shanghai)

Repeatable local baseline command:

- `python testdata/compare_with_python.py`
- `python testdata/verify_android_ffi.py`
- `python testdata/build_and_verify_android_ffi.py`

Current authoritative results:

- `python testdata/compare_with_python.py` passes
- `python testdata/verify_android_ffi.py` passes
- `python testdata/build_and_verify_android_ffi.py` passes end-to-end, including `flutter build apk --debug`

Current project direction:

- desktop `PythonEphemeris` now defaults to the same `native/swisseph/ephe` asset path for routine comparison work
- this makes cross-platform verification measure implementation parity first, instead of mixing in a known data-source mismatch

## Root cause that was resolved

- desktop Python has `python/de421.bsp` available
- Android native currently uses packaged `.se1` Swiss ephemeris assets from `native/swisseph/ephe`
- forcing Python `swisseph` to use `native/swisseph/ephe` reproduces Android-like values closely

This proved that the earlier large drift was primarily a data-source mismatch, not an FFI porting bug.

## JPL alignment experiment result

We attempted to make Android native consume the same `python/de421.bsp` file used in the desktop-side environment.

Result:

- Android native initialization succeeded
- first compute failed with:
  - `Ephemeris file .../de421.bsp is damaged (2)`

Interpretation from current evidence:

- the existing `de421.bsp` asset is not directly accepted by the Swiss Ephemeris C path we embedded
- this is not currently a simple asset-write corruption issue
- the likely next step, if we want true JPL parity on Android, is to obtain the correct Swiss-Ephemeris-compatible JPL file format expected by `swe_set_jpl_file(...)` rather than reuse the current `.bsp` blindly

Because this experiment breaks Android runtime computation, it should remain out of the production path until a compatible JPL asset is identified and verified.

## Remaining blocker

There is no known remaining engineering gap for the Android FFI migration in the current worktree.

The remaining explicit blocker from `SWISSEPH_FFI_PLAN.md` is release-time licensing:

- confirm AGPL compatibility for the full project, or
- obtain the Swiss Ephemeris Professional License before public distribution

Optional later improvements:

- add CI integration around `python testdata/build_and_verify_android_ffi.py`
- broaden verification beyond the current emulator to more devices/ABIs
