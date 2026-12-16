extends Node2D
## Ashfall is a compact, data-driven arena survivor. The world is drawn in _draw;
## menus and HUD are native Controls so they stay readable at different sizes.
const D = preload("res://scripts/game_data.gd")
const SAVE_PATH := "user://ashfall_profile.cfg"
const VIEW := Vector2(1280.0, 720.0)
const CENTER := Vector2(640.0, 360.0)

var rng := RandomNumberGenerator.new()
var state := "menu"
var hero_id := 0
var biome_id := 0
var coins := 0
var unlocked: Array[int] = [0]
var round_no := 1
var level_no := 1
var infinite := false
var round_time := 40.0
var run_elapsed := 0.0
var spawn_timer := 0.0
var boss_spawned := false
var boss_alive := false
var kills := 0
var xp := 0.0
var xp_goal := 12.0
var hp := 100.0
var hero_pos := CENTER
var hero_vel := Vector2.ZERO
var facing := Vector2.RIGHT
var walk_time := 0.0
var attack_timer := 0.0
var hurt_timer := 0.0
var xp_boost := 0.0
var coin_boost := 0.0
var magnet_active := 0.0
var stats: Dictionary = {}
var weapons: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var enemy_shots: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var floaters: Array[Dictionary] = []
var clock := 0.0
var shake := 0.0
var render_offset := Vector2.ZERO
var mouse_fire := false
var touch_move_id := -1
var touch_move_origin := Vector2.ZERO
var touch_move := Vector2.ZERO
var screen: Control
var menu_page: Control
var hud: Control
var modal: Control
var hero_info: Label
var coins_label: Label
var wave_label: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var boss_bar: ProgressBar
var boss_panel: PanelContainer
var weapon_label: Label
var message_label: Label
var rerolls := 1

func _ready() -> void:
	rng.randomize()
	_setup_input()
	_load_profile()
	_build_interface()
	_show_menu()
	set_process(true)

func _setup_input() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	var keys := {"move_left":[KEY_A, KEY_LEFT], "move_right":[KEY_D, KEY_RIGHT], "move_up":[KEY_W, KEY_UP], "move_down":[KEY_S, KEY_DOWN]}
	for action in keys:
		if InputMap.action_get_events(action).is_empty():
			for code in keys[action]:
				var ev := InputEventKey.new(); ev.physical_keycode = code; InputMap.action_add_event(action, ev)

func _process(delta: float) -> void:
	clock += delta
	if state != "run": queue_redraw(); return
	var dt := minf(delta, 0.05)
	run_elapsed += dt
	attack_timer = maxf(0.0, attack_timer - dt)
	hurt_timer = maxf(0.0, hurt_timer - dt)
	xp_boost = maxf(0.0, xp_boost - dt)
	coin_boost = maxf(0.0, coin_boost - dt)
	magnet_active = maxf(0.0, magnet_active - dt)
	hp = minf(float(stats.max_hp), hp + float(stats.regen) * dt)
	_update_player(dt)
	_update_spawning(dt)
	_update_enemies(dt)
	_update_shots(dt)
	_update_pickups(dt)
	_update_particles(dt)
	_update_floaters(dt)
	_update_weapons(dt)
	_update_hud()
	shake = maxf(0.0, shake - dt * 30.0)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if state == "run": _show_pause()
			elif state == "pause": _resume()
		elif event.keycode == KEY_R and state == "upgrade": _reroll_cards()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_fire = event.pressed
		if event.pressed and state == "run": _try_fire(true)
	if event is InputEventScreenTouch and state == "run":
		if event.pressed and event.position.x <= VIEW.x * .46 and touch_move_id < 0: touch_move_id = event.index; touch_move_origin = event.position; touch_move = Vector2.ZERO
		elif event.pressed: _fire_toward(event.position, true)
		elif event.index == touch_move_id: touch_move_id = -1; touch_move = Vector2.ZERO
	if event is InputEventScreenDrag and state == "run":
		if event.index == touch_move_id: touch_move = (event.position - touch_move_origin).limit_length(82.0) / 82.0
		elif event.position.x > VIEW.x * .46: facing = (event.position - CENTER).normalized()

func _build_interface() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	screen = Control.new(); screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); screen.mouse_filter = Control.MOUSE_FILTER_PASS; layer.add_child(screen)
	menu_page = Control.new(); menu_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); screen.add_child(menu_page)
	hud = Control.new(); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.visible = false; hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; screen.add_child(hud)
	_build_hud()

func _build_hud() -> void:
	var top := _panel(hud, Rect2(22, 18, 455, 106), Color("#111b2b"))
	var col := VBoxContainer.new(); col.position = Vector2(17, 12); col.add_theme_constant_override("separation", 7); top.add_child(col)
	wave_label = _label(col, "WAVE 01   ·   LEVEL 01", 16, Color("#f1f3eb")); col.add_child(wave_label)
	hp_bar = ProgressBar.new(); hp_bar.custom_minimum_size = Vector2(418, 17); hp_bar.show_percentage = false; _style_bar(hp_bar, Color("#f26778")); col.add_child(hp_bar)
	xp_bar = ProgressBar.new(); xp_bar.custom_minimum_size = Vector2(418, 10); xp_bar.show_percentage = false; _style_bar(xp_bar, Color("#5be5ca")); col.add_child(xp_bar)
	var right := _panel(hud, Rect2(0, 18, 240, 56), Color("#111b2b")); right.anchor_left = 1; right.anchor_right = 1; right.offset_left = -262; right.offset_right = -22
	coins_label = _label(right, "✦  0", 19, Color("#ffd474")); coins_label.position = Vector2(14, 8); coins_label.size = Vector2(212, 40); coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; right.add_child(coins_label)
	weapon_label = _label(hud, "", 13, Color("#c1d0df")); weapon_label.position = Vector2(30, 134); weapon_label.size = Vector2(430, 30); hud.add_child(weapon_label)
	boss_panel = _panel(hud, Rect2(0, 91, 500, 35), Color("#171a2a")); boss_panel.anchor_left = .5; boss_panel.anchor_right = .5; boss_panel.offset_left = -250; boss_panel.offset_right = 250; boss_panel.visible = false
	boss_bar = ProgressBar.new(); boss_bar.position = Vector2(8, 7); boss_bar.size = Vector2(484, 20); boss_bar.show_percentage = false; _style_bar(boss_bar, Color("#fc597c")); boss_panel.add_child(boss_bar)
	var pause := _button(hud, "Ⅱ", Vector2(0, 90), Vector2(48, 42), Color("#596d87")); pause.anchor_left = 1; pause.anchor_right = 1; pause.offset_left = -70; pause.offset_right = -22; pause.pressed.connect(_show_pause); hud.add_child(pause)
	var help := _label(hud, "WASD / FLECHAS · MOVER      RATÓN / TOQUE · APUNTAR      ESC · PAUSA", 12, Color("#9eafbf")); help.anchor_left = .5; help.anchor_right = .5; help.anchor_top = 1; help.anchor_bottom = 1; help.offset_left = -380; help.offset_right = 380; help.offset_top = -32; help.offset_bottom = -10; help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hud.add_child(help)
	message_label = _label(hud, "", 18, Color("#ffffff")); message_label.anchor_left = .5; message_label.anchor_right = .5; message_label.anchor_top = .18; message_label.anchor_bottom = .18; message_label.offset_left = -260; message_label.offset_right = 260; message_label.offset_top = 0; message_label.offset_bottom = 30; message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hud.add_child(message_label)

