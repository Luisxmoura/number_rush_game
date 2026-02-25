extends Node2D

# === CONSTANTS ===
const GRID_COLS = 8
const GRID_ROWS = 8
const CELL_SIZE = 52
const GRID_OFFSET_X = 20
const GRID_OFFSET_Y = 140

# Starting values that can appear on new tiles
const SPAWN_VALUES = [2, 2, 2, 4, 4, 8]  # Weighted: mostly 2s and 4s

# Color thresholds: value -> color
# Colors get "hotter" as numbers get bigger
func _value_to_color(value: int) -> Color:
	match value:
		2:    return Color(0.95, 0.85, 0.65)  # Warm cream
		4:    return Color(0.95, 0.70, 0.40)  # Orange
		8:    return Color(0.95, 0.50, 0.20)  # Deep orange
		16:   return Color(0.90, 0.30, 0.20)  # Red-orange
		32:   return Color(0.85, 0.15, 0.30)  # Red
		64:   return Color(0.70, 0.10, 0.55)  # Crimson-purple
		128:  return Color(0.55, 0.10, 0.80)  # Purple
		256:  return Color(0.30, 0.15, 0.90)  # Deep blue-purple
		512:  return Color(0.10, 0.45, 0.95)  # Blue
		1024: return Color(0.05, 0.75, 0.80)  # Cyan
		2048: return Color(0.10, 0.90, 0.45)  # Green
		_:
			# Very high values: golden glow
			return Color(1.0, 0.85, 0.10)

func _value_to_text_color(value: int) -> Color:
	if value <= 4:
		return Color(0.3, 0.2, 0.1)  # Dark for light backgrounds
	return Color(1.0, 1.0, 1.0)     # White for dark backgrounds

func _font_size_for_value(value: int) -> int:
	if value < 100:   return 20
	if value < 1000:  return 16
	if value < 10000: return 13
	return 10

# === VARIABLES ===
var grid = []        # 2D array of int values (0 = empty)
var selected_cell = Vector2i(-1, -1)
var score = 0
var moves_left = 30
var is_animating = false
var combo_count = 0
var highest_tile = 0

# Node references
var score_label: Label
var moves_label: Label
var combo_label: Label
var highest_label: Label
var candy_nodes = []
var game_over_panel: Panel

# === LIFECYCLE ===

func _ready():
	_setup_ui()
	_init_grid()
	_draw_grid()

