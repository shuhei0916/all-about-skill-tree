extends RefCounted
## 見た目確認用。インベントリに武器を1種類ずつ並べ、効果を出力する。新しい武器から順に入れ、入りきらないものは出さない。


func run(scene: Node) -> void:
	var rarity := OS.get_environment("RARITY") if OS.has_environment("RARITY") else "legendary"
	var stage := Stage.new([], 1, 1)
	stage.state = Stage.State.CLEARED
	var weapons := ItemGenerator.BASES.filter(func(b: Dictionary): return b["slot"] == "weapon" and ItemGenerator.rarities_of(b).has(rarity))
	weapons.reverse()
	for base in weapons.slice(0, 10):
		var item := ItemGenerator.create(base["id"], rarity)
		stage.loot.append(item)
		print("[scenario] %s: %s" % [item.base_name, Stats.describe(item.effects).replace("\n", " / ")])
	await scene._on_stage_finished(stage)
