extends Node
## Game controller: split-screen setup, round timer, win conditions.
## Hooks into the COGS Party launcher through the MiniGameManager node.

const GAME_TIME := 180.0
const COUNTDOWN := 3.0
const LEVEL_WIDTH := 640.0
const PLAYER_COLORS := [Color("e05050"), Color("4f7fe0")]
## COGS Party points by placing: 1st, 2nd. Tied players share the higher placing.
const PARTY_POINTS := [3, 1]

enum State { WAITING, COUNTDOWN, PLAYING, OVER }

@onready var mini_game_manager: MiniGameManager = $MiniGameManager

var state := State.WAITING
var time_left := GAME_TIME
var countdown := COUNTDOWN
var players: Array[Player] = []
var cameras: Array[Camera2D] = []
var hud: Hud


func _ready() -> void:
	_setup_input()
	mini_game_manager.game_started.connect(_on_game_started)


## Called by MiniGameManager once the launcher's save file (or dummy data) is loaded.
func _on_game_started(player_data: Array) -> void:

	# --- split screen: two SubViewports sharing one 2D world ---
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 4)
	add_child(hbox)

	var viewports: Array[SubViewport] = []
	for i in 2:
		var container := SubViewportContainer.new()
		container.stretch = true
		container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hbox.add_child(container)
		var vp := SubViewport.new()
		container.add_child(vp)
		viewports.append(vp)

	var world := Node2D.new()
	world.name = "World"
	var backdrop := Node2D.new()
	backdrop.set_script(preload("res://scripts/backdrop.gd"))
	world.add_child(backdrop)
	viewports[0].add_child(world)
	viewports[1].world_2d = viewports[0].world_2d

	var summit_y := LevelGenerator.build(world, LEVEL_WIDTH)
	backdrop.width = LEVEL_WIDTH
	backdrop.top_y = summit_y
	backdrop.wall = LevelGenerator.WALL

	for i in 2:
		var p := Player.new()
		p.player_id = i + 1
		p.prefix = "p%d_" % (i + 1)
		p.color = player_data[i].color if i < player_data.size() else PLAYER_COLORS[i]
		p.position = Vector2(LEVEL_WIDTH * (0.35 + 0.3 * i), -Player.SIZE.y / 2.0)
		p.summit_reached.connect(_on_summit_reached)
		world.add_child(p)
		players.append(p)

		var cam := Camera2D.new()
		cam.limit_left = 0
		cam.limit_right = int(LEVEL_WIDTH)
		cam.limit_bottom = 80
		cam.limit_top = int(summit_y - 600)
		cam.position_smoothing_enabled = true
		cam.position_smoothing_speed = 8.0
		cam.position = p.position
		viewports[i].add_child(cam)
		cameras.append(cam)

	hud = Hud.new()
	add_child(hud)
	hud.play_again.connect(func(): get_tree().reload_current_scene())
	hud.quit.connect(_submit_results)
	state = State.COUNTDOWN


func _process(delta: float) -> void:
	if state == State.WAITING:
		return
	for i in 2:
		cameras[i].position = players[i].position + Vector2(0, -80)

	match state:
		State.COUNTDOWN:
			countdown -= delta
			hud.show_center(str(ceili(countdown)) if countdown > 0.0 else "CLIMB!")
			if countdown <= 0.0:
				state = State.PLAYING
				for p in players:
					p.frozen = false
				get_tree().create_timer(0.8).timeout.connect(func():
					if state == State.PLAYING: hud.show_center(""))
		State.PLAYING:
			time_left -= delta
			if time_left <= 0.0:
				time_left = 0.0
				_end_game("Time's up!")

	hud.update_live(players, time_left)


func _on_summit_reached(player: Player) -> void:
	if state == State.PLAYING:
		_end_game("Player %d reached the summit!" % player.player_id)


func _end_game(reason: String) -> void:
	state = State.OVER
	for p in players:
		p.frozen = true
	hud.show_final(players, reason, _party_points())


## Party points per player index, ranked by in-game score.
func _party_points() -> Array[int]:
	var pts: Array[int] = []
	for p in players:
		var place := 0
		for other in players:
			if other.score() > p.score():
				place += 1
		pts.append(PARTY_POINTS[mini(place, PARTY_POINTS.size() - 1)])
	return pts


## Hands results to the launcher and quits (MiniGameManager.end_game quits the app).
func _submit_results() -> void:
	var pts := _party_points()
	var results := []
	for i in players.size():
		results.append({"player": i, "points": pts[i]})
	mini_game_manager.end_game(results)


func _setup_input() -> void:
	# InputMap persists across scene reloads, so only add once.
	if InputMap.has_action("p1_jump"):
		return
	var keys := {
		"p1_left": [KEY_A], "p1_right": [KEY_D], "p1_jump": [KEY_W], "p1_checkpoint": [KEY_S],
		"p2_left": [KEY_LEFT], "p2_right": [KEY_RIGHT], "p2_jump": [KEY_UP], "p2_checkpoint": [KEY_DOWN],
	}
	for action in keys:
		InputMap.add_action(action, 0.3)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)

	# Gamepads: device 0 -> P1, device 1 -> P2
	for i in 2:
		var pre := "p%d_" % (i + 1)
		_add_joy_button(pre + "jump", i, JOY_BUTTON_A)
		_add_joy_button(pre + "checkpoint", i, JOY_BUTTON_B)
		_add_joy_button(pre + "left", i, JOY_BUTTON_DPAD_LEFT)
		_add_joy_button(pre + "right", i, JOY_BUTTON_DPAD_RIGHT)
		_add_joy_axis(pre + "left", i, -1.0)
		_add_joy_axis(pre + "right", i, 1.0)


func _add_joy_button(action: String, device: int, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_joy_axis(action: String, device: int, dir: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = JOY_AXIS_LEFT_X
	ev.axis_value = dir
	InputMap.action_add_event(action, ev)