func _show_menu() -> void:
	state = "menu"; hud.visible = false; _clear(menu_page)
	var shade := ColorRect.new(); shade.color = Color("#0b1120"); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); menu_page.add_child(shade)
	var layout := VBoxContainer.new(); layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); layout.offset_left = 36; layout.offset_right = -36; layout.offset_top = 22; layout.offset_bottom = -22; layout.add_theme_constant_override("separation", 14); menu_page.add_child(layout)
	var header := HBoxContainer.new(); header.custom_minimum_size.y = 56; layout.add_child(header)
	var brand := _label(header, "ASHFALL   /   RIFT SURVIVORS", 27, Color("#eef2ed")); brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL; header.add_child(brand)
	var wallet := _label(header, "✦  %d CREDITS" % coins, 17, Color("#ffd474")); wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; header.add_child(wallet)
	var kicker := _label(layout, "CHOOSE YOUR RUNNER     ·     40 OPERATIVES     ·     10 BIOMES", 12, Color("#62e5ce")); layout.add_child(kicker)
	var body := HBoxContainer.new(); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; body.add_theme_constant_override("separation", 14); layout.add_child(body)
	var roster_panel := _panel(body, Rect2(), Color("#121d2e")); roster_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL; roster_panel.size_flags_stretch_ratio = 1.15
	var margin := _margins(roster_panel, 14); var roster := VBoxContainer.new(); roster.add_theme_constant_override("separation", 8); margin.add_child(roster)
	var search := LineEdit.new(); search.placeholder_text = "Search operative or class..."; search.custom_minimum_size.y = 36; roster.add_child(search)
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; roster.add_child(scroll)
	var grid := GridContainer.new(); grid.columns = 4; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6); scroll.add_child(grid)
	for i in range(40):
		var c: Dictionary = D.hero(i)
		var b := Button.new(); b.custom_minimum_size = Vector2(120, 45); b.text = ("%02d  %s" % [i + 1, c.name]) if unlocked.has(i) else ("🔒 %s" % c.name); b.tooltip_text = c.tagline; b.add_theme_font_size_override("font_size", 12); b.add_theme_color_override("font_color", c.color if unlocked.has(i) else Color("#778395")); b.add_theme_stylebox_override("normal", _style(Color("#202d42"), 7, Color("#354660"))); b.add_theme_stylebox_override("hover", _style(Color("#344761"), 7, Color("#67dcca"))); b.set_meta("query", ("%s %s" % [c.name, c.role]).to_lower())
		var hid := i; b.pressed.connect(_select_hero.bind(hid)); grid.add_child(b)
	search.text_changed.connect(_filter_roster.bind(grid)); _filter_roster("", grid)
	var card := _panel(body, Rect2(), Color("#151f32")); card.custom_minimum_size.x = 390
	var info_wrap := _margins(card, 18); var info := VBoxContainer.new(); info.add_theme_constant_override("separation", 8); info_wrap.add_child(info)
	var portrait := Control.new(); portrait.custom_minimum_size = Vector2(300, 240); portrait.draw.connect(_draw_portrait.bind(portrait)); info.add_child(portrait)
	var c: Dictionary = D.hero(hero_id)
	var name := _label(info, c.name.to_upper(), 23, c.color); name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; info.add_child(name)
	var role := _label(info, "%s   /   %s" % [c.role.to_upper(), c.weapon.name.to_upper()], 12, Color("#aabbd0")); role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; info.add_child(role)
	hero_info = _label(info, "HP %d     SPEED %d     ARMOR %d     CRIT %d%%\n%s" % [int(c.hp), int(c.speed), int(c.armor), int(c.crit * 100), c.tagline], 12, Color("#d8e1e9")); hero_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hero_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; info.add_child(hero_info)
	var spacer := Control.new(); spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL; info.add_child(spacer)
	var arena := HBoxContainer.new(); arena.alignment = BoxContainer.ALIGNMENT_CENTER; arena.add_theme_constant_override("separation", 12); layout.add_child(arena)
	var prev := _button(arena, "‹", Vector2.ZERO, Vector2(40, 38), Color("#596d87")); prev.pressed.connect(_cycle_biome.bind(-1)); arena.add_child(prev)
	var map := _label(arena, "%s    ·    %s" % [D.BIOMES[biome_id].name.to_upper(), D.BIOMES[biome_id].sub], 13, Color(D.BIOMES[biome_id].accent)); map.custom_minimum_size.x = 440; map.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; map.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; arena.add_child(map)
	var next := _button(arena, "›", Vector2.ZERO, Vector2(40, 38), Color("#596d87")); next.pressed.connect(_cycle_biome.bind(1)); arena.add_child(next)
	var footer := HBoxContainer.new(); footer.custom_minimum_size.y = 56; footer.alignment = BoxContainer.ALIGNMENT_END; footer.add_theme_constant_override("separation", 10); layout.add_child(footer)
	var unlock_btn := _button(footer, "UNLOCK · %d" % c.cost, Vector2.ZERO, Vector2(190, 50), Color("#c28e43")); unlock_btn.disabled = unlocked.has(hero_id); unlock_btn.pressed.connect(_unlock_hero); footer.add_child(unlock_btn)
	var play := _button(footer, "START RUN   →", Vector2.ZERO, Vector2(230, 50), Color("#43cdb5")); play.pressed.connect(_start_run); footer.add_child(play)
	queue_redraw()

func _draw_portrait(control: Control) -> void:
	var center := control.size * Vector2(.5, .52); var c: Dictionary = D.hero(hero_id); var tint: Color = c.color
	control.draw_circle(center + Vector2(0, 12), 105, Color(tint, .08)); control.draw_arc(center + Vector2(0, 12), 90, clock * .12, clock * .12 + 4.5, 64, Color(tint, .46), 2)
	control.draw_set_transform(center + Vector2(0, 85), 0, Vector2(68, 18)); control.draw_circle(Vector2.ZERO, 1, Color(0, 0, 0, .35)); control.draw_set_transform(Vector2.ZERO)
	control.draw_colored_polygon(PackedVector2Array([center + Vector2(-60, 75), center + Vector2(-46, 7), center + Vector2(0, -22), center + Vector2(48, 8), center + Vector2(60, 75)]), Color("#263549"))
	control.draw_circle(center + Vector2(0, 1), 44, tint.darkened(.18)); control.draw_circle(center + Vector2(0, -7), 37, tint)
	control.draw_rect(Rect2(center + Vector2(-29, -15), Vector2(58, 18)), Color("#172333")); control.draw_rect(Rect2(center + Vector2(-26, -13), Vector2(51, 11)), Color("#9eeced"))
	control.draw_circle(center + Vector2(-12, 12), 4, Color("#172333")); control.draw_circle(center + Vector2(12, 12), 4, Color("#172333")); control.draw_line(center + Vector2(42, 38), center + Vector2(95, 78), Color("#25303e"), 10); control.draw_line(center + Vector2(45, 37), center + Vector2(97, 77), tint.lightened(.2), 5)

