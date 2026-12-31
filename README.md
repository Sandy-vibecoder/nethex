# New Year Countdown

A New Year's Eve countdown for the TV: count down to midnight or from any time, giant last ten seconds,
then fireworks, confetti, spotlights and "Happy New Year" with sound.

- `web/index.html` is the whole app as one web page.
- `android/` wraps the same page in a full-screen WebView. It installs on phones and on Android TV
  (remote: arrows move, OK chooses, Back stops). No permissions, no network.
- `android/assets/index.html` is the web page with its two fonts (Bungee and Figtree, SIL Open Font License) embedded.

Build: push to the `ny-countdown` branch, or run `bash android/build.sh` with `ANDROID_HOME` set.
The APK lands in `out/NewYearCountdown.apk`. Each build makes its own signing key, so uninstall the old
copy before installing a newer build.
