extends Node2D
## Art direction sample (mini-stage before Stage 5): the same cave floor
## with Knight and goblins in two styles. Run with -- --style=a or --style=b.
##  A: our own cutout shapes, redrawn as bold cartoon (thick outlines, shading).
##  B: Kenney CC0 sprites (Toon Characters + Platformer Pack), flat style.

const W: float = 1080.0
const H: float = 1920.0
const INK: Color = Color(0.09, 0.06, 0.12)
const OUT: float = 9.0
const KENNEY: String = "res://assets/sprites/kenney_sample/"
## Platforms: [x_from, x_to, y_top]
const PLATFORMS: Array[Vector3] = [Vector3(0, 1080, 1560), Vector3(90, 560, 1220), Vector3(500, 1000, 890), Vector3(60, 520, 560)]

var style: String = "a"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--style="):
			style = arg.get_slice("=", 1)
	if style == "b":
		_build_b()
	else:
		_build_a()
	var cap := Label.new()
	cap.text = "Styl A: własny, komiksowy" if style == "a" else "Styl B: paczki Kenney (CC0)"
	cap.add_theme_font_size_override(&"font_size", 54)
	cap.add_theme_color_override(&"font_color", Color.WHITE)
	cap.add_theme_color_override(&"font_outline_color", INK)
	cap.add_theme_constant_override(&"outline_size", 14)
	cap.position = Vector2(40, 60)
	add_child(cap)
	var crit := Label.new()
	crit.text = "MEGA CRIT!!\n2,4K"
	crit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crit.add_theme_font_size_override(&"font_size", 72)
	crit.add_theme_color_override(&"font_color", Color(1, 0.55, 0.1))
	crit.add_theme_color_override(&"font_outline_color", INK)
	crit.add_theme_constant_override(&"outline_size", 18)
	crit.position = Vector2(470, 1260)
	crit.rotation = -0.12
	add_child(crit)


# --- Style A -------------------------------------------------------------------

func _poly(points: PackedVector2Array, color: Color, outline: float = OUT, parent: Node2D = self) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = points
	p.color = color
	parent.add_child(p)
	if outline > 0.0:
		var l := Line2D.new()
		var closed := points.duplicate()
		closed.append(points[0])
		closed.append(points[1])
		l.points = closed
		l.width = outline
		l.default_color = INK
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		parent.add_child(l)
	return p