func _setup_ui():
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.10, 0.08, 0.12)
	bg.size = Vector2(480, 720)
	add_child(bg)

	# Top bar
	var top_bar = ColorRect.new()
	top_bar.color = Color(0.15, 0.12, 0.22)
	top_bar.size = Vector2(480, 130)
	top_bar.position = Vector2(0, 0)
	add_child(top_bar)

	# Title
	var title = Label.new()
	title.text = "✨ Number Fusion ✨"
	title.position = Vector2(0, 6)
	title.size = Vector2(480, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	add_child(title)

	# --- Score panel ---
	_make_stat_panel(10, 48, "SCORE", Color(0.95, 0.80, 0.20))
	score_label = _make_stat_value(10, 65, "0", Color(1.0, 0.95, 0.4))

	# --- Moves panel ---
	_make_stat_panel(170, 48, "MOVES", Color(0.4, 1.0, 0.6))
	moves_label = _make_stat_value(170, 65, str(moves_left), Color(0.5, 1.0, 0.6))

	# --- Best tile panel ---
	_make_stat_panel(330, 48, "BEST", Color(0.9, 0.5, 1.0))
	highest_label = _make_stat_value(330, 65, "2", Color(1.0, 0.75, 1.0))

	# Combo floating label (shown briefly on combos)
	combo_label = Label.new()
	combo_label.text = ""
	combo_label.position = Vector2(0, 108)
	combo_label.size = Vector2(480, 28)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.add_theme_font_size_override("font_size", 16)
	combo_label.add_theme_color_override("font_color", Color(1, 0.6, 0.1))
	add_child(combo_label)

	# Grid background
	var grid_bg = ColorRect.new()
	grid_bg.color = Color(0.12, 0.10, 0.18)
	grid_bg.size = Vector2(GRID_COLS * CELL_SIZE + 16, GRID_ROWS * CELL_SIZE + 16)
	grid_bg.position = Vector2(GRID_OFFSET_X - 8, GRID_OFFSET_Y - 8)
	add_child(grid_bg)

	# Grid cell outlines
	for row in range(GRID_ROWS):
		for col in range(GRID_COLS):
			var cell_bg = ColorRect.new()
			cell_bg.color = Color(0.20, 0.17, 0.28)
			cell_bg.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4)
			cell_bg.position = Vector2(GRID_OFFSET_X + col * CELL_SIZE + 2, GRID_OFFSET_Y + row * CELL_SIZE + 2)
			add_child(cell_bg)

	# Bottom hint
	var legend_bg = ColorRect.new()
	legend_bg.color = Color(0.12, 0.10, 0.18)
	legend_bg.size = Vector2(480, 50)
	legend_bg.position = Vector2(0, 670)
	add_child(legend_bg)

	var legend_label = Label.new()
	legend_label.text = "Swap adjacent tiles to match 3+ equal numbers!"
	legend_label.position = Vector2(0, 680)
	legend_label.size = Vector2(480, 30)
	legend_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend_label.add_theme_font_size_override("font_size", 12)
	legend_label.add_theme_color_override("font_color", Color(0.7, 0.65, 0.8))
	add_child(legend_label)

	# Game Over panel
	game_over_panel = Panel.new()
	game_over_panel.position = Vector2(60, 220)
	game_over_panel.size = Vector2(360, 280)
	game_over_panel.visible = false

	var go_bg = ColorRect.new()
	go_bg.color = Color(0.08, 0.06, 0.14, 0.97)
	go_bg.size = Vector2(360, 280)
	game_over_panel.add_child(go_bg)

	var go_border = ColorRect.new()
	go_border.color = Color(1.0, 0.85, 0.1, 0.6)
	go_border.size = Vector2(356, 276)
	go_border.position = Vector2(2, 2)
	game_over_panel.add_child(go_border)

	var go_inner = ColorRect.new()
	go_inner.color = Color(0.08, 0.06, 0.14)
	go_inner.size = Vector2(352, 272)
	go_inner.position = Vector2(4, 4)
	game_over_panel.add_child(go_inner)

	var go_title = Label.new()
	go_title.text = "Game Over!"
	go_title.position = Vector2(0, 22)
	go_title.size = Vector2(360, 50)
	go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_title.add_theme_font_size_override("font_size", 30)
	go_title.add_theme_color_override("font_color", Color(1, 0.9, 0.2))
	game_over_panel.add_child(go_title)

	var go_score = Label.new()
	go_score.name = "FinalScore"
	go_score.text = "Score: 0"
	go_score.position = Vector2(0, 80)
	go_score.size = Vector2(360, 35)
	go_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_score.add_theme_font_size_override("font_size", 20)
	go_score.add_theme_color_override("font_color", Color(1, 1, 1))
	game_over_panel.add_child(go_score)

	var go_best = Label.new()
	go_best.name = "FinalBest"
	go_best.text = "Best tile: 2"
	go_best.position = Vector2(0, 120)
	go_best.size = Vector2(360, 35)
	go_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_best.add_theme_font_size_override("font_size", 18)
	go_best.add_theme_color_override("font_color", Color(0.9, 0.7, 1.0))
	game_over_panel.add_child(go_best)

	var restart_btn = Button.new()
	restart_btn.text = "Play Again"
	restart_btn.position = Vector2(90, 190)
	restart_btn.size = Vector2(180, 50)
	restart_btn.add_theme_font_size_override("font_size", 18)
	restart_btn.pressed.connect(_restart_game)
	game_over_panel.add_child(restart_btn)

	add_child(game_over_panel)

