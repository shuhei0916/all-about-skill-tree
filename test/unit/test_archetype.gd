extends GutTest


func test_系統は戦士・狩人・暗殺者の3つ():
	assert_eq(Archetype.NAMES, ["warrior", "ranger", "assassin"])
	assert_eq(Archetype.LABELS["warrior"], "戦士")
	assert_eq(Archetype.LABELS["ranger"], "狩人")
	assert_eq(Archetype.LABELS["assassin"], "暗殺者")


func test_系統ごとに伸ばすステータスと色を持つ():
	for archetype in Archetype.NAMES:
		assert_false(Archetype.STAT_WEIGHTS[archetype].is_empty(), archetype)
		assert_true(Archetype.COLORS.has(archetype), archetype)
	assert_true(Archetype.STAT_WEIGHTS["warrior"].has("attack"))
	assert_true(Archetype.STAT_WEIGHTS["ranger"].has("range"))
	assert_true(Archetype.STAT_WEIGHTS["assassin"].has("crit_chance"))


func test_系統のステータスは知っているステータスだけ():
	for archetype in Archetype.NAMES:
		for stat in Archetype.STAT_WEIGHTS[archetype]:
			assert_has(Stats.NAMES, stat, "%s の %s" % [archetype, stat])


func test_戦士は近距離・狩人は遠距離・暗殺者は属性のダメージを伸ばす():
	assert_true(Archetype.STAT_WEIGHTS["warrior"].has("melee_damage"))
	assert_true(Archetype.STAT_WEIGHTS["ranger"].has("ranged_damage"))
	assert_true(Archetype.STAT_WEIGHTS["assassin"].has("elemental_damage"))