func _select_hero(id: int) -> void:
	hero_id = id; _show_menu()

func _cycle_biome(dir: int) -> void:
	biome_id = posmod(biome_id + dir, D.BIOMES.size()); _show_menu()

func _filter_roster(query: String, grid: GridContainer) -> void:
	var q := query.strip_edges().to_lower()
	for child in grid.get_children(): child.visible = q.is_empty() or str(child.get_meta("query")).contains(q)

func _unlock_hero() -> void:
	var c: Dictionary = D.hero(hero_id)
	if unlocked.has(hero_id): _toast("Operative already available"); return
	if coins < int(c.cost): _toast("Not enough credits"); return
	coins -= int(c.cost); unlocked.append(hero_id); _save_profile(); _show_menu()

func _start_run() -> void:
	if not unlocked.has(hero_id): _toast("Unlock this operative first"); return
	_close_modal()
	_clear_run()
	var c: Dictionary = D.hero(hero_id)
	stats = {"max_hp":c.hp, "speed":c.speed, "armor":c.armor, "damage":c.damage, "rate":1.0, "crit":c.crit, "pierce":0, "magnet":120.0, "regen":0.0, "shots":1}
	hp = float(stats.max_hp); xp = 0; xp_goal = 12; level_no = 1; kills = 0; round_no = 1; round_time = 40; run_elapsed = 0; spawn_timer = .5; boss_spawned = false; boss_alive = false; infinite = false; hero_pos = CENTER; hero_vel = Vector2.ZERO; attack_timer = .3; touch_move_id = -1; touch_move = Vector2.ZERO; weapons = [{"id":rng.randi_range(0, D.WEAPONS.size() - 1), "level":1, "timer":0.2}]; state = "run"; menu_page.visible = false; hud.visible = true; boss_panel.visible = false; _update_hud(); queue_redraw()

func _update_player(dt: float) -> void:
	var d := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_move_id >= 0: d = touch_move
	hero_vel = hero_vel.move_toward(d * float(stats.speed), (1300.0 if d != Vector2.ZERO else 1650.0) * dt)
	hero_pos += hero_vel * dt
	hero_pos.x = clampf(hero_pos.x, 40, VIEW.x - 40); hero_pos.y = clampf(hero_pos.y, 52, VIEW.y - 44)
	if hero_vel.length() > 5:
		walk_time += dt * hero_vel.length() * .045
		facing = hero_vel.normalized()

func _update_spawning(dt: float) -> void:
	spawn_timer -= dt
	var cap := mini(140, 25 + round_no * 3)
	if spawn_timer <= 0 and enemies.size() < cap:
		spawn_timer = maxf(.18, .86 - round_no * .012)
		_spawn_enemy(false)
		if round_no > 3 and rng.randf() < minf(.5, round_no * .018): _spawn_enemy(false)
	if round_no % 5 == 0 and not boss_spawned:
		boss_spawned = true; boss_alive = true; _spawn_enemy(true); _announce("⚠  RIFT HERALD")
	round_time -= dt
	if round_time <= 0:
		if boss_alive: round_time = 2.0
		else: _finish_round()

func _spawn_enemy(boss: bool) -> void:
	var edge := rng.randi_range(0, 3); var pos := Vector2.ZERO
	if edge == 0: pos = Vector2(rng.randf_range(-100, VIEW.x + 100), -80)
	elif edge == 1: pos = Vector2(VIEW.x + 80, rng.randf_range(-30, VIEW.y + 30))
	elif edge == 2: pos = Vector2(rng.randf_range(-100, VIEW.x + 100), VIEW.y + 80)
	else: pos = Vector2(-80, rng.randf_range(-30, VIEW.y + 30))
	var idx := rng.randi_range(0, D.ENEMIES.size() - 1); var e: Dictionary = D.enemy(idx, round_no, level_no, boss)
	e["pos"] = pos; e["hp_now"] = e.hp; e["max_hp"] = e.hp; e["phase"] = rng.randf() * TAU; e["cooldown"] = rng.randf_range(.8, 2.2); e["flash"] = 0.0; e["touch"] = 0.0; e["windup"] = 0.0; e["hit_count"] = 0
	enemies.append(e)

func _update_enemies(dt: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]; var p: Vector2 = e.pos; var toward := hero_pos - p; var dist := toward.length(); var dir := toward.normalized(); var speed := float(e.speed)
		e.flash = maxf(0.0, float(e.flash) - dt); e.touch = maxf(0.0, float(e.touch) - dt); e.cooldown -= dt; e.phase = float(e.phase) + dt
		if e.kind == "ranged":
			if dist > 270: p += dir * speed * dt
			elif dist < 195: p -= dir * speed * dt
			if e.cooldown <= 0:
				e.cooldown = 2.4; _enemy_fire(p, dir, float(e.damage))
		elif e.kind == "flank":
			var side := Vector2(-dir.y, dir.x) * sin(float(e.phase) * 2.0) * .55
			p += (dir + side).normalized() * speed * dt
		elif e.kind == "boom": p += dir * speed * dt
		else: p += dir * speed * dt
		if e.kind == "boss" and e.cooldown <= 0:
			e.cooldown = 2.1; e.windup = .35
		if float(e.windup) > 0:
			e.windup -= dt
			if e.windup <= 0 and e.kind == "boss":
				for k in range(10): _enemy_fire(p, Vector2.RIGHT.rotated(TAU * k / 10.0), float(e.damage) * .72)
		if dist < float(e.radius) + 18 and e.touch <= 0:
			e.touch = .65
			if e.kind == "boom": _hurt(float(e.damage) * 1.45); _burst(p, Color(e.color), 24); e.hp_now = 0
			else: _hurt(float(e.damage))
		if e.kind == "boss" and dist < 270 and e.touch <= .12 and rng.randf() < dt * .7:
			shake = 4; e.touch = .5
		e.pos = p; enemies[i] = e
		if float(e.hp_now) <= 0: _kill_enemy(i)
	if enemies.size() % 3 == 0 and enemies.size() > 0: pass

func _enemy_fire(pos: Vector2, dir: Vector2, damage: float) -> void:
	enemy_shots.append({"pos":pos, "vel":dir.normalized() * 260.0, "life":3.0, "damage":damage, "color":Color("#ff8490"), "radius":7.0})

