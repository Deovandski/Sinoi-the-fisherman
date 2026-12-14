# Engagement mechanics review (December 13, 2026)

Research by Deovandski and Claude. Claude looked at what keeps players coming back to games like Sinoi (cozy, fishing and life sims, and roguelites), and Deo answered each idea on December 13, 2026. This note records the ideas, his decisions in his own words where the issues carry them, and what was turned down and why, so it isn't proposed again ([#732](https://github.com/Deovandski/Sinoi-the-fisherman/issues/732)).

The game's own pillar stays first: **active play only**. No idle progress, no energy refilling with real time, nothing bought with money ([chapter 02](../02-design-direction.md)).

## Approved, each with its issue

| Idea from the research | What Deo decided | Issue |
| --- | --- | --- |
| An end-of-day ledger: when Sinoi sleeps, the day's catches, pearls, records and XP, and up to three pointers to tomorrow | "Number one. Approved." Plus a **Quests list** in the Journal (bottom right), where the game adds quests and the player pins them, builds their own (toward an achievement, or a free goal) or ignores them. "The idea of the game here is to not got rail the user towards something. It should let them explore." Later: the stranger who borrows money is a quest, and whether he pays is told on the quest | [#723](https://github.com/Deovandski/Sinoi-the-fisherman/issues/723) |
| A first-week list of goals | "The game itself will not have first week goals." Instead the Fish button in Sanbi flashes yellow on a new game's first start, and after the first catch a pop-up offers "Fish until you drop", "Go to the market" or "Sleep". Then the player is let "loose" | [#724](https://github.com/Deovandski/Sinoi-the-fisherman/issues/724) |
| Festivals and social events | "sinoi is not the social type." Fishing competitions only, about 20 a year all over the map, "That way it gives a reason for the user to travel around": biggest fish, most fish, fastest catch, most kinds, a legendary hunt. The World Lore has them ("usually in Sanbi") | [#725](https://github.com/Deovandski/Sinoi-the-fisherman/issues/725) |
| Carrying something over to a new game (Outer Wilds' ship log, Hades, New Game Plus) | "Have it so, sinoi carry over journal and XP and merchant hearts." And a Journal button on the main menu. It fits "redoing the past" ([#636](https://github.com/Deovandski/Sinoi-the-fisherman/issues/636)) | [#726](https://github.com/Deovandski/Sinoi-the-fisherman/issues/726) |
| Sharing a catch | A "take a pic" camera on the Journal: Sinoi holding the fish, or standing by it if it's big, with the catch's stats and the game's and the series' logos stamped at the top. Ideas from his website's PhotoShoot | [#727](https://github.com/Deovandski/Sinoi-the-fisherman/issues/727) |
| A hint of where a legendary fish is (Fields of Mistria's morning hint) | "Love this idea." Rumours from people on the road, and in town when Sinoi sleeps or eats somewhere; each becomes a quest to track. Sinoi can't read, so word of mouth suits him | [#728](https://github.com/Deovandski/Sinoi-the-fisherman/issues/728) |
| A reason to go home | "agreed." A Home button in Sanbi: Itanema up top playing with a doll, giving her a gift (from the backpack, or bought in markets across the kingdoms), and Sleep | [#729](https://github.com/Deovandski/Sinoi-the-fisherman/issues/729) |
| Saves between devices | "Support for cloud saves on Android/iPhone/Steam. Whatever they offer for it." Google sign-in and Drive on Android, iCloud on iPhone, Steam Cloud | [#730](https://github.com/Deovandski/Sinoi-the-fisherman/issues/730) |
| Keeping achievements honest | Dev Mode blocks achievements; it starts locked behind a switch, and it's tied to the save, so a new game locks it again | [#731](https://github.com/Deovandski/Sinoi-the-fisherman/issues/731) |

## Turned down, and why

| Idea | Why not (Deo) |
| --- | --- |
| People's requests and bonds | "already have that", and Sinoi doesn't care for requests. Quests come from the Quests list and rumours instead (#723, #728) |
| Mastery stars for each fish | Turned down in the review (no reason recorded) |
| Yearly chapters | "Too much scope for this game" |
| Grades for each fight | "Too many games does that, it's cliche" |
| A welcome-back recap | "the game already does tell that plainly" |
| A daily challenge with leaderboards | "It's cliche" |
| Leaderboards, Steam Workshop, trading cards | "No leaderboards. No steam workshop. No trading cards." |

## Patterns to avoid

The research listed the patterns that keep players by pressure rather than by play. Deo: "On the patterns to avoid, I have all that connected because I hate those patterns as well." None of these goes into the game:

- **Real-time timers:** nothing refills, grows or expires while the game is closed. The clock is the Time Keeper, moved by playing.
- **Login rewards and streaks:** no reward for opening the game, no streak to lose.
- **Content gone forever if missed:** every competition, festival and rumour comes back (the same rolls in every game, and competitions repeat every year).
- **Lottery-style spending:** no gacha, no loot boxes, nothing random bought with balls.
- **Padding:** no busywork to stretch the hours.
- **Endless treadmills:** no number that only grows for its own sake.
- **Social obligation:** nothing that needs friends to log in or help.
- **Nagging notifications:** the game sends none.

## Sources

Named in the review and its issues:

- **Fields of Mistria:** a morning hint of where a legendary fish is that day ([#728](https://github.com/Deovandski/Sinoi-the-fisherman/issues/728)).
- **Outer Wilds** (the ship log), **Hades** and good New Game Plus designs: a record that carries over ([#726](https://github.com/Deovandski/Sinoi-the-fisherman/issues/726)).
- Deovandski's PhotoShoot gimmick: <https://github.com/Deovandski/Deovandski/blob/main/src/components/reusable/PhotoShoot.astro> ([#727](https://github.com/Deovandski/Sinoi-the-fisherman/issues/727)).
- GodotSteam remote storage: <https://godotsteam.com/classes/remote_storage/>; Steam Cloud: <https://partner.steamgames.com/doc/features/cloud> ([#730](https://github.com/Deovandski/Sinoi-the-fisherman/issues/730)).
- #HusbandOutWorld World Lore: Sports, Games and Passtime (fishing competitions), Characters (Itanema).

The research document's own list of sources isn't in the repo yet: it goes here once Deo shares it.