func _make_stat_panel(x: int, y: int, title_text: String, col: Color):
	var panel_bg = ColorRect.new()
	panel_bg.color = Color(0.20, 0.16, 0.30, 0.9)
	panel_bg.size = Vector2(140, 50)
	panel_bg.position = Vector2(x, y)
	add_child(panel_bg)

	var lbl = Label.new()
	lbl.text = title_text
	lbl.position = Vector2(x, y + 2)
	lbl.size = Vector2(140, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	add_child(lbl)

func _make_stat_value(x: int, y: int, initial: String, col: Color) -> Label:
	var lbl = Label.new()
	lbl.text = initial
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(140, 30)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", col)
	add_child(lbl)
	return lbl

# === GRID LOGIC ===

func _init_grid():
	grid = []
	candy_nodes = []
	for row in range(GRID_ROWS):
		grid.append([])
		candy_nodes.append([])
		for col in range(GRID_COLS):
			var val = _get_spawn_value_no_match(row, col)
			grid[row].append(val)
			candy_nodes[row].append(null)

func _get_spawn_value_no_match(row: int, col: int) -> int:
	for _attempt in range(10):
		var val = SPAWN_VALUES[randi() % SPAWN_VALUES.size()]
		var makes_match = false

		if col >= 2 and grid[row][col-1] == val and grid[row][col-2] == val:
			makes_match = true
		if row >= 2 and grid[row-1][col] == val and grid[row-2][col] == val:
			makes_match = true

		if not makes_match:
			return val

	return SPAWN_VALUES[randi() % SPAWN_VALUES.size()]

func _draw_grid():
	for row in range(GRID_ROWS):
		for col in range(GRID_COLS):
			if candy_nodes[row][col] != null:
				candy_nodes[row][col].queue_free()
			candy_nodes[row][col] = null

	for row in range(GRID_ROWS):
		for col in range(GRID_COLS):
			if grid[row][col] > 0:
				_create_tile_node(row, col)

func _create_tile_node(row: int, col: int):
	var value = grid[row][col]
	var pos = _grid_to_screen(row, col)

	var container = Node2D.new()
	container.position = pos
	add_child(container)

	var bg_color = _value_to_color(value)
	var text_color = _value_to_text_color(value)
	var font_size = _font_size_for_value(value)

	# Outer shadow
	var shadow = ColorRect.new()
	shadow.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4)
	shadow.position = Vector2(2, 3)
	shadow.color = bg_color.darkened(0.45)
	container.add_child(shadow)

	# Main tile
	var tile = ColorRect.new()
	tile.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4)
	tile.position = Vector2(2, 2)
	tile.color = bg_color
	container.add_child(tile)

	# Shine highlight
	var shine = ColorRect.new()
	shine.size = Vector2(16, 8)
	shine.position = Vector2(6, 6)
	shine.color = Color(1, 1, 1, 0.25)
	container.add_child(shine)

	# Number label
	var label = Label.new()
	label.text = str(value)
	label.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 4)
	label.position = Vector2(2, 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	container.add_child(label)

	candy_nodes[row][col] = container

func _grid_to_screen(row: int, col: int) -> Vector2:
	return Vector2(
		GRID_OFFSET_X + col * CELL_SIZE,
		GRID_OFFSET_Y + row * CELL_SIZE
	)

func _screen_to_grid(pos: Vector2) -> Vector2i:
	var col = int((pos.x - GRID_OFFSET_X) / CELL_SIZE)
	var row = int((pos.y - GRID_OFFSET_Y) / CELL_SIZE)
	return Vector2i(row, col)

# === INPUT ===

func _input(event):
	if is_animating or moves_left <= 0:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var grid_pos = _screen_to_grid(event.position)
		if _is_valid_cell(grid_pos):
			_handle_cell_tap(grid_pos)

func _is_valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_ROWS and cell.y >= 0 and cell.y < GRID_COLS

func _handle_cell_tap(cell: Vector2i):
	if selected_cell == Vector2i(-1, -1):
		selected_cell = cell
		_highlight_cell(cell, true)
	else:
		if selected_cell == cell:
			_highlight_cell(cell, false)
			selected_cell = Vector2i(-1, -1)
		elif _are_adjacent(selected_cell, cell):
			_highlight_cell(selected_cell, false)
			_try_swap(selected_cell, cell)
			selected_cell = Vector2i(-1, -1)
		else:
			_highlight_cell(selected_cell, false)
			selected_cell = cell
			_highlight_cell(cell, true)

func _are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	var diff = (a - b).abs()
	return (diff.x == 1 and diff.y == 0) or (diff.x == 0 and diff.y == 1)

func _highlight_cell(cell: Vector2i, highlight: bool):
	var node = candy_nodes[cell.x][cell.y]
	if node == null:
		return
	if highlight:
		node.scale = Vector2(1.12, 1.12)
		node.position = _grid_to_screen(cell.x, cell.y) - Vector2(3, 3)
	else:
		node.scale = Vector2(1.0, 1.0)
		node.position = _grid_to_screen(cell.x, cell.y)

# === SWAP & MATCH ===

func _try_swap(a: Vector2i, b: Vector2i):
	is_animating = true

	var tmp = grid[a.x][a.y]
	grid[a.x][a.y] = grid[b.x][b.y]
	grid[b.x][b.y] = tmp

	var matches = _find_matches()
	if matches.is_empty():
		tmp = grid[a.x][a.y]
		grid[a.x][a.y] = grid[b.x][b.y]
		grid[b.x][b.y] = tmp
		is_animating = false
		_shake_cells(a, b)
		return

	moves_left -= 1
	moves_label.text = str(moves_left)
	_swap_visual_nodes(a, b)
	combo_count = 1

	await _process_matches_cascade()

	is_animating = false

	if moves_left <= 0:
		_show_game_over()

func _swap_visual_nodes(a: Vector2i, b: Vector2i):
	var tmp_node = candy_nodes[a.x][a.y]
	candy_nodes[a.x][a.y] = candy_nodes[b.x][b.y]
	candy_nodes[b.x][b.y] = tmp_node

	if candy_nodes[a.x][a.y]:
		candy_nodes[a.x][a.y].position = _grid_to_screen(a.x, a.y)
	if candy_nodes[b.x][b.y]:
		candy_nodes[b.x][b.y].position = _grid_to_screen(b.x, b.y)

func _shake_cells(a: Vector2i, b: Vector2i):
	var tween = create_tween()
	tween.set_parallel(true)
	for cell in [a, b]:
		var node = candy_nodes[cell.x][cell.y]
		var orig_x = _grid_to_screen(cell.x, cell.y).x
		if node:
			tween.tween_property(node, "position:x", orig_x + 5, 0.05)
			tween.tween_property(node, "position:x", orig_x - 5, 0.08)
			tween.tween_property(node, "position:x", orig_x, 0.05)

# === MATCH FINDING ===

func _find_matches() -> Array:
	var matched = {}

	# Horizontal
	for row in range(GRID_ROWS):
		var col = 0
		while col < GRID_COLS - 2:
			var val = grid[row][col]
			if val > 0:
				var run_end = col
				while run_end + 1 < GRID_COLS and grid[row][run_end + 1] == val:
					run_end += 1
				if run_end - col >= 2:
					for c in range(col, run_end + 1):
						matched[Vector2i(row, c)] = true
					col = run_end + 1
					continue
			col += 1

	# Vertical
	for col in range(GRID_COLS):
		var row = 0
		while row < GRID_ROWS - 2:
			var val = grid[row][col]
			if val > 0:
				var run_end = row
				while run_end + 1 < GRID_ROWS and grid[run_end + 1][col] == val:
					run_end += 1
				if run_end - row >= 2:
					for r in range(row, run_end + 1):
						matched[Vector2i(r, col)] = true
					row = run_end + 1
					continue
			row += 1

	return matched.keys()

# === CASCADE PROCESSING ===

func _process_matches_cascade():
	while true:
		var matches = _find_matches()
		if matches.is_empty():
			break

		var merge_results = _compute_merge_results(matches)

		# Score: sum of merged values x combo
		var round_score = 0
		for cell in merge_results:
			round_score += merge_results[cell]
		round_score *= combo_count
		score += round_score
		score_label.text = str(score)

		# Update highest tile
		for cell in merge_results:
			if merge_results[cell] > highest_tile:
				highest_tile = merge_results[cell]
				highest_label.text = str(highest_tile)

		combo_label.text = "COMBO x" + str(combo_count) + "!" if combo_count > 1 else ""

		_apply_merges(matches, merge_results)

		await _animate_remove(matches, merge_results)
		await get_tree().create_timer(0.08).timeout

		_drop_candies()
		await get_tree().create_timer(0.15).timeout
		_fill_new_candies()
		await get_tree().create_timer(0.18).timeout

		combo_count += 1

	combo_label.text = ""
	combo_count = 0

func _compute_merge_results(matches: Array) -> Dictionary:
	var merge_results = {}
	var processed = {}

	var sorted = matches.duplicate()
	sorted.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))

	for cell in sorted:
		if cell in processed:
			continue

		var val = grid[cell.x][cell.y]
		var group = _flood_group(cell, val, matches)
		var merged_value = val * group.size()
		var target = group[group.size() - 1]

		merge_results[target] = merged_value

		for c in group:
			processed[c] = true

	return merge_results

