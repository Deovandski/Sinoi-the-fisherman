class_name HudIcons
extends RefCounted
## The small icons on the map's top bar (issue #186): the backpack, and
## Sinoi's level with its "a skill point is waiting" version. Drawn here at
## 9 x 9 from rows of letters, like the season and weather icons, until the
## illustrator's versions arrive.
##
##   button.icon = HudIcons.backpack()
##   button.icon = HudIcons.level(points > 0)
##
## The level icon was a proposal with two alternatives (STYLES): "hook" (a
## silver hook on a blue badge; gold with a spark when there are points),
## "star" (silver, then gold and sparkling) and "chevrons" (rank stripes,
## then gold with an arrow up). STYLE picks the one in use: Deo chose the
## chevrons.

const STYLE := "chevrons"   # Deo's pick, 2026-12-03: "Chevrons are perfect!"
const STYLES := ["hook", "star", "chevrons"]

const COLOURS := {
	"K": Color("3f2832"),   # strap, dark
	"B": Color("733e39"),   # pack outline
	"b": Color("b86f50"),   # pack body
	"T": Color("e4a672"),   # pack flap
	"Y": Color("fee761"),   # gold
	"O": Color("feae34"),   # deep gold
	"N": Color("124e89"),   # badge blue
	"n": Color("0099db"),   # badge edge
	"W": Color("eef6fa"),   # white
	"S": Color("c0cbdc"),   # silver
	"D": Color("3a4466"),   # dark blue-grey
	"G": Color("c0cbdc"),   # stone
	"g": Color("8b9bb4"),   # stone, shade
	"F": Color("0099db"),   # flag
	"P": Color("5a6988"),   # pole, fin
	"w": Color("2ce8f5"),   # water
	"r": Color("e43b44"),   # awning red
	"R": Color("be4a2f"),   # roof
	"Z": Color("181425"),   # outline / door
	"o": Color("f77622"),   # orange arch
	"e": Color("63c74d"),   # green arch
	"l": Color("265c42"),   # Steen stem, shade
	"p": Color("f6757a"),   # iridescent pink
	"c": Color("4b4c3f"),   # Cruro scales
	"C": Color("dcd7c3"),   # Cruro belly, teeth
	"y": Color("e8c04a"),   # Cruro eye
}

const ROWS := {
	# The journal (issue #401): a blue book with a gold fish on its cover.
	"journal": [
		".NNNNNNZ.",
		".NnnnnnZ.",
		".NnnnnnZ.",
		".NnYYnnZ.",
		".NYYYYnZ.",
		".NnYYnnZ.",
		".NnnnnnZ.",
		".NNNNNNZ.",
		"..WWWWWZ.",
	],
	# The camera (Take a pic, issue #727): a dark box, a silver lens, a gold flash.
	"camera": [
		".........",
		"..DD..YY.",
		".ZZZZZZZ.",
		".ZDDSDDZ.",
		".ZDSwSDZ.",
		".ZDSWSDZ.",
		".ZDDSDDZ.",
		".ZZZZZZZ.",
		".........",
	],
	"backpack": [
		"...KKK...",
		"..K...K..",
		".BBBBBBB.",
		".BTTTTTB.",
		".BBBYBBB.",
		".BbbbbbB.",
		".BbbbbbB.",
		".BbbbbbB.",
		".BBBBBBB.",
	],
	"hook": [
		"..nnnnn..",
		".nNNNSSn.",
		"nNNNNSNNn",
		"nNSNNSNNn",
		"nNSSNSNNn",
		"nNSNNSNNn",
		"nNNSSNNNn",
		".nNNNNNn.",
		"..nnnnn..",
	],
	# The Journal's fish map (issue #832): the hook's blue disc with a red "?",
	# for the fish still to find; 7 x 7, a quarter smaller than the hook
	# (Deovandski: "Reduce the (?) icon size by 25%").
	"hook_missing": [
		".nnnnn.",
		"nNrrrNn",
		"nNNNrNn",
		"nNNrNNn",
		"nNNNNNn",
		"nNNrNNn",
		".nnnnn.",
	],
	"hook_points": [
		"..OOOOWYW",
		".OYYYDDWY",
		"OYYYYDYYW",
		"OYDYYDYYO",
		"OYDDYDYYO",
		"OYDYYDYYO",
		"OYYDDYYYO",
		".OYYYYYO.",
		"..OOOOO..",
	],
	"star": [
		"....S....",
		"....S....",
		"...SSS...",
		"SSSSSSSSS",
		".SSSSSSS.",
		"..SSSSS..",
		"..SS.SS..",
		".SS...SS.",
		".S.....S.",
	],
	"star_points": [
		"W...Y...W",
		"....Y....",
		"...YOY...",
		"YYYYOYYYY",
		".YYOOOYY.",
		"..YYYYY..",
		"..YY.YY..",
		".YY...YY.",
		"WY.....YW",
	],
	"chevrons": [
		"....S....",
		"...S.S...",
		"..S...S..",
		".S..S..S.",
		"S..S.S..S",
		"..S...S..",
		".S..S..S.",
		"S..S.S..S",
		"..S...S..",
	],
	"chevrons_points": [
		"....W....",
		"...WWW...",
		"..W.W.W..",
		".Y..W..Y.",
		"Y..YWY..Y",
		"..Y.W.Y..",
		".Y..Y..Y.",
		"Y..Y.Y..Y",
		"..Y...Y..",
	],
}

