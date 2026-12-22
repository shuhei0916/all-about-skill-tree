class_name SkillTreeSerializer
extends RefCounted
## スキルツリーとJSON互換の辞書を相互に変換する。
## 保存するのは構造・種類・効果だけで、深さと座標は読み込み時に計算する。

## 3 で防御力の式が変わり、1ポイントの重さが約7倍になった
const VERSION := 3
const REQUIRED_KEYS := ["id", "parent", "kind", "effects"]
const KINDS := ["root", "small", "notable", "keystone", "skill"]
const EFFECT_TYPES := ["flat", "increased", "more", "on_hit", "override", "convert", "per", "grow", "trigger", "skill", "skill_mod"]

## 直前の読み込みで見つかった問題。AIに修正を依頼するときにもそのまま渡せる文言にする。
var errors: Array[String] = []


func to_dict(tree: SkillTree) -> Dictionary:
	var nodes := []
	for node in tree.nodes:
		var entry := {"id": node.id, "parent": node.parent_id, "kind": node.kind, "effects": node.effects.duplicate(true)}
		if node.name != "":
			entry["name"] = node.name
		if node.archetype != "":
			entry["archetype"] = node.archetype
		if not node.genes.is_empty():
			entry["genes"] = node.genes.duplicate()
		if not node.partner_genes.is_empty():
			entry["partner_genes"] = node.partner_genes.duplicate()
		nodes.append(entry)
	return {"version": VERSION, "nodes": nodes}


func to_json(tree: SkillTree) -> String:
	return JSON.stringify(to_dict(tree), "	")


func from_json(text: String) -> SkillTree:
	var json := JSON.new()
	if json.parse(text) != OK:
		errors.assign(["JSONとして読めません（%d行目: %s）" % [json.get_error_line(), json.get_error_message()]])
		return null
	if not json.data is Dictionary:
		errors.assign(["JSONの最上位はオブジェクトにしてください"])
		return null
	return from_dict(json.data)


