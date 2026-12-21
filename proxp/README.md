# proxp — PRO Experimental Project

A 3-level full 3D first-person shooter built in **Godot 4**, living beside the live Pro web app. This folder does not replace or modify `retroengine/pro/`.

Sgt. Protagonist fights through three vertical sectors in metallic PBR armor:

1. **Breach / Industrial Sector** — loading bays, ramps, catwalks, alarm strobes
2. **The Roof** — stacked terraces, skybridges, searchlights, helipad fight
3. **The Sanctum / Citadel** — marble galleries and a telegraphed Minotaur boss

## Play the web build

Serve `proxp/web/` over HTTP (single-threaded export, no COOP/COEP required):

```bash
cd proxp/web
python3 -m http.server 8080
```

Open `http://localhost:8080`.

QA views: `?qa=title`, `?qa=suit`, `?qa=level1`, `?qa=level2`, `?qa=level3`.

## Controls

| Action | Desktop | Touch (Galaxy Z Fold / mobile) |
| --- | --- | --- |
| Move | WASD | Left virtual stick |
| Look | Mouse | Right-side drag |
| Jump | Space | JUMP |
| Dash | Shift | DASH |
| Fire | Click | FIRE |
| Weapons | 1–4 or Q | WPN |
| Pause | Esc | II |

Arm cannon modes: **Pulse**, **Rockets**, **EMP**, **.50 Cal** (overheat gauge).

## Open in Godot

Godot 4.3+ (Compatibility renderer). Import `proxp/project.godot` and run.

Web export preset: **Web**, `thread_support=false`, output `proxp/web/index.html`.

## Assets

Character and enemy GLBs, props, metal textures, VO, and music are reused from the Pro project (`retroengine/pro/`) and related repo audio. Suit and cannon materials are upgraded in-engine to a shiny metallic PBR finish with body emission stripped.