func _update_weapons(dt: float) -> void:
	for w in weapons:
		w.timer = float(w.timer) - dt
		if w.timer <= 0:
			var wd: Dictionary = D.WEAPONS[int(w.id)]
			w.timer = float(wd.cooldown) / maxf(.35, float(stats.rate))
			_fire_weapon(wd)
	if mouse_fire: _try_fire(true)

func _try_fire(manual: bool) -> void:
	if attack_timer > 0 or state != "run": return
	var target := _nearest_enemy(hero_pos)
	var aim := facing
	if manual:
		var cursor := get_global_mouse_position()
		if cursor.distance_to(CENTER) > 12: aim = (cursor - CENTER).normalized()
	elif target >= 0: aim = (enemies[target].pos - hero_pos).normalized()
	if target >= 0 and (not manual or get_global_mouse_position().distance_to(CENTER) < 70): aim = (enemies[target].pos - hero_pos).normalized()
	facing = aim; _fire_toward(aim, false)
	attack_timer = .34 / maxf(.4, float(stats.rate))

func _fire_toward(aim_or_point: Vector2, screen_point: bool) -> void:
	var aim := (aim_or_point - CENTER).normalized() if screen_point else aim_or_point.normalized()
	var wd: Dictionary = D.WEAPONS[int(weapons[0].id)]
	if wd.kind == "slash": _slash(aim, float(wd.range), float(wd.damage), Color(wd.color))
	else: _spawn_projectile(aim, float(wd.damage), float(wd.range), Color(wd.color), int(stats.pierce), 9)

func _fire_weapon(wd: Dictionary) -> void:
	var target := _nearest_enemy(hero_pos); var aim := facing
	if target >= 0: aim = (enemies[target].pos - hero_pos).normalized()
	match wd.kind:
		"slash": _slash(aim, float(wd.range), float(wd.damage), Color(wd.color))
		"fan":
			for j in range(3): _spawn_projectile(aim.rotated(float(j - 1) * .17), float(wd.damage), float(wd.range), Color(wd.color), int(stats.pierce), 8)
		"drone":
			var count := 1 + int((float(weapons[0].level) - 1) / 2.0)
			for j in range(count):
				var d := Vector2.RIGHT.rotated(clock * 2.6 + TAU * j / count); var p := hero_pos + d * 76
				var enemy_id := _nearest_enemy(p, 95)
				if enemy_id >= 0: _damage_enemy(enemy_id, float(wd.damage) * float(stats.damage), Color(wd.color), false, d * 150)
		"orbit":
			var angle := clock * 3.2; var p := hero_pos + Vector2.RIGHT.rotated(angle) * 100
			for i in range(enemies.size()):
				if p.distance_to(enemies[i].pos) < float(enemies[i].radius) + 16: _damage_enemy(i, float(wd.damage) * float(stats.damage), Color(wd.color), false, (p - hero_pos).normalized() * 110)
			_spawn_projectile(aim, float(wd.damage), float(wd.range), Color(wd.color), int(stats.pierce), 10)
		"bomb": _spawn_projectile(aim, float(wd.damage), float(wd.range), Color(wd.color), 0, 14, true)
		_: _spawn_projectile(aim, float(wd.damage), float(wd.range), Color(wd.color), int(stats.pierce), 8)

func _spawn_projectile(aim: Vector2, base_damage: float, reach: float, color: Color, pierce: int, radius: float, explosive: bool = false) -> void:
	var count := int(stats.shots)
	for n in range(count):
		var spread := float(n - (count - 1) / 2.0) * .09
		shots.append({"pos":hero_pos + aim.rotated(spread) * 25, "vel":aim.rotated(spread) * (540.0 if not explosive else 390.0), "damage":base_damage * float(stats.damage), "life":reach / 540.0, "pierce":pierce, "color":color, "radius":radius, "explosive":explosive})

func _slash(aim: Vector2, reach: float, damage: float, color: Color) -> void:
	var hit: Array[int] = []
	for i in range(enemies.size()):
		var delta: Vector2 = enemies[i].pos - hero_pos
		if delta.length() < reach + float(enemies[i].radius) and absf(aim.angle_to(delta.normalized())) < 1.1: hit.append(i)
	for n in range(hit.size() - 1, -1, -1):
		var i: int = hit[n]
		_damage_enemy(i, damage * float(stats.damage), color, rng.randf() < float(stats.crit), (enemies[i].pos - hero_pos).normalized() * 260)
	_burst(hero_pos + aim * (reach * .64), color, 10)

func _update_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]; s.pos += s.vel * dt; s.life -= dt
		var hit := false
		for j in range(enemies.size() - 1, -1, -1):
			if s.pos.distance_to(enemies[j].pos) < float(enemies[j].radius) + float(s.radius):
				if s.explosive:
					_explosion(s.pos, float(s.damage), Color(s.color), 105)
				else:
					_damage_enemy(j, float(s.damage), Color(s.color), rng.randf() < float(stats.crit), s.vel.normalized() * 100)
					if int(s.pierce) > 0: s.pierce = int(s.pierce) - 1
					else: hit = true
				if hit: break
		if hit or float(s.life) <= 0: shots.remove_at(i)
		else: shots[i] = s
	for i in range(enemy_shots.size() - 1, -1, -1):
		var s: Dictionary = enemy_shots[i]; s.pos += s.vel * dt; s.life -= dt
		if s.pos.distance_to(hero_pos) < 22: _hurt(float(s.damage)); enemy_shots.remove_at(i)
		elif float(s.life) <= 0: enemy_shots.remove_at(i)
		else: enemy_shots[i] = s

func _damage_enemy(i: int, amount: float, color: Color, critical: bool, knock: Vector2) -> void:
	if i < 0 or i >= enemies.size(): return
	var e: Dictionary = enemies[i]; e.hp_now = float(e.hp_now) - amount; e.flash = .12; e.pos += knock * .025; enemies[i] = e
	floaters.append({"pos":e.pos + Vector2(rng.randf_range(-8, 8), -float(e.radius)), "text":str(int(amount)), "color":Color("#ffe778") if critical else color, "life":.75, "max":.75, "vel":Vector2(rng.randf_range(-12, 12), -35)})
	if critical: shake = maxf(shake, 2.0)
	if float(e.hp_now) <= 0: _kill_enemy(i)

func _kill_enemy(i: int) -> void:
	if i < 0 or i >= enemies.size(): return
	var e: Dictionary = enemies[i]; var pos: Vector2 = e.pos; var boss: bool = e.boss
	enemies.remove_at(i); kills += 1
	var xp_value := 4.0 if not boss else 45.0
	pickups.append({"kind":"xp", "pos":pos, "value":xp_value, "age":0.0, "vel":Vector2.ZERO})
	var gold := int((1 if not boss else 20) * (2 if coin_boost > 0 else 1)); coins += gold
	if boss: boss_alive = false; boss_panel.visible = false; coins += 40; _announce("HERALD DOWN  ·  +40 CREDITS"); shake = 18
	_burst(pos, Color(e.color), 15 if not boss else 40)
	if not boss and rng.randf() < .07: pickups.append({"kind":"heal", "pos":pos + Vector2(12, 6), "value":18.0, "age":0.0, "vel":Vector2.ZERO})
	if not boss:
		for kind in D.DROPS:
			if rng.randf() < float(D.DROPS[kind]): pickups.append({"kind":kind, "pos":pos + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12)), "value":1.0, "age":0.0, "vel":Vector2.ZERO})
	_update_hud()

