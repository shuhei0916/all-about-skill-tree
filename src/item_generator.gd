class_name ItemGenerator
extends RefCounted
## アイテムを乱数で作る。PoE2 に倣い、ベースとレアリティを決めてから接辞を付ける。
## 接辞の段階（ティア）は、アイテムレベル以下のものから等しい確率で選ぶ。

## アイテムのベース。slot はどの装備欄に入るか（weapon / armor / ring）、level はこのアイテムレベルから出る、
## size はインベントリで使うマス（横×縦）。implicits の per_level は、出始めのレベルから1つ上がるごとに value に足す値。
const BASES := [
	{"id": "short_bow", "name": "短弓", "slot": "weapon", "level": 1, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "range", "value": 60, "per_level": 5},
		{"type": "flat", "stat": "attack", "value": 0, "per_level": 1}]},
	{"id": "wand", "name": "ワンド", "slot": "weapon", "level": 1, "size": Vector2i(1, 3), "implicits": [
		{"type": "increased", "stat": "speed", "value": 15, "per_level": 2},
		{"type": "flat", "stat": "attack", "value": 0, "per_level": 0.5}]},
	{"id": "crossbow", "name": "クロスボウ", "slot": "weapon", "level": 3, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "attack", "value": 6, "per_level": 2},
		{"type": "flat", "stat": "pierce", "value": 1},
		{"type": "more", "stat": "speed", "value": -25}]},
	{"id": "throwing_knives", "name": "投げナイフ", "slot": "weapon", "level": 4, "size": Vector2i(1, 2), "implicits": [
		{"type": "flat", "stat": "projectile_count", "value": 1},
		{"type": "flat", "stat": "attack", "value": 1, "per_level": 1},
		{"type": "more", "stat": "attack", "value": -30}]},
	{"id": "long_bow", "name": "長弓", "slot": "weapon", "level": 6, "size": Vector2i(2, 4), "implicits": [
		{"type": "flat", "stat": "attack", "value": 6, "per_level": 1},
		{"type": "flat", "stat": "range", "value": 120, "per_level": 10}]},
	# ここから8つは、攻撃の強さの元になるステータスがそれぞれ違う武器
	{"id": "shield_bow", "name": "大盾弩", "slot": "weapon", "level": 2, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "attack", "value": 4, "per_level": 1},
		{"type": "flat", "stat": "defense", "value": 6, "per_level": 1},
		{"type": "flat", "stat": "speed", "value": -3},
		{"type": "per", "from": "defense", "unit": 5, "stat": "attack", "value": 1}]},
	{"id": "wind_ring", "name": "風切り輪", "slot": "weapon", "level": 2, "size": Vector2i(2, 2), "implicits": [
		{"type": "flat", "stat": "move_speed", "value": 20, "per_level": 5},
		{"type": "flat", "stat": "attack", "value": 0, "per_level": 1},
		{"type": "flat", "stat": "range", "value": -60},
		{"type": "per", "from": "move_speed", "unit": 15, "stat": "attack", "value": 1}]},
	{"id": "pulse_staff", "name": "脈打つ杖", "slot": "weapon", "level": 3, "size": Vector2i(1, 3), "implicits": [
		{"type": "flat", "stat": "hp_regen", "value": 20, "per_level": 3},
		{"type": "flat", "stat": "attack", "value": 1, "per_level": 1},
		{"type": "per", "from": "hp_regen", "unit": 8, "stat": "attack", "value": 1}]},
	{"id": "mist_dagger", "name": "霞の短剣", "slot": "weapon", "level": 3, "size": Vector2i(1, 2), "implicits": [
		{"type": "flat", "stat": "dodge", "value": 4, "per_level": 1},
		{"type": "flat", "stat": "attack", "value": 2, "per_level": 1},
		{"type": "flat", "stat": "range", "value": -60},
		{"type": "per", "from": "dodge", "unit": 3, "stat": "crit_chance", "value": 2}]},
	{"id": "blood_sickle", "name": "血吸いの鎌", "slot": "weapon", "level": 4, "size": Vector2i(2, 2), "implicits": [
		{"type": "flat", "stat": "life_steal", "value": 4, "per_level": 0.5},
		{"type": "flat", "stat": "attack", "value": 2, "per_level": 1},
		{"type": "flat", "stat": "range", "value": -80},
		{"type": "per", "from": "life_steal", "unit": 2, "stat": "attack", "value": 1}]},
	{"id": "giant_sling", "name": "巨人の投石器", "slot": "weapon", "level": 4, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "hp", "value": 20, "per_level": 5},
		{"type": "flat", "stat": "attack", "value": 6, "per_level": 1},
		{"type": "flat", "stat": "speed", "value": -3},
		{"type": "per", "from": "hp", "unit": 15, "stat": "attack", "value": 1}]},
	{"id": "far_bow", "name": "千里弓", "slot": "weapon", "level": 5, "size": Vector2i(2, 4), "implicits": [
		{"type": "flat", "stat": "range", "value": 140, "per_level": 15},
		{"type": "flat", "stat": "attack", "value": 2, "per_level": 1},
		{"type": "flat", "stat": "speed", "value": -2},
		{"type": "per", "from": "range", "unit": 35, "stat": "attack", "value": 1}]},
	{"id": "keen_needle", "name": "見切りの針", "slot": "weapon", "level": 5, "size": Vector2i(1, 2), "implicits": [
		{"type": "flat", "stat": "crit_chance", "value": 8, "per_level": 1},
		{"type": "flat", "stat": "attack", "value": 2, "per_level": 0.5},
		{"type": "per", "from": "crit_chance", "unit": 5, "stat": "speed", "value": 1}]},
	{"id": "leather_armor", "name": "革の鎧", "slot": "armor", "level": 1, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "defense", "value": 8, "per_level": 2}]},
	{"id": "robe", "name": "ローブ", "slot": "armor", "level": 2, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "dodge", "value": 8, "per_level": 1}]},
	{"id": "chainmail", "name": "鎖帷子", "slot": "armor", "level": 4, "size": Vector2i(2, 3), "implicits": [
		{"type": "flat", "stat": "defense", "value": 20, "per_level": 3},
		{"type": "more", "stat": "move_speed", "value": -10}]},
	{"id": "iron_ring", "name": "鉄の指輪", "slot": "ring", "level": 1, "size": Vector2i(1, 1), "implicits": [
		{"type": "flat", "stat": "hp", "value": 10, "per_level": 4}]},
	{"id": "ruby_ring", "name": "紅玉の指輪", "slot": "ring", "level": 1, "size": Vector2i(1, 1), "implicits": [
		{"type": "flat", "stat": "attack", "value": 2, "per_level": 0.5}]},
	{"id": "gold_ring", "name": "金の指輪", "slot": "ring", "level": 3, "size": Vector2i(1, 1), "implicits": [
		{"type": "increased", "stat": "exp_gain", "value": 10, "per_level": 2}]},
]

