class_name ItemGenerator
extends RefCounted
## アイテムを作る。性能は種類（BASES）とレアリティだけで決まる（Brotato の武器のティアに倣う）。
## 同じ種類・同じレアリティなら性能はいつも同じ。プレイヤーのレベルが高いほど、高いレアリティが落ちやすい。

## アイテムの種類。slot はどの装備欄に入るか（weapon / armor / ring）、size はインベントリで使うマス（横×縦）。
## from_rarity はいちばん低いレアリティ。これより低いレアリティでは出ない。
## weapon は武器の攻撃の値（Stats.WEAPON_STATS と、1回のダメージ damage・伸びるステータス scaling・初期スキル skill・連射 burst など）、effects は装備している間の効果。
## 初期スキル（Skills.WEAPON_SKILLS）を書かなければ射撃（shot）。noun は射撃の説明に書く放つもの（なければ弾）。
## 数値を配列にすると、from_rarity から順のレアリティごとの値になる。配列でなければどのレアリティでも同じ。
const BASES := [
	{"id": "short_bow", "name": "短弓", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "weapon": { "noun": "矢", "scaling": {"ranged_damage": 100},
		"damage": [10, 14, 19, 27, 38], "range": [360, 375, 390, 410, 430],
		"knockback": 5, "projectile_count": 1, "pierce": 0, "life_steal": 0}},
	{"id": "wand", "name": "ワンド", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "weapon": { "noun": "魔弾", "scaling": {"elemental_damage": 100},
		"damage": [12, 16, 23, 33, 48], "range": 300,
		"knockback": 2, "projectile_count": 1, "pierce": 0, "life_steal": 0}},
	{"id": "crossbow", "name": "クロスボウ", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "weapon": { "noun": "矢", "scaling": {"ranged_damage": 100},
		"damage": [12, 16, 21, 29, 39], "range": 320,
		"knockback": 8, "projectile_count": 1, "pierce": [1, 1, 2, 3, 4], "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": [5, 7, 10, 13, 17]},
		{"type": "flat", "stat": "crit_damage", "value": 25}]},
	{"id": "throwing_knives", "name": "投げナイフ", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(1, 2), "weapon": { "noun": "ナイフ", "scaling": {"ranged_damage": 80},
		"damage": [7, 11, 16, 23], "range": 260,
		"knockback": 3, "projectile_count": 2, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": 5},
		{"type": "flat", "stat": "crit_damage", "value": 50}]},
	{"id": "long_bow", "name": "長弓", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 4), "weapon": { "noun": "矢", "scaling": {"ranged_damage": 100},
		"damage": [16, 22, 30, 41], "range": [420, 450, 490, 530],
		"knockback": 8, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": 5},
		{"type": "flat", "stat": "crit_damage", "value": 50}]},
	{"id": "shield_bow", "name": "大盾弩", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "weapon": { "noun": "矢", "scaling": {"ranged_damage": 80},
		"damage": [11, 16, 22, 31, 41], "range": 300,
		"knockback": [20, 22, 24, 26, 28], "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "defense", "value": [1, 2, 2, 3, 4]}]},
	{"id": "wind_ring", "name": "風切り輪", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 2), "weapon": { "noun": "風の刃", "scaling": {"ranged_damage": 60},
		"damage": [11, 16, 21, 30, 41], "range": 240,
		"knockback": 0, "projectile_count": 1, "pierce": [1, 1, 1, 2, 2], "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "move_speed", "value": [20, 30, 40, 55, 75]}]},
	{"id": "pulse_staff", "name": "脈打つ杖", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "weapon": { "noun": "魔弾", "scaling": {"elemental_damage": 80},
		"damage": [11, 16, 22, 30, 42], "range": 320,
		"knockback": 4, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "hp_regen", "value": [20, 30, 45, 65, 90]}]},
	{"id": "mist_dagger", "name": "霞の短剣", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 2), "weapon": { "scaling": {"melee_damage": 80},"skill": "strike",
		"damage": [10, 13, 17, 23, 32], "range": 240,
		"knockback": 1, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": [10, 13, 17, 21, 25]},
		{"type": "flat", "stat": "crit_damage", "value": [50, 65, 80, 100, 125]},
		{"type": "flat", "stat": "dodge", "value": [4, 6, 8, 11, 15]}]},
	{"id": "blood_sickle", "name": "血吸いの鎌", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 2), "weapon": { "scaling": {"melee_damage": 100},"skill": "strike",
		"damage": [11, 15, 21, 29, 40], "range": 220,
		"knockback": 4, "projectile_count": 1, "pierce": 0, "life_steal": [6, 7, 9, 11, 14]}},
	{"id": "giant_sling", "name": "巨人の投石器", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "weapon": { "noun": "石", "scaling": {"ranged_damage": 100},
		"damage": [12, 16, 22, 31, 42], "range": 320,
		"knockback": [15, 17, 20, 24, 30], "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "hp", "value": [20, 30, 45, 65, 90]}]},
	{"id": "far_bow", "name": "千里弓", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 4), "weapon": { "noun": "矢", "scaling": {"ranged_damage": 100},
		"damage": [14, 18, 25, 34], "range": [460, 500, 550, 610],
		"knockback": 6, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": [10, 13, 16, 20]},
		{"type": "flat", "stat": "crit_damage", "value": 100}]},
	{"id": "keen_needle", "name": "見切りの針", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 2), "weapon": { "scaling": {"melee_damage": 80},"skill": "strike",
		"damage": [9, 12, 16, 21, 29], "range": 300,
		"knockback": 0, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": [15, 19, 23, 29, 35]},
		{"type": "flat", "stat": "crit_damage", "value": [50, 60, 75, 90, 110]}]},
	{"id": "sword", "name": "剣", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "weapon": { "scaling": {"melee_damage": 75}, "skill": "spin_slash",
		"damage": [10, 14, 20, 28, 40], "range": 170,
		"knockback": 3, "projectile_count": 1, "pierce": 0, "life_steal": 0}},
	{"id": "double_barrel", "name": "二連散弾銃", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 3), "weapon": {
		"scaling": {"ranged_damage": [80, 85, 90, 100]}, "damage": [4, 6, 8, 9],
		"range": 260, "knockback": 8, "projectile_count": [4, 4, 4, 6], "spread": 7,
		"pierce": 2, "pierce_falloff": 30, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_damage", "value": 30}]},
	{"id": "burst_rifle", "name": "三連銃", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "weapon": {
		"scaling": {"ranged_damage": 100}, "damage": [4, 6, 9, 13, 19], "burst": 3,
		"range": 380, "knockback": 3, "projectile_count": 1, "pierce": 0, "life_steal": 0}},
	{"id": "smg", "name": "短機関銃", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 2), "weapon": {
		"scaling": {"ranged_damage": [50, 55, 60, 70]}, "damage": [5, 7, 9, 12], "burst": 4,
		"range": 320, "knockback": 0, "projectile_count": 1, "spread": 10, "pierce": 0, "life_steal": 0}},
	{"id": "revolver", "name": "リボルバー", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 2), "weapon": {
		"scaling": {"ranged_damage": 100}, "damage": [17, 24, 35, 50],
		"range": 360, "knockback": 6, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_damage", "value": 25}]},
	{"id": "lightning_shiv", "name": "雷の小刀", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(1, 2), "weapon": {"skill": "strike",
		"scaling": {"melee_damage": 80, "elemental_damage": [50, 60, 70, 85]}, "damage": [16, 23, 31, 43],
		"range": 230, "knockback": 2, "projectile_count": 1, "pierce": 0, "life_steal": 0}, "effects": [
		{"type": "flat", "stat": "crit_chance", "value": 5},
		{"type": "flat", "stat": "crit_damage", "value": 50}]},
	{"id": "leather_armor", "name": "革の鎧", "slot": "armor", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "defense", "value": [1, 2, 3, 5, 7]}]},
	{"id": "robe", "name": "ローブ", "slot": "armor", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "dodge", "value": [8, 11, 15, 20, 26]}]},
	{"id": "chainmail", "name": "鎖帷子", "slot": "armor", "from_rarity": "uncommon", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "defense", "value": [4, 5, 7, 10]},
		{"type": "more", "stat": "move_speed", "value": -10}]},
	{"id": "iron_ring", "name": "鉄の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "flat", "stat": "hp", "value": [10, 20, 35, 55, 80]}]},
	{"id": "ruby_ring", "name": "紅玉の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "flat", "stat": "attack", "value": [8, 14, 22, 32, 45]}]},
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
	item.weapon = _at_rarity(base.get("weapon", {}), base, rarity)
	if not item.weapon.is_empty():
		# 戦闘中に武器の絵を出すため、どの種類の武器かも持たせる
		item.weapon["base_id"] = base["id"]
		item.weapon["skill"] = item.weapon.get("skill", "shot")
	return item


## base が出るレアリティ。低い順。
static func rarities_of(base: Dictionary) -> Array:
	return Item.RARITIES.slice(Item.RARITIES.find(base["from_rarity"]))


## base の効果の、rarity での値。0 になった効果は除く。
static func _effects_for(base: Dictionary, rarity: String) -> Array:
	return base.get("effects", []).map(func(e: Dictionary): return _at_rarity(e, base, rarity)) \
		.filter(func(e: Dictionary): return e["value"] != 0)


## values の、レアリティごとの配列から rarity の値を選んだもの。
static func _at_rarity(values: Dictionary, base: Dictionary, rarity: String) -> Dictionary:
	var index := rarities_of(base).find(rarity)
	var result := values.duplicate()
	for key in result:
		if result[key] is Array:
			result[key] = result[key][index]
		elif result[key] is Dictionary:
			result[key] = _at_rarity(result[key], base, rarity)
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
