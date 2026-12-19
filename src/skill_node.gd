class_name SkillNode
extends RefCounted

var id: int
var parent_id: int
var depth: int
## "root" / "small" / "notable" / "keystone"
var kind: String
## キーストーンなど、固有の名前を持つノードの名前
var name := ""
## 系統（Archetype.NAMES のどれか）。ルートと、系統のない古いツリーのノードは ""
var archetype := ""
## 遺伝子（ステータス名2つ）。1つ目は見えている親、2つ目は見えない親から受け継いだもの。ルートと古いツリーのノードは空
var genes: Array[String] = []
## このノードの相手（子のもう片方の親）の遺伝子。画面には出さない。子のないノードは空
var partner_genes: Array[String] = []
var position := Vector2.ZERO
## 効果の配列。各要素は {"type": "flat"|"increased"|"more", "stat": ステータス名, "value": 整数}
var effects: Array[Dictionary] = []


func _init(p_id: int, p_parent_id: int, p_depth: int) -> void:
	id = p_id
	parent_id = p_parent_id
	depth = p_depth
	kind = "root" if parent_id == -1 else "small"