func _update_pickups(dt: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]; p.age = float(p.age) + dt
		var delta: Vector2 = hero_pos - p.pos; var range := 110.0 * (1.0 + float(stats.magnet))
		if p.kind == "xp" and magnet_active > 0: range = 3000
		if delta.length() < range:
			p.vel = (p.vel as Vector2).move_toward(delta.normalized() * 420, 1000 * dt); p.pos += p.vel * dt
		else:
			p.vel = (p.vel as Vector2).move_toward(Vector2.ZERO, 500 * dt); p.pos += p.vel * dt
		if p.pos.distance_to(hero_pos) < 23:
			_collect(p); pickups.remove_at(i)
		else: pickups[i] = p

func _collect(p: Dictionary) -> void:
	match str(p.kind):
		"xp": _gain_xp(float(p.value) * (2.0 if xp_boost > 0 else 1.0))
		"magnet": magnet_active = 10.0; _announce("ALL EXPERIENCE PULLED IN")
		"bomb":
			var ids: Array[int] = []; for i in range(enemies.size()): ids.append(i)
			for i in range(ids.size() - 1, -1, -1): _kill_enemy(i)
			_explosion(hero_pos, 0, Color("#ff667b"), 700); shake = 15; _announce("SCREEN CLEAR  ·  REWARDS COLLECTED")
		"xp_boost": xp_boost = 18.0; _announce("DOUBLE XP  ·  18 SEC")
		"coin_boost": coin_boost = 20.0; _announce("DOUBLE CREDITS  ·  20 SEC")
		"heal": hp = minf(float(stats.max_hp), hp + float(p.value))

func _gain_xp(amount: float) -> void:
	xp += amount
	if xp >= xp_goal:
		xp -= xp_goal; level_no += 1; xp_goal = ceil(xp_goal * 1.34 + level_no * .7); _show_upgrade()

func _update_particles(dt: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]; p.life = float(p.life) - dt; p.pos += p.vel * dt; p.vel *= .94
		if p.life <= 0: particles.remove_at(i)
		else: particles[i] = p

func _update_floaters(dt: float) -> void:
	for i in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[i]; f.life = float(f.life) - dt; f.pos += f.vel * dt
		if f.life <= 0: floaters.remove_at(i)
		else: floaters[i] = f

func _burst(pos: Vector2, color: Color, amount: int) -> void:
	for i in range(amount):
		var a := rng.randf() * TAU; var speed := rng.randf_range(45, 240)
		particles.append({"pos":pos, "vel":Vector2.RIGHT.rotated(a) * speed, "color":color, "life":rng.randf_range(.22, .7), "max":.7, "size":rng.randf_range(2, 6)})

func _explosion(pos: Vector2, damage: float, color: Color, radius: float) -> void:
	var ids: Array[int] = []
	for i in range(enemies.size()):
		if (enemies[i].pos as Vector2).distance_to(pos) < radius: ids.append(i)
	for j in range(ids.size() - 1, -1, -1):
		var i: int = ids[j]
		if damage <= 0: _kill_enemy(i)
		else: _damage_enemy(i, damage, color, false, (enemies[i].pos - pos).normalized() * 400)
	_burst(pos, color, 50); shake = maxf(shake, 12)

func _hurt(damage: float) -> void:
	if hurt_timer > 0 or state != "run": return
	hp -= maxf(1.0, damage - float(stats.armor)); hurt_timer = .34; shake = maxf(shake, 5)
	if hp <= 0: hp = 0; _game_over()

func _nearest_enemy(pos: Vector2, max_distance: float = 9000.0) -> int:
	var result := -1; var best := max_distance
	for i in range(enemies.size()):
		var d: float = pos.distance_squared_to(enemies[i].pos)
		if d < best * best: best = sqrt(d); result = i
	return result

func _finish_round() -> void:
	coins += 12 + round_no * 2; _save_profile()
	if round_no >= 50 and not infinite: _show_round50(); return
	round_no += 1; round_time = 40.0; boss_spawned = false; boss_alive = false; _announce("WAVE %02d  ·  +%d CREDITS" % [round_no, 12 + (round_no - 1) * 2])

func _show_upgrade() -> void:
	state = "upgrade"; rerolls = 1; _show_cards()

func _show_cards() -> void:
	_clear_modal(); var content := _modal_shell("LEVEL %02d  ·  CHOOSE AN UPGRADE" % level_no, "Three picks. Build your way out.")
	var row := HBoxContainer.new(); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; row.add_theme_constant_override("separation", 16); content.add_child(row)
	var choices: Array[Dictionary] = []
	for i in range(3):
		var card: Dictionary = D.UPGRADES[rng.randi_range(0, D.UPGRADES.size() - 1)].duplicate(true)
		if rng.randf() < .36: card["weapon_id"] = D.UPGRADE_WEAPONS[rng.randi_range(0, D.UPGRADE_WEAPONS.size() - 1)]
		choices.append(card)
	for card in choices:
		var b := Button.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(250, 250); b.text = "%s\n\n%s\n\n%s\n\n%s" % ["✦  NEW!" if card.has("weapon_id") else str(card.icon), card.name, card.desc, "ADD SIGNATURE WEAPON" if card.has("weapon_id") else "UPGRADE  ·  LEVEL %02d" % level_no]; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_font_size_override("font_size", 19); b.add_theme_color_override("font_color", Color("#eef3ed")); b.add_theme_stylebox_override("normal", _style(Color("#1b2b40"), 14, Color(card.color if card.has("color") else "#5c82a3"))); b.add_theme_stylebox_override("hover", _style(Color("#2d4561"), 14, Color("#5be5ca"))); b.pressed.connect(_apply_upgrade.bind(card)); row.add_child(b)
	var footer := HBoxContainer.new(); footer.alignment = BoxContainer.ALIGNMENT_CENTER; footer.add_theme_constant_override("separation", 12); content.add_child(footer)
	var reroll := _button(footer, "REROLL  (R) · %d" % rerolls, Vector2.ZERO, Vector2(190, 46), Color("#617994")); reroll.disabled = rerolls <= 0; reroll.pressed.connect(_reroll_cards); footer.add_child(reroll)
	var skip := _button(footer, "SKIP", Vector2.ZERO, Vector2(130, 46), Color("#48566a")); skip.pressed.connect(_skip_upgrade); footer.add_child(skip)

func _reroll_cards() -> void:
	if state == "upgrade" and rerolls > 0: rerolls -= 1; _show_cards()

