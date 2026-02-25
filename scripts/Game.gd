extends Node2D

# ═══════════════════════════════════════════════
# Number Crush — NUMBER FUSION
# Cluster match with numbers, Sugar Rush aesthetic
# ═══════════════════════════════════════════════

const GRID_COLS   = 7
const GRID_ROWS   = 7
const CELL_SIZE   = 60
const GRID_OFF_X  = 30
const GRID_OFF_Y  = 180
const MIN_CLUSTER = 3

# Numbers that spawn (weighted toward small values)
const SPAWN_POOL = [2, 2, 2, 2, 4, 4, 4, 8, 8, 16]

# Frenzy
const FRENZY_DURATION   = 30.0
const FRENZY_MULTIPLIER = 8

# ── Golden-ratio colour spread (GUARANTEED unique per value) ──
# Uses the golden angle to spread hues evenly across the spectrum.
# Every distinct integer value gets a visually distinct colour.
const GOLDEN = 0.618033988749895

func _tile_colors(v: int) -> Array:
	# hue: golden ratio spread, guaranteed no repeats for realistic game values
	var hue = fmod(float(v) * GOLDEN, 1.0)
	# Keep saturation and value high for vivid candy look
	# Avoid very dark or washed-out zones
	var sat = 0.78 + 0.15 * sin(float(v) * 1.3)   # slight variation 0.78-0.93
	var val = 0.90 + 0.10 * cos(float(v) * 0.7)   # slight variation 0.90-1.00
	var base   = Color.from_hsv(hue, sat, val)
	var accent = Color.from_hsv(hue, sat * 0.55, 1.00)          # lighter tint
	var border = Color.from_hsv(hue, sat * 0.30, 1.00)          # very light border
	return [base, accent, border]

func _tile_style(v: int) -> Array:
	var cols = _tile_colors(v)
	var deco = ""
	if v >= 2048: deco = "👑"
	elif v >= 1024: deco = "🌟"
	elif v >= 512: deco = "★"
	elif v >= 128: deco = "✦"
	return [cols[0], cols[1], cols[2], deco]

func _text_color(v: int) -> Color:
	# Compute luminance of base color to decide white or dark text
	var hue = fmod(float(v) * GOLDEN, 1.0)
	# Yellow zone (hue ~0.12-0.20) needs dark text
	if hue > 0.10 and hue < 0.22:
		return Color(0.15, 0.10, 0.02)
	# Bright green zone
	if hue > 0.25 and hue < 0.40:
		return Color(0.05, 0.18, 0.05)
	return Color(1.0, 1.0, 1.0)

func _font_size(v: int) -> int:
	if v < 10:    return 26
	if v < 100:   return 22
	if v < 1000:  return 18
	if v < 10000: return 14
	return 11

# ── State ────────────────────────────────────────────────────
var grid       = []   # [row][col] int value, 0 = empty
var nodes      = []   # [row][col] Node2D or null
var selected   = Vector2i(-1, -1)
var drag_from  = Vector2i(-1, -1)
var animating  = false

var score        = 0
var tumble_mult  = 1
var best_cluster = 0
var best_value   = 0

var frenzy_active  = false
var frenzy_time    = 0.0
var frenzy_stars   = 0   # star clusters collected

# UI refs
var lbl_score   : Label
var lbl_mult    : Label
var lbl_best    : Label
var lbl_msg     : Label
var frenzy_bar  : ColorRect
var frenzy_panel: Control
var frenzy_lbl  : Label

# ═══════════════════════════════════════════════
# READY
# ═══════════════════════════════════════════════
func _ready():
	_build_ui()
	_init_grid()
	_redraw()

