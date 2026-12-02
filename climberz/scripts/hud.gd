class_name Hud
extends CanvasLayer
## Live scores (top-left / top-right), timer, countdown, and final scoreboard.

signal play_again
signal quit

var _p1_label: Label
var _p2_label: Label
var _timer_label: Label
var _center_label: Label
var _final_panel: PanelContainer
var _final_box: VBoxContainer


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_p1_label = _make_label(root, 20, HORIZONTAL_ALIGNMENT_LEFT)
	_p1_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_p1_label.position = Vector2(12, 8)

	_p2_label = _make_label(root, 20, HORIZONTAL_ALIGNMENT_RIGHT)
	_p2_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_p2_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_p2_label.offset_left = -300
	_p2_label.offset_right = -12
	_p2_label.offset_top = 8

	_timer_label = _make_label(root, 32, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.offset_left = -100
	_timer_label.offset_right = 100
	_timer_label.offset_top = 8

	_center_label = _make_label(root, 96, HORIZONTAL_ALIGNMENT_CENTER)
	_center_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var hint := _make_label(root, 14, HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -500
	hint.offset_right = 500
	hint.offset_top = -28
	hint.text = "P1: A/D move · W jump · S checkpoint        P2: ←/→ move · ↑ jump · ↓ checkpoint"

	_build_final_panel(root)


func _make_label(parent: Control, size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func update_live(players: Array[Player], time_left: float) -> void:
	_p1_label.text = _player_text(players[0])
	_p2_label.text = _player_text(players[1])
	_p1_label.add_theme_color_override("font_color", players[0].color.lightened(0.3))
	_p2_label.add_theme_color_override("font_color", players[1].color.lightened(0.3))
	var secs := ceili(maxf(time_left, 0.0))
	_timer_label.text = "%d:%02d" % [secs / 60, secs % 60]
	_timer_label.add_theme_color_override("font_color",
			Color("ff5050") if time_left <= 10.0 else Color.WHITE)


func _player_text(p: Player) -> String:
	var cp := "ready" if p.can_use_checkpoint() else ("set" if p.has_checkpoint else "none")
	return "P%d  %d pts\n%.1f m · CP used %d\ncheckpoint: %s" % [
		p.player_id, p.score(), p.height_meters(), p.checkpoints_used, cp]


func show_center(text: String) -> void:
	_center_label.text = text


func show_final(players: Array[Player], reason: String, party_points: Array[int]) -> void:
	_center_label.text = ""
	for c in _final_box.get_children():
		c.queue_free()

	var a := players[0].score()
	var b := players[1].score()
	var title := "TIE!"
	if a != b:
		title = "PLAYER %d WINS!" % (1 if a > b else 2)
	_add_row_label(title, 40, Color("ffd34d"))
	_add_row_label(reason, 18, Color(0.85, 0.85, 0.85))

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	_final_box.add_child(grid)
	for h in ["", "Height", "Checkpoints", "Summit", "Score", "Party pts"]:
		_grid_cell(grid, h, Color(0.7, 0.7, 0.7))
	for p in players:
		_grid_cell(grid, "P%d" % p.player_id, p.color.lightened(0.3))
		_grid_cell(grid, "%.1f m (+%d)" % [p.height_meters(), int(p.height_meters() * Player.POINTS_PER_METER)])
		_grid_cell(grid, "%d (-%d)" % [p.checkpoints_used, p.checkpoints_used * Player.CHECKPOINT_PENALTY])
		_grid_cell(grid, "+%d" % Player.SUMMIT_BONUS if p.summited else "-")
		_grid_cell(grid, str(p.score()), Color.WHITE, 24)
		_grid_cell(grid, "+%d" % party_points[p.player_id - 1], Color("ffd34d"), 24)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	_final_box.add_child(buttons)
	var again := Button.new()
	again.text = "Play Again"
	again.custom_minimum_size = Vector2(160, 44)
	again.pressed.connect(func(): play_again.emit())
	buttons.add_child(again)
	var q := Button.new()
	q.text = "Finish"
	q.custom_minimum_size = Vector2(160, 44)
	q.pressed.connect(func(): quit.emit())
	buttons.add_child(q)

	_final_panel.visible = true
	again.grab_focus.call_deferred()


func _add_row_label(text: String, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	_final_box.add_child(l)


func _grid_cell(grid: GridContainer, text: String, col := Color.WHITE, size := 18) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	grid.add_child(l)


func _build_final_panel(root: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_final_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.94)
	style.border_color = Color("ffd34d")
	style.set_border_width_all(4)
	style.set_content_margin_all(28)
	_final_panel.add_theme_stylebox_override("panel", style)
	_final_panel.visible = false
	center.add_child(_final_panel)

	_final_box = VBoxContainer.new()
	_final_box.add_theme_constant_override("separation", 16)
	_final_panel.add_child(_final_box)
