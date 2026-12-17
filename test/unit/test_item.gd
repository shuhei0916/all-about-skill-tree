extends GutTest


func _bow() -> Item:
	var item := Item.new()
	item.base_name = "短弓"
	item.implicits = [{"type": "flat", "stat": "range", "value": 60}]
	return item


func test_アイテムの効果は暗黙の効果と接辞の効果を合わせたもの():
	var item := _bow()
	item.affixes = [
		{"id": "attack_flat", "kind": "prefix", "name": "鋭い", "effect": {"type": "flat", "stat": "attack", "value": 3}},
		{"id": "speed_increased", "kind": "suffix", "name": "疾風の", "effect": {"type": "increased", "stat": "speed", "value": 8}},
	]

	assert_eq(item.effects(), [
		{"type": "flat", "stat": "range", "value": 60},
		{"type": "flat", "stat": "attack", "value": 3},
		{"type": "increased", "stat": "speed", "value": 8},
	])
