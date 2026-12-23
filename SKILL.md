---
name: godofx-studio
description: Create, iterate, track and verify stylized combat VFX in GodoFX Studio. Use for Godot slash meshes, animated Bézier textures, local video separation, reference comparison and TSCN export.
---

Use this file as a standalone workflow in any AI client. No vendor API or plugin is required.
Read godofx.json or run `python3 harness/run.py describe` for the command contract. Append `--json` to check, render or extract for machine-readable success output. On nonzero exit inspect stderr.
If you can only read files, use examples/ribbon.json to return a complete edited ink2 JSON document and the command to render it. Mark it untested. If the example is unavailable, request it instead of inventing a format.

Run commands at the repository root. Use Python 3.9+ and Godot 4.7.2. Set GODOT to the executable if needed. Render and extract require a graphical session. Start with `python3 harness/run.py check`.

## Multi-stage effects and visual QA

For creature attacks, terrain destruction, chained hits, finishers or cinematic VFX, read [the art direction guide](docs/art-direction.md) first. For 3D, search material references with `python3 harness/references.py stone floor` using relevant keywords, record source and application in a JSON brief and review two camera angles with --references and --angle as described in the guide. Build a directly playable scene in local/ and run `python3 harness/visual.py local/demo.tscn --frames 180 --beats 60 90 120` with the actual timing. Inspect sheet.png and the impact frames, refine and repeat. Check the scene's hit events separately. The short ink2 format below is for individual strokes.

## Author a new effect

1. Establish the camera, sweep direction, weapon tip path, contact frame, silhouette and decay. Match motion before adding glow. Keep the character readable at the contact point.
2. Create local/ if needed and copy examples/ribbon.json into local/ under a new name. For other shapes inspect examples/ and arc.gd. Preserve the ink2 document structure. Sequencer events and extracted tracks are separate formats.
3. Edit rows in draw order. Use up to eight layers. Begin with a narrow core, then a broader low-opacity falloff and sparse fragments. Use six hex digits for color. Texture Lab uses 30 frames at 30 fps. Keep start within 0–27 and finish within start+2 to 29. Check both endpoints for unwanted flashes.
4. Path and mask knots are [x,y,inX,inY,outX,outY] with absolute handles on an 850 by 425 canvas. Keep at most 24 knots and preserve their order and count across path keys. Edit tracks.path as well as the base path. Align the guide with the blade and inspect the banking from a second angle.
5. Run `python3 harness/run.py render local/my-effect.json`. Inspect preview.png and reload effect.tscn in Godot. Scrub Slash before, at and after impact. Review the silhouette without bloom and at game scale. Iterate on one property at a time.

## Analyze a reference

- Use only authorized local media. Keep private clips and captures outside version control. Install FFmpeg with showinfo and fps_mode passthrough.
- Run `python3 harness/run.py extract local/clip.mp4 --start 44 --end 67 --light 145` with an inclusive, zero-based range within the clip. Read tracks.json alongside the source timestamps. This step can scan the whole clip.
- Inspect every frame in Reference Lab. Compare actor, effects and overlay at the same framing. Flag track swaps, missing tips, holes, occlusion, winding flips and jumps between adjacent samples. Use Paint actor, Paint FX and Erase for ambiguous overlaps. Recheck the neighboring frames and export the corrected range. Preserve manual corrections.
- For external AI event suggestions use the README event format and Validate before Apply. Never send media to an external service without authorization.

## Report

Return the editable source, scene and preview paths, the tested range and any remaining discrepancies. Read report.json for duration, key count and nonempty mesh samples. A passing geometry check alone cannot establish visual fidelity. State which frames were actually reviewed. Keep job.json local because it contains absolute paths.