## 接辞。slots はその接辞が付く装備欄の種類。type が on_hit のものは apply の状態異常を、値の確率（%）で付与する。
## プレフィックスの名前は形容詞、サフィックスの名前は「〜の」で、名前は「サフィックス＋プレフィックス＋ベース名」になる
const AFFIXES := [
	{"id": "attack_flat", "kind": "prefix", "slots": ["weapon", "ring"], "type": "flat", "stat": "attack", "tiers": [
		{"level": 1, "name": "鋭い", "min": 1, "max": 3},
		{"level": 4, "name": "研ぎ澄まされた", "min": 4, "max": 6},
		{"level": 7, "name": "残忍な", "min": 7, "max": 10}]},
	{"id": "attack_increased", "kind": "prefix", "slots": ["weapon"], "type": "increased", "stat": "attack", "tiers": [
		{"level": 1, "name": "重い", "min": 10, "max": 19},
		{"level": 4, "name": "強烈な", "min": 20, "max": 34},
		{"level": 7, "name": "破壊的な", "min": 35, "max": 50}]},
	{"id": "range_flat", "kind": "prefix", "slots": ["weapon"], "type": "flat", "stat": "range", "tiers": [
		{"level": 1, "name": "遠目の利く", "min": 20, "max": 40},
		{"level": 5, "name": "鷹の目の", "min": 50, "max": 80}]},
	{"id": "hp_flat", "kind": "prefix", "slots": ["armor", "ring"], "type": "flat", "stat": "hp", "tiers": [
		{"level": 1, "name": "頑丈な", "min": 10, "max": 20},
		{"level": 4, "name": "堅牢な", "min": 25, "max": 40},
		{"level": 7, "name": "壮健な", "min": 45, "max": 60}]},
	{"id": "defense_flat", "kind": "prefix", "slots": ["armor"], "type": "flat", "stat": "defense", "tiers": [
		{"level": 1, "name": "硬い", "min": 5, "max": 10},
		{"level": 4, "name": "堅固な", "min": 12, "max": 20},
		{"level": 7, "name": "金剛の", "min": 22, "max": 32}]},
	{"id": "defense_increased", "kind": "prefix", "slots": ["armor"], "type": "increased", "stat": "defense", "tiers": [
		{"level": 1, "name": "補強された", "min": 10, "max": 20},
		{"level": 5, "name": "鍛え上げられた", "min": 25, "max": 40}]},
	{"id": "speed_increased", "kind": "suffix", "slots": ["weapon"], "type": "increased", "stat": "speed", "tiers": [
		{"level": 1, "name": "疾風の", "min": 5, "max": 9},
		{"level": 4, "name": "迅雷の", "min": 10, "max": 15},
		{"level": 7, "name": "神速の", "min": 16, "max": 22}]},
	{"id": "crit_chance_flat", "kind": "suffix", "slots": ["weapon", "ring"], "type": "flat", "stat": "crit_chance", "tiers": [
		{"level": 1, "name": "急所の", "min": 1, "max": 2},
		{"level": 5, "name": "慧眼の", "min": 3, "max": 4}]},
	{"id": "crit_damage_flat", "kind": "suffix", "slots": ["weapon"], "type": "flat", "stat": "crit_damage", "tiers": [
		{"level": 2, "name": "痛打の", "min": 10, "max": 20},
		{"level": 6, "name": "惨劇の", "min": 25, "max": 40}]},
	{"id": "pierce_flat", "kind": "suffix", "slots": ["weapon"], "type": "flat", "stat": "pierce", "tiers": [
		{"level": 5, "name": "貫きの", "min": 1, "max": 1}]},
	{"id": "poison_on_hit", "kind": "suffix", "slots": ["weapon"], "type": "on_hit", "apply": "poison", "tiers": [
		{"level": 3, "name": "毒蛇の", "min": 10, "max": 20}]},
	{"id": "life_steal_flat", "kind": "suffix", "slots": ["weapon", "ring"], "type": "flat", "stat": "life_steal", "tiers": [
		{"level": 2, "name": "渇きの", "min": 1, "max": 3},
		{"level": 6, "name": "吸血の", "min": 4, "max": 6}]},
	{"id": "dodge_flat", "kind": "suffix", "slots": ["armor", "ring"], "type": "flat", "stat": "dodge", "tiers": [
		{"level": 1, "name": "猫の", "min": 2, "max": 4},
		{"level": 5, "name": "影の", "min": 5, "max": 8}]},
	{"id": "hp_regen_flat", "kind": "suffix", "slots": ["armor", "ring"], "type": "flat", "stat": "hp_regen", "tiers": [
		{"level": 1, "name": "再生の", "min": 20, "max": 40},
		{"level": 5, "name": "治癒の", "min": 50, "max": 80}]},
	{"id": "move_speed_increased", "kind": "suffix", "slots": ["armor", "ring"], "type": "increased", "stat": "move_speed", "tiers": [
		{"level": 1, "name": "旅人の", "min": 3, "max": 6},
		{"level": 5, "name": "韋駄天の", "min": 8, "max": 12}]},
	{"id": "exp_gain_increased", "kind": "suffix", "slots": ["ring"], "type": "increased", "stat": "exp_gain", "tiers": [
		{"level": 1, "name": "学びの", "min": 5, "max": 10},
		{"level": 5, "name": "賢者の", "min": 12, "max": 20}]},
]

