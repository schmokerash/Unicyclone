# Unicyclone — single race prototype (Godot 4.7)

Pedal Power Games. Cadence-powered steampunk mech unicycle race: Harbour City — Dockside Run, 3 laps vs 7 rivals (Jett, Knucks, Pixie, Diesel, Mika, Bean, Raz). Sunset City (sunset_track.gd) is kept for later.

## Repo layout
Upload every file flat to the repo root, except the workflow:
`build-apk.yml` goes in `.github/workflows/build-apk.yml`.
The workflow moves the plugin/addon files into their folders, builds the
Bluetooth plugin (.aar), then exports a debug APK (artifact: `unicyclone-apk`).

## Playing
- START RACE needs a connected sensor: tap SCAN FOR SENSOR, spin the cranks, tap your sensor (★ = advertises cadence).
- The last sensor is remembered and auto-connects on launch.
- TEST MODE: hold the pink button (or Up/W/Space on desktop) to pedal at ~85 rpm.
- BOOST meter: smooth cadence fills it → CYCLONE boost. Jerky surges or crawling → WOBBLE.

## Tuning (main.gd constants)
GEAR, FLOW_SMOOTH_LIMIT, rival `base_rpm` values in RIVALS.
