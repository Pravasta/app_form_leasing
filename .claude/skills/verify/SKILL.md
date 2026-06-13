---
name: verify
description: Launch the app via fvm flutter run, exercise the vehicle inspection form golden path (camera, GPS, signature, autosave), and report regressions. Use after implementing a feature or fixing a bug.
disable-model-invocation: false
---

## Verify — Vehicle Inspection Form

1. Run `fvm flutter analyze` and report any new errors or warnings.
2. Run `fvm flutter test` and report any failures.
3. Attempt to launch the app with `fvm flutter run` (use the connected device or simulator). If no device is available, skip step 4 and note it.
4. Manually walk the golden path:
   - Open the inspection form
   - Trigger camera capture (or simulate if not available)
   - Check GPS tag is attached
   - Add a digital signature
   - Verify autosave fires without error
5. Report: what passed, what failed, any new regressions observed.