func _apply_upgrade(card: Dictionary) -> void:
	if card.has("weapon_id"):
		var wid: int = card.weapon_id; var found := false
		for w in weapons:
			if int(w.id) == wid: w.level = mini(5, int(w.level) + 1); found = true; break
		if not found and weapons.size() < 6: weapons.append({"id":wid, "level":1, "timer":.3})
		else: stats.damage = float(stats.damage) * 1.12
	else:
		match str(card.stat):
			"damage": stats.damage = float(stats.damage) * (1 + float(card.amount))
			"rate": stats.rate = minf(2.8, float(stats.rate) * (1 + float(card.amount)))
			"speed": stats.speed = minf(390, float(stats.speed) * (1 + float(card.amount)))
			"armor": stats.armor = float(stats.armor) + float(card.amount)
			"hp": stats.max_hp = float(stats.max_hp) + float(card.amount); hp += float(card.amount)
			"pierce": stats.pierce = int(stats.pierce) + int(card.amount)
			"magnet": stats.magnet = float(stats.magnet) + float(card.amount)
			"crit": stats.crit = minf(.7, float(stats.crit) + float(card.amount))
			"regen": stats.regen = float(stats.regen) + float(card.amount)
			"shots": stats.shots = mini(5, int(stats.shots) + int(card.amount))
	_close_modal(); state = "run"; _update_hud()

func _skip_upgrade() -> void:
	_close_modal(); state = "run"

func _show_pause() -> void:
	if state != "run": return
	state = "pause"; var content := _modal_shell("PAUSED", "Breathe. The rift can wait.")
	var resume := _button(content, "RESUME RUN", Vector2.ZERO, Vector2(260, 56), Color("#43cdb5")); resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; resume.pressed.connect(_resume); content.add_child(resume)
	var menu := _button(content, "RETURN TO MENU", Vector2.ZERO, Vector2(260, 52), Color("#596d87")); menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; menu.pressed.connect(_leave_to_menu); content.add_child(menu)

func _resume() -> void:
	_close_modal(); state = "run"

func _show_round50() -> void:
	state = "round50"; var content := _modal_shell("ROUND 50  ·  RIFT CONQUERED", "%d kills     ·     level %d     ·     %d credits" % [kills, level_no, coins])
	var menu := _button(content, "EXIT TO MENU", Vector2.ZERO, Vector2(300, 56), Color("#596d87")); menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; menu.pressed.connect(_leave_to_menu); content.add_child(menu)
	var inf := _button(content, "ENTER INFINITE MODE  →", Vector2.ZERO, Vector2(300, 60), Color("#44d0b1")); inf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; inf.pressed.connect(_enter_infinite); content.add_child(inf)

func _enter_infinite() -> void:
	_close_modal(); infinite = true; round_no = 51; round_time = 40; boss_spawned = false; boss_alive = false; state = "run"; _announce("INFINITE MODE  ·  WAVE 51")

func _game_over() -> void:
	state = "game_over"; _save_profile(); var content := _modal_shell("RUN OVER", "%d kills     ·     wave %d     ·     level %d" % [kills, round_no, level_no])
	var retry := _button(content, "RUN AGAIN", Vector2.ZERO, Vector2(280, 54), Color("#43cdb5")); retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; retry.pressed.connect(_start_run); content.add_child(retry)
	var menu := _button(content, "RETURN TO MENU", Vector2.ZERO, Vector2(280, 50), Color("#596d87")); menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; menu.pressed.connect(_leave_to_menu); content.add_child(menu)

func _leave_to_menu() -> void:
	_close_modal(); _clear_run(); _save_profile(); _show_menu()

func _modal_shell(title: String, subtitle: String) -> VBoxContainer:
	var overlay := ColorRect.new(); overlay.name = "Modal"; overlay.color = Color(0.025, 0.04, 0.075, .88); overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); screen.add_child(overlay); modal = overlay
	var frame := _panel(overlay, Rect2(), Color("#121d30")); frame.anchor_left = .06; frame.anchor_right = .94; frame.anchor_top = .08; frame.anchor_bottom = .92
	var wrap := _margins(frame, 24); var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 13); wrap.add_child(box)
	var h := _label(box, title, 26, Color("#f1f2eb")); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(h)
	var s := _label(box, subtitle, 13, Color("#9fb5c7")); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(s)
	return box

func _clear_modal() -> void:
	_close_modal()

func _close_modal() -> void:
	if is_instance_valid(modal): modal.queue_free()
	modal = null

func _announce(text: String) -> void:
	if not is_instance_valid(message_label): return
	message_label.text = text
	await get_tree().create_timer(1.8).timeout
	if is_instance_valid(message_label) and message_label.text == text: message_label.text = ""

func _toast(text: String) -> void:
	_announce(text)

func _update_hud() -> void:
	if not is_instance_valid(hud): return
	wave_label.text = "WAVE %02d%s   ·   LEVEL %02d   ·   %02d:%02d" % [round_no, " ∞" if infinite else "", level_no, int(maxf(0, round_time)) / 60, int(maxf(0, round_time)) % 60]
	hp_bar.max_value = float(stats.get("max_hp", 100)); hp_bar.value = hp
	xp_bar.max_value = xp_goal; xp_bar.value = xp
	coins_label.text = "✦  %d%s%s" % [coins, "   ·   XP x2 %02d" % int(xp_boost) if xp_boost > 0 else "", "   ·   GOLD x2 %02d" % int(coin_boost) if coin_boost > 0 else ""]
	var names := PackedStringArray()
	for w in weapons: names.append("%s %d" % [D.WEAPONS[int(w.id)].name, int(w.level)])
	weapon_label.text = "   ·   ".join(names)
	var boss: Dictionary = {}
	for e in enemies:
		if e.boss: boss = e; break
	if boss.is_empty(): boss_panel.visible = false
	else: boss_panel.visible = true; boss_bar.max_value = float(boss.max_hp); boss_bar.value = float(boss.hp_now)

