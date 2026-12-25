extends RefCounted
## 難しさの調整用（ヘッドレスで動く）。自動操縦でランを RUNS 回（既定 10）通しで遊び、ウェーブごとの到達・クリアの数と、
## ウェーブの始めの DPM と必要 DPM の比、画面上の敵の最大数、撃破数と落ちたアイテムの数（どちらも平均）を出す。
## 自動操縦: ウェーブの合間はスキルポイントを強くなるノードに振り（DPM と HP を見る）、DPM が上がる武器と空いた欄の防具・指輪を装備し、
## クレジットで EXP を買う。戦闘中は近い敵と敵の弾から離れ、周りに敵がいなければ落ちたアイテムを拾いに行く。
## ランごとにシード（SEED から1ずつ増やす）でツリーを作り直す。遊んでいる途中のセーブは上書きしない。

const STEP := 1.0 / 60.0
## この距離より近い敵から離れる
const AVOID_RADIUS := 260.0
## この距離に敵がいなければアイテムを拾いに行く
const SAFE_RADIUS := 220.0
## 壁から離れる力が掛かり始める距離
const WALL_MARGIN := 120.0


func run(scene: Node) -> void:
	var runs := int(OS.get_environment("RUNS")) if OS.has_environment("RUNS") else 10
	var first_seed := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	RunSave.path = "user://simulate_run.json"
	scene._stage_view.set_physics_process(false)
	var reached := {}
	var cleared := {}
	var ratios := {}
	var peaks := {}
	var kills := {}
	var items := {}
	for number in range(1, StageRoute.LENGTH + 1):
		reached[number] = 0
		cleared[number] = 0
		ratios[number] = []
		peaks[number] = 0
		kills[number] = []
		items[number] = []
	var finished_runs := 0
	for r in runs:
		seed(first_seed + r)
		scene._seed_edit.text = str(first_seed + r)
		scene._generate()
		while true:
			_prepare(scene)
			var number: int = scene._stage_number
			reached[number] += 1
			scene._start_stage()
			var stage: Stage = scene._stage_view.stage
			ratios[number].append(stage.dpm(3) / Stage.required_dpm(number))
			var peak := 0
			while stage.state == Stage.State.PLAYING:
				stage.step(STEP, _steer(stage))
				peak = maxi(peak, stage.enemies.size())
			peaks[number] = maxi(peaks[number], peak)
			kills[number].append(stage.kills)
			items[number].append(stage.items_dropped)
			var won := stage.state == Stage.State.CLEARED
			if won:
				cleared[number] += 1
			scene._on_stage_finished(stage)
			if not won:
				break
			if StageRoute.is_last(number):
				finished_runs += 1
				break
	RunSave.remove()
	RunSave.path = RunSave.DEFAULT_PATH
	print("[sim] ラン %d 回（シード %d〜）　完走 %d 回" % [runs, first_seed, finished_runs])
	print("[sim] ウェーブ　到達　クリア　DPM/必要（敵3体・平均）　画面上の最大　撃破　アイテム")
	for number in range(1, StageRoute.LENGTH + 1):
		print("[sim] %2d　　%3d　　%3d　　%.2f　　%d　　%.0f　　%.1f" % [number, reached[number], cleared[number],
			_average(ratios[number]), peaks[number], _average(kills[number]), _average(items[number])])


func _average(list: Array) -> float:
	return 0.0 if list.is_empty() else float(list.reduce(func(a, b): return a + b)) / list.size()


## ウェーブの合間の自動操縦: EXP を買い、ポイントを振り、装備を替える。
func _prepare(scene: Node) -> void:
	var shop: Shop = scene._shop
	while shop.can_buy_exp():
		scene._allocation.points += shop.buy_exp(scene._level)
	var allocation: SkillAllocation = scene._allocation
	while allocation.points > 0:
		var best: SkillNode = null
		var best_score := -INF
		var base := _score(scene, allocation.all_effects())
		for node in allocation.tree.nodes:
			if not allocation.can_unlock(node.id):
				continue
			var score := _score(scene, allocation.all_effects() + node.effects) - base + randf() * 0.01
			if score > best_score:
				best_score = score
				best = node
		if best == null:
			break
		allocation.unlock(best.id)
		scene._slot_new_skills()
	_equip(scene)
	scene._refresh_skills()
	scene._refresh_status()


