class_name LevelGenerator
extends RefCounted
## Builds a random vertical tower. Both players share the same layout.
##
## Reachability: jump apex is ~136px (640^2 / (2*1500)), so rows are spaced
## 95-115px and horizontal hops are kept within ~200px of the previous one.

const WALL := 16.0
const ROWS := 70
const CHECKPOINT_EVERY := 12


## Returns the y of the summit surface.
static func build(world: Node2D, width: float) -> float:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Ground
	var ground := Platform.new().setup(Platform.Kind.GROUND, width, 80)
	ground.position = Vector2(width / 2.0, 0)
	world.add_child(ground)

	var x := width / 2.0
	var y := 0.0
	var summit_y := 0.0
	for i in range(1, ROWS + 1):
		y -= rng.randf_range(95.0, 115.0)
		var t := float(i) / ROWS  # 0 at bottom, 1 at top
		var kind := Platform.Kind.NORMAL
		var w: float
		if i == ROWS:
			kind = Platform.Kind.SUMMIT
			w = 220.0
		elif i % CHECKPOINT_EVERY == 0:
			kind = Platform.Kind.CHECKPOINT
			w = 160.0
		else:
			if rng.randf() < lerpf(0.1, 0.4, t):
				kind = Platform.Kind.FRAGILE
			# platforms get narrower the higher you go
			w = rng.randf_range(lerpf(140.0, 70.0, t), lerpf(190.0, 110.0, t))

		var lo := WALL + w / 2.0 + 4.0
		var hi := width - WALL - w / 2.0 - 4.0
		var nx := clampf(x + rng.randf_range(-200.0, 200.0), lo, hi)
		_add(world, kind, w, Vector2(nx, y))

		# Optional side platform for alternate routes (not on the guaranteed path).
		if kind in [Platform.Kind.NORMAL, Platform.Kind.FRAGILE] and rng.randf() < 0.4:
			var sw := rng.randf_range(70.0, 120.0)
			var sx := width - nx + rng.randf_range(-40.0, 40.0)  # roughly mirrored
			sx = clampf(sx, WALL + sw / 2.0 + 4.0, width - WALL - sw / 2.0 - 4.0)
			if absf(sx - nx) > (w + sw) / 2.0 + 40.0:
				var sk := Platform.Kind.FRAGILE if rng.randf() < 0.5 else Platform.Kind.NORMAL
				_add(world, sk, sw, Vector2(sx, y + rng.randf_range(-20.0, 20.0)))

		x = nx
		summit_y = y

	# Side walls
	var wall_h := -summit_y + 1200.0
	for wx in [WALL / 2.0, width - WALL / 2.0]:
		var wall := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(WALL, wall_h)
		shape.shape = rect
		wall.add_child(shape)
		wall.position = Vector2(wx, 100.0 - wall_h / 2.0)
		world.add_child(wall)

	return summit_y


static func _add(world: Node2D, kind: Platform.Kind, w: float, pos: Vector2) -> void:
	var p := Platform.new().setup(kind, w)
	p.position = pos
	world.add_child(p)
