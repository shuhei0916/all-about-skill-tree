class_name RunSave
extends RefCounted
## ランの途中経過を1つだけ自動で保存する。ウェーブの合間の状態（ツリー・取得したノード・レベル・次のウェーブ・アイテム・店）を残し、
## ウェーブの途中で閉じたときは、そのウェーブの始めに戻る。
## アイテムは種類とレアリティだけを残すので、ゲームの調整で変わった性能は、続きから始めたときに新しいものになる。

const VERSION := 1
const DEFAULT_PATH := "user://run.json"

## 保存する場所。"" なら保存も読み込みもしない（動作確認のツール用）
static var path := DEFAULT_PATH


static func save(allocation: SkillAllocation, level: PlayerLevel, stage_number: int, inventory: Inventory, equipment: Equipment, shop: Shop,
		skills: Array[String] = [], music_step := 0) -> void:
	if path == "":
		return
	var items := inventory.items.map(func(item: Item):
		var cell := inventory.position_of(item)
		return {"item": _item_to_dict(item), "x": cell.x, "y": cell.y})
	var slots := {}
	for slot in Equipment.SLOTS:
		if equipment.get_item(slot) != null:
			slots[slot] = _item_to_dict(equipment.get_item(slot))
	var data := {
		"version": VERSION,
		"tree": SkillTreeSerializer.new().to_dict(allocation.tree),
		"unlocked": allocation.unlocked_nodes().map(func(n: SkillNode): return n.id),
		"points": allocation.points,
		"level": level.level,
		"exp": level.exp,
		"credits": shop.credits,
		"offers": shop.offers.map(func(item): return null if item == null else _item_to_dict(item)),
		"rerolls": shop.rerolls,
		"skills": skills,
		"music_step": music_step,
		"stage_number": stage_number,
		"inventory": items,
		"equipment": slots,
	}
	# 書いている途中で落ちても前の保存が残るよう、別のファイルに書いてから入れ替える
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("自動保存できません: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "	"))
	file.close()
	var error := DirAccess.rename_absolute(path + ".tmp", path)
	if error != OK:
		push_warning("自動保存できません: %s" % error_string(error))


## 保存があれば {"allocation", "level", "stage_number", "inventory", "equipment", "shop", "skills", "music_step"} を返す。なければ {}。
## 読めない保存は、調べられるよう名前に .broken を付けて残し、{} を返す。
static func load_run() -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	var run := {}
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		run = _restore(json.data)
	if run.is_empty():
		DirAccess.rename_absolute(path, path + ".broken")
	return run


static func remove() -> void:
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _restore(data: Dictionary) -> Dictionary:
	if data.get("version") != VERSION or not data.get("tree") is Dictionary \
			or not data.get("unlocked") is Array or not data.get("inventory") is Array or not data.get("equipment") is Dictionary:
		return {}
	for key in ["points", "level", "exp", "stage_number"]:
		if not data.get(key) is float:
			return {}
	var tree := SkillTreeSerializer.new().from_dict(data["tree"])
	if tree == null:
		return {}
	var allocation := SkillAllocation.new(tree, int(data["points"]))
	allocation.restore_unlocked(data["unlocked"].map(func(id): return int(id)))
	var level := PlayerLevel.new()
	level.level = int(data["level"])
	level.exp = int(data["exp"])
	var inventory := Inventory.new()
	for entry in data["inventory"]:
		var item := _item_from_dict(entry.get("item", {}))
		# 大きさが変わって元のマスに入らなくなったら、空いている所に入れる
		if item != null and not inventory.place(item, Vector2i(int(entry["x"]), int(entry["y"]))):
			inventory.add(item)
	var equipment := Equipment.new()
	var saved: Dictionary = data["equipment"].duplicate()
	# 武器が2つ装備できた頃の保存: 1つ目を武器の欄に入れ、2つ目はインベントリに戻す（入らなければ捨てる）
	if saved.has("weapon1") and not saved.has("weapon"):
		saved["weapon"] = saved["weapon1"]
	var second := _item_from_dict(saved.get("weapon2", {}))
	if second != null:
		inventory.add(second)
	for slot in Equipment.SLOTS:
		var item := _item_from_dict(saved.get(slot, {}))
		if item != null and Equipment.slots_for(item).has(slot):
			equipment.put(slot, item)
	allocation.extra_sources = equipment.sources()
	var music_step = data.get("music_step", 0.0)
	return {"music_step": int(music_step) if music_step is float else 0, "shop": _restore_shop(data), "skills": _restore_skills(data), "allocation": allocation, "level": level, "inventory": inventory, "equipment": equipment,
		"stage_number": clampi(int(data["stage_number"]), 1, StageRoute.LENGTH)}


static func _item_to_dict(item: Item) -> Dictionary:
	return {"base": item.base_id, "rarity": item.rarity}


## 今のゲームにない種類やレアリティなら null。
static func _item_from_dict(data: Dictionary) -> Item:
	var base := ItemGenerator.find_base(data.get("base", ""))
	if base.is_empty() or not ItemGenerator.rarities_of(base).has(data.get("rarity")):
		return null
	return ItemGenerator.create(data["base"], data["rarity"])


## クレジットや店ができる前の保存には "credits" や "offers" がない。そのときは0クレジットで、品ぞろえは空（Main が並べ直す）。
static func _restore_shop(data: Dictionary) -> Shop:
	var shop := Shop.new()
	var credits = data.get("credits", 0.0)
	shop.credits = int(credits) if credits is float else 0
	var rerolls = data.get("rerolls", 0.0)
	shop.rerolls = int(rerolls) if rerolls is float else 0
	var offers = data.get("offers", [])
	if offers is Array:
		shop.offers = offers.map(func(entry): return _item_from_dict(entry) if entry is Dictionary else null)
	return shop


## スキル列ができる前の保存や、今のゲームにないスキルなら、空の列（Main が決める）に戻せるよう空にする。空いた枠は ""。
static func _restore_skills(data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var skills = data.get("skills", [])
	if not skills is Array:
		return result
	# 武器の枠がなかった頃の保存（枠が1つ少ない）は、先頭に武器の枠を足す
	if not skills.has(Skills.WEAPON) and skills.size() == Skills.SLOT_COUNT - 1:
		skills = [Skills.WEAPON] + skills
	if skills.size() != Skills.SLOT_COUNT:
		return result
	for skill in skills:
		if skill != "" and skill != Skills.WEAPON and not Skills.DEFS.has(skill) and not Skills.BASIC_SKILLS.has(skill):
			return [] as Array[String]
		result.append(skill)
	return result