func _draw() -> void:
	render_offset = Vector2(sin(clock * 71.0), cos(clock * 89.0)) * shake
	var biome: Dictionary = D.BIOMES[biome_id]; var floor_color := Color(biome.floor); var detail := Color(biome.detail); var accent := Color(biome.accent)
	draw_rect(Rect2(Vector2.ZERO, VIEW), floor_color)
	var motif: int = biome.motif
	for y in range(-1, 16):
		for x in range(-1, 25):
			var tile := Rect2(x * 56.0, y * 56.0, 55, 55)
			var v := int(posmod(x * 31 + y * 47 + x * y * 3, 9))
			if v == 0: draw_rect(tile, Color(detail, .24))
			if motif == 0:
				if posmod(x, 6) == 0: draw_rect(Rect2(tile.position + Vector2(4, 0), Vector2(2, 56)), Color("#abb6c2", .12))
				if posmod(y, 4) == 0 and posmod(x, 2) == 0: draw_line(tile.position + Vector2(0, 50), tile.position + Vector2(19, 39), Color("#151c25", .45), 2)
			elif motif == 1 and v == 1:
				draw_arc(tile.position + Vector2(29, 30), 16, 0, TAU, 22, Color(accent, .20), 2)
			elif motif == 3:
				draw_rect(tile.grow(-6), Color(detail, .25), false, 1)
			elif motif == 5:
				draw_line(tile.position + Vector2(6, 48), tile.position + Vector2(44, 8), Color("#e8f7ff", .12), 1)
			elif motif == 7 and v == 2:
				draw_rect(Rect2(tile.position + Vector2(5, 5), Vector2(45, 2)), Color(accent, .3))
			elif motif == 8 and v == 0:
				draw_circle(tile.position + Vector2(27, 24), 11, Color(accent, .11))
			elif motif == 9 and v == 3:
				draw_line(tile.position + Vector2(2, 4), tile.position + Vector2(44, 39), Color(accent, .12), 2)
	for n in range(18):
		var px := float(posmod(n * 197 + 31, 1230) + 24); var py := float(posmod(n * 113 + 73, 660) + 24)
		if Vector2(px, py).distance_to(hero_pos) < 95: continue
		_draw_decor(Vector2(px, py), motif, detail, accent, n)
	for p in pickups: _draw_pickup(p, accent)
	for s in shots: _draw_bullet(s.pos + render_offset, s.color, float(s.radius), true)
	for s in enemy_shots: _draw_bullet(s.pos + render_offset, s.color, float(s.radius), false)
	for e in enemies: _draw_enemy(e)
	for p in particles:
		var fade := clampf(float(p.life) / float(p.max), 0, 1); draw_circle(p.pos + render_offset, float(p.size) * (.5 + fade), Color(p.color, fade))
	for f in floaters:
		var a := clampf(float(f.life) / float(f.max), 0, 1); draw_string(ThemeDB.fallback_font, f.pos + render_offset, f.text, HORIZONTAL_ALIGNMENT_CENTER, 60, 16 if not f.text.is_valid_int() else (19 if int(f.text) > 30 else 14), Color(f.color, a))
	if state == "run" or state == "pause" or state == "upgrade" or state == "round50" or state == "game_over": _draw_hero(hero_pos + render_offset, accent)
	_draw_vignette()

func _draw_decor(p: Vector2, motif: int, color: Color, accent: Color, seed: int) -> void:
	match motif:
		0:
			draw_rect(Rect2(p + Vector2(-16, -12), Vector2(32, 24)), Color("#202a34")); draw_rect(Rect2(p + Vector2(-12, -9), Vector2(24, 18)), Color(color, .42)); draw_line(p + Vector2(-7, 0), p + Vector2(6, -5), Color("#161c24", .8), 2)
		1:
			draw_line(p + Vector2(0, 24), p + Vector2(-4, -10), Color("#182b27"), 9); draw_circle(p + Vector2(-5, -12), 18, Color("#294a39")); draw_circle(p + Vector2(-7, -16), 10, Color(accent, .38))
		2:
			draw_colored_polygon(PackedVector2Array([p + Vector2(-28, 12), p + Vector2(-17, -19), p + Vector2(7, -29), p + Vector2(25, 4), p + Vector2(18, 17)]), Color("#9c6650")); draw_line(p + Vector2(-16, 8), p + Vector2(14, -3), Color(accent, .35), 2)
		3:
			draw_rect(Rect2(p + Vector2(-20, -14), Vector2(40, 28)), Color("#263841"), true, 4); draw_rect(Rect2(p + Vector2(-14, -8), Vector2(28, 3)), Color(accent, .6)); draw_circle(p + Vector2(0, 3), 5, Color(accent, .3))
		4:
			draw_rect(Rect2(p + Vector2(-23, -18), Vector2(46, 36)), Color("#383244")); draw_rect(Rect2(p + Vector2(-17, -12), Vector2(34, 24)), Color(color, .30), false, 3)
		5:
			draw_colored_polygon(PackedVector2Array([p + Vector2(-22, 15), p + Vector2(-7, -17), p + Vector2(18, -22), p + Vector2(25, 13)]), Color("#8baabc", .55)); draw_line(p + Vector2(-4, 7), p + Vector2(15, -12), Color.WHITE, 2)
		6:
			draw_circle(p, 25, Color("#281e27")); draw_arc(p, 17, clock * .1, clock * .1 + 4.8, 24, Color(accent, .6), 4); draw_circle(p + Vector2(3, -4), 5, Color("#ffbd67"))
		7:
			draw_rect(Rect2(p + Vector2(-22, -18), Vector2(44, 36)), Color("#222138"), true, 3); draw_rect(Rect2(p + Vector2(-16, -12), Vector2(32, 4)), Color(accent, .58)); draw_rect(Rect2(p + Vector2(-16, 8), Vector2(32, 2)), Color("#68d7e8", .45))
		8:
			_ellipse(p, Vector2(30, 17), Color("#1c3236")); draw_arc(p, 24, 0, TAU, 24, Color(accent, .4), 2); draw_circle(p + Vector2(4, -2), 5, Color(accent, .45))
		_:
			draw_circle(p, 26, Color("#171c30")); draw_arc(p, 22, clock * .08 + seed, clock * .08 + seed + 3.4, 32, Color(accent, .5), 2); draw_circle(p, 4, Color(accent, .35))

func _draw_enemy(e: Dictionary) -> void:
	var p: Vector2 = e.pos + render_offset + Vector2(0, sin(clock * 5 + float(e.phase)) * 2)
	var r: float = float(e.radius); var col := Color("#ffffff") if float(e.flash) > 0 else Color(e.color)
	_ellipse(p + Vector2(0, r * .78), Vector2(r * .85, r * .30), Color(0, 0, 0, .38))
	if e.boss:
		draw_arc(p, r + 12 + sin(clock * 4) * 4, clock, clock + 4.7, 48, Color(col, .56), 3)
		draw_arc(p, r + 24, -clock * .7, -clock * .7 + 4.2, 48, Color(col, .25), 6)
	var poly := PackedVector2Array([p + Vector2(-r, -r * .35), p + Vector2(-r * .7, -r), p + Vector2(r * .55, -r * .93), p + Vector2(r, -r * .12), p + Vector2(r * .7, r * .8), p + Vector2(-r * .65, r * .85)])
	draw_colored_polygon(poly, Color("#111a25")); draw_colored_polygon(PackedVector2Array([p + Vector2(-r * .78, -r * .33), p + Vector2(-r * .57, -r * .76), p + Vector2(r * .43, -r * .70), p + Vector2(r * .75, -r * .1), p + Vector2(r * .52, r * .62), p + Vector2(-r * .51, r * .64)]), col)
	draw_circle(p + Vector2(-r * .28, -r * .06), maxf(2, r * .12), Color("#fff3d4")); draw_circle(p + Vector2(r * .27, -r * .06), maxf(2, r * .12), Color("#fff3d4")); draw_line(p + Vector2(-r * .25, r * .27), p + Vector2(r * .25, r * .27), Color("#421c28"), 2)
	if e.boss or float(e.hp_now) < float(e.max_hp):
		var width := 92.0 if not e.boss else 156.0; var y := p.y - r - 12
		draw_rect(Rect2(p.x - width * .5, y, width, 6), Color("#17202b")); draw_rect(Rect2(p.x - width * .5, y, width * clampf(float(e.hp_now) / float(e.max_hp), 0, 1), 6), col)

