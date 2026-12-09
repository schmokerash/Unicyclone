# Unicyclone — single race prototype (Godot 4.7)

Pedal Power Games. Cadence-powered steampunk mech unicycle race: Harbour City — Dockside Run, 3 laps vs 5 rivals (Jett, Knucks, Pixie, Diesel, Mika); roster rotation kicks in when more than 5 exist. Sunset City (sunset_track.gd) is kept for later.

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

## Generated 3D models (v0.3)
- `chassis.glb` (mech body, no wheel), `wheel.glb`, `rider.glb` (hero, auto-rigged by Claude).
- Originals were 1.3–3.8M triangles with 4K textures; reduced to ~16k / 7k / 15k triangles, 1024px textures.
- Rider rig bones: hips, spine, chest, head, thigh/shin/foot_n|p, upperarm/forearm/hand_n|p (n = model −X side).
- Legs are driven by cadence (two-bone IK to the pedals), hands IK to the handlebars, flail on wobble.
- Fit constants live at the top of rider.gd (CHASSIS_HUB, CHASSIS_SEAT, CHASSIS_BARS, scales).

## Sakura monowheel (v0.5)
- `sakura_body.glb` + `sakura_wheel.glb`: the uploaded Sakura model reduced from 4M to ~200k triangles (Godot auto-LOD lightens distant bikes),
  kept whole (static tyre — the cut-out spinning tyre showed seams). Fit values live in GLB_MECHS in rider.gd.
- Used by the player and Pixie (#77). Rider cfg `"mech": "sakura" | "art" | "glb"`.

## Rival bikes (v0.8)
bike_mono (Jett), bike_apoc (Knucks), bike_bunny (Pixie), bike_viking (Diesel), bike_koi (Mika):
each reduced from 4–6M to ~90k triangles with 1024px textures, fitted automatically
(wheel, seat, bars, exhaust) into GLB_MECHS in rider.gd.

## Rival riders (v0.9)
- `warrior.glb`: Diesel, the Viking (rides bike_viking). `bunnygirl.glb`: Pixie (rides bike_bunny). `traveler.glb`: the koi traveller in Mika's slot (rides bike_koi). `biker.glb`: the flame biker as Jett (rides bike_mono). `nomad.glb`: the "No Rules / Mais Estrada" biker as Knucks (rides bike_apoc). Reduced to ~33k tris, auto-rigged with
  per-character landmarks (see autorig config in the commit message). Riders with `"character"` in
  their cfg get the skinned model + IK; others keep the block body.

## Seated rider models (v0.17)
Characters generated already in a riding pose are mounted rigidly (no rig, no deformation).
`knucks_seated.glb` (Knucks): ~37k tris, scale 0.747 m/unit (from head size vs his standing model),
saddle contact point (0, -0.28, -0.30) in model units, shifted 7 cm back on the saddle. Add more via SEATED in rider.gd + `"seated"` in the rider cfg.

## Combined rider + bike models (v0.19)
`jett_combo.glb`: Jett on the flame hog generated as one model (~145k tris, 2K textures), mounted whole
via GLB_MECHS ("rider_included": true). Sized so the seated rider reads the same height as the others.
- Jett (v2 upload, no stray peg): tyre lightly rounded by pushing tyre vertices radially to a true
  circle (r = 0.597 model units) about the wheel centre (z 0.056, y -0.358). Same fix works for other models.
- `diesel_combo.glb`: Diesel on the Viking as one model (~146k tris, 2K). Tyre lightly rounded
  (r = 0.53 about z 0.21, y -0.42); sized 10% up so he reads as the big rider.
