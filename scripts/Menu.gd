extends Node2D

func _ready():
	_build_ui()

func _build_ui():
	# === BACKGROUND ===
	var bg = ColorRect.new()
	bg.size = Vector2(480, 720)
	bg.color = Color(0.12, 0.04, 0.18)
	add_child(bg)

	# Gradient overlay strips for depth
	for i in range(6):
		var strip = ColorRect.new()
		strip.size = Vector2(480, 30)
		strip.position = Vector2(0, i * 120)
		strip.color = Color(0.85, 0.15, 0.55, 0.06)
		add_child(strip)

	# === TOP DECORATIVE BAND ===
	var top_band = ColorRect.new()
	top_band.size = Vector2(480, 180)
	top_band.color = Color(0.75, 0.10, 0.55, 0.85)
	add_child(top_band)

	# Sparkle decorations (static dots simulating candy lights)
	var sparkle_positions = [
		Vector2(30, 20), Vector2(80, 50), Vector2(150, 15), Vector2(220, 40),
		Vector2(300, 10), Vector2(370, 45), Vector2(430, 25), Vector2(60, 80),
		Vector2(200, 75), Vector2(340, 65), Vector2(450, 90), Vector2(110, 95)
	]
	var sparkle_colors = [
		Color(1,1,0.3), Color(1,0.4,0.8), Color(0.4,1,0.8),
		Color(1,0.8,0.2), Color(0.6,0.4,1), Color(1,0.3,0.5)
	]
	for i in range(sparkle_positions.size()):
		var sp = ColorRect.new()
		sp.size = Vector2(6, 6)
		sp.position = sparkle_positions[i]
		sp.color = sparkle_colors[i % sparkle_colors.size()]
		add_child(sp)

	# === LOGO / TITLE ===
	var title_shadow = Label.new()
	title_shadow.text = "⭐✨ NUMBER RUSH ✨⭐"
	title_shadow.position = Vector2(2, 32)
	title_shadow.size = Vector2(480, 60)
	title_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_shadow.add_theme_font_size_override("font_size", 34)
	title_shadow.add_theme_color_override("font_color", Color(0.3, 0, 0.15, 0.8))
	add_child(title_shadow)

	var title = Label.new()
	title.text = "⭐✨ NUMBER RUSH ✨⭐"
	title.position = Vector2(0, 30)
	title.size = Vector2(480, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.3))
	title.add_theme_color_override("font_outline_color", Color(0.4, 0.0, 0.2, 0.95))
	title.add_theme_constant_override("outline_size", 7)
	add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Match • Cluster • Frenzy!"
	subtitle.position = Vector2(0, 90)
	subtitle.size = Vector2(480, 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(1.0, 0.75, 0.95))
	add_child(subtitle)

	# Candy strip decoration
	var candy_strip = Label.new()
	candy_strip.text = "2  4  8  16  32  64  128"
	candy_strip.position = Vector2(0, 130)
	candy_strip.size = Vector2(480, 40)
	candy_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	candy_strip.add_theme_font_size_override("font_size", 18)
	candy_strip.add_theme_color_override("font_color", Color(1.0, 0.95, 0.3))
	add_child(candy_strip)

	# === LAST RESULTS PANEL ===
	var results_panel_bg = ColorRect.new()
	results_panel_bg.size = Vector2(440, 320)
	results_panel_bg.position = Vector2(20, 200)
	results_panel_bg.color = Color(0.18, 0.06, 0.28, 0.92)
	add_child(results_panel_bg)

	# Panel border
	var border = ColorRect.new()
	border.size = Vector2(436, 316)
	border.position = Vector2(22, 202)
	border.color = Color(0.85, 0.20, 0.65, 0.5)
	add_child(border)

	var inner = ColorRect.new()
	inner.size = Vector2(432, 312)
	inner.position = Vector2(24, 204)
	inner.color = Color(0.18, 0.06, 0.28)
	add_child(inner)

	var results_title = Label.new()
	results_title.text = "⭐ LAST RESULTS ⭐"
	results_title.position = Vector2(20, 212)
	results_title.size = Vector2(440, 30)
	results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results_title.add_theme_font_size_override("font_size", 15)
	results_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	add_child(results_title)

	# Results rows
	if Global.last_results.is_empty():
		var empty_label = Label.new()
		empty_label.text = "Play to score 🍬"
		empty_label.position = Vector2(20, 270)
		empty_label.size = Vector2(440, 80)
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_font_size_override("font_size", 14)
		empty_label.add_theme_color_override("font_color", Color(0.8, 0.6, 0.9))
		add_child(empty_label)
	else:
		for i in range(Global.last_results.size()):
			var result = Global.last_results[i]
			var row_y = 250 + i * 50

			# Row bg alternating
			var row_bg = ColorRect.new()
			row_bg.size = Vector2(432, 44)
			row_bg.position = Vector2(24, row_y)
			row_bg.color = Color(0.25, 0.08, 0.38, 0.6) if i % 2 == 0 else Color(0.20, 0.06, 0.30, 0.6)
			add_child(row_bg)

			var medal = "*"
			var row_label = Label.new()
			row_label.text = "%s  Score: %d   Best cluster: %d" % [medal, result.score, result.best_cluster]
			row_label.position = Vector2(30, row_y + 8)
			row_label.size = Vector2(420, 30)
			row_label.add_theme_font_size_override("font_size", 13)
			row_label.add_theme_color_override("font_color", Color(1, 0.9, 1))
			add_child(row_label)

			var time_label = Label.new()
			time_label.text = result.timestamp.substr(0, 16)
			time_label.position = Vector2(320, row_y + 8)
			time_label.size = Vector2(130, 30)
			time_label.add_theme_font_size_override("font_size", 10)
			time_label.add_theme_color_override("font_color", Color(0.7, 0.5, 0.8))
			add_child(time_label)

	# === PLAY BUTTON ===
	var play_btn_shadow = ColorRect.new()
	play_btn_shadow.size = Vector2(244, 64)
	play_btn_shadow.position = Vector2(120, 556)
	play_btn_shadow.color = Color(0.5, 0.0, 0.3, 0.6)
	add_child(play_btn_shadow)

	var play_btn_bg = ColorRect.new()
	play_btn_bg.size = Vector2(240, 60)
	play_btn_bg.position = Vector2(120, 550)
	play_btn_bg.color = Color(0.90, 0.15, 0.55)
	add_child(play_btn_bg)

	var play_btn_shine = ColorRect.new()
	play_btn_shine.size = Vector2(240, 12)
	play_btn_shine.position = Vector2(120, 550)
	play_btn_shine.color = Color(1, 1, 1, 0.2)
	add_child(play_btn_shine)

	var play_btn = Button.new()
	play_btn.text = "🍬  PLAY!  🍬"
	play_btn.position = Vector2(120, 550)
	play_btn.size = Vector2(240, 60)
	play_btn.add_theme_font_size_override("font_size", 22)
	play_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	play_btn.flat = true
	play_btn.pressed.connect(_on_play_pressed)
	add_child(play_btn)

	# Version / credits
	var credits = Label.new()
	credits.text = "Luis Moura 25.02.2026"
	credits.position = Vector2(0, 695)
	credits.size = Vector2(480, 20)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_size_override("font_size", 10)
	credits.add_theme_color_override("font_color", Color(0.5, 0.3, 0.6))
	add_child(credits)

func _on_play_pressed():
	get_tree().change_scene_to_file("res://scenes/Game.tscn")