# ═══════════════════════════════════════════════
# UI BUILD
# ═══════════════════════════════════════════════
func _build_ui():
	# ── dark candy background ──
	var bg = ColorRect.new()
	bg.size = Vector2(480, 720)
	bg.color = Color(0.09, 0.03, 0.14)
	add_child(bg)

	# diagonal candy stripe pattern
	for i in range(20):
		var s = ColorRect.new()
		s.size  = Vector2(700, 18)
		s.position = Vector2(-100, i * 38 - 20)
		s.rotation = deg_to_rad(12)
		s.color = Color(0.80, 0.10, 0.55, 0.045)
		add_child(s)

	# ── top header ──
	var hdr = ColorRect.new()
	hdr.size  = Vector2(480, 172)
	hdr.color = Color(0.60, 0.06, 0.42)
	add_child(hdr)

	# header shine
	var hshine = ColorRect.new()
	hshine.size  = Vector2(480, 22)
	hshine.color = Color(1, 1, 1, 0.07)
	add_child(hshine)

	# title
	var title = Label.new()
	title.text = "🍬 NUMBER RUSH 🍬"
	title.position = Vector2(0, 7)
	title.size     = Vector2(480, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.25))
	title.add_theme_color_override("font_outline_color", Color(0.4, 0.0, 0.2, 0.9))
	title.add_theme_constant_override("outline_size", 6)
	add_child(title)

	# subtitle
	var sub = Label.new()
	sub.text = "Number Fusion"
	sub.position = Vector2(0, 45)
	sub.size = Vector2(480, 26)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(1.0, 0.70, 0.90))
	add_child(sub)

	# ── stat panels ──
	lbl_score = _stat_panel(8,   72, "SCORE",  Color(1.0, 0.40, 0.75), "0")
	lbl_mult  = _stat_panel(174, 72, "TUMBLE", Color(0.40, 1.0, 0.65), "x1")
	lbl_best  = _stat_panel(340, 72, "MELHOR", Color(1.0, 0.90, 0.20), "2")

	# message / combo label
	lbl_msg = Label.new()
	lbl_msg.position = Vector2(0, 140)
	lbl_msg.size     = Vector2(480, 28)
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.add_theme_font_size_override("font_size", 17)
	lbl_msg.add_theme_color_override("font_color", Color(1, 1, 0.4))
	lbl_msg.add_theme_color_override("font_outline_color", Color(0.3, 0.0, 0.2, 0.85))
	lbl_msg.add_theme_constant_override("outline_size", 5)
	add_child(lbl_msg)

	# ── frenzy panel (hidden) ──
	frenzy_panel = Control.new()
	frenzy_panel.position = Vector2(0, 168)
	frenzy_panel.size     = Vector2(480, 10)
	frenzy_panel.visible  = false
	add_child(frenzy_panel)

	var fbar_bg = ColorRect.new()
	fbar_bg.size  = Vector2(480, 10)
	fbar_bg.color = Color(0.25, 0.0, 0.15)
	frenzy_panel.add_child(fbar_bg)

	frenzy_bar = ColorRect.new()
	frenzy_bar.size  = Vector2(480, 10)
	frenzy_bar.color = Color(1.0, 0.3, 0.65)
	frenzy_panel.add_child(frenzy_bar)

	# ── grid background ──
	var gbg = ColorRect.new()
	gbg.size     = Vector2(GRID_COLS * CELL_SIZE + 14, GRID_ROWS * CELL_SIZE + 14)
	gbg.position = Vector2(GRID_OFF_X - 7, GRID_OFF_Y - 7)
	gbg.color    = Color(0.16, 0.05, 0.24)
	add_child(gbg)

	# cell slot backgrounds — rounded polygons
	for r in range(GRID_ROWS):
		for c in range(GRID_COLS):
			var ox = float(GRID_OFF_X + c * CELL_SIZE)
			var oy = float(GRID_OFF_Y + r * CELL_SIZE)
			var sz = float(CELL_SIZE)
			# border ring
			var brd = Polygon2D.new()
			brd.polygon = _rounded_rect_poly(ox + 1, oy + 1, sz - 2, sz - 2, 10)
			brd.color   = Color(0.48, 0.14, 0.58, 0.55)
			add_child(brd)
			# inner dark slot
			var slot = Polygon2D.new()
			slot.polygon = _rounded_rect_poly(ox + 3, oy + 3, sz - 6, sz - 6, 9)
			slot.color   = Color(0.10, 0.03, 0.18)
			add_child(slot)

	# ── bottom bar ──
	var bot = ColorRect.new()
	bot.size     = Vector2(480, 58)
	bot.position = Vector2(0, 662)
	bot.color    = Color(0.60, 0.06, 0.42)
	add_child(bot)

	

	var mbtn = Button.new()
	mbtn.text     = "Menu"
	mbtn.size     = Vector2(68, 28)
	mbtn.position = Vector2(406, 672)
	mbtn.add_theme_font_size_override("font_size", 12)
	mbtn.pressed.connect(_go_menu)
	add_child(mbtn)

	# frenzy timer (process-based)
	set_process(true)