## レアリティを指定しないときの出やすさ
const RARITY_WEIGHTS := {"normal": 60, "magic": 30, "rare": 10}
## レアリティごとの接辞の数と、プレフィックス・サフィックスそれぞれの上限
const AFFIX_RULES := {
	"normal": {"min": 0, "max": 0, "per_kind": 0},
	"magic": {"min": 1, "max": 2, "per_kind": 1},
	"rare": {"min": 3, "max": 4, "per_kind": 2},
}
## レアの名前の前半と後半
const RARE_NAME_HEADS := ["嵐", "血", "影", "骨", "星", "霜", "災い", "夜明け", "灰", "雷鳴"]
const RARE_NAME_TAILS := ["の牙", "の囁き", "の咆哮", "の棘", "の歌", "の爪", "の嘆き", "の刃"]


## base_id のベースで、接辞のないノーマルのアイテムを作る（初期装備など）。
static func create(base_id: String) -> Item:
	var item := Item.new()
	item.item_level = 1
	item.rarity = "normal"
	_apply_base(item, find_base(base_id))
	return item


static func _apply_base(item: Item, base: Dictionary) -> void:
	item.base_id = base["id"]
	item.slot = base["slot"]
	item.base_name = base["name"]
	item.size = base["size"]
	item.implicits = implicits_for(base, item.item_level)


