extends GutTest
## ランの途中経過の保存。ツリー・取得したノード・レベル・ウェーブ・アイテムを元どおりに戻せること。

const PATH := "user://test_run_save.json"

var allocation: SkillAllocation
var level: PlayerLevel
var inventory: Inventory
var equipment: Equipment
var shop: Shop


func before_each():
	RunSave.path = PATH
	RunSave.remove()
	allocation = SkillAllocation.new(SkillTreeGenerator.new().generate(7), 3)
	allocation.unlock(allocation.tree.children_of(0)[0].id)
	allocation.unlock(allocation.tree.children_of(allocation.tree.children_of(0)[0].id)[0].id)
	level = PlayerLevel.new()
	level.level = 4
	level.exp = 2
	inventory = Inventory.new()
	inventory.place(ItemGenerator.create("crossbow", "epic"), Vector2i(3, 2))
	equipment = Equipment.starter()
	shop = Shop.new()
	shop.credits = 12
	shop.offers = [ItemGenerator.create("wand", "rare"), null, ItemGenerator.create("robe", "common"), null]
	shop.rerolls = 2


func after_each():
	RunSave.remove()
	RunSave.path = RunSave.DEFAULT_PATH


func _save() -> void:
	RunSave.save(allocation, level, 5, inventory, equipment, shop)


func test_保存して読み込むとすべて元どおりになる():
	_save()

	var run := RunSave.load_run()

	assert_eq(run["stage_number"], 5)
	assert_eq(run["level"].level, 4)
	assert_eq(run["level"].exp, 2)
	assert_eq(run["shop"].credits, 12)
	assert_eq(run["shop"].offers.map(func(item): return null if item == null else [item.base_id, item.rarity]),
		[["wand", "rare"], null, ["robe", "common"], null], "店の品ぞろえも残す（閉じて開き直すだけで品が替わらないように）")
	assert_eq(run["shop"].rerolls, 2)
	var restored: SkillAllocation = run["allocation"]
	assert_eq(restored.points, 1)
	assert_eq(restored.unlocked_nodes().map(func(n): return n.id), allocation.unlocked_nodes().map(func(n): return n.id))
	var serializer := SkillTreeSerializer.new()
	assert_eq(serializer.to_json(restored.tree), serializer.to_json(allocation.tree))
	var item: Item = run["inventory"].items[0]
	assert_eq([item.base_id, item.rarity, run["inventory"].position_of(item)], ["crossbow", "epic", Vector2i(3, 2)])
	assert_eq(run["equipment"].get_item("weapon").base_id, "short_bow")


func test_曲の段階を保存しなかった頃の保存では0になる():
	RunSave.save(allocation, level, 5, inventory, equipment, shop, [] as Array[String], 3)
	assert_eq(RunSave.load_run()["music_step"], 3)

	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	data.erase("music_step")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	assert_eq(RunSave.load_run()["music_step"], 0)


func test_アイテムは種類とレアリティだけを保存し性能は今のゲームのものになる():
	_save()

	assert_false(FileAccess.get_file_as_string(PATH).contains("interval"))
	assert_eq(RunSave.load_run()["inventory"].items[0].weapon, ItemGenerator.create("crossbow", "epic").weapon)


func test_保存は上書きされる():
	_save()
	level.level = 9
	_save()

	assert_eq(RunSave.load_run()["level"].level, 9)


func test_保存がなければ空を返す():
	assert_eq(RunSave.load_run(), {})


func test_壊れた保存は別名で残して空を返す():
	for broken in ["{こわれた", "[]", '{"version": 1}', '{"version": 99}']:
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(broken)
		file.close()

		assert_eq(RunSave.load_run(), {}, broken)
		assert_false(FileAccess.file_exists(PATH))
		assert_eq(FileAccess.get_file_as_string(PATH + ".broken"), broken)
	DirAccess.remove_absolute(PATH + ".broken")


func test_なくなった種類のアイテムは飛ばしほかは戻す():
	_save()
	var text := FileAccess.get_file_as_string(PATH).replace("crossbow", "old_gun")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

	var run := RunSave.load_run()

	assert_eq(run["inventory"].items.size(), 0)
	assert_eq(run["stage_number"], 5)


func test_場所が空なら保存も読み込みもしない():
	RunSave.path = ""
	_save()

	assert_eq(RunSave.load_run(), {})


func test_クレジットができる前の保存は0クレジットで続けられる():
	_save()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	data.erase("credits")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

	var run := RunSave.load_run()

	assert_eq(run["shop"].credits, 0)
	assert_eq(run["stage_number"], 5)


func test_武器が2つだった頃の保存は1つ目を武器の欄に入れ2つ目をインベントリに戻す():
	_save()
	var file := FileAccess.open(RunSave.path, FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	file.close()
	var slots: Dictionary = data["equipment"]
	slots["weapon1"] = slots["weapon"]
	slots.erase("weapon")
	slots["weapon2"] = {"base": "crossbow", "rarity": "rare"}
	file = FileAccess.open(RunSave.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

	var run := RunSave.load_run()

	assert_eq(run["equipment"].get_item("weapon").base_id, "short_bow")
	assert_true(run["inventory"].items.any(func(item: Item): return item.base_id == "crossbow" and item.rarity == "rare"))


func test_武器の枠がなかった頃のスキル列は先頭に武器の枠を足して読む():
	RunSave.save(allocation, level, 5, inventory, equipment, shop, ["slam", "", ""] as Array[String])
	assert_eq(RunSave.load_run()["skills"], [Skills.WEAPON, "slam", "", ""] as Array[String])

	RunSave.save(allocation, level, 5, inventory, equipment, shop, ["slam", Skills.WEAPON, "", ""] as Array[String])
	assert_eq(RunSave.load_run()["skills"], ["slam", Skills.WEAPON, "", ""] as Array[String])


func test_スキル列には武器の枠をいくつでもポーションも入れて保存できる():
	var skills: Array[String] = [Skills.WEAPON, "potion", Skills.WEAPON, "potion"]
	RunSave.save(allocation, level, 1, inventory, equipment, shop, skills)

	assert_eq(RunSave.load_run()["skills"], skills)