func _flood_group(start: Vector2i, val: int, match_set: Array) -> Array:
	var match_dict = {}
	for c in match_set:
		match_dict[c] = true

	var visited = {}
	var queue = [start]
	var group = []

	while not queue.is_empty():
		var current = queue.pop_front()
		if current in visited:
			continue
		if not (current in match_dict):
			continue
		if grid[current.x][current.y] != val:
			continue
		visited[current] = true
		group.append(current)

		for neighbor in [
			Vector2i(current.x - 1, current.y),
			Vector2i(current.x + 1, current.y),
			Vector2i(current.x, current.y - 1),
			Vector2i(current.x, current.y + 1)
		]:
			if _is_valid_cell(neighbor) and not (neighbor in visited):
				queue.append(neighbor)

	group.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))
	return group

func _apply_merges(matches: Array, merge_results: Dictionary):
	for cell in matches:
		grid[cell.x][cell.y] = 0
	for cell in merge_results:
		grid[cell.x][cell.y] = merge_results[cell]

func _animate_remove(matches: Array, merge_results: Dictionary):
	var tween = create_tween()
	tween.set_parallel(true)

	for cell in matches:
		var node = candy_nodes[cell.x][cell.y]
		if node == null:
			continue
		if cell in merge_results:
			# Pulse the merge target
			tween.tween_property(node, "scale", Vector2(1.35, 1.35), 0.12)
			tween.tween_property(node, "scale", Vector2(1.0, 1.0), 0.12)
		else:
			# Shrink and fade non-targets
			tween.tween_property(node, "scale", Vector2(0.05, 0.05), 0.16)
			tween.tween_property(node, "modulate:a", 0.0, 0.16)

	await tween.finished

	for cell in matches:
		if cell in merge_results:
			if candy_nodes[cell.x][cell.y]:
				candy_nodes[cell.x][cell.y].queue_free()
				candy_nodes[cell.x][cell.y] = null
			_create_tile_node(cell.x, cell.y)
			# Pop-in animation for new merged tile
			if candy_nodes[cell.x][cell.y]:
				candy_nodes[cell.x][cell.y].scale = Vector2(0.6, 0.6)
				var pop = create_tween()
				pop.tween_property(candy_nodes[cell.x][cell.y], "scale", Vector2(1.0, 1.0), 0.15)
		else:
			if candy_nodes[cell.x][cell.y]:
				candy_nodes[cell.x][cell.y].queue_free()
				candy_nodes[cell.x][cell.y] = null

