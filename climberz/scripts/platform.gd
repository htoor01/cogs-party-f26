class_name Platform
extends StaticBody2D
## A one-way platform. Position is the CENTER-TOP of the platform surface.
## Placeholder art: drawn rectangles/circles in _draw().

enum Kind { NORMAL, FRAGILE, CHECKPOINT, SUMMIT, GROUND }

const THICKNESS := 16.0
const BREAK_TIME := 1.2     # seconds standing before a fragile platform breaks
const RESPAWN_TIME := 4.0   # seconds before a broken platform comes back

const COLORS := {
	Kind.NORMAL: Color("6b4f3a"),
	Kind.FRAGILE: Color("c9a66b"),
	Kind.CHECKPOINT: Color("3f8f4f"),
	Kind.SUMMIT: Color("e0b030"),
	Kind.GROUND: Color("4a3b30"),
}

var kind: Kind = Kind.NORMAL
var width := 120.0
var height := THICKNESS

var _shape: CollisionShape2D
var _break_timer := -1.0
var _respawn_timer := -1.0
var broken := false
## player_id -> Color, for checkpoint flags
var activated_by := {}


func setup(p_kind: Kind, p_width: float, p_height: float = THICKNESS) -> Platform:
	kind = p_kind
	width = p_width
	height = p_height
	return self


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, height)
	_shape.shape = rect
	_shape.position = Vector2(0, height / 2.0)
	_shape.one_way_collision = kind != Kind.GROUND
	add_child(_shape)


## Called by a Player when it lands on top of this platform.
func on_player_landed(player: Player) -> void:
	match kind:
		Kind.FRAGILE:
			if _break_timer < 0.0 and not broken:
				_break_timer = BREAK_TIME
		Kind.CHECKPOINT:
			if not activated_by.has(player.player_id):
				activated_by[player.player_id] = player.color
				player.activate_checkpoint(global_position + Vector2(0, -Player.SIZE.y))
				queue_redraw()
		Kind.SUMMIT:
			player.reach_summit()


func _process(delta: float) -> void:
	if kind != Kind.FRAGILE:
		return
	if _break_timer >= 0.0:
		_break_timer -= delta
		queue_redraw()  # shake
		if _break_timer < 0.0:
			_set_broken(true)
	elif broken:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_set_broken(false)


func _set_broken(value: bool) -> void:
	broken = value
	_shape.set_deferred("disabled", value)
	_respawn_timer = RESPAWN_TIME if value else -1.0
	queue_redraw()


func _draw() -> void:
	var col: Color = COLORS[kind]
	var offset := Vector2.ZERO
	if kind == Kind.FRAGILE and _break_timer >= 0.0:
		offset = Vector2(randf_range(-2, 2), randf_range(-1, 1))
	var rect := Rect2(Vector2(-width / 2.0, 0) + offset, Vector2(width, height))

	if broken:
		draw_rect(rect, Color(col, 0.25), false, 2.0)
		return

	draw_rect(rect, col)
	# top highlight strip
	draw_rect(Rect2(rect.position, Vector2(width, 4)), col.lightened(0.25))

	match kind:
		Kind.FRAGILE:
			# crack marks
			var x := -width / 2.0 + 10
			while x < width / 2.0 - 10:
				draw_line(Vector2(x, 4) + offset, Vector2(x + 6, height - 2) + offset, col.darkened(0.4), 2.0)
				x += 24
		Kind.CHECKPOINT:
			var pole_x := width / 2.0 - 10
			draw_line(Vector2(pole_x, 0), Vector2(pole_x, -44), Color.WHITE, 3.0)
			# one circle "flag" per player: grey until that player activates it
			for i in 2:
				var pid := i + 1
				var c: Color = activated_by.get(pid, Color(0.5, 0.5, 0.5))
				draw_circle(Vector2(pole_x - 10, -38 + i * 14), 6, c)
		Kind.SUMMIT:
			draw_line(Vector2(0, 0), Vector2(0, -70), Color.WHITE, 4.0)
			draw_rect(Rect2(Vector2(2, -70), Vector2(36, 22)), Color("e04040"))
			draw_circle(Vector2(0, -74), 5, Color.WHITE)