## The places' buttons in the map's pop-up (issue #186): icons instead of
## names, 13 x 13. "energy" sits by the money in the top bar (9 x 9).
## The fishing pop-up's switches (issue #241): the time of day and the kind
## of water, 9 x 9, with a dark edge so they read on the gold thumb too.
const SWITCHES := {
	"day": [
		"....o....",
		".o.ZZZ.o.",
		"..ZoooZ..",
		".ZooYooZ.",
		"oZoYYYoZo",
		".ZooYooZ.",
		"..ZoooZ..",
		".o.ZZZ.o.",
		"....o....",
	],
	"night": [
		"...ZZZ...",
		"..ZWWZ...",
		".ZWWZ....",
		".ZWZ.....",
		".ZWZ.....",
		".ZWWZ....",
		"..ZWWZZZ.",
		"...ZZZ...",
		".........",
	],
	"shore": [
		".........",
		".........",
		"..w...w..",
		".wnw.wnw.",
		"wn.nwn.nw",
		"ZZZZZZZZZ",
		"TTTTTTTTT",
		"bTTbTTTbT",
		"ZZZZZZZZZ",
	],
	"ocean": [
		"..w...w..",
		".wnw.wnw.",
		"wnNnwnNnw",
		"NNNNNNNNN",
		".........",
		"..w...w..",
		".wnw.wnw.",
		"wnNnwnNnw",
		"NNNNNNNNN",
	],
	"lake": [
		".........",
		".e.....e.",
		"eZZZZZZZe",
		"ZwwwnwwwZ",
		"ZwnnNnnwZ",
		"ZwwwnwwwZ",
		".ZZZZZZZ.",
		".........",
		".........",
	],
	"river": [
		"ZnnZ.....",
		".ZnnZ....",
		"..ZnwZ...",
		"...ZnnZ..",
		"...ZnwZ..",
		"..ZnnZ...",
		".ZnwZ....",
		"ZnnZ.....",
		".........",
	],
}