func _circle(c: Vector2, r: float, segs: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _ellipse(c: Vector2, r: Vector2, segs: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


func _build_a() -> void:
	# Background: vertical gradient + two layers of rock silhouettes.
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)])
	bg.vertex_colors = PackedColorArray([Color(0.13, 0.09, 0.2), Color(0.13, 0.09, 0.2), Color(0.28, 0.17, 0.27), Color(0.28, 0.17, 0.27)])
	add_child(bg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for layer: int in range(2):
		var col: Color = Color(0.19, 0.13, 0.26) if layer == 0 else Color(0.24, 0.16, 0.3)
		var pts := PackedVector2Array([Vector2(0, H)])
		var x: float = 0.0
		while x <= W:
			pts.append(Vector2(x, H - 500 - layer * -180 - rng.randf_range(0, 380)))
			x += rng.randf_range(90, 170)
		pts.append(Vector2(W, H))
		_poly(pts, col, 0.0)
	# Stalactites.
	for i: int in range(9):
		var cx: float = 40 + i * 125 + rng.randf_range(-30, 30)
		var drop: float = rng.randf_range(90, 230)
		_poly(PackedVector2Array([Vector2(cx - 38, -10), Vector2(cx + 38, -10), Vector2(cx + 6, drop), Vector2(cx - 4, drop)]), Color(0.3, 0.2, 0.34), 7.0)
	# Glowing crystals.
	for c: Vector2 in [Vector2(940, 1480), Vector2(170, 1160), Vector2(980, 820)]:
		for k: int in range(4):
			var glow := Polygon2D.new()
			glow.polygon = _circle(c + Vector2(0, -40), 50.0 + 28.0 * k)
			glow.color = Color(0.3, 0.95, 1.0, 0.07)
			add_child(glow)
		_poly(PackedVector2Array([c + Vector2(-26, 0), c + Vector2(-14, -70), c + Vector2(0, -95), c + Vector2(14, -60), c + Vector2(24, 0)]), Color(0.35, 0.9, 1.0))
		_poly(PackedVector2Array([c + Vector2(-4, -50), c + Vector2(4, -80), c + Vector2(8, -50)]), Color(0.85, 1.0, 1.0), 0.0)
	# Torch with light.
	var tc := Vector2(980, 1330)
	for k: int in range(5):
		var light := Polygon2D.new()
		light.polygon = _circle(tc + Vector2(0, -30), 60.0 + 40.0 * k)
		light.color = Color(1.0, 0.6, 0.2, 0.06)
		add_child(light)
	_poly(PackedVector2Array([tc + Vector2(-10, 0), tc + Vector2(10, 0), tc + Vector2(7, 90), tc + Vector2(-7, 90)]), Color(0.45, 0.28, 0.15), 6.0)
	_poly(PackedVector2Array([tc + Vector2(-22, -2), tc + Vector2(0, -70), tc + Vector2(22, -2)]), Color(1.0, 0.6, 0.15), 6.0)
	_poly(PackedVector2Array([tc + Vector2(-10, -4), tc + Vector2(0, -40), tc + Vector2(10, -4)]), Color(1.0, 0.92, 0.5), 0.0)
	# Platforms: rock slab, lighter top, moss.
	for p: Vector3 in PLATFORMS:
		var x0: float = p.x
		var x1: float = p.y
		var y: float = p.z
		var depth: float = 360.0 if x1 - x0 > 1000.0 else 70.0
		var slab := PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1 - 8, y + depth * 0.7), Vector2(x1 - 30, y + depth), Vector2(x0 + 30, y + depth), Vector2(x0 + 8, y + depth * 0.7)])
		_poly(slab, Color(0.42, 0.33, 0.38))
		_poly(PackedVector2Array([Vector2(x0 + 6, y + 5), Vector2(x1 - 6, y + 5), Vector2(x1 - 10, y + 22), Vector2(x0 + 10, y + 22)]), Color(0.58, 0.48, 0.52), 0.0)
		var mx: float = x0 + 10.0
		while mx < x1 - 30.0:
			var w: float = rng.randf_range(40, 90)
			_poly(PackedVector2Array([Vector2(mx, y - 2), Vector2(mx + w, y - 2), Vector2(mx + w - 10, y + 14), Vector2(mx + w * 0.5, y + 24), Vector2(mx + 10, y + 14)]), Color(0.35, 0.68, 0.32), 5.0)
			mx += w + rng.randf_range(30, 90)
	# Spikes on the second platform.
	for i: int in range(5):
		var sx: float = 300 + i * 36
		_poly(PackedVector2Array([Vector2(sx, 1220), Vector2(sx + 18, 1172), Vector2(sx + 36, 1220)]), Color(0.82, 0.85, 0.92), 6.0)
	_knight_a(Vector2(300, 1560))
	_goblin_a(Vector2(720, 1560), 1.0)
	_goblin_a(Vector2(820, 890), -1.0)
	_goblin_a(Vector2(260, 560), 1.0)