func save(tree: SkillTree, path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(to_json(tree))
	return OK


func load_file(path: String) -> SkillTree:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.assign(["ファイルを開けません: %s（%s）" % [path, error_string(FileAccess.get_open_error())]])
		return null
	return from_json(file.get_as_text())


## 読み込みに失敗した場合は null を返し、理由を errors に入れる。
func from_dict(data: Dictionary) -> SkillTree:
	errors.clear()
	if data.get("version") == 1:
		data = _upgrade_from_v1(data)
	if data.get("version") == 2:
		data = _upgrade_from_v2(data)
	var entries := _validate_entries(data)
	if not errors.is_empty():
		return null

	var root_entry := _find_root(entries)
	_validate_parents(entries)
	if not errors.is_empty():
		return null

	var tree := _build(entries, root_entry)
	if _assign_depths(tree) < tree.nodes.size():
		errors.append("ルートから辿れないノードがあります（親子関係が循環していないか確認してください）")
		return null
	RadialTreeLayout.new().apply(tree)
	return tree


## version 1 の {"bonuses": {ステータス: 値}} を flat 効果に置き換える。
func _upgrade_from_v1(data: Dictionary) -> Dictionary:
	var nodes := []
	for entry in data.get("nodes", []):
		if entry is Dictionary and entry.get("bonuses") is Dictionary:
			var effects := []
			for stat in entry["bonuses"]:
				effects.append({"type": "flat", "stat": stat, "value": entry["bonuses"][stat]})
			var kind := "root" if entry.get("parent") == -1 else "small"
			entry = {"id": entry.get("id"), "parent": entry.get("parent"), "kind": kind, "effects": effects}
		nodes.append(entry)
	return {"version": 2, "nodes": nodes}


## version 2 の防御力の値を、今の式で同じくらいの固さになる値に置き換える。
func _upgrade_from_v2(data: Dictionary) -> Dictionary:
	data = data.duplicate(true)
	data["version"] = VERSION
	if not data.get("nodes") is Array:
		return data
	for entry in data["nodes"]:
		if not entry is Dictionary or not entry.get("effects") is Array:
			continue
		for effect in entry["effects"]:
			if not effect is Dictionary:
				continue
			if effect.get("type") == "convert" and effect.get("to") == "defense":
				_rescale_defense(effect, "ratio")
			elif effect.get("type") in ["flat", "per", "grow"] and effect.get("stat") == "defense":
				_rescale_defense(effect, "value")
	return data


func _rescale_defense(effect: Dictionary, key: String) -> void:
	var value = effect.get(key)
	if _is_integer(value) and value != 0:
		effect[key] = int(signf(value)) * maxi(1, roundi(absf(value) * Stats.DEFENSE_HALF / 100.0))


func _validate_entries(data: Dictionary) -> Array:
	if not data.get("nodes") is Array:
		errors.append("nodes が配列ではありません")
		return []
	var entries := []
	var seen_ids := {}
	for i in data["nodes"].size():
		var entry = data["nodes"][i]
		if not _validate_entry(i, entry):
			continue
		# 辞書のキーとして 1 と 1.0 は別物なので、IDは整数にそろえる
		var normalized: Dictionary = entry.duplicate(true)
		normalized["id"] = int(entry["id"])
		normalized["parent"] = int(entry["parent"])
		if seen_ids.has(normalized["id"]):
			errors.append("ID %d が重複しています" % normalized["id"])
		seen_ids[normalized["id"]] = true
		entries.append(normalized)
	return entries


## 1ノード分の記述を検証し、問題がなければ true を返す。
func _validate_entry(index: int, entry: Variant) -> bool:
	if not entry is Dictionary:
		errors.append("nodes[%d] がオブジェクトではありません" % index)
		return false
	var error_count := errors.size()
	for key in REQUIRED_KEYS:
		if not entry.has(key):
			errors.append("nodes[%d] に %s がありません" % [index, key])
	for key in ["id", "parent"]:
		if entry.has(key) and not _is_integer(entry[key]):
			errors.append("nodes[%d] の %s が整数ではありません: %s" % [index, key, entry[key]])
	if entry.has("kind") and not KINDS.has(entry["kind"]):
		errors.append("nodes[%d] の kind %s は未知の種類です（使えるのは %s）" % [index, entry["kind"], ", ".join(KINDS)])
	if entry.has("archetype") and not Archetype.NAMES.has(entry["archetype"]):
		errors.append("nodes[%d] の archetype %s は未知の系統です（使えるのは %s）" % [index, entry["archetype"], ", ".join(Archetype.NAMES)])
	for key in ["genes", "partner_genes"]:
		if entry.has(key) and not _is_gene_pair(entry[key]):
			errors.append("nodes[%d] の %s はステータス名2つの配列にしてください: %s" % [index, key, entry[key]])
	if entry.has("effects"):
		_validate_effects(index, entry["effects"])
	return errors.size() == error_count


func _is_gene_pair(genes: Variant) -> bool:
	return genes is Array and genes.size() == 2 and genes.all(func(g): return g is String and Stats.NAMES.has(g))


func _validate_effects(index: int, effects: Variant) -> void:
	if not effects is Array:
		errors.append("nodes[%d] の effects が配列ではありません" % index)
		return
	for effect in effects:
		if not effect is Dictionary:
			errors.append("nodes[%d] の effects にオブジェクトでない要素があります: %s" % [index, effect])
			continue
		var type = effect.get("type")
		if not EFFECT_TYPES.has(type):
			errors.append("nodes[%d] の効果の type %s は未知です（使えるのは %s）" % [index, type, ", ".join(EFFECT_TYPES)])
		elif type == "on_hit":
			_validate_on_hit(index, effect)
		elif type == "convert":
			_validate_convert(index, effect)
		elif type == "trigger":
			_validate_trigger(index, effect)
		elif type == "skill" or type == "skill_mod":
			_validate_skill(index, effect)
		else:
			_validate_stat_effect(index, effect)


func _validate_skill(index: int, effect: Dictionary) -> void:
	var skill = effect.get("skill")
	if not Skills.DEFS.has(skill):
		errors.append("nodes[%d] の %s の skill %s は未知のスキルです（使えるのは %s）" % [index, effect["type"], skill, ", ".join(Skills.DEFS.keys())])
		return
	if effect["type"] == "skill":
		return
	var mods: Dictionary = Skills.DEFS[skill]["mods"]
	if not mods.has(effect.get("mod")):
		errors.append("nodes[%d] の %s の強化 %s は未知です（使えるのは %s）" % [index, skill, effect.get("mod"), ", ".join(mods.keys())])
	else:
		_validate_positive(index, effect, "value")


func _validate_on_hit(index: int, effect: Dictionary) -> void:
	var chance = effect.get("chance")
	if not _is_integer(chance) or chance < 1 or chance > 100:
		errors.append("nodes[%d] の on_hit の chance は1〜100の整数にしてください: %s" % [index, chance])
	if not Stats.STATUS_LABELS.has(effect.get("apply")):
		errors.append("nodes[%d] の on_hit の apply %s は未知の状態異常です（使えるのは %s）" % [index, effect.get("apply"), ", ".join(Stats.STATUS_LABELS.keys())])


func _validate_stat_effect(index: int, effect: Dictionary) -> void:
	var type = effect.get("type")
	if type == "per":
		if not Stats.NAMES.has(effect.get("from")) or effect.get("from") == effect.get("stat"):
			errors.append("nodes[%d] の per の from は、stat と違う既知のステータスにしてください: %s" % [index, effect.get("from")])
		_validate_positive(index, effect, "unit")
	elif type == "grow":
		if not Stats.GROW_LABELS.has(effect.get("by")):
			errors.append("nodes[%d] の grow の by %s は未知です（使えるのは %s）" % [index, effect.get("by"), ", ".join(Stats.GROW_LABELS.keys())])
		_validate_positive(index, effect, "every")
	var stat = effect.get("stat")
	var value = effect.get("value")
	if effect.has("condition") and not Stats.CONDITION_LABELS.has(effect["condition"]):
		errors.append("nodes[%d] の condition %s は未知の条件です（使えるのは %s）" % [index, effect["condition"], ", ".join(Stats.CONDITION_LABELS.keys())])
	if not Stats.NAMES.has(stat):
		errors.append("nodes[%d] の %s は未知のステータスです（使えるのは %s）" % [index, stat, ", ".join(Stats.NAMES)])
	elif not _is_integer(value):
		errors.append("nodes[%d] の %s の値は整数にしてください: %s" % [index, stat, value])
	elif type == "more" and (value == 0 or value <= -100):
		errors.append("nodes[%d] の %s の more は0以外かつ-100より大きくしてください: %s" % [index, stat, value])
	elif type == "override" and value < 0:
		errors.append("nodes[%d] の %s の override は0以上にしてください: %s" % [index, stat, value])
	# マイナスはキーストーンの代償に使う
	elif type in ["flat", "increased", "per", "grow"] and value == 0:
		errors.append("nodes[%d] の %s の %s は0以外にしてください: %s" % [index, stat, type, value])


func _validate_positive(index: int, effect: Dictionary, key: String) -> void:
	var value = effect.get(key)
	if not _is_integer(value) or value <= 0:
		errors.append("nodes[%d] の %s の %s は正の整数にしてください: %s" % [index, effect["type"], key, value])


func _validate_trigger(index: int, effect: Dictionary) -> void:
	for pair in [["on", Stats.TRIGGER_LABELS], ["do", Stats.TRIGGER_ACTIONS]]:
		if not pair[1].has(effect.get(pair[0])):
			errors.append("nodes[%d] の trigger の %s %s は未知です（使えるのは %s）" % [index, pair[0], effect.get(pair[0]), ", ".join(pair[1].keys())])
	_validate_positive(index, effect, "value")
	_validate_positive(index, effect, "chance")


func _validate_convert(index: int, effect: Dictionary) -> void:
	for key in ["from", "to"]:
		if not Stats.NAMES.has(effect.get(key)):
			errors.append("nodes[%d] の convert の %s %s は未知のステータスです（使えるのは %s）" % [index, key, effect.get(key), ", ".join(Stats.NAMES)])
			return
	if effect["from"] == effect["to"]:
		errors.append("nodes[%d] の convert の from と to が同じステータス %s です" % [index, effect["from"]])
	var ratio = effect.get("ratio")
	if not _is_integer(ratio) or ratio <= 0:
		errors.append("nodes[%d] の convert の ratio は正の整数にしてください: %s" % [index, ratio])


## JSONの数値は小数として読まれるため、小数部がなければ整数とみなす。
func _is_integer(value: Variant) -> bool:
	if value is int:
		return true
	return value is float and value == floorf(value)


func _find_root(entries: Array) -> Dictionary:
	var roots := entries.filter(func(e: Dictionary): return e["parent"] == -1)
	if roots.size() != 1:
		errors.append("ルート（parent が -1 のノード）はちょうど1つ必要です（現在%d個）" % roots.size())
		return {}
	return roots[0]


func _validate_parents(entries: Array) -> void:
	var ids := entries.map(func(e: Dictionary): return e["id"])
	for entry in entries:
		if entry["parent"] != -1 and not ids.has(entry["parent"]):
			errors.append("ノード %d の親 %d が存在しません" % [entry["id"], entry["parent"]])


## 内部のIDは、ルートを0番、それ以外をファイルに書かれた順に振り直す。
## 生成したツリーは元からこの順で並んでいるため、保存して読み込むと同じIDに戻る。
func _build(entries: Array, root_entry: Dictionary) -> SkillTree:
	var ordered := [root_entry]
	ordered.append_array(entries.filter(func(e: Dictionary): return e != root_entry))
	var new_ids := {-1: -1}
	for i in ordered.size():
		new_ids[ordered[i]["id"]] = i

	var tree := SkillTree.new()
	for entry in ordered:
		var node := tree.add_node(new_ids[entry["parent"]], 0)
		if node.parent_id != -1:
			node.kind = entry["kind"]
		node.name = entry.get("name", "")
		node.archetype = entry.get("archetype", "")
		node.genes.assign(entry.get("genes", []))
		node.partner_genes.assign(entry.get("partner_genes", []))
		for effect in entry["effects"]:
			node.effects.append(_normalize_effect(effect))
	return tree


## JSON由来の小数を整数に戻す。
func _normalize_effect(effect: Dictionary) -> Dictionary:
	var normalized := effect.duplicate()
	for key in ["value", "chance", "ratio", "unit", "every"]:
		if normalized.has(key):
			normalized[key] = int(normalized[key])
	return normalized


## ルートから幅優先で辿って深さを決め、辿り着けたノードの数を返す。
func _assign_depths(tree: SkillTree) -> int:
	var queue: Array[SkillNode] = [tree.root()]
	var reached := 0
	while not queue.is_empty():
		var node: SkillNode = queue.pop_front()
		reached += 1
		for child in tree.children_of(node.id):
			child.depth = node.depth + 1
			queue.append(child)
	return reached