func _stat_panel(x: int, y: int, title: String, col: Color, init_val: String) -> Label:
	var bg = ColorRect.new()
	bg.size     = Vector2(128, 60)
	bg.position = Vector2(x, y)
	bg.color    = Color(0.22, 0.06, 0.32, 0.92)
	add_child(bg)

	var t = Label.new()
	t.text     = title
	t.position = Vector2(x, y + 2)
	t.size     = Vector2(128, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 10)
	t.add_theme_color_override("font_color", col)
	add_child(t)

	var v = Label.new()
	v.text     = init_val
	v.position = Vector2(x, y + 20)
	v.size     = Vector2(128, 36)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 24)
	v.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(v)
	return v

# ═══════════════════════════════════════════════
# GRID INIT
# ═══════════════════════════════════════════════
func _init_grid():
	grid = []
	nodes = []
	for r in range(GRID_ROWS):
		grid.append([])
		nodes.append([])
		for c in range(GRID_COLS):
			grid[r].append(_spawn_no_instant_match(r, c))
			nodes[r].append(null)

func _spawn_no_instant_match(r: int, c: int) -> int:
	for _i in range(12):
		var v = SPAWN_POOL[randi() % SPAWN_POOL.size()]
		var bad = false
		if c >= 2 and grid[r][c-1] == v and grid[r][c-2] == v: bad = true
		if r >= 2 and grid[r-1][c] == v and grid[r-2][c] == v: bad = true
		if not bad: return v
	return SPAWN_POOL[randi() % SPAWN_POOL.size()]

# ═══════════════════════════════════════════════
# DRAW
# ═══════════════════════════════════════════════
func _redraw():
	for r in range(GRID_ROWS):
		for c in range(GRID_COLS):
			if nodes[r][c]:
				nodes[r][c].queue_free()
			nodes[r][c] = null
			if grid[r][c] > 0:
				_make_tile(r, c)

