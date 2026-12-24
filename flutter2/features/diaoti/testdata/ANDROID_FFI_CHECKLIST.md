# Android FFI Verification Checklist

Use this checklist when validating the Swiss Ephemeris FFI path on Android.

## Preconditions

- Build target: `flutter build apk --debug -t lib/moira/main.dart`
- Install target APK on an Android device or emulator with a supported ABI
- Ensure the app starts without unrelated UI exceptions
- Optional automated check: `python testdata/verify_android_ffi.py`
- One-command local wrapper: `python testdata/build_and_verify_android_ffi.py`

## Startup checks

Confirm the log contains:

- `[NativeEphemerisProbe] loaded diaoti_swisseph: ...`
- `[NativeEphemerisRuntime] initialized ephemeris path at .../swisseph_ephe`

This proves:

- the native `.so` loaded
- ephemeris assets unpacked
- `diaoti_init(ephe_path)` succeeded

## Matrix diagnostic check

Current debug startup runs the regression matrix through `NativeEphemerisDiagnostics`.

Confirm the log contains a line shaped like:

- `[NativeEphemerisDiagnostics] matrix ok; maxLongitudeDiff=... maxLatitudeDiff=... maxSpeedDiff=... maxAzimuthDiff=... maxAscDiff=... maxMcDiff=... maxHouseDiff=...`

Current known-good emulator capture:

- `maxLongitudeDiff=5.684341886080801e-13`
- `maxLatitudeDiff=4.884981308350689e-15`
- `maxSpeedDiff=1.448721320858326e-10`
- `maxAzimuthDiff=4.547473508864641e-13`
- `maxAscDiff=2.2737367544323206e-13`
- `maxMcDiff=5.115907697472721e-13`
- `maxHouseDiff=5.115907697472721e-13`

Acceptance:

- longitudes are far inside the original `<= 0.001` degree target
- azimuths are far inside the original `<= 0.01` degree target
- ascendant, MC, and houses track the current approximate formula to floating-point noise

Important baseline note:

- the current diagnostics should be interpreted against the same `native/swisseph/ephe` asset-backed baseline used by Android native
- do not compare first-pass Android numbers against an unrelated desktop JPL-backed run and treat the difference as an automatic porting defect

## Manual compute-path check

After startup:

1. Open the Moira page.
2. Trigger one chart computation from the UI.
3. Confirm the log shows `NativeEphemeris` returning batch data.
4. Confirm the chart renders instead of silently falling back to the inaccurate Dart path.

## Repeatable verification commands

Use these after native wrapper or ephemeris asset changes:

- `python testdata/compare_with_python.py`
- `python testdata/verify_android_ffi.py`
- `python testdata/build_and_verify_android_ffi.py`

Suggested acceptance targets from the plan:

- longitudes: `<= 0.001` degrees
- azimuths: `<= 0.01` degrees initially
- houses: match the current approximate formula unless intentionally changed

Current automated script thresholds are intentionally much tighter because the desktop comparison baseline is now aligned to the same `native/swisseph/ephe` asset set:

- `maxLongitudeDiff <= 1e-9`
- `maxLatitudeDiff <= 1e-9`
- `maxSpeedDiff <= 1e-6`
- `maxAzimuthDiff <= 1e-9`
- `maxAscDiff <= 1e-9`
- `maxMcDiff <= 1e-9`
- `maxHouseDiff <= 1e-9`

Current status:

- all three commands pass in the current worktree
- the one-command wrapper rebuilds the APK and passes the Android verification on the emulator

## JPL experiment note

Do not assume the existing `python/de421.bsp` can be dropped into the Android native Swiss C path.

Current evidence from a real emulator run shows:

- `de421.bsp` causes `Ephemeris file ... is damaged (2)` in the native wrapper

Treat that as an unresolved asset-format compatibility issue, not a verified path to production parity.

## Release blocker outside engineering verification

Before public distribution, resolve the Swiss Ephemeris licensing path explicitly:

- AGPL compliance for the whole compatible project, or
- Swiss Ephemeris Professional License
