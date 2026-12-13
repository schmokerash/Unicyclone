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
- `rider.glb` (hero, auto-rigged by Claude). Original 4K model reduced to ~15k triangles, 1024px textures.
- The v0.3 `chassis.glb` / `wheel.glb` were removed in v0.23 (code falls back safely if a model is missing).
- Rider rig bones: hips, spine, chest, head, thigh/shin/foot_n|p, upperarm/forearm/hand_n|p (n = model −X side).
- Legs are driven by cadence (two-bone IK to the pedals), hands IK to the handlebars, flail on wobble.
- Fit constants live at the top of rider.gd (CHASSIS_HUB, CHASSIS_SEAT, CHASSIS_BARS, scales).

## Sakura monowheel (v0.5)
- `sakura_body.glb` + `sakura_wheel.glb`: the uploaded Sakura model reduced from 4M to ~200k triangles (Godot auto-LOD lightens distant bikes),
  kept whole (static tyre — the cut-out spinning tyre showed seams). Fit values live in GLB_MECHS in rider.gd.
- Used by the player and Pixie (#77). Rider cfg `"mech": "sakura" | "art" | "glb"`.

## Rival bikes (v0.8)
bike_apoc (Knucks), bike_bunny (Pixie); bike_mono, bike_viking (v0.23) and bike_koi, traveler.glb (v0.24) removed
(replaced by the Jett and Diesel combo models):
each reduced from 4–6M to ~90k triangles with 1024px textures, fitted automatically
(wheel, seat, bars, exhaust) into GLB_MECHS in rider.gd.

## Rival riders (v0.9)
- `bunnygirl.glb`: Pixie (rides bike_bunny). `nomad.glb`: the "No Rules / Mais Estrada" biker as Knucks (rides bike_apoc; fallback for the seated model). warrior.glb and biker.glb removed in v0.23. Reduced to ~33k tris, auto-rigged with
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

## Licence
Copyright (c) 2026 Pedal Power Games. All rights reserved. See LICENSE.
- `koi_combo.glb` (v0.24): Mika on the koi bike as one model (~147k tris, 2K). Tyre lightly rounded
  (r = 0.518 about z 0.185, y -0.432).

## v0.24
Wobble/flail animation removed: riders stay steady. Wobble still costs speed and shows the WOBBLE! message.

## v0.25: painted sky
`harbour_sky.jpg` (Ash's generated 4096² smoggy sunset, tiled twice into a 4096×2048 wrap; sun painted out of the second copy, joins feathered) wraps the sky via
`harbour_sky.gdshader`, turned so the painted sun lines up with the scene's sun. Golden-hour sun, warm haze
and water to match; old 3D skyline boxes removed.

## v0.27: Ash's signage and decals
Generated art, green-keyed and split by Claude (`/home/claude/deco/prep.py` workflow):
`deco_bb_piston.jpg`, `deco_bb_blacktide.jpg` (roadside hoardings), `deco_banner_dockside.png` (start gantry),
`deco_flag_crown.png` / `deco_flag_bat.png` (pole flags; the vampire-teeth crew owns the back half of the lap),
`deco_ship.png` (flat ships far out on the water), and `deco_atlas.png` + `deco_atlas.gd` (46 small sprites:
posters, crest, Scrap King sign, stencils, stickers, rust streaks, oil splats, skid marks) merged into two meshes.
`.import` files set phone texture compression + mipmaps for these.

## v0.28
Removed Claude's placeholder slogan text (wall graffiti, crane/ship/bridge/blimp signs, start-area text banner);
only Ash's art remains, plus the functional FINISH sign. The start-area banner pole now flies a crown flag.

## v0.29
Wheel spray removed; exhaust steam only while boosting. Fake wheel spin for the fused-tyre models:
`wheel_blur.gdshader` streak discs on both tyre sidewalls plus a streak shell over the tread
(`tyre_hw` per bike in GLB_MECHS), speed-capped so it never strobes, smearing into blur arcs when fast.

## v0.30: Ash's painted textures
`tex_corrugated/shutter/brick/container/concrete/asphalt/steel.jpg` (edge-blended to tile, 1024²).
`warehouse.gdshader` wraps sheds (corrugated, tinted per shed; 35% brick, untinted) with shutter doors, and
containers; `road.gdshader` uses the asphalt; new `ground.gdshader` (world-projected concrete for walkways,
quays, quay wall) and `steel.gdshader` (box-projected riveted steel for cranes, bridge, gantry, posts, poles, ship).

## v0.31
Title art fills the screen width pinned to the top (faces stay visible on wide phones). Wheel streaks toned
down (fainter, darker, kept inside the tyre edge). Blimp removed.

## v0.32
- Thorne (first of the vampire crew): `thorne_combo.glb` (~144k tris, 2K, tyre lightly rounded), bike "NIGHTBLOOM".
- Jett removed (model deleted; restore from git history if needed). Knucks → RAVI, Diesel → MAGNUS.
- Crew emblems (`emblem_<crew>.png`, cut from Ash's sticker sheet and the vampire flag) before each name in the
  race standings and beside the name in the rider viewer. Crew per rider is the `"crew"` key in main.gd
  (placeholder mapping: you=crown, Ravi=piston, Pixie=bunny, Magnus=viking, Mika=koi, Thorne=bat).
- Sparks: thin velocity-stretched additive streaks, in short random bursts when cornering.

## v0.33
Thorne and Mika use their tyres exactly as Meshy made them (both already within ~3% of round); the
tyre-rounding pass had flattened Thorne's tread blocks and pulled his headlight out of shape.
Only use roundwheel.py on genuinely oval tyres (Diesel/Magnus).

## v0.34
Thorne model replaced with Ash's fixed export (twin rear exhausts); hub/radius re-measured, not rounded.

## v0.35
Pixie is now a combined rider+bike model (`pixie_combo.glb`, ~145k tris, 2K, tyre as made — already round).
Old `bike_bunny.glb` and `bunnygirl.glb` removed.

## v0.36: you as a combined model, all riders at 4K
- Player is now `sakura_combo.glb` (Ash's combined Sakura rider+bike); old `sakura_body.glb` and `rider.glb` removed.
- Every rider model re-textured from Ash's original uploads: base colour 4096², normal map 2048²,
  metal-roughness 1024² (`/home/claude/glbtex2.py` sizes by texture role). Magnus, Ravi's bike and Ravi's
  rider keep their fitted geometry; only textures were swapped (`/home/claude/texinject.py`).

## v0.37
Ravi is now a combined rider+bike model (`ravi_combo.glb`, 4K colour). Old `bike_apoc.glb`, `knucks_seated.glb`
and `nomad.glb` removed — every racer is now a single combined Meshy model.

## v0.38: shop fronts, graffiti and rider posters
- Shop fronts (`shop_arcade.jpg`, `shop_noodle.png`, `shop_inkiron.png`, `shop_pawn.png`; sky/white backgrounds
  removed) stand on the pavement of four long, tall warehouses.
- Atlas now 2048×4096 with 69 sprites: DOCKSIDE wall piece, Kings crew tags, vampire crew tags, scrawl tags and
  all six rider posters. Wall decals: a big crew piece mid-wall (vampire tags on Thorne's turf, 50–80% of the lap,
  Kings/DOCKSIDE elsewhere), rider poster runs (Thorne's dominate his turf), scrawl at hand height.

## v0.39
Shops are now standalone buildings (`_build_shop`): Ash's front on the road face, brick sides/back, roof, open
ground either side; no longer pasted onto warehouse walls. New brick texture (no ghost lettering).

## v0.40
Rider posters cut back: ~12% of wall ends get one (sometimes a pair, spaced 3.4 m) instead of 45% getting runs of 2-4.

## v0.41
Ash's re-edited shop fronts (full rectangles, no sky); each shop building sized to its front (~6.8 m tall).

## v0.42
Five more of Ash's ads (Rust Cola, Wave 88.7, Dragon Noodle, Pixel Palace, Gearhead Garage); seven brands rotate round ten hoardings.

## v0.43
`dock_crane.glb` (Ash's 40 t lattice crane FBX converted to GLB, ~23k tris) replaces the box cranes: ~35 m tall, jib over the water, `tex_yellowsteel.jpg` (riveted steel recoloured to chipped aged yellow).

## v0.44: Ash's props
`prop_*.glb` (simplified with gltfpack, textures ≤1K): container (25% of stacks), orange + worn concrete barriers
(replace the box barriers), traffic cones, four oil-drum variants (junk lots, some tipped), fire barrels (flames,
embers, flickering light), wrecked Caprice, wooden crates + pallet, dumpsters, forklifts (yellow), mooring winches
by the cranes, phone boxes by shops, gooseneck street lamps, rooftop water towers. Cones/forklift/dumpster/lamp/car
painted or re-textured in code. Props use their own RNG so the scenery layout is unchanged. Rendered as MultiMeshes
split into 12 wedges (culling), shadows only on big props, small clutter fades beyond 150 m.
Skipped: chain-link fence (170k tris/panel), plain concrete barrier (untextured, 80k), ICE3 train (modern, 185k).

## v0.45: painted warehouses and train
Warehouses are now one of three painted styles (teal corrugated / concrete / brick, `wh_<style>_bay.jpg` +
`wh_<style>_end.jpg`) built from a unit mesh with a real pitched roof (`_shed_mesh`, `shed_paint.gdshader`):
the bay repeats a whole number of times along the long walls; the numbered gable art fills the end pentagon.
Wall height is set from depth (SHED_STYLES ratio) so the gables never distort. Water towers sit on the ridge.
Train: Ash's loco + boxcars + tankers as cut-out side cards round a dark core (`train_*.png`), boxcar end art.

## v0.46
Flags hang from the pole arm on the road side, facing riders (no longer skewered by the pole). Billboards slide along the road until clear of containers, warehouses and shops (`_board_clear`).

## v0.47: Market Day + boost-only speed lines
- New track `market_track.gd` (MarketTrack extends HarbourTrack): L-shaped city-block loop with rounded right-angle
  corners; continuous terraces of Ash's 8 painted shop fronts (`mk_shop_*.jpg`) with upper-floor bays
  (`mk_upper_*.png`, sky keyed out) on brick boxes, shops wrapped round every corner; Saturday market square with 4
  stall cards (`mk_stall_*.png`) and crates; bunting (`mk_bunting_*.png`) across the straights; Red Lion pub sign;
  Victorian rail bridge (`mk_bridge.png`, arch cut out, brick vault behind); SATURDAY MARKET start banner;
  daylight sky (`mk_sky.jpg`).
- Menu: CHANGE TRACK button cycles Dockside Run / Market Day, saved in user://settings.cfg (`--track=N` for tests).
- Speed lines now only while boosting, faint, soft pulse instead of flashing.