# Build a rounded-rectangle polygon (approximated with many points)
func _rounded_rect_poly(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	var steps = 8  # segments per corner
	for corner in range(4):
		var cx = x + (w - r) if corner == 1 or corner == 2 else x + r
		var cy = y + (h - r) if corner == 2 or corner == 3 else y + r
		var start_angle = corner * PI / 2.0 + PI
		for s in range(steps + 1):
			var angle = start_angle + s * (PI / 2.0) / steps
			pts.append(Vector2(cx + cos(angle) * r, cy + sin(angle) * r))
	return pts

func _make_tile(r: int, c: int):
	var v       = grid[r][c]
	var pos     = _gpos(r, c)
	var style   = _tile_style(v)
	var base    : Color = style[0]
	var accent  : Color = style[1]
	var border  : Color = style[2]
	var deco    : String = style[3]
	var txt_col = _text_color(v)
	var fs      = _font_size(v)
	var S       = float(CELL_SIZE)
	var PAD     = 3.0
	var RADIUS  = 10.0

	var ctr = Node2D.new()
	ctr.position = pos
	add_child(ctr)

	# ── shadow (offset rounded rect) ──
	var shd = Polygon2D.new()
	shd.polygon = _rounded_rect_poly(PAD + 2, PAD + 4, S - PAD*2, S - PAD*2, RADIUS)
	shd.color   = Color(0, 0, 0, 0.38)
	ctr.add_child(shd)

	# ── border / glow (slightly larger, lighter color) ──
	var bord = Polygon2D.new()
	bord.polygon = _rounded_rect_poly(PAD - 1, PAD - 1, S - PAD*2 + 2, S - PAD*2 + 2, RADIUS + 1)
	bord.color   = border
	ctr.add_child(bord)

	# ── main tile body ──
	var tile = Polygon2D.new()
	tile.polygon = _rounded_rect_poly(PAD, PAD, S - PAD*2, S - PAD*2, RADIUS)
	tile.color   = base
	ctr.add_child(tile)

	# ── bottom darker zone (depth illusion) ──
	var bot = Polygon2D.new()
	bot.polygon = _rounded_rect_poly(PAD, S - PAD - 16, S - PAD*2, 16, RADIUS * 0.6)
	bot.color   = base.darkened(0.28)
	ctr.add_child(bot)

	# ── top glossy shine band ──
	var shine = Polygon2D.new()
	shine.polygon = _rounded_rect_poly(PAD + 2, PAD + 2, S - PAD*2 - 4, 14, RADIUS * 0.8)
	shine.color   = Color(1, 1, 1, 0.32)
	ctr.add_child(shine)

	# ── thin accent stripe on left edge ──
	var stripe = Polygon2D.new()
	stripe.polygon = _rounded_rect_poly(PAD, PAD, 5, S - PAD*2, RADIUS * 0.5)
	stripe.color   = accent
	ctr.add_child(stripe)

	# ── four corner sparkle dots ──
	var dot_positions = [
		Vector2(PAD + 6,     PAD + 6),
		Vector2(S - PAD - 9, PAD + 6),
		Vector2(PAD + 6,     S - PAD - 9),
		Vector2(S - PAD - 9, S - PAD - 9),
	]
	for dp in dot_positions:
		var dot = Polygon2D.new()
		dot.polygon = _rounded_rect_poly(dp.x, dp.y, 4, 4, 2)
		dot.color   = Color(1, 1, 1, 0.42)
		ctr.add_child(dot)

	# ── deco emoji (high value badge) ──
	if deco != "":
		var deco_lbl = Label.new()
		deco_lbl.text     = deco
		deco_lbl.position = Vector2(PAD + 2, PAD)
		deco_lbl.size     = Vector2(S - PAD*2, 16)
		deco_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		deco_lbl.add_theme_font_size_override("font_size", 10)
		ctr.add_child(deco_lbl)

	# ── number: thick outline (8-pass) for bold rounded look ──
	var outline_col = Color(0, 0, 0, 0.50)
	var offsets = [
		Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(0, -2.5), Vector2(0, 2.5),
		Vector2(-2, -2),  Vector2(2, -2),  Vector2(-2, 2),   Vector2(2, 2),
	]
	for off in offsets:
		var ol = Label.new()
		ol.text     = str(v)
		ol.size     = Vector2(S, S)
		ol.position = off
		ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ol.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		ol.add_theme_font_size_override("font_size", fs)
		ol.add_theme_color_override("font_color", outline_col)
		ctr.add_child(ol)

	# ── main number ──
	var lbl = Label.new()
	lbl.text     = str(v)
	lbl.size     = Vector2(S, S)
	lbl.position = Vector2.ZERO
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fs)
	lbl.add_theme_color_override("font_color", txt_col)
	# Native Godot outline for extra bold look
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.3))
	lbl.add_theme_constant_override("outline_size", 3)
	ctr.add_child(lbl)

	nodes[r][c] = ctr

func _gpos(r: int, c: int) -> Vector2:
	return Vector2(GRID_OFF_X + c * CELL_SIZE, GRID_OFF_Y + r * CELL_SIZE)

func _to_grid(pos: Vector2) -> Vector2i:
	return Vector2i(
		int((pos.y - GRID_OFF_Y) / CELL_SIZE),
		int((pos.x - GRID_OFF_X) / CELL_SIZE)
	)

func _in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_ROWS and cell.y >= 0 and cell.y < GRID_COLS

