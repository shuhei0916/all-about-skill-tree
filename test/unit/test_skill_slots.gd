extends GutTest
## スキル列の枠の決まり: 選んで入れる（Skills.choose）と、状態を付けるスキルの直後に使うスキルを並べた組み合わせ（Skills.links）。


func test_選んだスキルを枠に入れる():
	var skills: Array[String] = [Skills.WEAPON, "potion", Skills.WEAPON, "potion"]

	assert_eq(Skills.choose(skills, 1, "slam"), [Skills.WEAPON, "slam", Skills.WEAPON, "potion"] as Array[String])
	assert_eq(skills[1], "potion", "元の列は変えない")


func test_ほかの枠に入っているスキルを選ぶと2つの枠を入れ替える():
	var skills: Array[String] = [Skills.WEAPON, "slam", "shatter", "potion"]

	assert_eq(Skills.choose(skills, 3, "slam"), [Skills.WEAPON, "potion", "shatter", "slam"] as Array[String])


func test_武器とポーションはいくつ並べてもよいので入れ替えない():
	var skills: Array[String] = [Skills.WEAPON, "slam", "potion", "shatter"]

	assert_eq(Skills.choose(skills, 1, Skills.WEAPON), [Skills.WEAPON, Skills.WEAPON, "potion", "shatter"] as Array[String])
	assert_eq(Skills.choose(skills, 3, "potion"), [Skills.WEAPON, "slam", "potion", "potion"] as Array[String])


func test_状態を付けるスキルの直後に使うスキルがあると組み合わせになる():
	var skills: Array[String] = ["slam", "shatter", "brand", "potion"]

	# links[i] は i 番目の枠とその次の枠がつながるか
	assert_eq(Skills.links(skills), [true, false, false, false])


func test_組み合わせは列の終わりから頭にも回る():
	assert_eq(Skills.links(["sweep", "potion", "slam", "brand"]), [false, false, false, true], "烙印 → 薙ぎ払い")


func test_空いた枠や別の状態を挟むと組み合わせにならない():
	assert_eq(Skills.links(["slam", "", "shatter", "potion"]), [false, false, false, false])
	assert_eq(Skills.links(["slam", "sweep", "brand", "shatter"]), [false, false, false, false])


func test_組み合わせの状態の名前():
	assert_eq(Skills.link_status("slam", "shatter"), "スタン")
	assert_eq(Skills.link_status("brand", "sweep"), "烙印")
	assert_eq(Skills.link_status("brand", "shatter"), "")