func _draw_hero(p: Vector2, accent: Color) -> void:
	var c: Dictionary = D.hero(hero_id); var tint: Color = c.color; var step := sin(walk_time) * 5 if hero_vel.length() > 5 else 0.0; var bob := absf(sin(walk_time * 2)) * 2 if hero_vel.length() > 5 else sin(clock * 2) * 1.0
	_ellipse(p + Vector2(0, 25), Vector2(23, 9), Color(0, 0, 0, .38))
	draw_line(p + Vector2(-9, 15), p + Vector2(-10 - step, 23), Color("#172333"), 7); draw_line(p + Vector2(9, 15), p + Vector2(10 + step, 23), Color("#172333"), 7)
	draw_arc(p, 34, clock * .5, clock * .5 + 4.1, 32, Color(accent, .54), 2)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 10 - bob), p + Vector2(-14, -11 - bob), p + Vector2(0, -21 - bob), p + Vector2(15, -10 - bob), p + Vector2(19, 10 - bob)]), Color("#151f2c")); draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 8 - bob), p + Vector2(-10, -9 - bob), p + Vector2(0, -17 - bob), p + Vector2(11, -9 - bob), p + Vector2(14, 8 - bob)]), tint)
	draw_circle(p + Vector2(0, -2 - bob), 11, Color("#f0c4a0")); draw_rect(Rect2(p + Vector2(-12, -9 - bob), Vector2(24, 7)), Color("#25364a")); draw_rect(Rect2(p + Vector2(-9, -8 - bob), Vector2(18, 4)), Color("#a5e8e7")); draw_circle(p + Vector2(-4, -1 - bob), 1.8, Color("#192432")); draw_circle(p + Vector2(4, -1 - bob), 1.8, Color("#192432"))
	var d := facing.normalized(); var muzzle := p + d * 27
	draw_line(p + d * 7, muzzle + d * 13, Color("#17202e"), 8); draw_line(p + d * 8 + Vector2(0, -1), muzzle + d * 12, tint.lightened(.25), 4)
	if hurt_timer > .15: draw_arc(p, 39, 0, TAU, 40, Color("#ff6178", .7), 3)

func _draw_pickup(p: Dictionary, accent: Color) -> void:
	var pos: Vector2 = p.pos + render_offset + Vector2(0, sin(float(p.age) * 5) * 3); var c := Color("#6cf1d2"); var glyph := "•"
	match str(p.kind):
		"magnet": c = Color("#72bfff"); glyph = "M"
		"bomb": c = Color("#ff667d"); glyph = "!"
		"xp_boost": c = Color("#c390ff"); glyph = "2×"
		"coin_boost": c = Color("#ffd56d"); glyph = "¢"
		"heal": c = Color("#82e5a5"); glyph = "+"
	draw_circle(pos, 14, Color(c, .16)); draw_arc(pos, 11, clock, clock + 4.7, 24, c, 2); draw_circle(pos, 6, c); draw_string(ThemeDB.fallback_font, pos + Vector2(-4, 5), glyph, HORIZONTAL_ALIGNMENT_CENTER, 14, 10, Color("#182437"))

func _draw_bullet(pos: Vector2, color_value: Variant, radius: float, player: bool) -> void:
	var c := Color(color_value); draw_circle(pos, radius + 5, Color(c, .18)); draw_circle(pos, radius, c); draw_circle(pos - Vector2(2, 2), maxf(1, radius * .32), Color.WHITE)

func _draw_vignette() -> void:
	for i in range(5):
		var border := Color(0.02, 0.03, 0.06, .045)
		draw_rect(Rect2(Vector2(i * 16, i * 16), VIEW - Vector2(i * 32, i * 32)), border, false, 22)

func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_set_transform(center, 0, radius); draw_circle(Vector2.ZERO, 1, color); draw_set_transform(Vector2.ZERO)

func _panel(parent: Control, rect: Rect2, color: Color) -> PanelContainer:
	var p := PanelContainer.new(); p.position = rect.position; p.size = rect.size
	var style := StyleBoxFlat.new(); style.bg_color = color; style.set_corner_radius_all(12); style.set_border_width_all(1); style.border_color = Color("#35465c"); style.shadow_color = Color(0, 0, 0, .3); style.shadow_size = 12; p.add_theme_stylebox_override("panel", style); parent.add_child(p); return p

func _margins(parent: Control, amount: int) -> MarginContainer:
	var wrap := MarginContainer.new(); wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]: wrap.add_theme_constant_override("margin_" + side, amount)
	parent.add_child(wrap); return wrap

func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", color); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

func _button(parent: Control, text: String, pos: Vector2, dimensions: Vector2, color: Color) -> Button:
	var b := Button.new(); b.text = text; b.position = pos; b.size = dimensions; b.custom_minimum_size = dimensions; b.add_theme_font_size_override("font_size", 15); b.add_theme_color_override("font_color", Color("#f3f2e9")); b.add_theme_stylebox_override("normal", _style(color.darkened(.35), 9, Color("#52627a"))); b.add_theme_stylebox_override("hover", _style(color.darkened(.1), 9, color.lightened(.18))); b.add_theme_stylebox_override("pressed", _style(color, 9, color.lightened(.25))); return b

func _style(color: Color, radius: int, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = color; s.set_corner_radius_all(radius); s.set_border_width_all(1); s.border_color = border; return s

func _style_bar(bar: ProgressBar, color: Color) -> void:
	var background := StyleBoxFlat.new(); background.bg_color = Color("#25334a"); background.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new(); fill.bg_color = color; fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", background); bar.add_theme_stylebox_override("fill", fill)

func _clear(node: Node) -> void:
	for child in node.get_children(): child.queue_free()

func _clear_run() -> void:
	enemies.clear(); shots.clear(); enemy_shots.clear(); pickups.clear(); particles.clear(); floaters.clear(); weapons.clear()

func _load_profile() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE_PATH) == OK:
		coins = int(f.get_value("profile", "coins", 0)); var saved: Variant = f.get_value("profile", "unlocked", [0]); unlocked.clear()
		for id in saved: unlocked.append(int(id))
	if not unlocked.has(0): unlocked.push_front(0)

func _save_profile() -> void:
	var f := ConfigFile.new(); f.set_value("profile", "coins", coins); f.set_value("profile", "unlocked", unlocked); f.save(SAVE_PATH)

func _exit_tree() -> void:
	_save_profile()

