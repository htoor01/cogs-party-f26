extends Node2D
## Sky gradient, side walls and height markers (placeholder art).

var width := 640.0
var top_y := -7000.0
var wall := 16.0


func _draw() -> void:
	var bottom := 200.0
	var top := top_y - 800.0
	var band := 50.0
	var low := Color("8fd3ff")
	var high := Color("2a1f4f")
	var yy := bottom
	while yy > top:
		var t := clampf((bottom - yy) / (bottom - top), 0.0, 1.0)
		draw_rect(Rect2(0, yy - band, width, band + 1), low.lerp(high, t))
		yy -= band

	# height markers every 10 m
	var font := ThemeDB.fallback_font
	var step := Player.PX_PER_METER * 10.0
	var my := -step
	while my > top_y - step:
		draw_line(Vector2(wall, my), Vector2(wall + 14, my), Color(1, 1, 1, 0.5), 2.0)
		draw_string(font, Vector2(wall + 18, my + 5), "%dm" % int(-my / Player.PX_PER_METER),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
		my -= step

	# walls
	var wall_col := Color("3a3a48")
	draw_rect(Rect2(0, top, wall, bottom - top), wall_col)
	draw_rect(Rect2(width - wall, top, wall, bottom - top), wall_col)
