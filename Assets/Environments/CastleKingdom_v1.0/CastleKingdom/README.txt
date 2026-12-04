================================================================
 CASTLE & KINGDOM  (v1.0)
 Pack 16 of a free pixel-art series - same 16x16 grid, style and 58-colour palette
================================================================
Everything for the castle / royal part of a top-down game - the "final chapter" of the world: castle walls that autotile
(47-tile blob sets with a tall masonry face), moat water, towers, gatehouse, drawbridge, castle interiors for 10 rooms,
a royal court of 22 characters with 12 portraits, a heraldry kit, siege engines, a tournament with horses,
kingdom gameplay UI and pack 11 Hero Creator kingdom animations.

----------------------------------------------------------------
HONEST COUNT
----------------------------------------------------------------
3,155 drawn original pieces & frames (counted by code: global md5 dedupe over every cell, empty cells skipped).
NOT counted in that number (listed for transparency):
  recolors / colour swaps .......... 717
  horizontal mirrors ............... 359
  pure shifts (same drawing moved) . 244
  palette swaps (same structure) ... 37
  near-duplicates (<= 3 px) ........ 94
  derived (re-rendered / recombined
   from earlier packs or modules) .. 19,923   (pack 11 layers in the new poses, pre-stacked towers, wall overlay
                                        variants, 16x16 versions of the 32x32 heraldry designs, audience panels)
  example composites ............... 1,917   (example heroes, coats of arms, banners with emblems)
  UI text pieces ................... 26
Note: animated autotiles are a big share - the moat folder alone is 797 of the 3,155 originals
(3 animated 47-tile sets x 6 frames). Per category:
  01_Castle_Exterior               320
  02_Towers_Gatehouse               46
  03_Moat_Water_Animated           797
  04_Castle_Interiors              144
  05_Furniture_Decor               131
  06_Royal_Court_Characters        744
  07_Portraits                     132
  08_Heraldry                       79
  09_Siege                         276
  10_Tournament_Horses              77
  11_Pack11_Kingdom_Layers         155
  12_Light_Atmosphere               96
  13_Items_Regalia                  63
  14_Kingdom_UI                     95
Court characters use the pack 1-7 body engine with new overlays, held items and actions (same as pack 7); they are new
characters, but if you count strictly, treat their walk cycles as "new outfits on the series body".

----------------------------------------------------------------
FOLDERS
----------------------------------------------------------------
01_Castle_Exterior      curtain walls (light / dark / mossy-ruined) as 47-tile blob sets WITH a 9px front face, battlements
                        and wall-walk on top; wall overlay (transparent floor); 5 courtyard floors; 3 paving/grass 47 sets;
                        wall stairs, courtyard steps, spiral hatch; arrow slits, wall torch, drain, gargoyle, buttress, ivy;
                        fountain, statues, planters, hitching rail, royal well
02_Towers_Gatehouse     round + square towers as modules (base / base with door / mid 32x16 repeatable / battlement top /
                        conical roof) + pre-stacked small/medium/tall; gatehouse; portcullis 6f; gate doors; drawbridge 8f;
                        3 waving tower flag shapes 6f
03_Moat_Water_Animated  grass bank over moat (47 x 6f), castle wall standing IN the moat (light + dark, 47 x 6f), full water
04_Castle_Interiors     4 wall styles (castle stone, marble, oak panel, royal plaster): faces 16x32, wall tops, corners,
                        arched doorways; floors (flagstone, marble, parquet, 3 carpets); royal carpet runner 47 sets;
                        stained glass x3 with a glow anim
05_Furniture_Decor      Throne room, Great hall + feast food, Royal bedroom, Kitchen, Armory, Library/Study, Chapel,
                        Prison, Treasury, Servants' quarters
06_Royal_Court_Characters  22 characters (16x32, pack 7 format): walk 4 dirs x 4f + idle 2f, plus 45 action sheets
07_Portraits            12 portraits 48x48: 8 expressions + blink 2f + talk 3f
08_Heraldry             6 shield shapes, 8 field divisions, 16 invented emblems, 32x32 + 16x16, tinctures as
                        recolors, banners / pennants / tabards with an emblem slot, waving standards
