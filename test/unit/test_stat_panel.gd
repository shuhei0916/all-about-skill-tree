extends GutTest

var panel: StatPanel


func before_each():
	panel = add_child_autofree(StatPanel.new())
	watch_signals(panel)


func test_行にカーソルを合わせるとそのステータスを知らせる():
	for control in panel.row_controls("attack"):
		assert_eq(control.mouse_filter, Control.MOUSE_FILTER_STOP, "アイコンや文字の上でもホバーを拾う")

	panel.row_controls("attack")[1].mouse_entered.emit()

	assert_signal_emitted_with_parameters(panel, "stat_hovered", ["attack"])


func test_行から外れると空のステータスを知らせる():
	panel.row_controls("defense")[2].mouse_entered.emit()

	panel.row_controls("defense")[2].mouse_exited.emit()

	assert_signal_emitted_with_parameters(panel, "stat_hovered", [""])


func test_分類の見出しごとにステータスを並べる():
	for group in Stats.GROUPS:
		var header: Label = panel._group_labels[group["label"]]
		assert_eq(header.text, group["label"])
		for stat in group["stats"]:
			assert_eq(panel.row_controls(stat)[1].text, Stats.LABELS[stat])


func test_武器に加わるステータスは上乗せの分を出す():
	panel.show_stats(Stats.calculate([{"type": "flat", "stat": "attack", "value": 3}]))

	assert_eq(panel._value_labels["attack"].text, "+3%")
	assert_eq(panel._value_labels["hp"].text, "100")


func test_分類の見出しは行より大きな文字で目立たせる():
	for group in Stats.GROUPS:
		var header: Label = panel._group_labels[group["label"]]
		assert_gte(header.get_theme_font_size("font_size"), StatPanel.FONT_SIZE + 3, group["label"])
