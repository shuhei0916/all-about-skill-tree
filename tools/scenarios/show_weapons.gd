extends RefCounted
## 見た目確認用。インベントリに武器を1種類ずつ並べ、効果を出力する。新しい武器から順に入れ、入りきらないものは出さない。


func run(scene: Node) -> void:
	var level := int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 10
	var stage := Stage.new([], 1, 1)
	stage.state = Stage.State.CLEARED
	var weapons := ItemGenerator.BASES.filter(func(b: Dictionary): return b["slot"] == "weapon")
	weapons.reverse()
	for base in weapons.slice(0, 10):
		var item := ItemGenerator.create(base["id"])
		item.item_level = level
		item.implicits = ItemGenerator.implicits_for(base, level)
		stage.loot.append(item)
		print("[scenario] %s: %s" % [item.base_name, Stats.describe(item.effects()).replace("\n", " / ")])
	await scene._on_stage_finished(stage)
	scene._show_page(true)