09_Siege                catapult, trebuchet, ballista, battering ram, siege tower, ladder, mantlet, projectiles, cracked +
                        breached wall 47 sets, fire, smoke, hot oil, rubble, camp tents, palisade, barricade, war drum
10_Tournament_Horses    tilt barrier, pavilions, round tent, cheering stands, royal box, archery target (hit), quintain,
                        bunting, podium, trophies; horse + armoured horse (walk 4 dirs, gallop, idle) + jousting knights
11_Pack11_Kingdom_Layers  6 new Hero Creator animations x 4 directions (salute, kneel, horn, banner, guard, knight) for
                        EVERY pack 11 layer (derived) + new layers: arched royal crown, pearl tiara, star tiara, coronation
                        cape (back + over), banner pole, signal horn, ceremonial sword, partisan
12_Light_Atmosphere     braziers x3, floor candelabra, courtyard lantern, stained-glass light patches, fireplace glow,
                        torch halos, night tint tiles + 47-tile night blob, moonbeam
13_Items_Regalia        63 new 16x16 icons: 10 regalia, 9 royal documents, 5 heraldic items, 8 knightly gear, 7 tournament prizes, 12 feast food, 3 keys, 4 treasure, 5 siege ammo
14_Kingdom_UI           decree (unroll), notices, quest board, wax-seal press, reputation bar, 6 title ranks (badges +
                        plates), treasury + tax panels, parchment territory map (47 coast set, symbols, castle + army
                        markers, roads, compass, cartouche), audience UI (portrait frame, panels, choice buttons), popups
Tilesets / Database / Example_Screens / Previews / Palette

