# Fallen Kingdom — animation pass validation

## Source and limitations
Inspected the existing menu scene/script from the prior delivered menu patch, its supplied art, and original project's startup/autoload configuration. No newer locally edited scene was supplied. Godot is not installed in this environment, so the checks below are static, not actual engine playback, rendering, parser or import tests.

## Authored timeline
| Element | Start | End | Easing / values |
|---|---:|---:|---|
| Black overlay | 0.00 | 0.65 | Linear alpha 1 → 0 |
| Environment scale and rotation | 0.00 | 1.50 | Quintic ease-out; 1.35 → 1.0, −7° → 0° |
| Logo + divider | 0.35 | 1.20 | Cubic ease-out; y −100 → 0, alpha 0 → 1 |
| Play | 0.85 | 1.50 | Cubic ease-out; y +80 → 0, alpha 0 → 1 |
| Leaderboard | 1.05 | 1.70 | Cubic ease-out; y +80 → 0, alpha 0 → 1 |
| Parallax influence | 1.70 | 2.20 | Linear 0 → 1, existing smoothing remains active |

All offsets use the menu's original native 1671 × 941 design coordinates. Godot value tracks use transition curves 0.2 and 0.333333333 for quintic and cubic ease-out. The 2.2 s clip contains ten editable value tracks, with eleven RESET tracks and a two-track return fade. The legacy `intro` animation is byte-identical to the previous scene's clip.

## Static checks passed
- All 36 existing scene nodes retained; five new wrapper/overlay nodes added. All existing node names retained. Original authored properties retained except the necessary environment pivot, button parenting/layout/focus paths, and requested CastleLayer visibility. Original artwork paths and assets are unchanged.
- All scene external resource and subresource IDs resolve against the two replacement files plus the installed earlier menu assets. All script node lookups, serialized signal destinations/callbacks, button focus targets and animation node paths resolve in the patched scene.
- No visibility tracks were added. All existing local visibility flags from the available base are retained except the explicit CastleLayer correction. See the snapshot below.
- Button slots reproduce 476 × 104 and 476 × 103 minimum sizes, with the original 29-pixel separation and 236-pixel combined height. Animation moves the buttons within ordinary Control slots, leaving the VBoxContainer responsible only for slot placement.
- Responsive cover scale/centering uses EnvironmentLayout; AnimationPlayer owns Environment scale and rotation about (835.5, 470.5). The parallax script still moves its child layers and no longer writes the cinematic transform. Resting transforms remain equivalent to the earlier menu.
- Verified the sky is an opaque 1767 × 1037 RGB image with 48 px overscan. Geometric sampling checked 5,304 viewport-corner positions at 0.01 s intervals across six viewport sizes (1671×941, 1920×1080, 1280×720, 1024×768, 2560×1080, 1080×1920). Even assuming the full conservative ±42 px layer displacement, the minimum remaining sky coverage was 6 native pixels. This verifies the geometric background coverage, not a rendered screenshot or texture-filtering test.
- Existing navigation, Fade invocation, modal open/close, audio initialization and playback, particle handling, hover/pressed appearance, and layer movement routines were compared with the preceding script. Intro adds guards rather than changing destinations or transition mechanics.
- The script captures each button's disabled, focus mode and mouse filter state, disables interaction during playback, restores those saved states at completion, and consumes the skip press, repeat events and matching release before GUI dispatch. On skip it applies RESET. SceneTree-root metadata tracks whether the first appearance has occurred without adding an autoload.
- Project file scope: only `Scenes/UI/Main_menu.tscn` and `UI/main_menu.gd` are replaced. No assets, map files, gameplay scripts, Fade files or project settings are included.

## Visibility snapshot (available base → patched local visibility)
| Nodes | Before | After |
|---|---|---|
| CastleLayer | true | false (explicit user requirement) |
| OptionsButton, Modal | false | false |
| Main_menu, Environment, SkyLayer, MoonLayer, ForestLayer, CastleArch, RoyalBanner, FogLayer, ForegroundTrees, LeftTree, RightTree, StonePlatform, MenuUI, GameLogo, GoldenDivider, ButtonContainer, PlayButton, LeaderboardButton, AmbientParticles, AmbientParticlesCPU, Shade, Center, Options, Margin, Content, Label, Message, Button | true | true |
| Audio, Music, Hover, Click, AnimationPlayer | Not CanvasItem; N/A | N/A |

Children of hidden CastleLayer and Modal still inherit their parents' effective visibility. No other manually hidden nodes were available to inspect in the earlier scene. The new IntroBlack has a transparent resting modulate and ignores mouse input.

## Runtime QA — still required in Godot
- Open the scene and confirm no import/parser warnings or errors; check all animations in the editor, including RESET.
- F6: verify fade starts black on the first rendered frame, check environment edges, title and button motion, and confirm full input/parallax restoration at 2.2 s. Resize mid-intro to verify wrappers remain aligned.
- Skip separately with Enter, Space, and mouse click over Play/Leaderboard. Hold the key or mouse button and release it; the skip must not activate the clicked button. Then press/click again and verify normal navigation.
- Compare the final composition and hidden nodes with your local approved screenshot; verify keyboard focus, hover, click sound, particles, and modal Back/Escape.
- Return to the menu from another scene without restarting: verify the short fade only. Restart the game and confirm the full intro replays. Verify Play still uses the existing Fade and destination; verify Leaderboard destination/fallback behavior.
- Check actual project launch configuration if F5 still enters Map 1: set the existing Main_menu scene as Main Scene in the editor if desired. The patch does not modify startup configuration.
