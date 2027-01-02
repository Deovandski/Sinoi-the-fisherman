# Illustrator brief

What to draw for Sinoi the Fisherman, at what size, how to animate it and how to deliver it to Godot. Written November 7, 2026; updated November 8 for the fight box and the repository layout.

## The game and the look

A free Android fishing game in Stardew Valley-style pixel art, set in the #HusbandOutWorld world. You draw the fisher Sinoi, the fish, the fishing spots and the interface, at Stardew's scale of 16 x 16 pixel tiles.

**What the player sees.** The phone is held upright (portrait). Each screen is one fishing spot: water, a dock or shore, Sinoi with a rod, and a background that says where we are. When a fish bites, the **fight box** appears: a small square pad near the bottom where the player traces, taps, shakes and spins. The finger rests in a thin band just under the pad and plays a little above itself (a 40 px gap), so it never hides what's on the pad; a small ring marks where each finger plays. Caught fish pop up as a big icon, go into a bag, and get sold for upgrades. Players travel between spots on a world map.

**First region: Sanbi.** A friendly fishing kingdom on the east coast: docks, a fish-drying factory, the Sanbi Fish Fountain, people who pray to the sea every morning. The canon fish to design first are the **Sanbi** (tuna-like, sheds fake lips and tails as decoys) and, later, the giant **True Sanbi King**.

**Art direction**

