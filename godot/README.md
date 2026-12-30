# BLACK DIRECTIVE: DECADES — Godot Remake

Engine: Godot 4.3 (MIT, free commercial, no royalty)
Target: Web export, iPad 60fps budget, also Android/PC/iOS export later

## Kept from original
- Script: 9 chapters (story/dialogue/structure)
- Chapter 1: LAU supplied 2 cutscene videos (opening + Krieg rescue)

## Rebuilt
- All models/materials/maps/UI/AI/animation: realistic free commercial assets
  (Mint CC0, ambientCG CC0, Poly Haven CC0, Fab CC-BY with attribution)
- Characters keep style markers (Ryan skull mask etc), modeling rebuilt
- Multiplayer: more maps than original

## Daily playable milestones
- Day 1: Firing range + Ryan, FP move/look, shoot/reload/ADS, targets, HUD, touch buttons
- Next: external soldier/city assets, 6v6 AI, maps, campaign chapters, CH1 video integration

## Honest gaps Day 1
- Procedural placeholder geometry, not yet external realistic models
- Headless FPS (software render) does not prove iPad 60fps; budget: low draw calls, merged statics
- Web export pending export templates download

## Day 2 (2026-12-30)
- Main menu (radar-green): CAMPAIGN (9 chapter names only; Descent Day playable stub to range, rest IN PRODUCTION), MULTIPLAYER map list, FIRING RANGE
- CITY STREET map: facade buildings + fictional signs, external CC0 cars/truck/dumpster/crates/barrels/lamps/foliage
- 6v6: player + 5 allies vs 6 enemies, same bot brain both teams (nearest visible enemy, LOS ray, no player priority), HP/respawn at map ends, team score first to 60, kill feed, HP regen
- Verified headless xvfb: menu screenshot, city screenshot, 11 bots spawned, player took bot fire (HP 100->92 in test run)
- Web export: BLACK_DIRECTIVE_GODOT_DAY2_web.zip (pck 32MB - textures uncompressed, honest gap; GitHub Pages loader still Day1 build, source updated in godot/)
- Honest gaps: bot animation static model (no walk cycle yet), Ryan still procedural block figure, campaign chapters 2-9 not built, CH1 videos not yet integrated, software-render FPS does not prove iPad 60fps

## Day 3 (2026-12-30)
- Online loader fixed: pck 32MB -> 15MB (texture size limits 512, mipmaps, ETC2 only for web, no S3TC duplicate), gzip+base64 parts with fetch-intercept loader, GitHub Pages updated to Day3
- Visuals: procedural sky, ACES exposure, glow, fog height, sun shadow splits, Poly Haven CC0 asphalt/concrete PBR (diff/normal/rough), road dashes/sidewalks/rubble/puddles, facade windows from texture (procedural slabs removed)
- Ryan: external CC0 soldier body darkened black kit + rebuilt skull mask (eye sockets, nose cavity, teeth grooves, cheek crack, NVG forehead)
- FP hands: Mint CC0 human hand x2 black glove tint + sleeves, C-clamp support hand, reload support-hand dip to pouch, I-key inspect animation, gun rails/stock/grip/muzzle detail
- Bots: procedural walk bob/sway/lean bound to speed (CC0 model has no skeleton), rifles, muzzle flash light + tracers
- Honest gaps: hands static pose (no finger articulation), bot walk is rigid-body bob not skeletal, gun still procedural, campaign videos not yet integrated, software FPS does not prove iPad 60