# ═══════════════════════════════════════════════
# INPUT  (tap + drag)
# ═══════════════════════════════════════════════
func _input(event):
	if animating: return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var gp = _to_grid(event.position)
			if _in_grid(gp):
				drag_from = gp
				_handle_tap(gp)
		else:
			drag_from = Vector2i(-1, -1)

	elif event is InputEventMouseMotion and drag_from != Vector2i(-1, -1):
		var gp = _to_grid(event.position)
		if _in_grid(gp) and gp != drag_from and _adj(drag_from, gp):
			if selected == drag_from:
				_deselect(selected)
				_do_swap(drag_from, gp)
				selected  = Vector2i(-1, -1)
				drag_from = Vector2i(-1, -1)

func _handle_tap(cell: Vector2i):
	if selected == Vector2i(-1, -1):
		selected = cell
		_select(cell)
	elif selected == cell:
		_deselect(cell)
		selected = Vector2i(-1, -1)
	elif _adj(selected, cell):
		_deselect(selected)
		_do_swap(selected, cell)
		selected = Vector2i(-1, -1)
	else:
		_deselect(selected)
		selected = cell
		_select(cell)

func _adj(a: Vector2i, b: Vector2i) -> bool:
	var d = (a - b).abs()
	return (d.x == 1 and d.y == 0) or (d.x == 0 and d.y == 1)

func _select(cell: Vector2i):
	var n = nodes[cell.x][cell.y]
	if n:
		n.scale    = Vector2(1.14, 1.14)
		n.position = _gpos(cell.x, cell.y) - Vector2(4, 4)

func _deselect(cell: Vector2i):
	var n = nodes[cell.x][cell.y]
	if n:
		n.scale    = Vector2(1, 1)
		n.position = _gpos(cell.x, cell.y)

# ═══════════════════════════════════════════════
# SWAP
# ═══════════════════════════════════════════════
func _do_swap(a: Vector2i, b: Vector2i):
	animating = true

	# swap data
	var tmp = grid[a.x][a.y]
	grid[a.x][a.y] = grid[b.x][b.y]
	grid[b.x][b.y] = tmp

	if _find_clusters().is_empty():
		# revert
		tmp = grid[a.x][a.y]
		grid[a.x][a.y] = grid[b.x][b.y]
		grid[b.x][b.y] = tmp
		animating = false
		_shake(a, b)
		return

	# swap visuals
	var tn = nodes[a.x][a.y]
	nodes[a.x][a.y] = nodes[b.x][b.y]
	nodes[b.x][b.y] = tn
	if nodes[a.x][a.y]: nodes[a.x][a.y].position = _gpos(a.x, a.y)
	if nodes[b.x][b.y]: nodes[b.x][b.y].position = _gpos(b.x, b.y)

	tumble_mult = 1
	lbl_mult.text = "x1"

	await _cascade()
	animating = false

func _shake(a: Vector2i, b: Vector2i):
	var tw = create_tween()
	tw.set_parallel(true)
	for cell in [a, b]:
		var n = nodes[cell.x][cell.y]
		var ox = _gpos(cell.x, cell.y).x
		if n:
			tw.tween_property(n, "position:x", ox + 7, 0.05)
			tw.tween_property(n, "position:x", ox - 7, 0.08)
			tw.tween_property(n, "position:x", ox,     0.05)