func _knight_a(feet: Vector2) -> void:
	var k := Node2D.new()
	k.position = feet
	k.scale = Vector2(1.35, 1.35)
	add_child(k)
	var steel := Color(0.72, 0.77, 0.86)
	var steel_dark := Color(0.5, 0.55, 0.66)
	_poly(_ellipse(Vector2(0, 0), Vector2(60, 10)), Color(0, 0, 0, 0.3), 0.0, k)
	# Legs.
	_poly(PackedVector2Array([Vector2(-26, -50), Vector2(-6, -50), Vector2(-8, -4), Vector2(-30, -4)]), Color(0.32, 0.3, 0.4), 7.0, k)
	_poly(PackedVector2Array([Vector2(6, -50), Vector2(26, -50), Vector2(30, -4), Vector2(8, -4)]), Color(0.32, 0.3, 0.4), 7.0, k)
	_poly(PackedVector2Array([Vector2(-34, -14), Vector2(-4, -14), Vector2(-2, 2), Vector2(-38, 2)]), Color(0.35, 0.22, 0.15), 7.0, k)
	_poly(PackedVector2Array([Vector2(4, -14), Vector2(34, -14), Vector2(40, 2), Vector2(2, 2)]), Color(0.35, 0.22, 0.15), 7.0, k)
	# Cape.
	_poly(PackedVector2Array([Vector2(-30, -118), Vector2(10, -118), Vector2(-8, -40), Vector2(-62, -30)]), Color(0.78, 0.16, 0.2), 8.0, k)
	# Torso armour with shading.
	_poly(PackedVector2Array([Vector2(-34, -122), Vector2(34, -122), Vector2(30, -50), Vector2(-30, -50)]), steel, 8.0, k)
	_poly(PackedVector2Array([Vector2(4, -118), Vector2(30, -118), Vector2(27, -54), Vector2(4, -54)]), steel_dark, 0.0, k)
	_poly(PackedVector2Array([Vector2(-32, -62), Vector2(32, -62), Vector2(31, -50), Vector2(-31, -50)]), Color(0.45, 0.28, 0.15), 6.0, k)
	_poly(_circle(Vector2(0, -56), 8, 10), Color(1.0, 0.8, 0.25), 5.0, k)
	# Helmet.
	_poly(PackedVector2Array([Vector2(-34, -128), Vector2(-36, -170), Vector2(-20, -196), Vector2(20, -196), Vector2(36, -170), Vector2(34, -128)]), steel, 8.0, k)
	_poly(PackedVector2Array([Vector2(6, -192), Vector2(20, -192), Vector2(32, -170), Vector2(30, -132), Vector2(6, -132)]), steel_dark, 0.0, k)
	_poly(PackedVector2Array([Vector2(-6, -168), Vector2(34, -168), Vector2(34, -154), Vector2(-6, -154)]), INK, 0.0, k)
	_poly(PackedVector2Array([Vector2(-8, -196), Vector2(-30, -240), Vector2(10, -222), Vector2(8, -196)]), Color(0.9, 0.2, 0.22), 7.0, k)
	# Shield.
	_poly(PackedVector2Array([Vector2(-58, -112), Vector2(-14, -112), Vector2(-14, -70), Vector2(-36, -42), Vector2(-58, -70)]), Color(0.2, 0.38, 0.75), 8.0, k)
	_poly(PackedVector2Array([Vector2(-40, -106), Vector2(-32, -106), Vector2(-32, -56), Vector2(-40, -56)]), Color(1.0, 0.82, 0.3), 0.0, k)
	# Sword raised mid-swing.
	var sword := Node2D.new()
	sword.position = Vector2(30, -96)
	sword.rotation = -0.9
	k.add_child(sword)
	_poly(PackedVector2Array([Vector2(-7, -10), Vector2(7, -10), Vector2(7, -120), Vector2(0, -140), Vector2(-7, -120)]), Color(0.9, 0.94, 1.0), 7.0, sword)
	_poly(PackedVector2Array([Vector2(-22, -14), Vector2(22, -14), Vector2(22, -2), Vector2(-22, -2)]), Color(1.0, 0.8, 0.25), 6.0, sword)
	_poly(PackedVector2Array([Vector2(-5, -2), Vector2(5, -2), Vector2(5, 22), Vector2(-5, 22)]), Color(0.45, 0.28, 0.15), 6.0, sword)
	# Swing arc.
	var arc := Line2D.new()
	for i: int in range(14):
		var a: float = -2.4 + 1.9 * float(i) / 13.0
		arc.add_point(Vector2(30, -96) + Vector2(cos(a), sin(a)) * 150.0)
	arc.width = 26.0
	arc.default_color = Color(1, 1, 1, 0.55)
	arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
	arc.end_cap_mode = Line2D.LINE_CAP_ROUND
	k.add_child(arc)


