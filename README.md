# Port 80 survey

This repo is a short lab for one question: when a Health & Fitness app is opened for 30 seconds, does it use port 80?

The tests run on an Android emulator. A normal VPS is not the runner. Android apps need an emulator with KVM, and most VPS plans do not provide that.

## Before any test

Android Studio is required.

- Install Android Studio and create one virtual device from a Play Store system image.
- Boot that device and sign in to the Play Store once.
- `adb` is the `platform-tools` binary from that same SDK. The scripts use `adb` on `PATH`, or `~/Android/Sdk/platform-tools/adb` when it is not on `PATH`.

Installing an app from the Play Store is outside the 30 seconds. The clock starts when the watcher starts, after the app is already installed.

## The app list

`apps.json` is the Health & Fitness chart list collected when this repo was created: top free, top paid, and top grossing. It keeps every package id those charts returned, up to 500, and it says in `source` when the charts returned fewer than that. The test agent reads this file. It does not rebuild it.

## Running a test

Follow `AGENT.md` for one app. The scripts are:

- `scripts/test_window.sh start <package>` watches that app's sockets for port 80 and force-stops it after 30 seconds. It does not install or open the app.
- `scripts/test_window.sh stop <package>` stops the watch early, force-stops the app, and prints whether port 80 was seen.
- `scripts/record_result.py` appends one result to `results.json`.

`credentials.json` is optional and is not committed. It maps a package id to a test account when you want a login attempt. The shape is `{"com.example.app": {"username": "", "password": ""}}`.
