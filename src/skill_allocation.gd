class_name SkillAllocation
extends RefCounted
## スキルツリー上でどのノードをアンロックしたかと、残りのスキルポイントを管理する。

var tree: SkillTree
var points: int
## 名前のないノードの出どころとしての名前
const UNNAMED_SOURCE := "スキルツリー"

## 装備のような、ツリーの外から足される効果の出どころ（{"label": 名前, "effects": 効果}）
var extra_sources: Array = []
var _unlocked := {}


func _init(p_tree: SkillTree, p_points: int) -> void:
	tree = p_tree
	points = p_points
	_unlocked[tree.root().id] = true


func is_unlocked(id: int) -> bool:
	return _unlocked.has(id)


func can_unlock(id: int) -> bool:
	return points > 0 \
		and not is_unlocked(id) \
		and is_unlocked(tree.get_node(id).parent_id)


## id のノードを取得できない理由。取得できるときや取得済みのときは ""。
func unlock_error(id: int) -> String:
	if is_unlocked(id) or can_unlock(id):
		return ""
	if not is_unlocked(tree.get_node(id).parent_id):
		return "隣のノードを先に取得してください"
	return "スキルポイントが足りません"


func unlock(id: int) -> bool:
	if not can_unlock(id):
		return false
	_unlocked[id] = true
	points -= 1
	return true


## 保存してあった取得済みのノードを、ポイントを使わずに戻す。ツリーにない id は無視する。
func restore_unlocked(ids: Array) -> void:
	for node in tree.nodes:
		if ids.has(node.id):
			_unlocked[node.id] = true


func unlocked_nodes() -> Array[SkillNode]:
	return tree.nodes.filter(func(n: SkillNode): return is_unlocked(n.id))


## アンロック済みノードと、ツリーの外の効果をすべて反映したステータスを返す。
func stats() -> Dictionary:
	return Stats.calculate(all_effects())


## アンロック済みノードの効果と、ツリーの外の効果。ウェーブにはこれを渡す。
func all_effects() -> Array:
	var effects := unlocked_effects()
	for source in extra_sources:
		effects.append_array(source["effects"])
	return effects


## 効果の出どころ（{"label": 名前, "effects": 効果}）。取得したノード、ツリーの外の順。
## 名前のないノードは UNNAMED_SOURCE とする。ステータスの内訳に使う。
func sources() -> Array:
	var result := []
	for node in unlocked_nodes():
		if not node.effects.is_empty():
			result.append({"label": node.name if node.name != "" else UNNAMED_SOURCE, "effects": node.effects})
	return result + extra_sources


func unlocked_effects() -> Array:
	var effects := []
	for node in unlocked_nodes():
		effects.append_array(node.effects)
	return effects