# ═══════════════════════════════════════════════
# CASCADE
# ═══════════════════════════════════════════════
func _cascade():
	while true:
		var clusters = _find_clusters()
		if clusters.is_empty(): break

		# ── score ──
		var eff = FRENZY_MULTIPLIER if frenzy_active else tumble_mult
		var pts = 0
		for cl in clusters:
			var sz = cl.size()
			pts += sz * sz * 5   # quadratic: bigger clusters = way more points
			if sz > best_cluster:
				best_cluster = sz

		pts *= eff
		score += pts
		lbl_score.text = str(score)

		# ── combo message ──
		if tumble_mult > 1 or frenzy_active:
			var prefix = "🌟 FRENESI" if frenzy_active else "🔥 COMBO"
			_msg("%s x%d! +%d" % [prefix, eff, pts], Color(1, 0.95, 0.2))
		elif clusters[0].size() >= 6:
			_msg("✨ MEGA CLUSTER de %d!" % clusters[0].size(), Color(1, 0.7, 1))
		elif clusters[0].size() >= 4:
			_msg("Cluster de %d! 🍬" % clusters[0].size(), Color(1, 0.85, 0.5))

		# ── collect all cells ──
		var all_cells: Dictionary = {}
		for cl in clusters:
			for cell in cl:
				all_cells[cell] = true

		# ── merge: each cluster's bottom-right cell gets sum ──
		var merged: Dictionary = {}   # cell -> new value
		for cl in clusters:
			var val = grid[cl[0].x][cl[0].y]
			var merged_val = val * cl.size()
			# pick last cell (bottom-rightmost)
			var target = cl[cl.size() - 1]
			merged[target] = merged_val
			if merged_val > best_value:
				best_value = merged_val
				lbl_best.text = str(best_value)

		# zero out matched cells
		for cell in all_cells:
			grid[cell.x][cell.y] = 0

		# write merged values back
		for cell in merged:
			grid[cell.x][cell.y] = merged[cell]

		# ── animate removal ──
		var tw = create_tween()
		tw.set_parallel(true)
		for cell in all_cells:
			var n = nodes[cell.x][cell.y]
			if n == null: continue
			if cell in merged:
				tw.tween_property(n, "scale", Vector2(1.4, 1.4), 0.12)
				tw.tween_property(n, "scale", Vector2(1.0, 1.0), 0.10)
			else:
				tw.tween_property(n, "scale",          Vector2(0.05, 0.05), 0.16)
				tw.tween_property(n, "modulate:a",     0.0,                 0.16)
			_sparkle(_gpos(cell.x, cell.y) + Vector2(CELL_SIZE/2, CELL_SIZE/2))
		await tw.finished

		# rebuild affected nodes
		for cell in all_cells:
			if nodes[cell.x][cell.y]:
				nodes[cell.x][cell.y].queue_free()
				nodes[cell.x][cell.y] = null
			if grid[cell.x][cell.y] > 0:
				_make_tile(cell.x, cell.y)
				# pop-in
				nodes[cell.x][cell.y].scale = Vector2(0.5, 0.5)
				var pt = create_tween()
				pt.tween_property(nodes[cell.x][cell.y], "scale", Vector2(1,1), 0.14)

		await get_tree().create_timer(0.1).timeout

		# ── drop ──
		_drop()
		await get_tree().create_timer(0.14).timeout

		# ── fill ──
		_fill()
		await get_tree().create_timer(0.18).timeout

		# ── tumble multiplier ──
		tumble_mult += 1
		var disp = FRENZY_MULTIPLIER if frenzy_active else tumble_mult
		lbl_mult.text = "x%d" % disp

# ═══════════════════════════════════════════════
# CLUSTER FINDER  (BFS flood-fill per value)
# ═══════════════════════════════════════════════
func _find_clusters() -> Array:
	var visited: Dictionary = {}
	var result: Array = []

	for r in range(GRID_ROWS):
		for c in range(GRID_COLS):
			var cell = Vector2i(r, c)
			if cell in visited: continue
			var val = grid[r][c]
			if val <= 0: continue

			var cluster: Array = []
			var queue = [cell]
			while not queue.is_empty():
				var cur: Vector2i = queue.pop_front()
				if cur in visited: continue
				if not _in_grid(cur): continue
				if grid[cur.x][cur.y] != val: continue
				visited[cur] = true
				cluster.append(cur)
				for nb in [Vector2i(cur.x-1,cur.y), Vector2i(cur.x+1,cur.y),
							Vector2i(cur.x,cur.y-1), Vector2i(cur.x,cur.y+1)]:
					if not (nb in visited):
						queue.append(nb)

			if cluster.size() >= MIN_CLUSTER:
				# sort so target = bottom-right
				cluster.sort_custom(func(a,b): return a.x < b.x or (a.x==b.x and a.y < b.y))
				result.append(cluster)

	return result

