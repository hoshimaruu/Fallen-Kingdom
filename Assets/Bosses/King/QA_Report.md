# Fallen Kingdom — King Animation Refinement QA

## Scope
Original King package used as the baseline. The original pixel palette, helmet/crown geometry, chest armor, blade proportions, cape colors, perspective, facing and 100 × 100 cell grid were used. Joint poses and pauldrons/limbs were redrawn programmatically; this is a native-grid rig-based revision, not an individually hand-painted animation production. No crossfades, optical flow, or antialiased scaling. Death uses nearest-neighbor rigid-body rotation during the fall. Original files were not overwritten. No Godot project files were modified.

## Changes
- Idle: stable planted boots and independent breathing, shoulder, blade and delayed cape movement.
- Walk: eight explicit contact/down/passing/up poses; articulated knees/feet, torso weight shift and blade/cape counter-motion. Actual world-space foot sliding depends on movement speed and must be checked in Godot.
- Wide Slash: added two intermediate poses, linked both gauntlets to the handle during the swing, revised the wind-up, arc and recovery; trail begins at frame index 4; wide slash release at index 6.
- Ground Slam: added two intermediate poses, overhead anticipation and downward arc; blade tip reaches the ground around y=56 at index 7. Spawn impact, cracks, dust, debris and shockwave at that event, not before.
- God Descent: knee compression, launch, rising pose, deliberate empty airborne cells, descending blade pose and landing compression. Launch index 3; hidden indices 5–6; landing index 8. Actual airborne hold remains in gameplay code.
- Hurt: shoulder/torso recoil, cape lag and a less intense baked red flash. No shader was supplied.
- Death: eight frames for lowering weapon, kneeling, crown fall and gravity-driven collapse. Do not loop. Hold last frame on defeat.
- Effects: continuous slash angle changes, fixed seeded particle trajectories, expanding shockwaves, outward crack growth, decaying impacts/dust, rotating debris and cyclic aura phases. Projectile translation and matching effect scale to hitboxes remain engine-controlled.

## Frame count / events (zero-based)
| Animation | Previous | Refined | Duration | Event |
|---|---:|---:|---:|---|
| Idle | 6 | 6 | 0.6s | Loop |
| Walk | 8 | 8 | 0.8s | Loop |
| Wide Slash | 9 | 11 | 1.1s | Trail 4 (400ms), release 6 (600ms) |
| Ground Slam | 9 | 11 | 1.1s | Contact 7 (700ms) |
| God Descent | 12 | 12 | 1.2s | Launch 3 (300ms), invisible 5–6, landing 8 (800ms) |
| Hurt | 4 | 4 | 0.4s | Flash 1 (100ms) |
| Death | 4 | 8 | 0.8s | Hold index 7 |

## Verified
- 28 RGBA PNGs (27 animated sheets + master); 209 animation frames excluding master. All expected paths present.
- All 20 effect dimensions and frame counts preserved. All frames have transparent padding and no opaque pixels on their cell borders; the two empty God Descent cells are intentional.
- Master 1200 × 700, 12 columns × 7 rows, unused cells transparent; exact pixel equality to individual sheets.
- GIF previews at 1× and 4× for all 27 animations; 27 side-by-side comparisons. Each GIF was decoded to verify individual 100ms frames and exact frame counts (including consecutive blank frames). Non-loop comparisons hold the shorter version on its last frame.
- Character contact sheets and adjacent-frame silhouette onion skins (magenta previous, cyan current, white overlap) inspected; effect contact montage inspected; pixel-difference counts and per-frame bounds saved in QA_Metrics.json. This establishes visual and technical checks, not full runtime animation certification.
- End poses of both attacks, God Descent and hurt are pixel-identical to first idle pose.

## Limitations and integration checks
No Godot runtime or interactive real-time GIF playback inspection was available; previews were generated and checked through decoded frames, contact sheets and onion-skin images. Professional-quality fluidity is not certified; the compact pixel scale and 10 FPS cadence still create visible discrete motion, especially in the collapse and large weapon arcs. Verify perceived weight, world-space foot contact, loop seams, effects placement, sword arc/hitbox agreement and attack feel in-game. No hitboxes, physics, movement speed, or damage code changed. Use nearest filtering. Use the revised event indices in animation scripts and update SpriteFrames frame lists. Keep 100 × 100 cells and pivot (50,57), and retain the 12×7 atlas layout. All other effect counts unchanged.