const PLACES := {
	# The Safe Fishing Prayer (#752): a dock drum over the sea.
	"prayer": [
		".............",
		"...ZZZZZZZ...",
		"..ZTTTTTTTZ..",
		"..ZZTTTTTZZ..",
		"..ZbZZZZZbZ..",
		"..ZbbYbYbbZ..",
		"..ZbYbbbYbZ..",
		"..ZbbYbYbbZ..",
		"...ZbbbbbZ...",
		"....ZZZZZ....",
		".............",
		".ww..ww..ww..",
		"w..ww..ww..ww",
	],
	# Forway's lighthouse (#758): a white tower, a red band, the Fost Stone
	# glowing over the water.
	"lighthouse": [
		"..Y.......Y..",
		"...Y..w..Y...",
		".....ZZZ.....",
		"....ZwwwZ....",
		".....ZZZ.....",
		".....ZWZ.....",
		".....ZrZ.....",
		".....ZWZ.....",
		"....ZWWWZ....",
		"....ZrrrZ....",
		"...ZZZZZZZ...",
		".ww..ww..ww..",
		"w..ww..ww..ww",
	],
	# A festival (#765): bunting on a string between two poles.
	"festival": [
		".............",
		"P...........P",
		"PZZ.......ZZP",
		"P.rZZ...ZZY.P",
		"P.r.YZZZe.Y.P",
		"P.r.Y.r.e...P",
		"P...Y.r.e...P",
		"P.....r.....P",
		"P...........P",
		"P...........P",
		"P...........P",
		"P...........P",
		"GGGGGGGGGGGGG",
	],
	# The fish ball stall (#763): a stick of fried balls over a counter.
	"fish_balls": [
		".............",
		"......T......",
		".....ZOZ.....",
		"....ZOYOZ....",
		".....ZOZ.....",
		"....ZOYOZ....",
		".....ZOZ.....",
		"....ZOYOZ....",
		".....ZTZ.....",
		"......T......",
		"rrrrrrrrrrrrr",
		"ZbbbbbbbbbbbZ",
		"ZZZZZZZZZZZZZ",
	],
	# Forway's scientist (issue #721): a flask of green with a bubble.
	"science": [
		"....ZZZZZ....",
		"....ZWWWZ....",
		".....ZWZ.....",
		".....ZWZ.....",
		"....ZWWWZ....",
		"...ZWeeeWZ...",
		"..ZWeeWeeWZ..",
		".ZWeeeeeeeWZ.",
		".ZeeeWeeeeeZ.",
		"ZeeeeeeeWeeeZ",
		"ZeeeeeeeeeeeZ",
		".ZeeeeeeeeeZ.",
		"..ZZZZZZZZZ..",
	],
	# A restaurant (issue #712): a steaming bowl with chopsticks.
	"eat": [
		"..S..S.....Z.",
		"...S..S...ZZ.",
		"..S..S...ZZ..",
		"...S..S.ZZ...",
		".......ZZ....",
		"ZZZZZZZZZZZZZ",
		"ZTTTTTTTTTTTZ",
		"ZbTTTTTTTTTbZ",
		".ZbbbbbbbbbZ.",
		"..ZbbbbbbbZ..",
		"...ZZZZZZZ...",
		"....ZBBBZ....",
		"....ZZZZZ....",
	],
	# Crafting (issue #351): a coil of braided rope and a knife on a bench.
	"craft": [
		"...........Z.",
		"..........ZSZ",
		".........ZSZ.",
		"..ZZZ...ZSZ..",
		".ZTbTZ.ZSZ...",
		"ZbTZTbZSZ....",
		"ZTZ.ZTZZ.....",
		"ZbTZTbKZ.....",
		".ZTbTZ.......",
		"..ZZZ........",
		"ZZZZZZZZZZZZZ",
		"ZbbbbbbbbbbbZ",
		"ZBZ.......ZBZ",
	],
	# The Forway embassy, after the series' art (Deo, 2026-12-03): a dark
	# brick keep with battlements, iridescent oval windows and a dome, framed
	# by tall orange, green and blue arches.
	"embassy": [
		".....pwp.....",
		"..eee.D......",
		"ooe.DDDDD.FFF",
		"o.eDZDZDZD..F",
		"o.eDDDDDDD..F",
		"o.eDpDDwDDp.F",
		"o.eDwDDpDDw.F",
		"o.eDpDDwDDp.F",
		"o.eDDDZZDDD.F",
		"o.eDDDZZDDD.F",
		"ggggggggggggg",
		"g.g.g.g.g.g.g",
		"ggggggggggggg",
	],
	# The tailor shop (issue #581): three swatches, one per button style it
	# deals in: a driftwood plank, a sea glass key and a rope frame.
	"styles": [
		".............",
		".BBBBBBBBBBB.",
		".BbbTbbbbTbB.",
		".BBBBBBBBBBB.",
		".............",
		".NNNNNNNNNNN.",
		".NnnnnnnnnnN.",
		".NNNNNNNNNNN.",
		".............",
		".OTOTOTOTOTO.",
		".TNNNNNNNNNT.",
		".OTOTOTOTOTO.",
		".............",
	],
	# The embassy's four tiles (issue #495): a contract signed in blood (the
	# loan), a strongbox under gold balls (storing balls), a notice with a Hash
	# fish pinned up (the bounties) and an old boot by the water (junk).
	"embassy_loan": [
		".............",
		"..TTTTTTTTT..",
		".TBTTTTTTTBT.",
		"..TTTTTTTTT..",
		"..TBBBBBBTT..",
		"..TTTTTTTTT..",
		"..TBBBBBTTT..",
		"..TTTTTTTTT..",
		"..TBBBTTTrT..",
		"..TTTTTTrrr..",
		".TBTTTTTrrrT.",
		"..TTTTTTTrT..",
		".............",
	],
	"embassy_store": [
		".............",
		"....YY.YY....",
		"...YOOYYOOY..",
		"....YY.YY....",
		".ZZZZZZZZZZZ.",
		".ZSSSSSSSSSZ.",
		".ZSgggggggSZ.",
		".ZZZZZYZZZZZ.",
		".ZSSSSOSSSSZ.",
		".ZSgggggggSZ.",
		".ZSSSSSSSSSZ.",
		".ZZZZZZZZZZZ.",
		".............",
	],
	"embassy_bounties": [
		"......r......",
		".WWWWWrWWWWW.",
		".WSSSSSSSSSW.",
		".WSZZZSSSZSW.",
		".WZeeeZZZeSW.",
		".ZeZeeeeeZSW.",
		".WZCeCeeeZSW.",
		".WSZZZeZZeSW.",
		".WSSSSZZSZSW.",
		".WSSSSSSSSSW.",
		".WSDDDDDDDSW.",
		".WWWWWWWWWWW.",
		".............",
	],
	"embassy_junk": [
		".............",
		"....BBBBB....",
		"....BbbbB....",
		"....BbbbB....",
		"....BbbbB....",
		"....BbbbB....",
		"....BbbbBB...",
		"...BbbbbbbBB.",
		"..BbbbbbbbbbB",
		"..BbbbbbbbbbB",
		"..BBBBBBBBBBB",
		"..ZZ.ZZ.ZZ.ZZ",
		"wwwwwwwwwwwww",
	],
	# Barter with a Cruro (issue #206): his head, crest and teeth, over a
	# two-way arrow: something for something.
	"barter": [
		".......e.e.e.",
		"......eeeeee.",
		".....cccccc..",
		".....ccycccc.",
		"ccccccccccccc",
		"cCcCcCcccccc.",
		"CCCCCCCccccc.",
		".......cccc..",
		".......cccc..",
		".............",
		"..W.......W..",
		".WWWWWWWWWWW.",
		"..W.......W..",
	],
	"shark": [
		"..........YY.",
		".....P...YOOY",
		"....PP...YOOY",
		"...PPP....YY.",
		"...PPPP......",
		"..PPPPP......",
		"..PPPPPP.....",
		".PPPPPPPP....",
		".PPPPPPPPP...",
		"wwwwwwwwwwwww",
		"NwNNNwNNNwNNN",
		"NNNNNNNNNNNNN",
		".............",
	],
	"market": [
		"rWrWrWrWrWrWr",
		"rWrWrWrWrWrWr",
		".rWrWrWrWrWr.",
		".B.........B.",
		".B.........B.",
		".B.SS..SS..B.",
		".BSSSSSSSS.B.",
		".BBBBBBBBBBB.",
		".BbbbbbbbbbB.",
		".BbbbbbbbbbB.",
		".BbbbbbbbbbB.",
		".BBBBBBBBBBB.",
		".............",
	],
	# The Fishmonger (#787; Deovandski: the market's fish section becomes the
	# Fishmonger, "propose a new icon for it"): a cleaver over a fish.
	"fishmonger": [
		"........SSSS.",
		"........SWWS.",
		".......SWWS..",
		"......SWWS...",
		".....BSSS....",
		"....BB.......",
		"...BB........",
		".............",
		"..nnnnnn...n.",
		".nZNNNNNNnnn.",
		".nNNwwwwNNNn.",
		"..nnnnnn...n.",
		".............",
	],
	"inn": [
		"........YY...",
		".......Y.....",
		".......Y.....",
		"........YY...",
		".............",
		"B............",
		"B.WW.........",
		"BWWWWNNNNNNN.",
		"BNNNNNNNNNNNB",
		"BBBBBBBBBBBBB",
		"B...........B",
		"B...........B",
		".............",
	],
	# Where Sinoi sleeps on the road (issue #316): the night's choices as icons,
	# like the place buttons. The campfire (also the merchants'), sleeping rough
	# under the stars, his bedroll, a tent (or the pavilion), a wagon's bunk and
	# a boat's deck.
	"campfire": [
		".............",
		"......o......",
		"......oo.....",
		".....oYo.....",
		"....ooYoo.o..",
		"...oYYYYoo...",
		"...oYYWYYo...",
		"...ooYWYoo...",
		"....ooooo....",
		"..bB.....Bb..",
		"...bBBbBBb...",
		"..BBb...bBB..",
		".............",
	],
	"rough": [
		"..Y......WW..",
		".YYY....W....",
		"..Y.....W....",
		".........WW..",
		"......W......",
		".............",
		".............",
		".............",
		"..WW.........",
		".WWWDDDDDDD..",
		".WWDDDDDDDDD.",
		"eeeeeeeeeeeee",
		"e.e.e.e.e.e.e",
	],
	"bedroll": [
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"..WW.........",
		".WWWTTTTTTTT.",
		".WWTTTTTTTTTT",
		".bbbbbbbbbbbb",
		"ggggggggggggg",
		"g.g.g.g.g.g.g",
	],
	"tent": [
		"......Z......",
		"......T......",
		".....TTT.....",
		"....TTbTT....",
		"...TTTbTTT...",
		"..TTTTbTTTT..",
		"..TTTZZZTTT..",
		".TTTZZZZZTTT.",
		".TTZZZZZZZTT.",
		"TTTZZZZZZZTTT",
		"ggggggggggggg",
		"g.g.g.g.g.g.g",
		".............",
	],
	"wagon": [
		".............",
		"...WWWWWWW...",
		"..WSWWWWWSW..",
		".WSWWWWWWWSW.",
		".WWWWWWWWWWW.",
		".bbbbbbbbbbb.",
		".bTTTTTTTTTb.",
		".bbbbbbbbbbb.",
		"..ZZZ...ZZZ..",
		".ZZDZZ.ZZDZZ.",
		"..ZZZ...ZZZ..",
		".............",
		".............",
	],
	"deck": [
		"......F......",
		"......FF.....",
		"......FFF....",
		"......FFFF...",
		"......P......",
		"..WWW.P......",
		".WWWW.P......",
		"WWWWW.P......",
		"......P......",
		"bbbbbbbbbbbbb",
		".bbbbbbbbbbb.",
		"wwbbbbbbbbbww",
		"wwwwwwwwwwwww",
	],
	"home": [
		"......R......",
		".....RRR.....",
		"....RRRRR....",
		"...RRRRRRR...",
		"..RRRRRRRRR..",
		".RRRRRRRRRRR.",
		"..bbbbbbbbb..",
		"..bYYbbbbbb..",
		"..bYYbbZZbb..",
		"..bbbbbZZbb..",
		"..bbbbbZZbb..",
		"..bbbbbZZbb..",
		".............",
	],
	"energy": [
		"....YY...",
		"...YY....",
		"..YY.....",
		".YYYYY...",
		"...YY....",
		"..YY.....",
		".YY......",
		"YY.......",
		".........",
	],
	# Share (issue #198): three dots joined, the usual share mark.
	"share": [
		".......WW",
		"......WWW",
		".....W...",
		"WW..W....",
		"WWWW.....",
		"WW..W....",
		".....W...",
		"......WWW",
		".......WW",
	],
	# A new version is ready (issue #226): a gold arrow down into a tray, on
	# the main menu's small update button by the version.
	"update": [
		"....Y....",
		"....Y....",
		"....Y....",
		"..YYYYY..",
		"...YYY...",
		"W...Y...W",
		"W.......W",
		"W.......W",
		"WWWWWWWWW",
	],
	# A controller (issue #528): "Better on" it, and the Controls rows.
	"gamepad": [
		"...........",
		".SSS...SSS.",
		"SSSSSSSSSSS",
		"SSWSSSSSYSS",
		"SWWWSSSYSYS",
		"SSWSSSSSYSS",
		"SSSSSSSSSSS",
		"SSS.....SSS",
		"SS.......SS",
	],
	# Settings' groups (#608): a speaker, a globe, a gauge, a person, a power
	# button and a bug, beside each button.
	"sound": [
		"...........",
		"....S...W..",
		"...SS..W.W.",
		"SSSSS.W..W.",
		"SSSSS.W..W.",
		"SSSSS.W..W.",
		"...SS..W.W.",
		"....S...W..",
		"...........",
	],
	"globe": [
		"...NNNNN...",
		"..NweeNwN..",
		".NweeeNwwN.",
		".NwweNNwwN.",
		".NNNNNNNNN.",
		".NwwwNeewN.",
		".NwwwNeewN.",
		"..NwwNwwN..",
		"...NNNNN...",
	],
	"gauge": [
		"...........",
		"...DDDDD...",
		"..DeeYYrD..",
		".DeW..WYrD.",
		".De..W..rD.",
		".D...WW..D.",
		".DDDDDDDDD.",
		"...........",
		"...........",
	],
	"person": [
		"....WWW....",
		"....WWW....",
		"...........",
		".WWWWWWWWW.",
		"....WWW....",
		"....WWW....",
		"...WW.WW...",
		"..WW...WW..",
		"...........",
	],
	# Settings › Save (issue #648): a saved page, folded at its corner, with a
	# down arrow into it.
	"save": [
		"..SSSSSS...",
		"..SWWWWSS..",
		"..SWWNWWSS.",
		"..SWWNWWWS.",
		"..SWNNNWWS.",
		"..SWWNWWWS.",
		"..SWWWWWWS.",
		"..SSSSSSSS.",
		"...........",
	],
	"power": [
		".....W.....",
		"..W..W..W..",
		".W...W...W.",
		"W....W....W",
		"W.........W",
		"W.........W",
		".W.......W.",
		"..WWWWWWW..",
		"...........",
	],
	"bug": [
		"..g.....g..",
		"...g...g...",
		"....OOO....",
		"g.OOZOZOO.g",
		".gOOOZOOOg.",
		"..OOOZOOO..",
		"g.OOOZOOO.g",
		"...OOOOO...",
		"...........",
	],
	# A keyboard (issue #528): the Controls rows' keys.
	"keyboard": [
		"...........",
		"DDDDDDDDDDD",
		"DSWSWSWSWSD",
		"DSSSSSSSSSD",
		"DWSWSWSWSWD",
		"DSSSSSSSSSD",
		"DSSWWWWWSSD",
		"DDDDDDDDDDD",
		"...........",
	],
	# Achievements (issue #208): a gold cup on the main menu's top left.
	"trophy": [
		"YYYYYYYYY",
		"OYYYYYYYO",
		"O.YYYYY.O",
		".OYYYYYO.",
		"...YYY...",
		"....Y....",
		"...OYO...",
		"..OOOOO..",
		"..KKKKK..",
	],
	# The market's chips and tabs (issue #245).
	"weight": [
		"...ZZZ...",
		"..Z...Z..",
		".ZZZZZZZ.",
		".ZGGGGgZ.",
		"ZGGGGGGgZ",
		"ZGGGGGGgZ",
		"ZGGGGGGgZ",
		"ZgggggggZ",
		".ZZZZZZZ.",
	],
	"ease": [
		"...ZZZ...",
		"...ZeZ...",
		"...ZeZ...",
		"...ZeZ...",
		"ZZZZeZZZZ",
		".ZeeeeeZ.",
		"..ZeeeZ..",
		"...ZeZ...",
		"....Z....",
	],
	"head_start": [
		"..ZZZZZ..",
		".ZSSSSSZ.",
		"ZSSgggSSZ",
		"ZSgZZZgSZ",
		"ZSgZWZgSZ",
		"ZSgZZZgSZ",
		"ZSSgggSSZ",
		".ZSSSSSZZ",
		"..ZZZZZZo",
	],
	"quality": [
		"....Y....",
		"....Y....",
		"...YOY...",
		"YYYYOYYYY",
		".YYOOOYY.",
		"..YYOYY..",
		"..YY.YY..",
		".YY...YY.",
		".Y.....Y.",
	],
	"rarity": [
		"....Y....",
		"...YOY...",
		"..YOWOY..",
		"YOOWWWOOY",
		"..YOWOY..",
		"...YOY...",
		"....Y....",
		".p.....p.",
		"ppp...ppp",
	],
	# A Hash fish (issue #254): green, lopsided, with teeth, for the Fish
	# sense chip that tells how often they bite at a place.
	"hash": [
		".........",
		"...ZZZ..Z",
		"..ZeeeZZe",
		".ZeZeeeeZ",
		"ZeeeeeeeZ",
		".ZCeCeeeZ",
		"..ZZZeZZe",
		".....ZZ.Z",
		".........",
	],
	"trinket": [
		"....Z....",
		"...ZpZ...",
		"..ZpWpZ..",
		".ZpWpppZ.",
		"ZpWpppppZ",
		".ZpppppZ.",
		"..ZpppZ..",
		"...ZpZ...",
		"....Z....",
	],
	# A merchant heart, full and empty (issue #282), 7 x 6.
	"heart": [
		".ZZ.ZZ.",
		"ZppZppZ",
		"ZpWpppZ",
		".ZpppZ.",
		"..ZpZ..",
		"...Z...",
	],
	"heart_empty": [
		".ZZ.ZZ.",
		"ZDDZDDZ",
		"ZDDDDDZ",
		".ZDDDZ.",
		"..ZDZ..",
		"...Z...",
	],
	# Notice chips (issue #305): the rows' group icons and the chips' own.
	# The place (a pin), Sinoi (his face), the senses (an eye).
	# A quest (issue #723): a rolled-up scroll.
	"quest": [
		".ZZZZZZZ.",
		"ZTCCCCCTZ",
		".ZCZZZCZ.",
		".ZCCCCCZ.",
		".ZCZZCCZ.",
		".ZCCCCCZ.",
		".ZCZZZCZ.",
		"ZTCCCCCTZ",
		".ZZZZZZZ.",
	],
	# What the inn's buff gives, on its card (issue #836): XP (a star), fish
	# sense (an eye), market prices (a coin).
	"fx_xp": [
		"..Y..",
		".YYY.",
		"YYYYY",
		".YYY.",
		".Y.Y.",
	],
	"fx_sense": [
		".SSS.",
		"SNnNS",
		".SSS.",
	],
	"fx_market": [
		".OOO.",
		"OYYYO",
		"OYOYO",
		"OYYYO",
		".OOO.",
	],
	# Sleepy (issue #814): z's.
	"zzz": [
		"....SSSS.",
		".......S.",
		"......S..",
		".SSS.SSSS",
		"...S.....",
		"..S......",
		".SSS.....",
		".........",
		".........",
	],
	"pin": [
		"..ZZZZZ..",
		".ZrrrrrZ.",
		".ZrrWrrZ.",
		".ZrWWWrZ.",
		".ZrrWrrZ.",
		"..ZrrrZ..",
		"...ZrZ...",
		"....Z....",
		".........",
	],
	# Track a quest (issue #830): a push pin, gold when tracked, grey when not.
	"pushpin": [
		"..ZZZZZ..",
		"..ZYYWZ..",
		"..ZOYYZ..",
		"...ZOZ...",
		"...ZOZ...",
		".ZOOYOOZ.",
		".ZZZZZZZ.",
		"....S....",
		"....S....",
	],
	"pushpin_off": [
		"..ZZZZZ..",
		"..ZSSWZ..",
		"..ZgSSZ..",
		"...ZgZ...",
		"...ZgZ...",
		".ZggSggZ.",
		".ZZZZZZZ.",
		"....g....",
		"....g....",
	],
	"face": [
		"..SSSSS..",
		".SSSSSSS.",
		".STTTTTS.",
		".TZTTTZT.",
		".TTTTTTT.",
		".TTZZZTT.",
		"..TTTTT..",
		"...NNN...",
		".NNNNNNN.",
	],
	"eye": [
		".........",
		"..ZZZZZ..",
		".ZWWWWWZ.",
		"ZWWNNNWWZ",
		"ZWWNZNWWZ",
		"ZWWNNNWWZ",
		".ZWWWWWZ.",
		"..ZZZZZ..",
		".........",
	],
	# Danger sense: a warning sign.
	"danger": [
		"....O....",
		"...OOO...",
		"...OZO...",
		"..OOZOO..",
		"..OOZOO..",
		".OOOOOOO.",
		".OOOZOOO.",
		"OOOOOOOOO",
		".........",
	],
	# A White Roundie: round, white, two dark eyes.
	"roundie": [
		".........",
		"...WWW...",
		"..WWWWW..",
		".WZWWWZW.",
		".WWWgWWW.",
		"WWWWWWWWW",
		"WWWWWWWWW",
		".gWWWWWg.",
		"..gg.gg..",
	],
	# The White Roundie festival: the calendar's gold pennant.
	"pennant": [
		".Z.......",
		".ZYYYY...",
		".ZYYYYYY.",
		".ZYYYY...",
		".Z.......",
		".Z.......",
		".Z.......",
		".Z.......",
		"ZZZ......",
	],
	# A road circle, for the trip's circles.
	"circle": [
		".........",
		"..ZZZZZ..",
		".ZWWWWWZ.",
		"ZWWWWWWWZ",
		"ZWWWWWWWZ",
		"ZWWWWWWWZ",
		".ZWWWWWZ.",
		"..ZZZZZ..",
		".........",
	],
	# The road's row: the map's chevrons.
	"road": [
		".........",
		".........",
		"W..W..W..",
		".W..W..W.",
		"..W..W..W",
		".W..W..W.",
		"W..W..W..",
		".........",
		".........",
	],
	# An inn's buff, until he sleeps again: a steaming bowl.
	"buff": [
		"..S.S.S..",
		".S.S.S...",
		"..S.S.S..",
		".........",
		"ZZZZZZZZZ",
		"ZbbbbbbbZ",
		".ZbbbbbZ.",
		"..ZZZZZ..",
		".........",
	],
	# The backpack's Pocket (issue #510): two gold arrows going round, for
	# "used by himself".
	"auto": [
		"..YYYY...",
		".Y....Y..",
		"Y......YY",
		"Y.....YYY",
		".........",
		"YYY.....Y",
		"YY......Y",
		"..Y....Y.",
		"...YYYY..",
	],
	# Cut Bait and Rakuja Gel in the Pocket (issue #510): strips of fish by a
	# hook, and a jar of green gel.
	"cut_bait": [
		".......S.",
		"WWWWp..S.",
		".......S.",
		".WWWWp.S.",
		".......S.",
		"..WWWWpS.",
		"....S..S.",
		".....SS..",
		".........",
	],
	"rakuja_gel": [
		".........",
		".bbbbbbb.",
		".SSSSSSS.",
		".SeeeeeS.",
		".SeYeeeS.",
		".SeeeeeS.",
		".SeeeeeS.",
		".SSSSSSS.",
		".........",
	],
	# The Night-Sight Gel (issue #755): a vial of grey-green gel with a
	# Zanfuku eye's gold glint; and the Nari Gel shop's tile, a row of vials.
	"night_sight_gel": [
		"...bbb...",
		"...SSS...",
		"..SDDDS..",
		"..SDgDS..",
		"..SDYDS..",
		"..SDDDS..",
		"..SDDDS..",
		"...SSS...",
		".........",
	],
	# The Lure Glow Gel (issue #966): a vial of Hotasol glow, gold, with a
	# spark of light at its heart.
	"lure_glow_gel": [
		"...bbb...",
		"...SSS...",
		"..SOOOS..",
		"..SOWOS..",
		"..SYYYS..",
		"..SOYOS..",
		"..SOOOS..",
		"...SSS...",
		".........",
	],
	"gel_shop": [
		".........",
		"b...b...b",
		"S...S...S",
		"eS.SYS.Sg",
		"eS.SYS.Sg",
		"eS.SYS.Sg",
		"SS.SSS.SS",
		"ZZZZZZZZZ",
		".........",
	],
	# Sinoi's Steen (issue #435): a bundle of green stems tied with string.
	"steen": [
		"......ee.",
		".....eel.",
		"..e.eel..",
		"..eeel.e.",
		"...SSSel.",
		"..eeSel..",
		".eel.l...",
		"eel......",
		"el.......",
	],
	# The journal's tiles (issue #445): a ruler for the biggest catch, and a
	# calendar for the day it was first caught.
	"ruler": [
		".........",
		".........",
		"ZZZZZZZZZ",
		"ZWWWWWWWZ",
		"ZWZWZWZWZ",
		"ZWZ.Z.ZWZ",
		"ZZZZZZZZZ",
		".........",
		".........",
	],
	# The Deep (issue #432): the sea's surface, and an arrow down into the dark.
	"deep": [
		"wnwnwnwnw",
		"NNNNNNNNN",
		"NNNNWNNNN",
		"NNNNWNNNN",
		"DDNNWNNDD",
		"DDWWWWWDD",
		"ZDDWWWDDZ",
		"ZZDDWDDZZ",
		"ZZZZZZZZZ",
	],
	# Dev Mode's switch (issue #731): a padlock, shut and open.
	"lock": [
		"...ZZZ...",
		"..ZS.SZ..",
		"..Z...Z..",
		".ZZZZZZZ.",
		".ZOOOOOZ.",
		".ZOOZOOZ.",
		".ZOOZOOZ.",
		".ZOOOOOZ.",
		".ZZZZZZZ.",
	],
	"unlock": [
		"...ZZZ...",
		"..ZS.SZ..",
		"..Z...Z..",
		"......Z..",
		".ZZZZZZZ.",
		".ZeeeeeZ.",
		".ZeeZeeZ.",
		".ZeeeeeZ.",
		".ZZZZZZZ.",
	],
	"calendar": [
		"..Z...Z..",
		"ZZZZZZZZZ",
		"ZrrrrrrrZ",
		"ZZZZZZZZZ",
		"ZWWWWWWWZ",
		"ZWZWWZWWZ",
		"ZWWWWWWWZ",
		"ZWZWWZWWZ",
		"ZZZZZZZZZ",
	],
	# The notice on the market's button when it buys Hash fish.
	"notice": [
		".OOO.",
		"OOZOO",
		"OOZOO",
		"OOOOO",
		".OZO.",
	],
}

static var _cache := {}


static func journal() -> Texture2D:
	return icon("journal")


static func backpack() -> Texture2D:
	return icon("backpack")


## Sinoi's level icon; the gold version when a skill point is waiting.
static func level(has_points: bool, style := STYLE) -> Texture2D:
	return icon(style + ("_points" if has_points else ""))


static func icon(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var rows: Array = ROWS.get(name, PLACES.get(name, SWITCHES.get(name, [])))
	var w: int = (rows[0] as String).length() if not rows.is_empty() else 9
	var img := Image.create(w, maxi(rows.size(), 1), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if COLOURS.has(row[x]):
				img.set_pixel(x, y, COLOURS[row[x]])
	var tex := ImageTexture.create_from_image(img)
	_cache[name] = tex
	return tex