- Stardew Valley is the main reference for scale, readability and warmth. Match its feel, not its exact art.
- The series art by Mitsukiven and Feiourm and the world map in the [#HusbandOutWorld repo](https://github.com/Deovandski/HusbandOutWorld) are the reference for the world's colors and landmarks.
- Cozy and readable over detailed: every sprite must read at a glance on a small phone screen.
- Fish are based on real species with lore twists, so real fish photos are fair reference.

**How you'll get templates.** During prototyping, placeholder sprites are made at the exact final sizes below (drawn in code by `tools/mock_art.py`; see white paper chapter 07). You draw the final art over them, keeping the same canvas, anchor point and animation tags, so your art drops into the game with no code changes.

**What code handles, so you don't draw it:** squash-and-stretch pops, screen shake, fading, sliding menus, simple bobbing, particle sprays, and moving the fight-box targets along their paths.

## Technical specs

Draw everything at true size on a 180 x 320 pixel portrait screen built from 16 x 16 tiles. The game multiplies every pixel by a whole number (6x on a typical 1080-pixel-wide phone), so never draw large and shrink.

- **Base canvas:** 180 wide x 320 tall. On a 1080 x 1920 phone that is exactly 6x.
- **Tall phones:** most phones are taller than 16:9 (for example 1080 x 2400 = 180 x 400 at 6x). The game shows extra sky and water instead of black bars, so backgrounds are 400 tall, with everything important in the middle 320 rows. Spot backgrounds are also **320 wide** (#521): the phone shows the middle 180, and tablets and the Steam Deck's landscape view show the rest.
- **Pixel rules:** whole pixels only, no blur, no soft brushes, no semi-transparent edges. Each pixel is fully opaque or fully transparent (shadows are a solid darker color).
- **Palette:** one shared palette for the whole game, about 32 to 48 colors, picked or adapted from the [Lospec palette list](https://lospec.com/palette-list) and locked before production art starts.
- **Light direction:** from the top left, everywhere.

![Size chart: the 180 x 400 screen at 1.2x next to sprite sizes at 4x](size-chart.png)

Sinoi is only 32 pixels tall on a 400-pixel-tall screen, so every detail has to survive at that size. (The chart's "bar 24 x 160" shows the original Stardew-style bar; the fight box below replaces it.)

**The scene above the fight box** (white paper [chapter 07](../white-paper/07-fishing-scene.md)): the box takes the lower half of the screen, so the scene is about 180 x 97 on the shortest phones and 180 x 140 to 155 on most. Each background has a **stand line** (y 150 of 400, where Sinoi's feet or a boat's waterline go) and a **horizon** (y 108); the game puts the stand line just above the box, so keep everything important within about 80 px above it. The water carries on behind the box. Mock art for all of this is in `game/assets/placeholder/` (drawn by `tools/mock_art.py`), at final sizes, to paint over.

**Sizes per asset type** (proposed; confirmed once the prototype runs on phones)

| Asset | Size in pixels | Notes |
| --- | --- | --- |
| Ground and water tiles | 16 x 16 | Water tiles animate in a loop |
| Sinoi body | about 16 x 32 | Stardew's character size |
| Sinoi animation frame (canvas) | 48 x 48 | Room for the rod and line in every frame; feet at the same spot in every frame |
| Fishing rod (separate layer) | fits the 48 x 48 frame | Own layer so better rods swap in without redrawing Sinoi |
| Fish inventory icon | 16 x 16 | Shop and journal lists |
| Fish backpack art | 16 px per cell of the fish's shape (Magatum: 64 x 32) | The backpack grid (white paper [chapter 08](../white-paper/08-backpack.md)); must read when turned |
| Fish catch pop-up / journal art | 32 x 32 | Legendaries can go 48 x 48 |
| Junk and treasure (#349) | 16 x 16 and 32 x 32 | 17 things from the water besides fish, each from its World Lore entry (Natural and Crafted Resources › Junk & Treasure): an old boot, a half-eaten fish, a rubbery vine, a Rakuja vine (with its little fruit), a spent nari stone (clear, the blue gone), an empty nari gel vial, Sweetlake Bottled Water (a bone wood bottle with a blue label), a soggy *Forway and You*, a Winga writing feather, white coral, a gold nugget, a gold ring, an iron ring, a pearl ring, jewelry (a necklace or bracelet), a leather bag of balls and a loose pearl. Two more that Sinoi makes (crafting, #351): a coil of braided rope (`junk_braided_rope`), a vial of white ink (`junk_white_ink`), strips of cut bait (`junk_cut_bait`) and a jar of Rakuja gel (`junk_rakuja_gel`). The Hash finds (#721), unfit things the water brings up near Hifuna: a Hash Rakuja vine (twisted, purple-black, a sick green glow), a Hash Cocona (a lumpy, wrong-coloured fruit), a Hash Lakata cap (a warped mushroom cap), a Hash Steen stick (a crooked stalk), a tuft of Hash Wooly wool, a Hash Winga feather, a Hash Egua hoof, and a Kumurso's glow (a scrap of skin with a faint green light) (`junk_hash_rakuja_vine`, `junk_hash_cocona`, `junk_hash_lakata_cap`, `junk_hash_steen_stick`, `junk_hash_wooly_tuft`, `junk_hash_winga_feather`, `junk_hash_egua_hoof`, `junk_kumurso_glow`). Shown in the backpack (16), the catch pop-up and the craft bench (32 and 16). Final files: `game/assets/junk/junk_<name>_icon16.png` and `_big32.png` (`junk_old_boot_icon16.png`); mocks in `game/assets/placeholder/junk/`, all on one sheet in `docs/art/mock/junk.png` |
| Food and drink (#712, #1072) | 16 x 16 | One little picture per dish of the restaurants, 26 of them, from the World Lore's Food/Drink lists (its City and Kingdoms pages have reference photos). To take away: a skewer of fish balls (Fried Fish Balls), a skewer of purple bread and meat (Purplebread with Sandworm, `worm_skewer`), a brittle bar (Hard Mud), a wrap (Gyut Wrap), a tin (Food Paste), a wavy sausage (Blood Sausage), a breadcake (Lonllow Breadcake), a dense yellow cake with red dots (Finger Cake), a leather package of six (Finger Cake Pack), a jar of pickled eggs (Pickled Winga Eggs) and a clay pot of meat (Potted Wooly, `potted_wooly`). Eaten there: a wooden mug of golden beer with a drop of fish oil on the foam (`sanbi_beer`), a tin mug of cloudy beer with crumbs in it (`bread_beer`), Fihi in yellow-green Rakuja stew (`fihi_stew`), a breaded fish with Cadioca and a little bowl of Basi Pulp (`fried_fish`), a bowl of thick purple paste (`basi`), a drink in a Cocona shell floating on the stream (`floater`), a Bagarisa's nose under melted cheese (`nose`), a dark bottle and a glass (`black_mead`), a bone wood bottle with a blue label (`sweetlake_water`), a steaming bowl of noodles (`ramen`), a filet wrapped in bacon (`filet`), a wedge of cheese with black honey running down it (`honey_cheese`), a baked haunch with Tastyleaf on it (`crocus`), a big moist slice (`quick_cake`) and a black stew in its shell (`cocona_stew`). No words on the labels. Shown in the backpack (the ones to take away) and the restaurant; all on one sheet in `docs/art/mock/food.png`. Final files: `game/assets/illustrations/food/food_<kind>_icon16.png`; mocks in `game/assets/placeholder/food/` |
| Fight-box pad frame | about 160 x 160, 9-slice | One pad; borders 8 px so it can stretch on tablets. Also a warning state (red pulse) and a flash (yellow) for when the fish changes mode |
| Finger band under the pad | about 160 x 40, 9-slice | Where fingers rest; a dim state for modes played right on the pad |
| Fight-box targets | 16 x 16 and 24 x 24 | Tap targets, trace marker, hold zone, spin center; each needs a "hit" and a "miss" frame |
| Fight-box path dots and arrows | 4 x 4 to 8 x 8 | Show where a trace goes; chevrons along the fish's wake |
| Finger cursor rings | 10 x 10 | Where each finger plays; two colors for two fingers |
| Line-tension and catch meters | about 160 x 6 | Frame plus fill |
| Fish marker inside the fight box | 12 x 12 | Must read clearly while moving fast |
| Land game markers (#262) | 12 x 12 | What a land game draws where its fish game draws the fish: Sinoi (`hero_sinoi`), his rowboat seen from above with him in it (`hero_boat`), a beast's dark shadow (`hero_beast`, the wozens Scare Them Off chases back), a Soreno (`hero_soreno`, #752: the World Lore's grain pest, a small rat-and-shrew with a long thin tail), a Blue Wozens bandit at night (`hero_bandit`, #754: a shadowy figure in the band's blue hat). One view works for the side-on and top-down games alike. Final files: `game/assets/land/hero_<name>_marker12.png`; mocks in `game/assets/placeholder/land/` |
| Land game prizes (#752) | 16 x 16 | What a land game's thieves are after, drawn in the middle of the box instead of the hooked fish: a grain sack tied at the top (`prize_sack`, Shoo the Soreno). Final files: `game/assets/land/prize_<name>.png`; mocks in `game/assets/placeholder/land/` |
| Grill the Fish (#430) | 4 frames of 24 x 12, one 96 x 12 strip | A fish on a spit over the campfire, rolling: side on, back, belly up, belly. One picture for every fish, drawn in light, plain colours: the game tints it raw, golden or burnt as it cooks. The spit runs through the middle row, ends showing on both sides. Code draws the fire, the forked sticks and the smoke. Final file: `game/assets/land/grill_fish.png`; mock in `game/assets/placeholder/land/` |
| Bobber | 8 x 8 | Plus dip and splash frames. The tailors sell three more floats (#632), same frames and tags: `fx/bobber_glass` (a blue glass ball), `fx/bobber_soreno` (a carved Soreno, the World Lore's little mouse-like creature: orange-brown fur, a white belly, round pink ears; #644), `fx/bobber_lantern` (a lantern float with a lit window; the game adds its glow at night) |
| Map paper texture | 256 x 256 | The Parchment map's paper (#660): grain, fibres and a few faint stains, grey on white (the game multiplies it over the map, so white leaves the map as it is). It must tile with no seam; it's shown about once across the map, and again much larger for broad stains. `ui/map_paper_texture` |
| Splash, ripple, sparkle effects | 32 x 32 / 16 x 16 / 8 x 8 | Short animations |
| Character portraits (shopkeeper, Winga messenger) | 64 x 64 | Stardew's portrait size |
| Fishing reel (#1210) | 3 sheets, radius 22, 16 and 11: cells of 45, 33 and 23 px | The reel of the new fishing fight, seen from its side: a wooden spool with a metal hub and a handle with a light knob. Each sheet has three rows: the spool turning (24 frames, 15 degrees apart), the handle turning (24, drawn over it) and the wound line (5, from nearly empty to full). Keep the outer 1 px dark so it reads on water. `ui/fishing_reel_22`, `_16`, `_11`; mocks by `build_fishing_reel()` in `tools/mock_art.py` |
| UI panels and buttons | 9-slice, e.g. 24 x 24 with 8 px borders | Godot stretches the middle, keeps corners crisp. Buttons are driftwood planks (#577, Deovandski's pick): `ui/button_normal`, `_hover`, `_pressed`, `_disabled` (placeholders 16 x 16 with 5 px corners, a 1 px lip under the plank). Two more styles are sold at Forway's style shop (#581): Sea glass, `ui/button_sea_glass_<state>` (a raised blue key, 2 px drop), and Rope & brass, `ui/button_rope_<state>` (a navy panel in a rope frame, brass knots on the corners), same size and corners. Three towns sell their own (#628): River stone at Waterfall, `ui/button_river_stone_<state>` (smooth grey stone, moss in the cracks), Coral at Triangle, `ui/button_coral_<state>` (a pink coral key, sand in the corners), and Miner's steel at Flatland, `ui/button_miners_steel_<state>` (riveted steel plates from Old Fuhrair's mines) |
| Item icons (bait, tackle, gels) | 16 x 16 | Same grid as fish icons |
| Fishing spot background | 320 x 400, in layers (#521) | The phone shows the middle 180 (x 70 to 250): keep Sinoi's spot, the landmarks and anything the player must see there, and let the scenery carry on to both edges for wider screens (tablets, the Steam Deck's landscape view, #518). `sky`, `clouds` (drifts in code), `far`, `water` (4-frame loop), `near`, `fg`; stand line at y 150, horizon at y 108. Each mock spot's whole width, the phone's part marked: `docs/art/mock/spot_<spot>_wide.png` |
| Boats | rowboat 44 x 16, skiff 72 x 52, Sanbi boat 104 x 60 (mocks) | Two layers each: `back` (behind Sinoi: mast, sail, cabin) and `front` (the hull, over his legs); a stand point for his feet; the bottom row is the waterline |
| City view | 640 x 400 or a whole multiple of it (1280 x 800), as `city/pixel/<place>.png` | A town from above, drawn from its layout in the Vraki Atlas ([#1103](https://github.com/Deovandski/Sinoi-the-fisherman/issues/1103)). **No names and no pins**: the game draws them, and Sinoi walking. The spots don't move with the picture, so keep the streets, docks and buildings where the placeholder has them. Windows in the placeholder's window colour (`windows` in `data/city_views.json`) light up at night. Another style is another folder (`city/oil/<place>.png`) |
| World map | 2400 x 1200 or larger, scrolling, as `map/world_map.webp` (the placeholder is the lore repo's World Map (No Names) at that size). The game shows it **smoothly, not as pixel art** (#574: sharp on a 4K screen), so paint it, don't pixel it | The whole world, dragged around on a 180-wide screen. **No names and no road circles drawn in**: the game writes the names, so they can be translated, and draws the circles itself, only while Sinoi travels (#456). Keep the roads. Place positions are stored as fractions of the map, so keep the geography where the series map has it. See [chapter 09](../white-paper/09-world-map.md) |

### River Run, isometric (#576)

River Run (and Dodge the Herd, the same game on land) is seen from a 2:1 isometric camera: the river runs from the box's top-right corner to the bottom-left. Today it's all drawn in code (`scripts/fight/modes/river_run.gd`), lit from the top left, in a 192 x 192 space scaled to the box:

- **Floor diamonds** 28 x 14 px (half: 14 x 7). The far bank is raised 6 px with a cliff face; the near bank 2 px, with reeds at the water.
- **Pieces:** a rock (a low block with a smaller one on top, foam round it), a log across the river, a tree on the far bank (a trunk and three round leaf blobs), and a branch growing out of a trunk on the far bank over the water.
- **The fish** is its own 16 px icon, flipped to face down-left. **Sinoi** in Dodge the Herd needs **frames facing down-left** (today: his 12 px marker, flipped).
- **The LCD look** needs no art: the same pieces as solid ink over a paler palette.

Hand-drawn pieces would replace the code drawing piece by piece; say which you'd like to do first.

## Checking art in the game

**Home › Debug › Assets** has season and day / night toggles at the top that change every preview below (night is the game's tint until night art exists), and shows every picture in `game/assets/placeholder/` (and `game/assets/final/` when it exists), one category per folder: Characters, Fish, Tackle, Boats, Effects, Backgrounds, Map. Tap a tile to preview it; tap the preview (or ‹ ›) to step through its animations (Aseprite tags), a background's layers, a boat's layers or a fish's sizes. A new folder becomes a new category by itself, so art dropped in with the names and formats below shows up with no code change. Sheets meant to be drawn over another with the same tags (`sinoi_rod` over `sinoi`) are previewed together.

## Where each piece stands: the status lights

Every picture and sound has three lights, with one lit (Deovandski, 2026-12-02, [#75](https://github.com/Deovandski/Sinoi-the-fisherman/issues/75)). In Debug › Assets they read **AI** (Claude's placeholder), **Illustrator WIP** and **Done!**. Music and sound effects have their own views, Debug › Music and Debug › Sound effects, whose lights read **AI**, **Deo Review** and **Suno (AI)** for music, and **AI**, **Deo Review** and **TBD** for sound effects ([#249](https://github.com/Deovandski/Sinoi-the-fisherman/issues/249)). Tiles and rows have a small light of the lit state's colour (amber AI, cyan WIP, green Done), and the header counts them. Everything starts as AI.

The state lives in `game/data/asset_status.json`: one line per asset (`"characters/sinoi": "ai"`), keyed by its path under `game/assets/placeholder/` without the extension (fish and ball icons by group: `fish/fish_karkoi` covers its three sizes; `blip/<name>` for the fight box's code-made sounds). To flip a light, change `"ai"` to `"wip"` or `"done"` in the commit that brings the work in; the commit message says what changed and who made it. A test fails if an asset has no line, so new art and sounds can't slip in untracked.

![The status lights: Debug › Assets (Sinoi lit as AI; every tile's small light) and Debug › Sounds.](../white-paper/img/2026-12-02-status-lights.png)

## Asset list for the first playable region

About 60 to 80 sprites and 15 animations. Priority 1 is the smallest set that makes the fishing fight look real on a phone.

| Priority | Asset | Count | Size |
| --- | --- | --- | --- |
| 1 | Sinoi (idle, cast, wait, hook, reel, strain, shake, tug, catch, fail) | 10 animations | 48 x 48 frames |
| 1 | Basic rod | 1 (layer) | in Sinoi's frames |
| 1 | Bobber + dip + splash | 3 small animations | 8 x 8, 32 x 32 |
| 1 | Fight box: pad frame, targets, path dots, ghost fingers, meters, fish marker | about 12 pieces | see specs |
| 1 | Sanbi dock spot background | 1 (3 to 5 layers) | 320 x 400 (the phone's 180 in the middle) |
| 3 | Every other fishing place's background (#838): 30 more, from the World Lore's map, placeholders in `game/assets/placeholder/spots/` to paint over. The three lighthouse villages (Ganyrami, Cocona Island, Sandwich) share one base: draw it once and change a little per village. List and lore: `docs/art/backgrounds-proposal.md` | 30 (5 layers each) | 320 x 400 (the phone's 180 in the middle) |
| 3 | End Lake and the four closed places, Hifuna, Bahyum, Aldemeri and Gandew (Deovandski, 2026-12-24: "Let's still draw them as we can reuse in other games"). None of the four has water to fish (Sinoi can visit Aldemeri and Gandew since #1120), so they come last. Lore: `docs/art/backgrounds-proposal.md` | 5 (5 layers each) | 320 x 400 (the phone's 180 in the middle) |
| 3 | Road event pictures, shown over the event's words (#1090). The first is Perderhora's two feet sticking out of the ground at the forest's edge: `road/perderhora`, animation `idle`, 8 frames (the toes twitch now and then). Only the feet: nobody sees the rest | 1 animation | 144 x 48 |
| 1 | Water tiles | 1 set, 4-frame loop | 16 x 16 |
| 1 | Fish: Sanbi + 3 common fish | 4 fish x 3 sizes | 16, 32, 12 px |
| 2 | 8 more Sanbi-region fish | 8 fish x 3 sizes | 16, 32, 12 px |
| — | Hash variants need no art of their own either (Deovandski, 2026-12-10, #484: "have a filter placed on the base fish, like the shiny version and the legend version that has a crown on it. The goal is to reduce how much busy work the illustrator has to do"): the game draws the plain fish under the Hash filter (sickly purples and greens by how light each part is, dark blotches, a glowing pink eye, a green glow; `FishCatalog.hash_image()`). Draw the fish's eye a few dark pixels inside the head, with the body round it, and the filter makes it glow. If you ever want a Hash fish of your own, `fish/fish_hash_<id>_*` in `illustrations/` wins over the filter | — | — |
| — | Legends and young fish need no art of their own: a young fish is its adult, and a legend is its adult with a sapphire king's crown drawn on its head in code (Deovandski, 2026-12-07, #269: "re-use it but add a sapphire king crown to its head. That way we have the variant display through code instead"). Leave a little room above the head in the 32, 16 and 12 px fish for the crown (5, 3 and 2 px) | — | — |
| 2 | Fihi (canon, Lukewarm Lake): a platypus-eel, holds elemental charge; the big ones eat people | 1 fish x 3 sizes | 16, 32, 12 px; mock in `game/assets/placeholder/fish/fish_fihi_*` |
| 2 | True Sanbi King (legendary) | 1 fish x 3 sizes | 16, 48, 12 px |
| 2 | Fish shadow swimming in the water | 1 animation | 16 x 8 |
| 2 | Rod upgrades | 3 more rods | layer |
| 2 | Bait and tackle icons | 15 or more (see white paper ch. 02); so far 12 rods (3 weights x 4 balls), 4 reels, 3 tackle, 4 camps (bedroll, patched tent, oiled canvas tent, Fost-lit pavilion; #279) and 4 nets (one per ball, a folded net with floats in the ball's colours; #349), in `game/data/gear.json`, plus the child and adult Egua for the market's Eguas stall (`tackle/egua_child_icon16.png`, `egua_adult_icon16.png`; World Lore: a heavy horse with a hippo's head, the adult with saddlebags) | 16 x 16, drawn over the piece's cells in the backpack: `tackle/<gear id>_icon16.png` (`rod_light_pearl_icon16.png`). Mocks in `game/assets/placeholder/tackle/`, all on one sheet in `docs/art/mock/gear.png` |
| 2 | Ways to travel and hearts (#282) | The little looping scenes on the travel reel, drawn in code for now (`scripts/ui/travel_scene.gd`, about 90 x 19): the Shared Wagon with passengers, the Private Wagon (fancier, with gold trim) and its two escorts, Sinoi walking with his rod, riding an Egua, the merchants' wagon with crates, and each as a boat on the water. Then the merchant heart, full and empty (7 x 6, `heart` and `heart_empty` in `scripts/ui/hud_icons.gd`). |
| 2 | UI kit: panel, buttons, bag slots, coins (Pearl, Amethyst, Aquamarine, Sapphire balls) | about 12 pieces | 9-slice, 16 x 16 |
| 2 | Loan shark (unnamed placeholder, not tied to any character: Deovandski, 2026-12-04, #268; four of them, one per economic region, #273): shady private lenders, each idle, flipping a pearl. Each wears his region's colour (#658: blue for Sanbi, red for Tolerideme, green for Freeish, yellow for Gandew): Sanbi: long grey hair, a blue coat (`loan_shark`); Tolerideme: bald with a moustache, a red coat (`loan_shark_2`); Freeish: short dark hair and an eye patch, a green waistcoat (`loan_shark_3`); Gandew: a wide-brimmed hat and a short beard, a yellow coat (`loan_shark_4`). None is anyone from the series | 1 animation (`idle`) each | 48 x 48 frames, feet at the bottom centre, facing left; shown at 2x on his screen. Mocks in `game/assets/placeholder/characters/loan_shark*` |
| 2 | Tailor (#658; drawn in Kianna's shape from the series' `Illustrations/Characters/Kianna.png`, but not Kianna: Deovandski, "Just the image of Kianna, but not actually her"): plump, a tall white bucket hat with a little emblem, puffed sleeves, a laced corset, a full skirt with a pale hem; she sits behind her table with a bolt of cloth and sews. One animation in five colourings, the dress, the hat's band and the cloth in her town's colour: black in Forway (`tailor_forway`), blue in the Sanbi region (`tailor_sanbi`), red in Tolerideme (`tailor_tolerideme`), yellow in Gandew (`tailor_gandew`), green in Freeish (`tailor_freeish`) | 1 animation (`sew`) each | 48 x 48 frames, shown at 2x at the top of the tailor shop. Mocks in `game/assets/placeholder/characters/tailor_*` |
| 2 | Fishmonger at his stall (#822; Deovandski: "a market stall with fishes and someone behind it calling the player in. It will be colored according to the kingdoms colors"): a striped awning on two posts, a counter with fish on ice and a blank price slate (no words in art), and the fishmonger behind it in a bandana and an apron; he cups a hand to his mouth and calls (sound lines), waving a fish over his head, then rests. One animation in five colourings: his bandana, shirt and the awning in the region's colour, Forway's awning in grey and black stripes | 1 animation (`call`, 8 frames) × 5 colourings | 72 x 52 frames, shown at 2x at the top of the town's Market menu. Mock in `game/assets/placeholder/characters/fishmonger_<forway, sanbi, tolerideme, gandew, freeish>` |
| 2 | Nari Gel shop's vendor (#1071; Deovandski: "introduce an animation cycle of a vendor with several Nari gels behind them"): two shelves of gels in every colour, in the World Lore's own vials (`Science - Nari Gels`: a flared glass with a thick cork, bits floating in the gel), a counter with a cloth over it, and the vendor behind it, grey hair in a bun, round glasses, an apron with gel stains: grinding blue Nari in a mortar, then holding the new vial up while it glows, smiling. The gels on the shelves bubble. One animation in five colourings: the coat, the ribbon and the cloth in the region's colour, grey for Forway. Nobody from the series; no words in the art | 1 animation (`mix`, 8 frames; frame 7, the vial up, is what Reduce flashing and motion shows) × 5 colourings | 72 x 52 frames, shown at 2x at the top of the shop. Mock in `game/assets/placeholder/characters/gel_vendor_<forway, sanbi, tolerideme, gandew, freeish>` |
| 2 | The goods stall's vendor and the restaurant's cook (approved by Deovandski, 2026-12-24): only the person and what they work with, standing on the frame's last row; the game draws the counter, the shelves and what's for sale. The vendor: a straw hat, a red beard, rolled sleeves and an apron, scooping salt out of a sack and letting it pour back. The cook: a tall white hat, a dark plait, a white jacket and a neckerchief, tossing a fish in a pan over a little iron stove. Each in five colourings: the apron and hat band, or the neckerchief and hat band, in the region's colour, grey for Forway. Nobody from the series; no words in the art | 1 animation each (`sell` and `cook`, 8 frames; frame 1 is what Reduce flashing and motion shows) × 5 colourings | 48 x 40 frames, shown at 2x behind the counter. Mocks in `game/assets/placeholder/characters/goods_vendor_<forway, sanbi, tolerideme, gandew, freeish>` and `cook_<...>` |
| 2 | Forway's scientist (#721; a Luny look-alike from the series, but not Luny: Deovandski, "Go with Luny lookalike"): long dark hair, Forway's black coat, at a table with her notes, holding a vial up to the light that glows green, then blue | 1 animation (`idle`, two frames) | 48 x 48 frames, shown at 2x at the top of her tab. Mock in `game/assets/placeholder/characters/scientist_0` and `_1` |
| 2 | Forway guard at the embassy desk (the series' `Legacy/Behind The Scenes/Illustrations/Guards/Forway Guards.png`: white hooded armour with a grille, black hair, black suit and gloves, gold trim, the Forway colour wheel on the shoulder, a bow on the back), behind a black desk, writing with a blue feather and now and then looking up at the player | 1 animation (`idle`: writing frames, then looking up) | 64 x 48 frames, facing the player; shown at 2x on the embassy screen. Mock in `game/assets/placeholder/characters/forway_guard` |
| 2 | White Roundie (#161; the series' `Legacy/Behind The Scenes/Illustrations/Beasts/White Roundies.png`): a big seal-like mammal, much bigger than a person: 4.6 metres for the male and 4.1 for the female, from the tail to the top of the head (vraki-atlas `models/creatures.json`); grey head and back, pale belly and tail flukes, a rusty-orange collar with long striped orange-and-black sensory tentacles around the neck, whiskers, a gentle smile; lying on the shore | 3 animations (`idle`: breathing, tentacles swaying; `eat`: head up, gulps a fish; `purr`: eyes shut, tentacles trembling) | 64 x 40 frames, facing left; shown at 2x on its screen. Mock in `game/assets/placeholder/characters/white_roundie` |
| 2 | Sinoi won't go there (#200): Sinoi, no rod, reacting to a place he never goes to; and Sinoi drawing his plea to a loan shark (#399) | 4 animations (`cold`: hugging himself, shivering, breath puffs, snow; `hot`: fanning his face, sweat running, heat rising; `scared`: leaning back with his hands up, eyes wide, his Steen dropping, a "!"; `scribble`: at a crate with a sheet of paper on it, tongue out, his pencil hand scratching across it, 4 frames) | 48 x 48 frames, the same feet as `sinoi`; shown at 1x in the map's pop-up. Mock in `game/assets/placeholder/characters/sinoi_react` |
| 2 | A Cruro bartering at Cruro (#206; the series' `Legacy/Behind The Scenes/Illustrations/Races/Cruros.png`): alligator-like humanoid, dark olive scales, cream belly and throat, spiky green crest, yellow eyes, long tail; behind a driftwood counter with his journal | 3 animations (`write`: his idle, scribbling, tail swaying, a blink; `grunt`: jaw open, the game draws "*grunt*"; `nod`: a trade done) | 64 x 64 frames, head turned left; shown at 2x. Mock in `game/assets/placeholder/characters/cruro` |
| 1 | Main menu backdrop (#208): the sun half set over the sea and a far island (since #702 the boat, Sinoi and his rod are layers of their own, row 1-L); the series' logo and the game's name go over the sky, the buttons over the sea | 1 animation (`sleep`: water shimmering; 4 frames, matching the layers' bobbing) | 240 x 440 at 1x, laid bottom-centred (horizon at y 252, waterline at y 306). On a wider screen (#526) the game carries the sky and sea on to the sides by mirroring the outer 32 px of each side, so keep those edges to sky, hills and plain water: anything there (the sun's reflection, a boat) repeats. Mock in `game/assets/placeholder/menu/menu_sunset` |
| 1-L | The home screen's layers (#702), on the backdrop's own 240 x 440 canvas, transparent around the drawing, laid over it with the same frames: `menu/menu_boat` (the rowboat's hull and its reflection; the game repaints its wood browns with the tailor's boat paint, so keep the wood warm brown), `menu/menu_sinoi` (Sinoi asleep in it, drawn under the hull, with the `zzz` slice at his mouth), `menu/menu_rod` (his rod propped at the stern with its line and float: one tag per rod, `<weight>_<ball>` as in `gear.json`, `light_pearl` to `heavy_sapphire`; heavier is thicker, the ball's colours on its wraps and butt, a gold tip on the legend rod) and `menu/menu_king` (the True Sanbi King's shadow far out at sea, right of the sun's path: its back rising, an eye catching the light, its grin, then sinking; tag `peek`, played once in a while), and the other things that pop up in the water now and then, listed in `game/data/menu_events.json` (tag `play`, played once): `menu/menu_winga` (a Winga crossing the sky with a letter), `menu_sanbi_leap` (a Sanbi leaping off the stern), `menu_dugoshi` (a Dugoshi surfacing by the island), `menu_fihi_spark` (a Fihi's shock under the water), `menu_kumurso_glow` (a faint green glow far out), `menu_bottle` (a bottle bobbing past) and `menu_burial_boat` (a small boat drifting out with an old Sanbi aboard) | `sleep` (4 frames) for the boat and Sinoi; 12 tags of 4 frames for the rod; `peek` (13 frames) for the King | 240 x 440 at 1x, like the backdrop; the waterline at y 306, the King's back at y 262. Mocks in `game/assets/placeholder/menu/` |
| 1a | The home screen's other skies (#632, sold at the tailors): the same scene as the sunset, the same frames and tag, only the sky and the sea changed: `menu/menu_dawn` (first light, a low pale sun), `menu/menu_rain` (grey, no sun, rain streaks moving), `menu/menu_snow` (pale grey, flakes drifting) | 1 animation each (`sleep`) | 240 x 440 at 1x, horizon at y 252, like the sunset. Mocks in `game/assets/placeholder/menu/` |
| 1b | Dev Mode's top (#622): the same sunset with no boat and no Sinoi, a wooden pier out from the left edge to x 150 (deck top at y 290, posts down into the sea); the game hangs Deo's hammock (drawn in code, from the Deovandski site) on two poles standing on the deck | 1 animation (`idle`: the water shimmering) | 240 x 440 at 1x, like the menu backdrop (horizon at y 252). Keep the deck at y 290 and the pier ending by x 150, or tell us the new numbers (`DevModeHeader`). Mock in `game/assets/placeholder/menu/dev_pier` |
| 2 | Market / shop screen with shopkeeper portrait | 1 screen + 1 portrait | 180 x 400, 64 x 64 |
| 3 | Winga messenger bird flying in with a notice | 1 animation + portrait | 32 x 32, 64 x 64 |
| 3 | World map (22 places, the routes between them) | 1 | 2400 x 1200 or larger, painted (#574) |
| 2 | Money icons: Pearl, Amethyst, Aquamarine, Sapphire balls | 4 balls x 2 sizes | 9 x 9 (next to numbers) and 16 x 16 (the money panel); the series' ball art, drawn small by `tools/ball_icons.py` for now. Final ones go in `game/assets/ui/ball_<name>_<px>.png` |
| 2 | Energy bars (10, on the left behind Sinoi in a trip) | full and used | 7 x 3 each, stacked; drawn by code for now |
| 2 | Intro webcomic: Sinoi asleep and snoring; waking and stretching; putting a Steen stick in his mouth (close-up); grabbing his rod at the open door | 4 panels, a short loop each (`sleep`, `wake`, `steen`, `rod` tags) | 176 x 96 (1 and 4), 86 x 90 (2 and 3); no words in the art (the game writes "Zzz", "*yawn*"…). Mocks in `game/assets/placeholder/intro/`, the page in `docs/art/mock/intro_page.png` |
| 2 | The sharks take Itanema (#152): a red Winga flying in with a blue Winga mail (black Forway seal) in its claws; the loan shark at Sinoi's door in Sanbi at night (door shut, then forced open); little Itanema (3: black hair with straight bangs, a blue nightdress, a fish toy) in bed as his shadow fills the doorway; the shark walking off with her under his arm, her arm reaching back | `winga_mail` (`fly`, 4 frames); 3 panels (`shut`/`open`, `grab`, `away`) | Winga 40 x 30, facing left; panels 176 x 96 (1), 86 x 90 (2 and 3); no words in the art (the game writes the letter, "Papa?", "PAPA!" and the warning). Mocks in `game/assets/placeholder/taken/`, the page in `docs/art/mock/taken_page.png` |
| 2 | The sharks' message (#276): Sinoi can't read, so the Winga mail holds a drawing, "basically a black and white of the guy stealing the daughter" (Deovandski): the shark carrying Itanema off from Sinoi's house, as a quick charcoal sketch on paper | 1 still, `taken/letter_drawing` | 140 x 104, ink on a transparent background (the game draws the paper under it); no words. Mock made from panel 3 by `tools/mock_art.py` (`letter_drawing()`) |
| 2 | Home in Sanbi (#729): little Itanema (3: black hair with straight bangs) sitting on the floor of their home, playing with a rag doll she holds up; and her toys from the toy stores (#839), a carved wooden fish painted like each place's fish, and a rag doll in each place's clothes | 2 frames, `home/itanema_play_0`/`_1`; 17 toys, `junk/junk_toy_<gift>` | Home 96 x 72; toys 16 x 16 (and the 32 x 32 copy). Mocks by `tools/mock_art.py` (`itanema_play()`, `toy_icon()`); the toys in `docs/art/mock/toys.png` |
| 2 | The tank at home (#951): what Sinoi keeps live fish in for Itanema, from small to big: a water barrel, a bigger barrel, a glass tank and a bigger glass tank; the water shows, and the game draws the fish (16 x 16) over it where `home.json` › `water` says | 4 still pictures, `home/tank_barrel`, `tank_big_barrel`, `tank_glass_tank`, `tank_big_glass_tank` | 96 x 48 each. Mocks by `tools/mock_art.py` (`home_tank()`), all four in `docs/art/mock/home_tanks.png` |
| 2 | The treasure shelf at home (#960): a plank on two brackets against the wall, beside the tank; the game stands up to 8 treasures on it (16 x 16 each, from x = 4, their feet on y = 18) | 1 still picture, `home/shelf` | 136 x 24. Mock by `tools/mock_art.py` (`home_shelf()`) |
| 2 | The intro quest line (#887): Zico Sanbi Half-Cruro, as in the series' `Legacy/Behind The Scenes/Illustrations/Characters/Zico Sanbi Half-Cruro.png` (Deovandski: "He is exactly from the same character in the story (I will change his age)"): a dark olive Cruro, a spiky green crest under a pointed olive cap, yellow eyes, a cream robe laced at the neck, a gold chain, a black belt, a tail, his brown notebook; his gift for Itanema, a wrapped toy; and little Itanema dreaming of a Finger Cake, tugging Sinoi's hand at home | Zico: 1 animation (`hi`: waving his notebook, grunting); the gift: `junk/junk_toy_zico_gift`; Itanema: 4 frames, `home/itanema_cake_0` to `_3` | Zico 64 x 64 frames (`characters/zico`); the gift 16 x 16 (and the 32 x 32 copy); Itanema 96 x 72, like Home. Mocks by `tools/mock_art.py` (`draw_zico()`, `itanema_cake()`), all in `docs/art/mock/intro_line.png` |
| 2 | The Half-Cruro guild in Sanbi: Kiko Sanbi Half-Cruro, who started it, as in the series' `Legacy/Behind The Scenes/Illustrations/Characters/Kiko Sanbi Half-Cruro.png`: dark grey-green scales, spiky green hair, golden eyes, a red robe with a dark flower pattern, a black collar and belt, white Vraki writing on his chest, a tail. He sits on a crate and writes furiously in his book, half behind Zico | 1 animation (`write`, 7 frames, loops) | 64 x 64 frames (`characters/kiko`). Mock by `tools/mock_art.py` (`draw_kiko()`), `docs/art/mock/kiko.png` |
| 2 | Winga mail with a loan shark (#399): Sinoi's plea, a rough pencil sketch *by Sinoi* (he can't write, and can't draw well either): himself crying, eyes squeezed shut, tears streaming, mouth open wailing, his hands clasped in front of him, begging; and the shark's answer, a charcoal fist with the thumb up (more time), or for no, the back of his fist with the middle finger up (#773), his cuff showing | `letter_plea`, `letter_yes`, `letter_no` | 140 x 104 each, ink on transparent (the game puts them on the paper); no words. The Winga and the envelope are the sharks' Winga mail's. Mocks in `game/assets/placeholder/taken/` |
| 2 | Bedtime (#171): Sinoi spits his Steen stick out (into his cup at home, a bucket or spittoon at an inn, the campfire outside), turns to the bed, sits up in it, lies back, pulls the blanket up and snores. One room per place: his house in Sanbi (the intro's bedroom), the Pearl inn (straw on a low frame, a fost stone lamp on a crate: Vraki has no candles, only fost stones and fat torches), the Amethyst inn (a plain room, tonight's hot meal on a table), the Aquamarine inn (a private room, lamp, rug), the Sapphire inn (a four-poster suite, drapes, a stand of fost stone lamps) and outside under the stars (a bedroll by a small fire). The bed sits in the same spot in every room so his poses line up | 6 sheets, `bedtime_<place>` (`home`, `pearl`, `amethyst`, `aquamarine`, `sapphire`, `rough`), each with `spit` (7 frames), `climb` (4) and `snore` (2, loops) tags, and a 1 x 1 `mouth` slice (where the game writes "*ptoo*" and the Zzz) | 176 x 96; no words in the art. Mocks in `game/assets/placeholder/bedtime/`, all six in `docs/art/mock/bedtime_page.png` |
| 3 | Title screen and logo | 1 | 180 x 400 |
| 3 | Achievement medals (#517): a round medal per achievement, 71 of them (`game/data/achievements.json`). The rim shows its points in the series' balls: 5 Pearl, 10 Amethyst, 15 Aquamarine, 25 Sapphire, 40 gold. The middle shows what it's for. No words in the art: Google Play and Game Center use one picture in every language. They cut it to a circle, so keep everything inside a circle 31 px across. The game greys it out until it's earned | 71 | 32 x 32, transparent corners; the stores get it at x16 (512) and x32 (1024), so draw pixel for pixel. Her files: `game/assets/illustrations/achievements/ach_<id>_32.png` (`ach_first_bite_32.png`); until then the game draws each from its other art (`scripts/achievements/medals.gd`), all on one sheet in `docs/art/mock/achievements.png` (earned and not) |
| 3 | App icon and store graphics | see below | |

**Sinoi's look** comes from the series (decided 2026-12-02): Sinoi Sanbi-East, an older man with grey, receding hair, always chewing Steen, in sleeveless blue fish-scale overalls with pockets and purple buttons, and black shoes. See his illustration in the [HusbandOutWorld repo](https://github.com/Deovandski/HusbandOutWorld) (`Legacy/Behind The Scenes/Illustrations/Characters/Sinoi Sanbi-East.png`) and the 48 x 48 mock in `game/assets/placeholder/characters/`.

## Animation requirements

Few frames, strong poses: most loops are 4 frames at 6 to 10 frames per second; the cast is the one animation worth extra frames.

| Animation | Frames | Speed | Loops? | Notes |
| --- | --- | --- | --- | --- |
| Sinoi idle | 4 | 6 fps | Yes | Breathing; rod on shoulder |
| Sinoi cast | 6 to 8 | 12 fps | No | Wind-up, whip, release; line and bobber leave in code |
| Sinoi waiting | 4 | 6 fps | Yes | Rod held out over the water |
| Sinoi hook (strike) | 3 | 12 fps | No | Quick jerk upward on the bite |
| Sinoi reeling | 4 | 10 fps | Yes | During the fight; rod bends |
| Sinoi strain | 4 | 10 fps | Yes | The fish pulling away: leaning back, rod bent hard |
| Sinoi shake | 4 | 12 fps | Yes | Shake mode: rattling the rod |
| Sinoi tug | 4 | 10 fps | Yes | Rhythm modes: tugs to the beat |
| Sinoi catch | 3 + hold | 10 fps | No | Holds the fish up, Stardew style; fish placed by code |
| Sinoi fail / line snap | 4 | 10 fps | No | Stumble back, disappointed |
| Bobber bob / dip | 4 / 3 | 6 / 12 fps | Yes / No | Dip plays on a bite |
| Splash | 5 to 6 | 12 fps | No | Cast landing and catch |
| Water tiles | 4 to 8 | 6 fps | Yes | Seamless in every frame |
| Fish shadow swimming | 4 | 8 fps | Yes | Dark silhouette under water |
| Fight-box fish marker | 2 to 4 | 8 fps | Yes | Wiggle; code moves it |
| Fight-box target hit / miss | 3 / 3 | 12 fps | No | Pop on success, fizzle on miss |
| Winga flying in | 4 | 10 fps | Yes | Wing flap; code moves it |

**Rules for every animation**

- One Aseprite file per character or object, one **tag** per animation, lowercase: `idle`, `cast`, `wait`, `hook`, `reel`, `strain`, `shake`, `tug`, `catch`, `fail`.
- **Slices** (1 x 1, with a key on each frame) mark points the game needs: `rod_tip` (where the fishing line starts) and `hold` (where a caught fish is held up in `catch`). Move them with the art; Aseprite's JSON export carries them.
- Same canvas size and the same anchor point (Sinoi's feet, bottom center) in every frame.
- Set frame timing in Aseprite (milliseconds per frame); the importer converts it.
- Keep the rod on its own layer, and anything else that may change with upgrades.

## Software and setup

| Tool | What it's for | Cost | Required? |
| --- | --- | --- | --- |
| Aseprite | Drawing, animating, palettes, tags, sprite sheet export | $19.99 | Yes |
| LibreSprite | Free fork of an older Aseprite, to try before buying | Free | Optional |
| Godot 4.7 | Seeing your art in the game and on a phone | Free | For previewing |
| [Aseprite Wizard](https://github.com/viniciusgerevini/godot-aseprite-wizard) (Godot plugin, MIT) | Imports `.aseprite` animations into Godot, one animation per tag | Free | Added to the project when art starts |
| GitHub Desktop | Getting the latest project and delivering your files | Free | Yes |
| Dedicated test phone in developer mode | Seeing the art at real size and brightness | Paid by the project | Yes |

Aseprite settings: **pixel-perfect** pencil, **onion skin** while animating, a 16 x 16 **grid** for tiles, and the project palette in **Indexed** color mode.

## Export and delivery

Deliver every asset twice: the `.aseprite` source and an exported PNG sprite sheet with its JSON data, at 1x, named in lowercase with underscores.

**File rules**

- **PNG, RGBA, 1x.** Never upscale before export: Godot does the scaling.
- **Sprite sheets:** File > Export Sprite Sheet, **by rows** (one row per tag), equal frame sizes, no trimming, plus **JSON (Array)** data with tag names and frame timings. No sheet wider or taller than **4096 pixels**: many phones and browsers draw a bigger one as solid black. When one row per tag would pass that (the long home screen events, 240 pixels a frame), let the export run on in rows of at most 17 frames; the game reads each frame's place from the JSON.
- **Tilesets:** one PNG on a strict 16 x 16 grid, no gaps. Water edges need corner and edge pieces; the exact set is agreed later.
- **Backgrounds:** one PNG per layer, all 320 x 400 and aligned, the phone's 180 in the middle (#521; the game also takes 180-wide layers, centred, so nothing breaks while a spot is half done). Every spot comes in **four seasons** (issue #154; the Vraki months: Asa spring, Paulin summer, Moacir fall, Adrian winter): summer is the plain set, and the others add the season to the name. A layer that doesn't change with the season can be left out: the game uses summer's. The mocks are recolours (blossom, autumn leaves, snow on every top edge); warm places like Endlessfog get no snow.
- **Transparency:** fully transparent or fully opaque pixels only.

**Naming:** `what_name_detail`, lowercase, underscores, no spaces.

- `sinoi.aseprite` → `sinoi.png` + `sinoi.json`
- `fish_sanbi_icon16.png`, `fish_sanbi_big32.png`, `fish_sanbi_marker12.png`
- `bg_sanbi_docks_sky.png`, `bg_sanbi_docks_water.png` (summer); `bg_sanbi_docks_winter_sky.png`, `bg_sanbi_docks_winter_water.png` (winter; also `_spring_` and `_fall_`)
- `tiles_water.png`, `ui_panel.png`, `fightbox_pad.png`, `fightbox_target24.png`

**Folders in the repository**

```
art/source/                 ← .aseprite working files (outside the Godot project)
game/assets/characters/     ← sinoi.png + .json, portraits
game/assets/fish/           ← icons, big art, markers
game/assets/fightbox/       ← pad, targets, paths, meters
game/assets/spots/sanbi/    ← background layers per spot
game/assets/tiles/          ← tilesets
game/assets/ui/             ← panels, buttons, icons, fonts
game/assets/fx/             ← splash, ripple, sparkle
game/assets/store/          ← app icon, store graphics
game/assets/placeholder/    ← mock art (tools/mock_art.py), same names and sizes; replaced by the final art before release
game/assets/illustrations/  ← your art (issue #433): the same path and name as its placeholder; the game uses it first. See docs/art/ILLUSTRATOR-WORKFLOW.md
```

**What Godot does on its side** (already set; listed so you know why art looks the way it does)

- Default texture filter **Nearest**, so pixels stay sharp ([GDQuest](https://www.gdquest.com/library/pixel_art_setup_godot4/)).
- **Integer** scaling (`canvas_items` stretch), so every art pixel becomes an exact block of screen pixels.
- **Lossless** compression, so colors stay exact.

If something looks blurry, doubled or off-color in the game, it's almost always a project setting, not your art: flag it rather than redrawing.

## Android launcher icon and Google Play store graphics

Draw each one small and scale it up by a whole number so pixels stay square.

| Asset | Final size | Draw at | Rules |
| --- | --- | --- | --- |
| Play Store icon | 512 x 512 | 128 x 128, export 4x | 32-bit PNG with alpha, max 1 MB ([Google](https://support.google.com/googleplay/android-developer/answer/1078870)) |
| Feature graphic | 1024 x 500 | 256 x 125, export 4x | JPEG or 24-bit PNG, no transparency |
| Phone screenshots | 1080 x 1920 | captured from the game | At least 2, up to 8; 9:16; no transparency |
| Launcher icon (main) | 192 x 192 | 48 x 48, export 4x | Older Android ([Godot docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)) |
| Adaptive icon foreground | 432 x 432 | 108 x 108, export 4x | Transparent; keep the important part inside the centered 264 px circle (66 px at 1x) |
| Adaptive icon background | 432 x 432 | 108 x 108, export 4x | Fully opaque |
| Themed (monochrome) icon | 432 x 432 | 108 x 108, export 4x | Optional, Android 13+ |

Upscale with **nearest neighbor** only.

## Learning path

1. **Aseprite basics (a few evenings):** canvas, pixel-perfect pencil, layers, palettes, Indexed mode, timeline, tags, onion skin, Export Sprite Sheet. Start with the [Aseprite docs](https://www.aseprite.org/docs/).
2. **Pixel art fundamentals:** clean lines, clusters instead of noise, avoiding pillow shading, readable silhouettes at 16 x 16, color ramps. Pedro Medeiros' [illustrated tutorials](https://saint11.org/blog/pixel-art-tutorials/) and the [Lospec tutorial library](https://lospec.com/pixel-art-tutorials).
3. **Study Stardew at true size:** how much a 16 x 32 character and a 16 x 16 fish say with few pixels. The [farmer sprite breakdown](https://stardewvalleywiki.com/Modding:Farmer_sprite) shows a character sheet layout.
4. **Low-frame animation:** key poses first, then in-betweens; anticipation before a cast, follow-through after; smears instead of motion blur. Drill: a 4-frame idle, then a 6-frame swing.
5. **Tiles and loops:** a water tile that repeats with no visible seams, animated so every frame still repeats (View > Tiled Mode).
6. **See it in the game:** open the project in Godot, drop a sprite into a test scene, run it on the test phone.

## Trial task

- [ ] **Fish icon:** a real tuna drawn as the "Magatum" at 16 x 16 and 32 x 32, in the chosen palette.
- [ ] **Placeholder fisher:** a simple 16 x 32 figure (not final Sinoi) on a 48 x 48 canvas with a 4-frame `idle` and a 6-frame `cast` tag.
- [ ] **Water tile:** 16 x 16, 4-frame loop, seamless in every frame.
- [ ] **Mini background:** a 320 x 400 dock scene in 3 layers (sky, water, dock), the phone's 180 in the middle.
- [ ] Deliver `.aseprite` + PNG + JSON with the naming above; the result is wired into a test scene and installed on the test phone.

## Open questions

- Sinoi's design: answered (the series' Sinoi Sanbi-East, from Sanbi's east side). Personality touches in [chapter 07](../white-paper/07-fishing-scene.md#sinoi).
- The palette: picked together before production art, or proposed by the illustrator?
- Credit, pay and art ownership (a short written agreement before production work).
- Using the Mitsukiven and Feiourm series art as style reference; are they open to being consulted?
- How much of the books' adult tone shows in the art?

## The title (issue #553)

The home screen's title, "Sinoi the Fisherman", isn't a placeholder: it's set in the series' own type, like the series' logo ("Sinoi" and "Fisherman" in Jazzier, a small "THE" in Brioso Pro), by `tools/title_art.py`, and sits above "from the series" and the series' logo. It isn't part of the art to replace; a new title would be Deo's call.

## The Journal's photos (issue #727)

Take a pic draws its pictures from the game's own art, so nothing new is needed for it: the fishing spots' backgrounds (in each season), Sinoi's sprite sheet (his `catch`, `idle`, `strain` and `shake` poses, held on their last frame) and the fish's 32 px pictures. When your versions arrive, the photos use them too. Two things to keep in mind:

- In the `catch` pose a small fish is held up over his head at the sheet's `hold` point, as on a trip. A fish over 60 cm stands on its tail beside him, so a fish picture that reads well turned upright helps.
- The scene is shown twice as big, cropped to a square around Sinoi, with the stats over the bottom quarter: his feet stand about two thirds of the way down.
