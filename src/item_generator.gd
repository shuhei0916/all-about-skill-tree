class_name ItemGenerator
extends RefCounted
## アイテムを作る。性能は種類（BASES）とレアリティだけで決まる（Brotato の武器のティアに倣う）。
## 同じ種類・同じレアリティなら性能はいつも同じ。プレイヤーのレベルが高いほど、高いレアリティが落ちやすい。

## アイテムの種類。slot はどの装備欄に入るか（weapon / armor / ring）、size はインベントリで使うマス（横×縦）。
## from_rarity はいちばん低いレアリティ。これより低いレアリティでは出ない。
## effects の数値を配列にすると、from_rarity から順のレアリティごとの値になる。配列でなければどのレアリティでも同じ。
const BASES := [
	{"id": "short_bow", "name": "短弓", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "range", "value": [60, 75, 90, 110, 130]},
		{"type": "flat", "stat": "attack", "value": [0, 4, 9, 17, 28]}]},
	{"id": "wand", "name": "ワンド", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "effects": [
		{"type": "increased", "stat": "speed", "value": [15, 25, 35, 50, 65]},
		{"type": "flat", "stat": "attack", "value": [0, 2, 5, 9, 14]}]},
	{"id": "crossbow", "name": "クロスボウ", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "attack", "value": [6, 11, 18, 29, 42]},
		{"type": "flat", "stat": "pierce", "value": [1, 1, 2, 3, 4]},
		{"type": "more", "stat": "speed", "value": -25}]},
	{"id": "throwing_knives", "name": "投げナイフ", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(1, 2), "effects": [
		{"type": "flat", "stat": "projectile_count", "value": 1},
		{"type": "flat", "stat": "attack", "value": [2, 7, 14, 21]},
		{"type": "more", "stat": "attack", "value": -30}]},
	{"id": "long_bow", "name": "長弓", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 4), "effects": [
		{"type": "flat", "stat": "attack", "value": [6, 12, 21, 31]},
		{"type": "flat", "stat": "range", "value": [120, 150, 190, 230]}]},
	# ここから8つは、攻撃の強さの元になるステータスがそれぞれ違う武器
	{"id": "shield_bow", "name": "大盾弩", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "attack", "value": [5, 10, 16, 25, 32]},
		{"type": "flat", "stat": "defense", "value": [6, 8, 11, 15, 20]},
		{"type": "flat", "stat": "speed", "value": -3},
		{"type": "per", "from": "defense", "unit": [6, 5, 4, 3, 2], "stat": "attack", "value": 1}]},
	{"id": "wind_ring", "name": "風切り輪", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 2), "effects": [
		{"type": "flat", "stat": "move_speed", "value": [20, 30, 40, 55, 75]},
		{"type": "flat", "stat": "attack", "value": [1, 2, 5, 9, 15]},
		{"type": "flat", "stat": "range", "value": -60},
		{"type": "per", "from": "move_speed", "unit": [12, 10, 8, 6, 5], "stat": "attack", "value": 1}]},
	{"id": "pulse_staff", "name": "脈打つ杖", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "effects": [
		{"type": "flat", "stat": "hp_regen", "value": [20, 30, 45, 65, 90]},
		{"type": "flat", "stat": "attack", "value": [0, 2, 4, 7, 8]},
		{"type": "per", "from": "hp_regen", "unit": [8, 7, 6, 5, 4], "stat": "attack", "value": 1}]},
	{"id": "mist_dagger", "name": "霞の短剣", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 2), "effects": [
		{"type": "flat", "stat": "dodge", "value": [4, 6, 8, 11, 15]},
		{"type": "flat", "stat": "attack", "value": [2, 5, 10, 17, 25]},
		{"type": "flat", "stat": "range", "value": -60},
		{"type": "per", "from": "dodge", "unit": 3, "stat": "crit_chance", "value": [2, 3, 4, 5, 6]}]},
	{"id": "blood_sickle", "name": "血吸いの鎌", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 2), "effects": [
		{"type": "flat", "stat": "life_steal", "value": [4, 5, 6, 8, 11]},
		{"type": "flat", "stat": "attack", "value": [1, 2, 5, 8, 10]},
		{"type": "flat", "stat": "range", "value": -80},
		{"type": "per", "from": "life_steal", "unit": 2, "stat": "attack", "value": [1, 2, 2, 3, 4]}]},
	{"id": "giant_sling", "name": "巨人の投石器", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "hp", "value": [20, 30, 45, 65, 90]},
		{"type": "flat", "stat": "attack", "value": [6, 10, 15, 21, 31]},
		{"type": "flat", "stat": "speed", "value": -3},
		{"type": "per", "from": "hp", "unit": [15, 12, 10, 8, 6], "stat": "attack", "value": 1}]},
	{"id": "far_bow", "name": "千里弓", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 4), "effects": [
		{"type": "flat", "stat": "range", "value": [140, 180, 230, 290]},
		{"type": "flat", "stat": "attack", "value": [6, 11, 19, 28]},
		{"type": "flat", "stat": "speed", "value": -2},
		{"type": "per", "from": "range", "unit": [40, 35, 30, 25], "stat": "attack", "value": 1}]},
	{"id": "keen_needle", "name": "見切りの針", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 2), "effects": [
		{"type": "flat", "stat": "crit_chance", "value": [8, 12, 17, 25, 35]},
		{"type": "flat", "stat": "attack", "value": [1, 3, 5, 8, 10]},
		{"type": "per", "from": "crit_chance", "unit": 5, "stat": "speed", "value": 1}]},
	{"id": "leather_armor", "name": "革の鎧", "slot": "armor", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "defense", "value": [8, 13, 20, 30, 44]}]},
	{"id": "robe", "name": "ローブ", "slot": "armor", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "dodge", "value": [8, 11, 15, 20, 26]}]},
	{"id": "chainmail", "name": "鎖帷子", "slot": "armor", "from_rarity": "uncommon", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "defense", "value": [22, 32, 45, 62]},
		{"type": "more", "stat": "move_speed", "value": -10}]},
	{"id": "iron_ring", "name": "鉄の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "flat", "stat": "hp", "value": [10, 20, 35, 55, 80]}]},
	{"id": "ruby_ring", "name": "紅玉の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "flat", "stat": "attack", "value": [2, 4, 6, 9, 13]}]},
	{"id": "gold_ring", "name": "金の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "increased", "stat": "exp_gain", "value": [10, 15, 22, 32, 45]}]},
]

## プレイヤーのレベルごとの、レアリティの落ちやすさ（%）。Item.RARITIES の順（TFT のショップの確率に倣う）。
const RARITY_ODDS := [
	[100, 0, 0, 0, 0],
	[100, 0, 0, 0, 0],
	[75, 25, 0, 0, 0],
	[55, 30, 15, 0, 0],
	[45, 33, 20, 2, 0],
	[30, 40, 25, 5, 0],
	[16, 30, 43, 10, 1],
	[15, 20, 32, 30, 3],
	[10, 17, 25, 33, 15],
	[5, 10, 20, 40, 25],
	[1, 2, 12, 50, 35],
]


## 種類 base_id、レアリティ rarity のアイテムを作る。
static func create(base_id: String, rarity: String) -> Item:
	var base := find_base(base_id)
	var item := Item.new()
	item.base_id = base["id"]
	item.base_name = base["name"]
	item.slot = base["slot"]
	item.size = base["size"]
	item.rarity = rarity
	item.effects = _effects_for(base, rarity)
	return item


## base が出るレアリティ。低い順。
static func rarities_of(base: Dictionary) -> Array:
	return Item.RARITIES.slice(Item.RARITIES.find(base["from_rarity"]))


## base の効果の、レアリティごとの配列から rarity の値を選んだもの。0 になった効果は除く。
static func _effects_for(base: Dictionary, rarity: String) -> Array:
	var index := rarities_of(base).find(rarity)
	var result := []
	for template in base["effects"]:
		var effect: Dictionary = template.duplicate()
		for key in effect:
			if effect[key] is Array:
				effect[key] = effect[key][index]
		if effect["value"] != 0:
			result.append(effect)
	return result


## レベル level での、レアリティごとの落ちやすさ（%）。表より高いレベルでは最後の行と同じ。
static func rarity_odds(level: int) -> Array:
	return RARITY_ODDS[clampi(level, 1, RARITY_ODDS.size()) - 1]


## プレイヤーのレベルが level のときに落ちるアイテムを1つ作る。rarity を省くと rarity_odds で決める。
static func generate(rng: RandomNumberGenerator, level: int, rarity := "") -> Item:
	if rarity == "":
		rarity = _pick_rarity(rng, rarity_odds(level))
	# 先に装備欄の種類を等しい確率で選んでから、その種類を選ぶ（種類の数で出やすさが偏らないように）
	var bases := BASES.filter(func(b: Dictionary): return rarities_of(b).has(rarity))
	var slots: Array = []
	for b in bases:
		if not slots.has(b["slot"]):
			slots.append(b["slot"])
	var slot: String = slots[rng.randi_range(0, slots.size() - 1)]
	bases = bases.filter(func(b: Dictionary): return b["slot"] == slot)
	return create(bases[rng.randi_range(0, bases.size() - 1)]["id"], rarity)


static func find_base(id: String) -> Dictionary:
	for base in BASES:
		if base["id"] == id:
			return base
	return {}


static func _pick_rarity(rng: RandomNumberGenerator, odds: Array) -> String:
	var roll := rng.randi_range(0, 99)
	for i in odds.size():
		roll -= odds[i]
		if roll < 0:
			return Item.RARITIES[i]
	return Item.RARITIES[0]