## 強さの見積もり: 敵3体に当てたときの DPM（スキル列は武器のスキルと覚えたスキル）と最大HP・防御力・回避。
func _score(scene: Node, effects: Array) -> float:
	var skills := [scene._resolve_skill(Skills.WEAPON)]
	for effect in effects:
		if effect["type"] == "skill" and skills.size() < Skills.SLOT_COUNT and not skills.has(effect["skill"]):
			skills.append(effect["skill"])
	var stats := Stats.calculate(effects)
	var dpm := Dpm.total(effects, scene._equipment.weapons(), skills, 3)
	return log(maxf(dpm, 1.0)) + log(maxf(stats["hp"], 1.0)) * 0.6 + stats["defense"] * 0.02 + stats["dodge"] * 0.01


## インベントリの武器のうち DPM が上がるものを装備し、空いている防具・指輪の欄を埋める。
func _equip(scene: Node) -> void:
	var equipment: Equipment = scene._equipment
	var inventory: Inventory = scene._inventory
	for item in inventory.items.duplicate():
		if item.slot == "weapon":
			for slot in equipment.slots_for(item):
				var before := _weapon_dpm(scene)
				var old := equipment.get_item(slot)
				if not equipment.equip(item, inventory, slot):
					continue
				scene._allocation.extra_sources = equipment.sources()
				if _weapon_dpm(scene) > before:
					break
				# 弱くなったので戻す
				if old != null:
					equipment.equip(old, inventory, slot)
				else:
					equipment.unequip(slot, inventory)
				scene._allocation.extra_sources = equipment.sources()
		else:
			for slot in equipment.slots_for(item):
				if equipment.get_item(slot) == null:
					equipment.equip(item, inventory, slot)
					break
	scene._allocation.extra_sources = equipment.sources()


func _weapon_dpm(scene: Node) -> float:
	var skills: Array = scene._skills.filter(func(s: String): return s != "").map(scene._resolve_skill)
	return Dpm.total(scene._allocation.all_effects(), scene._equipment.weapons(), skills, 3)


## 戦闘中の自動操縦: 近い敵と敵の弾から離れ、壁に寄りすぎない。周りが安全なら落ちたアイテムに向かう。
func _steer(stage: Stage) -> Vector2:
	var p := stage.player_position
	var force := Vector2.ZERO
	var nearest := INF
	for enemy in stage.enemies:
		var away := p - enemy.position
		var distance := away.length()
		nearest = minf(nearest, distance)
		if distance < AVOID_RADIUS:
			force += away.normalized() * pow(AVOID_RADIUS / maxf(distance, 8.0), 2)
	for projectile in stage.enemy_projectiles:
		var away := p - projectile.position
		if away.length() < 150.0:
			force += away.normalized() * 6.0
	var size := Stage.ARENA_SIZE
	force.x += pow(maxf(WALL_MARGIN - p.x, 0.0) / WALL_MARGIN, 2) * 8.0 - pow(maxf(p.x - (size.x - WALL_MARGIN), 0.0) / WALL_MARGIN, 2) * 8.0
	force.y += pow(maxf(WALL_MARGIN - p.y, 0.0) / WALL_MARGIN, 2) * 8.0 - pow(maxf(p.y - (size.y - WALL_MARGIN), 0.0) / WALL_MARGIN, 2) * 8.0
	if nearest > SAFE_RADIUS and not stage.drops.is_empty():
		var target: Vector2 = stage.drops[0].position
		for drop in stage.drops:
			if p.distance_to(drop.position) < p.distance_to(target):
				target = drop.position
		force += p.direction_to(target) * 2.0
	return force.normalized() if force.length() > 0.05 else Vector2.ZERO
