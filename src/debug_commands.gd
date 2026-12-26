class_name DebugCommands
extends RefCounted
## 開発用のコマンド（マインクラフトのコマンドに倣う）。開発中の実行（OS.is_debug_build）だけで使う。
## コマンド欄（DebugConsole）に打つか、起動の引数 --cmd="give burst_rifle rare;wave 6" で渡す。

## コマンド -> 書き方と説明
const COMMANDS := {
	"give": "give <種類> [レアリティ]　アイテムをインベントリに入れる",
	"wave": "wave <番号>　次に遊ぶウェーブを変える",
	"skill": "skill <スキル> [枠]　スキル列の枠（1〜4。省くと2）にスキルを入れる。ツリーで取っていなくてもよい",
	"points": "points <数>　スキルポイントを足す",
	"credits": "credits <数>　クレジットを足す",
	"god": "god　無敵を切り替える（次のウェーブから）",
	"help": "help　コマンドの一覧",
}


## line を実行し、結果の文を返す。main は Main。
static func run(main: Node, line: String) -> String:
	var words := line.strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var result := ""
	match words[0]:
		"give":
			result = _give(main, words)
		"skill":
			result = _skill(main, words)
		"wave":
			main._stage_number = clampi(_number(words), 1, StageRoute.LENGTH)
			result = "次のウェーブを %d にした" % main._stage_number
		"points":
			main._allocation.points += _number(words)
			result = "スキルポイント +%d" % _number(words)
		"credits":
			main._shop.credits += _number(words)
			result = "クレジット +%d" % _number(words)
		"god":
			main._god = not main._god
			result = "無敵にした（次のウェーブから）" if main._god else "無敵を解除した"
		_:
			return "\n".join(COMMANDS.values())
	main._refresh_status()
	main._inventory_view.queue_redraw()
	main._autosave()
	return result


## 起動の引数 args のうち --cmd= の中身を、; で区切って順に実行する。
static func run_args(main: Node, args: PackedStringArray) -> void:
	for arg in args:
		if arg.begins_with("--cmd="):
			for line in arg.trim_prefix("--cmd=").split(";", false):
				print("[cmd] %s → %s" % [line, run(main, line)])


static func _number(words: PackedStringArray) -> int:
	return int(words[1]) if words.size() > 1 else 0


static func _give(main: Node, words: PackedStringArray) -> String:
	var base := ItemGenerator.find_base(words[1] if words.size() > 1 else "")
	if base.is_empty():
		return "知らないアイテム: %s" % (words[1] if words.size() > 1 else "")
	var rarity: String = words[2] if words.size() > 2 else ItemGenerator.rarities_of(base)[0]
	if not ItemGenerator.rarities_of(base).has(rarity):
		return "%s は %s では出ない（%s）" % [base["id"], rarity, " ".join(ItemGenerator.rarities_of(base))]
	var item := ItemGenerator.create(base["id"], rarity)
	if not main._inventory.add(item):
		return "インベントリに空きがない"
	return "%s（%s）をインベントリに入れた" % [item.base_name, Item.RARITY_LABELS[rarity]]


## スキル列の枠に、ツリーで取っていないスキルも入れる（試すため）。枠の番号は1から
static func _skill(main: Node, words: PackedStringArray) -> String:
	var skill := words[1] if words.size() > 1 else ""
	if not _skill_names().has(skill):
		return "知らないスキル: %s（%s）" % [skill, " ".join(_skill_names())]
	var slot := int(words[2]) if words.size() > 2 else 2
	if slot < 1 or slot > main._skills.size():
		return "枠は 1〜%d" % main._skills.size()
	main._skills[slot - 1] = skill
	main._refresh_skills()
	return "%d番目の枠を %s にした" % [slot, Skills.label(main._resolve_skill(skill))]


## skill コマンドで入れられるもの: ツリーのスキル・ポーション・武器の初期スキルの枠
static func _skill_names() -> Array:
	return Skills.DEFS.keys() + Skills.BASIC_SKILLS.keys() + [Skills.WEAPON]


## line の最後の語の候補。1語目はコマンド、give の2語目はアイテムの種類、3語目はその種類のレアリティ、skill の2語目はスキル。
static func candidates(line: String) -> Array:
	var words := line.split(" ")
	var last := words[-1]
	var options := []
	match words.size():
		1:
			options = COMMANDS.keys()
		2:
			if words[0] == "give":
				options = ItemGenerator.BASES.map(func(b: Dictionary): return b["id"])
			elif words[0] == "skill":
				options = _skill_names()
		3:
			var base := ItemGenerator.find_base(words[1])
			if words[0] == "give" and not base.is_empty():
				options = ItemGenerator.rarities_of(base)
	return options.filter(func(o: String): return o.begins_with(last))


## Tab での補完。候補が1つならそれで埋めて空白を足し、複数なら共通の続きまで埋める。
static func complete(line: String) -> String:
	var options := candidates(line)
	if options.is_empty():
		return line
	var head := line.substr(0, line.rfind(" ") + 1)
	if options.size() == 1:
		return head + options[0] + " "
	var common: String = options[0]
	for option in options:
		while not option.begins_with(common):
			common = common.left(-1)
	return head + common if common.length() > line.length() - head.length() else line