# ═══════════════════════════════════════════════
# DROP & FILL
# ═══════════════════════════════════════════════
func _drop():
	for c in range(GRID_COLS):
		var wr = GRID_ROWS - 1
		for r in range(GRID_ROWS - 1, -1, -1):
			if grid[r][c] > 0:
				if wr != r:
					grid[wr][c]  = grid[r][c]
					grid[r][c]   = 0
					nodes[wr][c] = nodes[r][c]
					nodes[r][c]  = null
					if nodes[wr][c]:
						var tw = create_tween()
						tw.tween_property(nodes[wr][c], "position:y", _gpos(wr, c).y, 0.13)
				wr -= 1

func _fill():
	for r in range(GRID_ROWS):
		for c in range(GRID_COLS):
			if grid[r][c] == 0:
				var v = SPAWN_POOL[randi() % SPAWN_POOL.size()]
				grid[r][c] = v
				_make_tile(r, c)
				if nodes[r][c]:
					var ty = nodes[r][c].position.y
					nodes[r][c].position.y = GRID_OFF_Y - CELL_SIZE * 2
					var tw = create_tween()
					tw.tween_property(nodes[r][c], "position:y", ty, 0.18)

# ═══════════════════════════════════════════════
# FRENZY (process-based timer)
# ═══════════════════════════════════════════════
func _process(delta):
	if not frenzy_active: return
	frenzy_time -= delta
	frenzy_bar.size.x = 480 * max(frenzy_time / FRENZY_DURATION, 0)
	frenzy_lbl.text = "🌟 FRENESI! %ds 🌟" % max(int(frenzy_time), 0)
	if frenzy_time <= 0:
		_end_frenzy()

func _start_frenzy():
	frenzy_active = true
	frenzy_time   = FRENZY_DURATION
	frenzy_panel.visible = true

	# build frenzy label if not yet done
	if not is_instance_valid(frenzy_lbl):
		frenzy_lbl = Label.new()
		frenzy_lbl.position = Vector2(0, -2)
		frenzy_lbl.size     = Vector2(480, 14)
		frenzy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		frenzy_lbl.add_theme_font_size_override("font_size", 11)
		frenzy_lbl.add_theme_color_override("font_color", Color(1, 1, 0.3))
		frenzy_panel.add_child(frenzy_lbl)

	lbl_mult.text = "x%d" % FRENZY_MULTIPLIER
	_msg("🌟 MODO FRENESI ATIVADO! 🌟", Color(1, 1, 0.2))
	_flash(Color(1.0, 0.85, 0.15, 0.25))

func _end_frenzy():
	frenzy_active = false
	frenzy_panel.visible = false
	frenzy_stars  = 0
	lbl_mult.text = "x%d" % tumble_mult
	_msg("Frenesi acabou! 😢", Color(1, 0.6, 0.8))

# ═══════════════════════════════════════════════
# VFX
# ═══════════════════════════════════════════════
func _sparkle(pos: Vector2):
	var icons = ["✨","💫","⭐","🌟","✦","★"]
	var sp = Label.new()
	sp.text     = icons[randi() % icons.size()]
	sp.position = pos + Vector2(randf_range(-22, 22), randf_range(-22, 22))
	sp.add_theme_font_size_override("font_size", 16)
	add_child(sp)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "position:y", sp.position.y - 45, 0.5)
	tw.tween_property(sp, "modulate:a", 0.0,                0.5)
	await tw.finished
	sp.queue_free()

func _flash(col: Color):
	var f = ColorRect.new()
	f.size  = Vector2(480, 720)
	f.color = col
	add_child(f)
	var tw = create_tween()
	tw.tween_property(f, "modulate:a", 0.0, 0.4)
	await tw.finished
	f.queue_free()

func _msg(text: String, col: Color):
	lbl_msg.text = text
	lbl_msg.add_theme_color_override("font_color", col)
	var t = text
	get_tree().create_timer(2.2).timeout.connect(func():
		if lbl_msg.text == t: lbl_msg.text = ""
	)

# ═══════════════════════════════════════════════
# NAVIGATION
# ═══════════════════════════════════════════════
func _go_menu():
	Global.add_result(score, best_cluster)
	get_tree().change_scene_to_file("res://scenes/Menu.tscn")