----------------------------------------------------------------
AUTOTILES (47-tile blob) + TILED
----------------------------------------------------------------
21 blob sets, all with the SAME layout as packs 14-15: an 8x6 sheet of 16x16 tiles = the 47 blob tiles (upper terrain
in the centre) + tile 47 = full lower terrain. Animated sets stack the frame blocks vertically (each block 128x96).
Tiled: open Tilesets/*.tsx - every blob set is a "mixed" Wang set (upper / lower colour) and animated sets carry the
tile animation (160 ms). Paint with the Terrain brush. The castle wall's 9px front face is part of the tiles, so a wall
painted 2+ tiles deep shows battlements, the wall-walk and the face automatically. Siege damage: the cracked / breached
sets use the identical layout - swap the tileset image to show damage stages.
Wall overlay: castle_wall_*_overlay_47 has a transparent floor; paint it on a layer ABOVE pack 1 grass / pack 3 sand.

----------------------------------------------------------------
ANIMATION TIMING
----------------------------------------------------------------
Strips are named _Nf (frames left to right). Suggested fps is in castle_database.csv (fps column), loop = loop / once.
Moat 6f @ 6 fps, flags 6f @ 8, torches / braziers 6f @ 10, chandeliers 4f @ 6, stained glass 6f @ 6, fireplace 6f @ 8,
drawbridge 8f once (reverse to raise), portcullis 6f once, catapult 6f (release f3), trebuchet 8f (release f5).
Court characters: walk 8 fps, actions 6 fps. Pack 11 kingdom anims: see 11_.../animation_rows_kingdom.csv.

----------------------------------------------------------------
INTERIOR LAYERING (pack 4 style)
----------------------------------------------------------------
Row 0 of a room: wall top tiles (16x16) above the 16x32 wall faces; floors below. Corners close the face at room ends.
Wall details (windows, banners, stained glass, torches) go on the face; carpets are a blob set painted on the floor
layer; furniture sorts by its bottom edge (y-sort).

----------------------------------------------------------------
HERALDRY: COMBINING LAYERS
----------------------------------------------------------------
Bottom to top: field layer (division in two tinctures) -> emblem (centre it; scale 62% of the shield for the 32px set)
-> shield frame (rim + outline). Tinctures: gules/or, azure/argent, vert/or, purpure/argent, sable/or, azure/or, gules/argent (recolors folder).
Banners / pennants / tabards have an emblem slot (coordinates in the database note). Database/HERALDRY.csv lists every
shape, division, emblem and scheme. All emblems are invented - no real coats of arms, no national flags.

----------------------------------------------------------------
COURT CHARACTERS (pack 7 format)
----------------------------------------------------------------
Walk sheets: 16x32 cells, rows down / up / right / left, cols 0-3 walk, 4-5 idle - identical to pack 7 villagers, so the
same code drives them. Action sheets: 4 rows (directions) x 4 frames (some tool actions use 32x32 cells - see the
database). Portraits: 48x48 strips (8 expressions, blink, talk). Database/CHARACTERS_DATABASE.csv lists role, files,
animations and portrait per character.

----------------------------------------------------------------
KINGDOM GAMEPLAY LOOP
----------------------------------------------------------------
Quest board / decree -> travel on the parchment territory map (army markers, castles) -> fight / siege / tournament ->
reputation bar fills -> title rank up (peasant, squire, knight, baron, lord, king) with the KNIGHTED! / CORONATION!
popups -> collect taxes (treasury + tax panels) -> audience in the throne room (portrait frame + choice buttons).

----------------------------------------------------------------
ENGINE TIPS
----------------------------------------------------------------
Unity: Sprite Mode Multiple, Pixels Per Unit 16, Filter Point, Compression None; slice by cell size; use Rule Tiles for
the blob sets (or import the .tsx with SuperTiled2Unity).  Godot 4: TileSet -> Terrains (Match Corners and Sides) with
the 47 layout, texture filter Nearest; AnimatedSprite2D for strips.  GameMaker: import strips as sprites with N frames;
use auto-tiles (47) for the blob sheets.  Always scale by whole numbers (320x180 -> x4 = 1280x720).

----------------------------------------------------------------
COMBINE WITH THE SERIES
----------------------------------------------------------------
Pack 1 grass + the castle wall overlay; pack 2 dungeon tiles under the prison; pack 4 furniture in castle rooms; pack 7
villagers and pack 8 houses for the town outside the walls; pack 9 monsters for the siege army; pack 10 icons in the
treasury; pack 11 heroes in the new kingdom animations; pack 13 UI themes and fonts for all text; pack 14 harbour by the
castle; pack 15 mines under the keep.
   1. Cozy Village & Farm - village, farm basics, 4 seasons
   2. Fantasy Dungeon & Adventure - dungeons, heroes, monsters, basic UI
   3. Wild Lands: Biomes & Adventure Towns - 6 biomes, towns, ships
   4. Cozy Interiors & Town Life - furniture, rooms, daily life
   5. Seasons & Festivals - seasonal ground, festivals, calendar UI
   6. Farm & Ranch Life - crops, animals, barns, farm actions
   7. Villagers & Portraits - 32 townsfolk + 48x48 dialogue portraits
   8. Town Builder: Modular Houses & Shops - building kit, streets
   9. Monsters & Creatures - 40 monsters, 6 bosses, combat FX
  10. Items & Icons Mega Pack - 1,050 item icons, inventory UI
  11. Hero Creator: Modular Characters & Equipment - layered paper-doll hero, 16 animations x 4 directions
  12. Spells & Skills: Magic & Combat Effects - 8 elements x 22 spell effects, skill icons, damage numbers
  13. Game UI Kit: Menus, HUD, Dialogue & Fonts - 6 UI themes, HUD, dialogue, 3 BMFont pixel fonts
  14. Coast, Beach & Fishing - animated shorelines, boats, 69 fish, fishing minigame
  15. Mines & Caves - 47-tile cave walls, 7 depth biomes, minecarts, mining loop

Made with AI assistance - programmatically generated pixel art, reviewed and curated.
