extends SceneTree
## Money as ball pictures (issue #73).

var _failures := 0


func _init() -> void:
	_check(Money.split(130) == [[2, "amethyst"], [30, "pearl"]], "130 pearls is 2 amethysts and 30 pearls")
	_check(Money.split(0) == [[0, "pearl"]], "nothing shows as 0 pearls")
	_check(Money.split(5555) == [[1, "sapphire"], [1, "aquamarine"], [1, "amethyst"], [5, "pearl"]], "every ball, biggest first")
	_check(Money.split(500) == [[1, "aquamarine"]], "round amounts show one ball")
	for ball in ["pearl", "amethyst", "aquamarine", "sapphire"]:
		for px in [9, 16]:
			var tex := Money.icon(ball, px)
			_check(tex != null and tex.get_width() == px, "%s has a %d px icon" % [ball, px])
		_check(Money.ball_name(ball) != "", "%s has a name for the money panel" % ball)
	var pairs := MoneyInfo.rate_pairs()
	_check(pairs.size() == 3 and str(pairs[0].big) == "sapphire" and int(pairs[0].times) == 10 and str(pairs[2].small) == "pearl" and int(pairs[2].times) == 50, "rate pairs for the pictures: sapphire first, 50 pearls to an amethyst")
	var rates := MoneyInfo.rates()
	_check(rates.size() == 3 and rates[0].begins_with("1 Sapphire = 10") and rates[2].begins_with("1 Amethyst = 50"), "the panel's exchange rates: %s" % [rates])

	var m := Money.new(130)
	_check(m.get_child_count() == 4, "a display has a number and a picture per ball")
	_check((m.get_child(1) as TextureRect).texture == Money.icon("amethyst"), "pictures, not names")
	m.amount = 7
	_check(m.get_child_count() == 2 and (m.get_child(0) as Label).text == "7", "changing the amount redraws it")
	m.free()

	# One rich text label that wraps between words (issue #346).
	var row := Money.text("Need %s (you have %s)", [25, 4])
	var words := row.get_parsed_text().replace(MoneyText.JOIN, "")
	_check(row is MoneyText and row.autowrap_mode != TextServer.AUTOWRAP_OFF, "words with money wrap like any text")
	_check(words.begins_with("Need 25") and words.contains("(you have 4") and words.ends_with(")"), "words and amounts in order: %s" % words)
	row.free()
	var alone := Money.text("%s", [130])
	_check(alone.autowrap_mode == TextServer.AUTOWRAP_OFF and alone.get_parsed_text().replace(MoneyText.JOIN, "").begins_with("2"), "money on its own stays on one line")
	alone.free()

	var b := Money.button("Travel: %s", [55], func(): pass)
	_check(b.text == "" and b.get_meta("money_row") is MoneyText, "a money button shows its amount as pictures")
	Money.plain(b, "You are here")
	_check(b.text == "You are here" and not b.has_meta("money_row"), "and can go back to plain words")
	b.free()

	if _failures == 0:
		print("All money tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