func _goblin_a(feet: Vector2, facing: float) -> void:
	var g := Node2D.new()
	g.position = feet
	g.scale = Vector2(-1.25 * facing, 1.25)
	add_child(g)
	var skin := Color(0.45, 0.76, 0.3)
	var skin_dark := Color(0.32, 0.58, 0.22)
	_poly(_ellipse(Vector2(0, 0), Vector2(46, 9)), Color(0, 0, 0, 0.3), 0.0, g)
	_poly(PackedVector2Array([Vector2(-20, -40), Vector2(-6, -40), Vector2(-8, -2), Vector2(-24, -2)]), skin_dark, 7.0, g)
	_poly(PackedVector2Array([Vector2(6, -40), Vector2(20, -40), Vector2(24, -2), Vector2(8, -2)]), skin_dark, 7.0, g)
	_poly(_ellipse(Vector2(0, -66), Vector2(32, 34)), skin, 8.0, g)
	_poly(PackedVector2Array([Vector2(-30, -52), Vector2(30, -52), Vector2(24, -30), Vector2(0, -22), Vector2(-24, -30)]), Color(0.55, 0.35, 0.2), 6.0, g)
	# Head with big ears.
	_poly(PackedVector2Array([Vector2(-30, -118), Vector2(-84, -138), Vector2(-36, -96)]), skin, 7.0, g)
	_poly(PackedVector2Array([Vector2(30, -118), Vector2(84, -138), Vector2(36, -96)]), skin, 7.0, g)
	_poly(_ellipse(Vector2(0, -112), Vector2(40, 34)), skin, 8.0, g)
	_poly(_ellipse(Vector2(10, -100), Vector2(26, 16)), skin_dark, 0.0, g)
	for ex: float in [-15.0, 15.0]:
		_poly(_ellipse(Vector2(ex, -118), Vector2(11, 13), 14), Color(1.0, 0.92, 0.3), 5.0, g)
		_poly(_circle(Vector2(ex - 3, -116), 5, 10), INK, 0.0, g)
	_poly(PackedVector2Array([Vector2(-18, -96), Vector2(18, -96), Vector2(10, -86), Vector2(-10, -86)]), INK, 0.0, g)
	_poly(PackedVector2Array([Vector2(-12, -96), Vector2(-7, -96), Vector2(-9, -90)]), Color.WHITE, 0.0, g)
	_poly(PackedVector2Array([Vector2(7, -96), Vector2(12, -96), Vector2(9, -90)]), Color.WHITE, 0.0, g)
	# Club.
	var club := Node2D.new()
	club.position = Vector2(-40, -52)
	club.rotation = -0.7
	g.add_child(club)
	_poly(PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(12, -70), Vector2(-12, -70)]), Color(0.55, 0.36, 0.2), 6.0, club)
	_poly(_ellipse(Vector2(0, -76), Vector2(18, 16)), Color(0.6, 0.4, 0.22), 6.0, club)


# --- Style B -------------------------------------------------------------------

func _tex(file: String) -> Texture2D:
	return load(KENNEY + file + ".png") as Texture2D


func _sprite(file: String, at: Vector2, scale_f: float, flip: bool = false, modulate_c: Color = Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(file)
	s.position = at
	s.scale = Vector2(scale_f, scale_f)
	s.flip_h = flip
	s.modulate = modulate_c
	add_child(s)
	return s


func _build_b() -> void:
	var wall: Texture2D = _tex("wall")
	var bg := TextureRect.new()
	bg.texture = wall
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.size = Vector2(W, H)
	bg.scale = Vector2(1.0, 1.0)
	bg.modulate = Color(0.3, 0.26, 0.38)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var holder := Control.new()
	holder.scale = Vector2(1.6, 1.6)
	holder.size = Vector2(W, H)
	holder.add_child(bg)
	bg.size = Vector2(W / 1.6, H / 1.6)
	add_child(holder)
	for p: Vector3 in PLATFORMS:
		var x: float = p.x
		var tile: float = 128.0
		var n: int = maxi(int((p.y - p.x) / tile), 2)
		for i: int in range(n):
			var tile_name: String = "stoneHalf_mid"
			if i == 0:
				tile_name = "stoneHalf_left"
			elif i == n - 1:
				tile_name = "stoneHalf_right"
			_sprite(tile_name, Vector2(x + tile * (i + 0.5), p.z + tile * 0.5), tile / 128.0)
		if p.y - p.x > 1000.0:
			var fill := ColorRect.new()
			fill.color = Color(0.3, 0.28, 0.34)
			fill.position = Vector2(0, p.z + 60)
			fill.size = Vector2(W, H - p.z)
			add_child(fill)
	for i: int in range(4):
		_sprite("spikes", Vector2(300 + i * 64, 1220 - 32), 0.5)
	_sprite("torch1", Vector2(980, 1330), 1.3)
	_sprite("rock", Vector2(960, 1520), 0.6)
	_sprite("hero_attack1", Vector2(300, 1560 - 128 * 1.05), 1.05)
	_sprite("enemy_idle", Vector2(720, 1560 - 128 * 0.95), 0.95, true, Color(0.85, 1.0, 0.8))
	_sprite("enemy_walk0", Vector2(820, 890 - 128 * 0.95), 0.95, true, Color(0.85, 1.0, 0.8))
	_sprite("enemy_attack0", Vector2(260, 560 - 128 * 0.95), 0.95, false, Color(0.85, 1.0, 0.8))
