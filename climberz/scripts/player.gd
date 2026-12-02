class_name Player
extends CharacterBody2D
## Platformer player. Placeholder art: a colored square with circle eyes.

signal summit_reached(player: Player)

const SIZE := Vector2(24, 24)
const SPEED := 280.0
const ACCEL := 2400.0
const JUMP_VELOCITY := -640.0
const GRAVITY := 1500.0
const MAX_FALL := 900.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12

const PX_PER_METER := 32.0
const POINTS_PER_METER := 10
const CHECKPOINT_PENALTY := 30
const SUMMIT_BONUS := 500

var player_id := 1
var color := Color.RED
var prefix := "p1_"
## When frozen, input is ignored (countdown / game over).
var frozen := true

var start_y := 0.0
var max_height_px := 0.0
var checkpoints_used := 0
var summited := false
var has_checkpoint := false
var checkpoint_pos := Vector2.ZERO

var _coyote := 0.0
var _jump_buffer := 0.0
var _facing := 1.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1  # world only: players pass through each other
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	add_child(shape)
	start_y = global_position.y


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	var dir := 0.0
	if not frozen:
		dir = Input.get_axis(prefix + "left", prefix + "right")
	velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
	if dir != 0.0:
		_facing = signf(dir)

	_coyote = COYOTE_TIME if is_on_floor() else _coyote - delta
	if not frozen and Input.is_action_just_pressed(prefix + "jump"):
		_jump_buffer = JUMP_BUFFER
	else:
		_jump_buffer -= delta

	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
	# variable jump height: release early for a short hop
	if not frozen and Input.is_action_just_released(prefix + "jump") and velocity.y < 0.0:
		velocity.y *= 0.5

	if not frozen and Input.is_action_just_pressed(prefix + "checkpoint"):
		use_checkpoint()

	move_and_slide()

	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col.get_normal().y < -0.5:
			var other := col.get_collider()
			if other is Platform:
				other.on_player_landed(self)

	max_height_px = maxf(max_height_px, start_y - global_position.y)
	queue_redraw()


func activate_checkpoint(pos: Vector2) -> void:
	# Always keep the highest checkpoint reached.
	if not has_checkpoint or pos.y < checkpoint_pos.y:
		checkpoint_pos = pos
		has_checkpoint = true


func can_use_checkpoint() -> bool:
	# Only worth it (and only allowed) if you're meaningfully below it.
	return has_checkpoint and global_position.y > checkpoint_pos.y + 40.0


func use_checkpoint() -> void:
	if not can_use_checkpoint():
		return
	global_position = checkpoint_pos
	velocity = Vector2.ZERO
	checkpoints_used += 1


func reach_summit() -> void:
	if summited:
		return
	summited = true
	summit_reached.emit(self)


func height_meters() -> float:
	return max_height_px / PX_PER_METER


func score() -> int:
	var s := int(height_meters() * POINTS_PER_METER)
	s -= checkpoints_used * CHECKPOINT_PENALTY
	if summited:
		s += SUMMIT_BONUS
	return maxi(s, 0)


func _draw() -> void:
	var half := SIZE / 2.0
	draw_rect(Rect2(-half, SIZE), color)
	draw_rect(Rect2(-half, SIZE), color.darkened(0.5), false, 2.0)
	# eyes look in facing direction
	for ex in [-5.0, 5.0]:
		var p := Vector2(ex + _facing * 3.0, -3.0)
		draw_circle(p, 3.5, Color.WHITE)
		draw_circle(p + Vector2(_facing * 1.5, 0), 1.8, Color.BLACK)
	# name tag
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-10, -half.y - 6), "P%d" % player_id,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color.lightened(0.4))