func _drop_candies():
	for col in range(GRID_COLS):
		var write_row = GRID_ROWS - 1
		for row in range(GRID_ROWS - 1, -1, -1):
			if grid[row][col] > 0:
				if write_row != row:
					grid[write_row][col] = grid[row][col]
					grid[row][col] = 0
					candy_nodes[write_row][col] = candy_nodes[row][col]
					candy_nodes[row][col] = null
					if candy_nodes[write_row][col]:
						var tween = create_tween()
						tween.tween_property(candy_nodes[write_row][col], "position:y", _grid_to_screen(write_row, col).y, 0.15)
				write_row -= 1

func _fill_new_candies():
	for row in range(GRID_ROWS):
		for col in range(GRID_COLS):
			if grid[row][col] == 0:
				var val = SPAWN_VALUES[randi() % SPAWN_VALUES.size()]
				grid[row][col] = val
				_create_tile_node(row, col)
				if candy_nodes[row][col]:
					var target_y = candy_nodes[row][col].position.y
					candy_nodes[row][col].position.y = GRID_OFFSET_Y - CELL_SIZE * 3
					var tween = create_tween()
					tween.tween_property(candy_nodes[row][col], "position:y", target_y, 0.2)

# === GAME OVER ===

func _show_game_over():
	var fs = game_over_panel.get_node("FinalScore")
	if fs:
		fs.text = "Score: " + str(score)
	var fb = game_over_panel.get_node("FinalBest")
	if fb:
		fb.text = "Best tile: " + str(highest_tile)
	game_over_panel.visible = true

func _restart_game():
	score = 0
	moves_left = 30
	combo_count = 0
	highest_tile = 0
	score_label.text = "0"
	moves_label.text = str(moves_left)
	combo_label.text = ""
	highest_label.text = "2"
	game_over_panel.visible = false

	for row in range(GRID_ROWS):
		for col in range(GRID_COLS):
			if candy_nodes[row][col]:
				candy_nodes[row][col].queue_free()
				candy_nodes[row][col] = null

	_init_grid()
	_draw_grid()
