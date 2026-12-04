# Fallen Kingdom — Health Bar Validation

## Scope and evidence

Base: Fallen-Kingdom(2).rar. Asset source: Fallen_Kingdom_Healthbar_Team_Assets (1)(2).zip. No original archive content was modified.

| Check | Result |
|---|---|
| Referenced scene/script/texture resource paths | 133 literal references resolved against patch + archive |
| Entity scene comparisons | 10/10: all non-healthbar sections identical after excluding the added resource, bar, and marker |
| Supplied native textures | 29/29 byte-identical |
| Frame overlays | 6/6 pixel-identical outside their exact HP-window rect; window made transparent |
| Layout | Native player 112x28, mob 64x10, boss 144x36; bar, portrait, name coordinates match supplied JSON |
| Map changes | None; all maps share the modified entities |
| Combat, enemy, boss, dialogue and recruitment scripts | Unchanged |
| Godot GDScript compilation and in-engine testing | NOT RUN — Godot executable unavailable |

## Integration coverage (static inspection)

- Players: Knight (Aurelian), Archer (Vaelis), Mage (Elarith), Healer (Sera). Existing `health_changed` signals used; `health` and `init_health()` compatibility maintained. Polling fallback at 0.10 s covers direct writes and maximum-HP changes.
- Normal mobs: orc, skeleton, slime. Existing `enemies` group selects hostile red. Existing Bishop-created skeletons share the skeleton scene. Skeleton anchor follows intentional entity-scale buffs.
- Summons: Healer Paladin uses `summons`, real health and max_health, green compact bar. MageSummon has no health/max_health or damage API; it is lifetime-based and intentionally gets no fake HP bar.
- Map 1 Room3 `Resource_area3_boss` references `general.tscn`, narrative name Kharon. Supplied portrait used unchanged.
- Map 2 and Map 3 Room3 both reference `bishop.tscn` in the supplied project. Narrative name Sanctis. Its actual idle animation uses `Assets/Bosses/Bishop/idle bishop.png`, atlas `AtlasTexture_5c0jx` = Rect2(0,0,64,64), 8 FPS. The portrait is a direct 26x26 RGBA crop at (21,19) from that first frame (1x native, no palette edits). No playable King/Queen boss scene or encounter reference found. Unrelated royal NPC art was not substituted. Boss variant supports their names with blank portrait slots.
- Current Map 1 and Map 2 dialogue controllers show the reusable DialogueUI/Screen/Layout/DialogueRoot during cutscenes. Healthbar observes that root's visibility without initiating or ending cutscenes. Map 3 has no dialogue instance in the supplied archive.
- Existing switcher spawns at most two players and enforces story_map restrictions. The bar system does not spawn/unlock entities. Map 1 and recruitment guards remain unchanged. To address individual health and cooldown preservation, Map 2/3 switches now cache per-class HP, max HP, and the actual ability cooldown fields. First activation keeps the existing HP-ratio transfer setting; later activation restores saved values. Inactive cooldowns retain their remaining times. Snapshots are map-local; existing map transition and respawn rules are not changed. Active attack animations/status effects are not serialized by this patch.
- Critical warning uses editable AnimationPlayer `critical` and `RESET` tracks. Damage and healing use cancellable tweens; the real HP values are never changed by healthbar.gd. The temporary green healing overlay does not change a hostile primary red texture.
- The root uses a top-level canvas transform and authored Marker2D offset to stay upright. Actual visual overlap/legibility at camera zoom and all attack poses still need runtime review.

## Runtime acceptance checklist

1. Open the project and allow PNG import; confirm no parser or scene-load errors.
2. F6 Map 1; during opening dialogue, no overhead bars. Complete or SKIP; only Aurelian and Vaelis bars appear. R/M do nothing.
3. Take damage and heal: primary HP tracks actual HP, yellow trail delays 0.20s then shrinks over 0.35s, healing increases over 0.25s, player critical border pulses <=25%. Repeat hits mid-tween. Test KO and existing respawn.
4. Verify orc/slime/skeleton red compact bars. In mob Inspector choose AFTER_DAMAGE and check visibility. Verify Kharon bar above boss; no bar during boss dialogue, including win/lose.
5. Progress to Map 2: recruitment dialogue hides all bars; completion/SKIP restores players. Switch R/M, damage a class and switch away/back; verify actual saved HP/max HP and cooldown. Test healer Paladin green, mage summon no fabricated HP bar.
6. Progress to Map 3: verify recruited classes, Bishop's red boss bar and original portrait (the currently wired boss). Ensure no duplicate bars, no input capture and no mirrored labels while turning or attacking.
7. Test HP-max changes, close-player overlap, different display resolutions, high enemy counts, and existing map/room transitions.

No claims of runtime verification are made. The separately delivered preview is a static composite of the actual supplied textures and original bitmap glyphs, not a Godot screenshot.