## base のアイテムがアイテムレベル item_level で落ちたときの、ベースの効果。レベルが高いほど強い。
static func implicits_for(base: Dictionary, item_level: int) -> Array:
	var result := []
	for template in base["implicits"]:
		var effect: Dictionary = template.duplicate()
		effect["value"] += floori(effect.get("per_level", 0) * maxi(item_level - base["level"], 0))
		effect.erase("per_level")
		if effect["value"] != 0:
			result.append(effect)
	return result


## アイテムレベル item_level のアイテムを1つ作る。rarity を省くと RARITY_WEIGHTS で決める。
static func generate(rng: RandomNumberGenerator, item_level: int, rarity := "") -> Item:
	var item := Item.new()
	item.item_level = item_level
	item.rarity = rarity if rarity != "" else _pick_weighted(rng, RARITY_WEIGHTS)
	# 先に装備欄の種類を等しい確率で選んでから、そのベースを選ぶ（ベースの数で出やすさが偏らないように）
	var bases := BASES.filter(func(b: Dictionary): return b["level"] <= item_level)
	var slots: Array = []
	for b in bases:
		if not slots.has(b["slot"]):
			slots.append(b["slot"])
	var slot: String = slots[rng.randi_range(0, slots.size() - 1)]
	bases = bases.filter(func(b: Dictionary): return b["slot"] == slot)
	var base: Dictionary = bases[rng.randi_range(0, bases.size() - 1)]
	_apply_base(item, base)
	_add_affixes(item, rng)
	if item.rarity == "rare":
		item.rare_name = RARE_NAME_HEADS[rng.randi_range(0, RARE_NAME_HEADS.size() - 1)] \
			+ RARE_NAME_TAILS[rng.randi_range(0, RARE_NAME_TAILS.size() - 1)]
	return item


static func find_base(id: String) -> Dictionary:
	for base in BASES:
		if base["id"] == id:
			return base
	return {}


static func find_affix(id: String) -> Dictionary:
	for affix in AFFIXES:
		if affix["id"] == id:
			return affix
	return {}


## 接辞 id の、出始めのアイテムレベルが level の段階。
static func find_tier(id: String, level: int) -> Dictionary:
	for tier in find_affix(id)["tiers"]:
		if tier["level"] == level:
			return tier
	return {}


static func _add_affixes(item: Item, rng: RandomNumberGenerator) -> void:
	var rule: Dictionary = AFFIX_RULES[item.rarity]
	var target := rng.randi_range(rule["min"], rule["max"])
	var counts := {"prefix": 0, "suffix": 0}
	for i in target:
		# まだ付けられる接辞（そのスロットに付き、種類の上限に達しておらず、同じものが付いておらず、出る段階がある）
		var candidates := AFFIXES.filter(func(a: Dictionary):
			return a["slots"].has(item.slot) \
				and counts[a["kind"]] < rule["per_kind"] \
				and not item.affixes.any(func(x: Dictionary): return x["id"] == a["id"]) \
				and not _tiers_for(a, item.item_level).is_empty())
		if candidates.is_empty():
			return
		var affix: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
		var tiers := _tiers_for(affix, item.item_level)
		var tier: Dictionary = tiers[rng.randi_range(0, tiers.size() - 1)]
		var value := rng.randi_range(tier["min"], tier["max"])
		var effect := {"type": "on_hit", "apply": affix["apply"], "chance": value} if affix["type"] == "on_hit" \
			else {"type": affix["type"], "stat": affix["stat"], "value": value}
		item.affixes.append({"id": affix["id"], "kind": affix["kind"], "name": tier["name"], "level": tier["level"], "effect": effect})
		counts[affix["kind"]] += 1


static func _tiers_for(affix: Dictionary, item_level: int) -> Array:
	return affix["tiers"].filter(func(t: Dictionary): return t["level"] <= item_level)


static func _pick_weighted(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var total := 0
	for key in weights:
		total += weights[key]
	var roll := rng.randi_range(0, total - 1)
	for key in weights:
		roll -= weights[key]
		if roll < 0:
			return key
	return weights.keys()[0]
