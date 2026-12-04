# Agent procedure

Read `apps.json` and `results.json`. Do not run `scripts/build_apps.py`.

Test one package that is in `apps.json` and is not already in `results.json`. Finish that app before starting another.

## Setup

An emulator from Android Studio must already be booted, with the Play Store signed in. If `adb` cannot see a device, stop and say so. Do not create a virtual device yourself.

If the package is not installed, install it from the Play Store on the emulator. That time is not part of the 30 seconds. If the install cannot finish, record the result and move on:

- `duration_sec` is 0
- `port80` is false
- `notes` is one sentence saying the app did not install

## The 30 seconds

1. Run `scripts/test_window.sh start <package>`. The package id, such as `com.strava`, tells the watcher which app's sockets to count. The command returns immediately. It does not open the app.
2. Open the app with `adb`.
3. Dismiss dialogs and tap a few obvious controls.
4. Try a login only when `credentials.json` has an entry for this package. Use that username and password. There is no general login. A code, a CAPTCHA, or a Google or Facebook sign-in ends the attempt.
5. Run `scripts/test_window.sh stop <package>` when the interaction is done. The watcher force-stops the app at 30 seconds even if you have not called `stop`.

Stay inside the window. Do not keep tapping after the app has been force-stopped.

## The result

Append one object with `scripts/record_result.py`. The fields are `package`, `name`, `tested_at`, `duration_sec`, `port80`, and `notes`.

`notes` is one or two sentences. Say whether port 80 appeared and what the screen was doing, and then stop. Do not write account values, packet contents, or a longer description.

```sh
python3 scripts/record_result.py \
  --package com.example.app \
  --name "Example" \
  --duration 30 \
  --port80 false \
  --notes "The app opened to a login screen. No port 80 socket was seen."
```
