extends Node3D
## Core runtime: procedural arena, survival loop, UI and persistent meta progression.

const Data = preload("res://scripts/game_data.gd")
const TouchStickScript = preload("res://scripts/touch_stick.gd")
const ARENA := 25.0
const SAVE_PATH := "user://mazerun_profile.cfg"

var rng := RandomNumberGenerator.new()
var save := ConfigFile.new()
var coins := 0
var unlocked: Array[int] = [0]
var selected_character := 0
var selected_map := 0
var run_weapon := ""
var player: CharacterBody3D
var camera: Camera3D
var world_root: Node3D
var enemy_root: Node3D
var pickup_root: Node3D
var effect_root: Node3D
var hud: CanvasLayer
var menu_root: Control
var overlay: Control
var status_label: Label
var wave_label: Label
var health_bar: ProgressBar
var xp_bar: ProgressBar
var coin_label: Label
var timer_label: Label
var selected_info: Label
var character_grid: GridContainer
var touch_stick: Control
var enemies: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var stats := {"max_hp":100.0,"damage":12.0,"attack_speed":1.0,"move_speed":8.0,"armor":0.0,"crit":0.05,"range":1.0,"magnet":4.0,"xp_gain":1.0,"regen":0.0,"luck":0.0}
var hp := 100.0
var xp := 0.0
var xp_needed := 8.0
var level := 1
var round_number := 1
var wave_time := 55.0
var elapsed := 0.0
var spawn_clock := 0.0
var attack_clock := 0.0
var contact_clock := 0.0
var boss_spawned := false
var infinite_mode := false
var run_active := false
var xp_multiplier := 1.0
var coin_multiplier := 1.0
var xp_boost_timer := 0.0
var coin_boost_timer := 0.0
var rng_seed := 0

func _ready() -> void:
	rng.randomize()
	_load_save()
	_build_world()
	_build_hud()
	_show_main_menu()

func _process(delta: float) -> void:
	if not run_active:
		_update_effects(delta)
		return
	_update_run(delta)

func _physics_process(delta: float) -> void:
	if not run_active or player == null:
		return
	var direction := Vector3.ZERO
	direction.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	direction.z = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	if touch_stick != null and touch_stick.visible:
		var touch_direction: Vector2 = touch_stick.get_vector()
		if touch_direction.length_squared() > 0.02:
			direction = Vector3(touch_direction.x, 0.0, -touch_direction.y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	player.velocity.x = direction.x * float(stats.move_speed)
	player.velocity.z = direction.z * float(stats.move_speed)
	player.move_and_slide()
	player.global_position.x = clampf(player.global_position.x, -ARENA + 1.2, ARENA - 1.2)
	player.global_position.z = clampf(player.global_position.z, -ARENA + 1.2, ARENA - 1.2)
	if direction.length_squared() > 0.01:
		player.rotation.y = atan2(direction.x, direction.z)
	camera.global_position = camera.global_position.lerp(player.global_position + Vector3(0, 27, 24), 1.0 - exp(-delta * 3.2))
	camera.look_at(player.global_position)

func _update_run(delta: float) -> void:
	elapsed += delta
	spawn_clock -= delta
	attack_clock -= delta
	contact_clock -= delta
	xp_boost_timer = maxf(0.0, xp_boost_timer - delta)
	coin_boost_timer = maxf(0.0, coin_boost_timer - delta)
	if coin_boost_timer <= 0.0:
		coin_multiplier = 1.0
	if float(stats.regen) > 0.0:
		hp = minf(float(stats.max_hp), hp + float(stats.regen) * delta)
	if spawn_clock <= 0.0:
		spawn_clock = maxf(0.24, 1.25 - round_number * 0.025)
		_spawn_enemy(false)
		if round_number >= 4 and rng.randf() < minf(0.5, (round_number - 2) * 0.035):
			_spawn_enemy(false)
	if attack_clock <= 0.0:
		attack_clock = 1.0 / maxf(0.2, float(stats.attack_speed))
		_auto_attack()
	_update_enemies(delta)
	_update_pickups(delta)
	_update_effects(delta)
	wave_time -= delta
	if wave_time <= 0.0:
		_finish_round()
	_update_hud()

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "GeneratedWorld"
	add_child(world_root)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#10182b")
	sky_mat.sky_horizon_color = Color("#536881")
	sky_mat.ground_bottom_color = Color("#111927")
	sky_mat.ground_horizon_color = Color("#455363")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#8799b5")
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	world_root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	world_root.add_child(sun)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 48.0
	camera.position = Vector3(0, 27, 24)
	camera.look_at(Vector3.ZERO)
	world_root.add_child(camera)
	enemy_root = Node3D.new()
	enemy_root.name = "Enemies"
	world_root.add_child(enemy_root)
	pickup_root = Node3D.new()
	pickup_root.name = "Pickups"
	world_root.add_child(pickup_root)
	effect_root = Node3D.new()
	effect_root.name = "Effects"
	world_root.add_child(effect_root)
	_create_player()
	_build_arena(0)

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.55
	shape.height = 1.65
	var collider := CollisionShape3D.new()
	collider.shape = shape
	player.add_child(collider)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.65
	body.mesh = mesh
	body.position.y = 0.85
	body.material_override = _material(Color("#5be0c3"), 0.2)
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.34
	head_mesh.height = 0.68
	head.mesh = head_mesh
	head.position = Vector3(0, 1.83, 0)
	head.material_override = _material(Color("#ffe2bd"))
	player.add_child(head)
	var weapon := MeshInstance3D.new()
	var weapon_mesh := BoxMesh.new()
	weapon_mesh.size = Vector3(0.22, 0.2, 0.95)
	weapon.mesh = weapon_mesh
	weapon.position = Vector3(0, 1.0, -0.75)
	weapon.material_override = _material(Color("#e9edf6"), 0.35, 0.0, 0.65)
	player.add_child(weapon)
	world_root.add_child(player)

func _build_arena(map_index: int) -> void:
	for child in world_root.get_children():
		if child.name == "Arena":
			child.queue_free()
	var arena := Node3D.new()
	arena.name = "Arena"
	world_root.add_child(arena)
	var map: Dictionary = Data.MAPS[map_index]
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ARENA * 2.0, ARENA * 2.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _material(map.color)
	floor_mesh.position.y = -0.08
	arena.add_child(floor_mesh)
	var grid_material := _material(map.accent.darkened(0.72), 0.78)
	for line_index in range(-24, 25, 2):
		var vertical_line := MeshInstance3D.new()
		var vertical_mesh := BoxMesh.new()
		vertical_mesh.size = Vector3(0.025, 0.012, ARENA * 2.0)
		vertical_line.mesh = vertical_mesh
		vertical_line.position = Vector3(line_index, -0.055, 0)
		vertical_line.material_override = grid_material
		arena.add_child(vertical_line)
		var horizontal_line := MeshInstance3D.new()
		var horizontal_mesh := BoxMesh.new()
		horizontal_mesh.size = Vector3(ARENA * 2.0, 0.012, 0.025)
		horizontal_line.mesh = horizontal_mesh
		horizontal_line.position = Vector3(0, -0.055, line_index)
		horizontal_line.material_override = grid_material
		arena.add_child(horizontal_line)
	for edge in range(4):
		var wall := MeshInstance3D.new()
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = Vector3(ARENA * 2.0, 1.1, 0.55) if edge < 2 else Vector3(0.55, 1.1, ARENA * 2.0)
		wall.mesh = wall_mesh
		wall.position = Vector3(0, 0.35, -ARENA) if edge == 0 else (Vector3(0, 0.35, ARENA) if edge == 1 else (Vector3(-ARENA, 0.35, 0) if edge == 2 else Vector3(ARENA, 0.35, 0)))
		wall.material_override = _material(map.accent.darkened(0.4), 0.35)
		arena.add_child(wall)
	for i in range(26):
		var x := rng.randf_range(-ARENA + 3, ARENA - 3)
		var z := rng.randf_range(-ARENA + 3, ARENA - 3)
		if Vector2(x, z).length() < 7.0:
			continue
		var prop := MeshInstance3D.new()
		var choice := i % 3
		if choice == 0:
			var box := BoxMesh.new()
			box.size = Vector3(rng.randf_range(1.0, 2.0), rng.randf_range(1.0, 3.2), rng.randf_range(1.0, 2.0))
			prop.mesh = box
			prop.position.y = box.size.y * 0.5
		elif choice == 1:
			var pillar := CylinderMesh.new()
			pillar.top_radius = 0.45
			pillar.bottom_radius = 0.8
			pillar.height = rng.randf_range(1.4, 3.6)
			prop.mesh = pillar
			prop.position.y = pillar.height * 0.5
		else:
			var crystal := PrismMesh.new()
			crystal.size = Vector3(1.0, rng.randf_range(1.5, 3.2), 1.0)
			prop.mesh = crystal
			prop.position.y = crystal.size.y * 0.5
		prop.position.x = x
		prop.position.z = z
		prop.rotation.y = rng.randf_range(0.0, TAU)
		prop.material_override = _material(map.accent.darkened(rng.randf_range(0.1, 0.5)), 0.3)
		arena.add_child(prop)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(menu_root)
	var bg := ColorRect.new()
	bg.color = Color(0.025, 0.038, 0.065, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(bg)
	var header := _label(menu_root, "MAZERUN  /  RIFT SURVIVORS", 34, Color("#e9f1ff"))
	header.position = Vector2(54, 35)
	header.size = Vector2(680, 54)
	var sub := _label(menu_root, "A procedural 3D arena survival game", 15, Color("#93a5c4"))
	sub.position = Vector2(56, 83)
	coin_label = _label(menu_root, "◈  0", 19, Color("#f5cb6b"))
	coin_label.anchor_left = 1.0
	coin_label.anchor_right = 1.0
	coin_label.offset_left = -230
	coin_label.offset_right = -50
	coin_label.offset_top = 46
	coin_label.offset_bottom = 78
	_build_game_hud()

func _build_game_hud() -> void:
	var game_ui := Control.new()
	game_ui.name = "GameHUD"
	game_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(game_ui)
	var top := PanelContainer.new()
	top.position = Vector2(24, 20)
	top.custom_minimum_size = Vector2(345, 122)
	top.size = Vector2(345, 122)
	game_ui.add_child(top)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	top.add_child(column)
	wave_label = _label(column, "ROUND 01     WAVE 01", 18, Color("#edf3ff"))
	wave_label.size = Vector2(310, 28)
	status_label = _label(column, "Verdant Expanse  •  Scout", 13, Color("#90a4c5"))
	status_label.size = Vector2(310, 24)
	timer_label = _label(column, "00:55", 15, Color("#f3c96d"))
	timer_label.size = Vector2(310, 26)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(310, 14)
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("fill", _style(Color("#f06578")))
	column.add_child(health_bar)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(310, 9)
	xp_bar.show_percentage = false
	xp_bar.add_theme_stylebox_override("fill", _style(Color("#72d8c0")))
	column.add_child(xp_bar)
	var controls := _label(game_ui, "WASD / ARROWS  MOVE     •     AUTO ATTACK     •     ESC  PAUSE", 12, Color("#d0dbed"))
	controls.anchor_left = 0.5
	controls.anchor_right = 0.5
	controls.offset_left = -290
	controls.offset_right = 290
	controls.offset_top = 20
	controls.offset_bottom = 44
	controls.size = Vector2(580, 24)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pause_button := _button(game_ui, "Ⅱ", Vector2.ZERO, Vector2(68, 54), Color("#354660"))
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -92
	pause_button.offset_right = -24
	pause_button.offset_top = 20
	pause_button.offset_bottom = 74
	pause_button.pressed.connect(_pause_run)
	pause_button.visible = OS.has_feature("android") or OS.has_feature("ios")
	touch_stick = Control.new()
	touch_stick.set_script(TouchStickScript)
	touch_stick.size = Vector2(188, 188)
	touch_stick.anchor_top = 1.0
	touch_stick.anchor_bottom = 1.0
	touch_stick.position = Vector2(34, -216)
	game_ui.add_child(touch_stick)
	touch_stick.visible = OS.has_feature("android") or OS.has_feature("ios")
	game_ui.visible = false

func _show_main_menu() -> void:
	_run_active_set(false)
	get_node("CanvasLayer/GameHUD").visible = false
	_clear_children(menu_root, 4)
	menu_root.visible = true
	var panel := _panel(menu_root, Rect2(54, 142, 640, 692))
	var title := _label(panel, "CHOOSE YOUR RUN", 22, Color("#eff4ff"))
	title.position = Vector2(24, 20)
	var map_title := _label(panel, "ARENA", 11, Color("#8fa5c9"))
	map_title.position = Vector2(27, 66)
	var map_select := OptionButton.new()
	map_select.position = Vector2(25, 87)
	map_select.custom_minimum_size = Vector2(570, 44)
	map_select.size = Vector2(570, 44)
	map_select.add_theme_font_size_override("font_size", 16)
	for item in Data.MAPS:
		map_select.add_item(item.name + "  —  " + item.subtitle)
	map_select.select(selected_map)
	map_select.item_selected.connect(func(index: int): selected_map = index; _update_character_info())
	panel.add_child(map_select)
	var char_title := _label(panel, "OPERATIVE  •  40 AVAILABLE", 11, Color("#8fa5c9"))
	char_title.position = Vector2(27, 146)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(25, 171)
	scroll.size = Vector2(580, 355)
	panel.add_child(scroll)
	character_grid = GridContainer.new()
	character_grid.columns = 4
	character_grid.add_theme_constant_override("h_separation", 8)
	character_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(character_grid)
	for i in range(40):
		var character: Dictionary = Data.character(i)
		var unlocked_now := unlocked.has(i)
		var card := Button.new()
		card.custom_minimum_size = Vector2(137, 64)
		card.text = ("● " if unlocked_now else "🔒 ") + character.name
		card.tooltip_text = character.tag + "  •  " + character.weapon + ("" if unlocked_now else "\nUnlock: " + str(character.unlock_cost) + " coins")
		card.add_theme_font_size_override("font_size", 12)
		card.add_theme_color_override("font_color", character.color if unlocked_now else Color("#8993a5"))
		card.pressed.connect(func(): selected_character = i; _update_character_info())
		character_grid.add_child(card)
	var preview_panel := _panel(menu_root, Rect2(740, 142, 810, 276))
	var map_info: Dictionary = Data.MAPS[selected_map]
	var preview_title := _label(preview_panel, map_info.name.to_upper(), 19, map_info.accent)
	preview_title.position = Vector2(22, 20)
	var preview_desc := _label(preview_panel, map_info.subtitle + "\n\nSix procedural biomes • Dynamic lighting\nElite enemies and escalating boss encounters", 14, Color("#b9c9e2"))
	preview_desc.position = Vector2(22, 60)
	preview_desc.size = Vector2(745, 150)
	preview_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var selection_panel := _panel(menu_root, Rect2(740, 438, 810, 396))
	var roster_title := _label(selection_panel, "OPERATIVE PROFILE", 12, Color("#8fa5c9"))
	roster_title.position = Vector2(23, 18)
	selected_info = _label(selection_panel, "", 16, Color("#dce7fa"))
	selected_info.position = Vector2(23, 52)
	selected_info.size = Vector2(755, 215)
	selected_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var start := _button(menu_root, "DEPLOY  →", Vector2(740, 720), Vector2(250, 70), Color("#58d8bd"))
	start.pressed.connect(_start_run)
	var unlock_button := _button(menu_root, "UNLOCK OPERATIVE", Vector2(1007, 720), Vector2(275, 70), Color("#e6b95e"))
	unlock_button.pressed.connect(_unlock_selected)
	var quit := _button(menu_root, "QUIT", Vector2(1299, 720), Vector2(250, 70), Color("#37445d"))
	quit.pressed.connect(func(): get_tree().quit())
	_update_character_info()
	_update_coin_label()

func _update_character_info() -> void:
	if selected_info == null or not is_instance_valid(selected_info):
		return
	var char_data: Dictionary = Data.character(selected_character)
	var s: Dictionary = char_data.stats
	var unlocked_now := unlocked.has(selected_character)
	selected_info.text = "%s    /    %s\nSignature: %s\n\nMax health  %s     Damage  %+.0f%%     Attack speed  %+.0f%%\nMove speed  %+.0f%%     Armor  %+.0f     Crit  %+.0f%%     Range  %+.0f%%\n\n%s" % [char_data.name.to_upper(), char_data.tag, char_data.weapon, str(100 + int(s.get("max_hp", 0))), float(s.get("damage", 0)) * 100.0, float(s.get("attack_speed", 0)) * 100.0, float(s.get("move_speed", 0)) * 100.0, float(s.get("armor", 0)), float(s.get("crit", 0)) * 100.0, float(s.get("range", 0)) * 100.0, ("READY TO DEPLOY" if unlocked_now else "LOCKED  •  Cost: %d coins" % char_data.unlock_cost)]
	selected_info.add_theme_color_override("font_color", char_data.color)
	if menu_root != null:
		for i in range(menu_root.get_child_count()):
			var node: Node = menu_root.get_child(i)
			if node is Panel and node.position == Vector2(740, 142):
				for child in node.get_children():
					if child is Label:
						child.text = Data.MAPS[selected_map].name.to_upper()
						child.add_theme_color_override("font_color", Data.MAPS[selected_map].accent)

func _unlock_selected() -> void:
	if unlocked.has(selected_character):
		return
	var price: int = Data.character(selected_character).unlock_cost
	if coins < price:
		_show_toast("Need %d more coins to unlock this operative." % (price - coins))
		return
	coins -= price
	unlocked.append(selected_character)
	_save_profile()
	_show_main_menu()
	selected_character = mini(selected_character, 39)
	_update_character_info()

func _start_run() -> void:
	if not unlocked.has(selected_character):
		_show_toast("Unlock this operative before deployment.")
		return
	_clear_run_nodes()
	var char_data: Dictionary = Data.character(selected_character)
	# Every fresh run rolls one of the ten starter weapon families; the operative still
	# keeps a signature affinity, reflected by their unique base stat trade-off.
	run_weapon = Data.WEAPONS[rng.randi_range(0, Data.WEAPONS.size() - 1)]
	stats = {"max_hp":100.0,"damage":12.0,"attack_speed":1.0,"move_speed":8.0,"armor":0.0,"crit":0.05,"range":1.0,"magnet":4.0,"xp_gain":1.0,"regen":0.0,"luck":0.0}
	for key in char_data.stats:
		if stats.has(key):
			if key == "max_hp":
				stats[key] = float(stats[key]) + float(char_data.stats[key])
			elif key == "damage" or key == "attack_speed" or key == "move_speed" or key == "range" or key == "xp_gain":
				stats[key] = float(stats[key]) * (1.0 + float(char_data.stats[key]))
			else:
				stats[key] = float(stats[key]) + float(char_data.stats[key])
	match run_weapon:
		"Ember Wand": stats.damage = float(stats.damage) * 1.12
		"Frost Needle": stats.attack_speed = float(stats.attack_speed) * 1.28
		"Arc Repeater": stats.attack_speed = float(stats.attack_speed) * 1.18
		"Guard Axe": stats.range = float(stats.range) * 0.72; stats.damage = float(stats.damage) * 1.55
		"Longshot": stats.range = float(stats.range) * 1.42; stats.damage = float(stats.damage) * 0.88
		"Rune Orb": stats.range = float(stats.range) * 1.2; stats.damage = float(stats.damage) * 0.92
		"Ripper": stats.range = float(stats.range) * 0.68; stats.damage = float(stats.damage) * 1.75
		"Field Kit": stats.max_hp = float(stats.max_hp) + 10.0; stats.regen = float(stats.regen) + 0.25
		"Lucky Coin": stats.luck = float(stats.luck) + 0.15; stats.crit = float(stats.crit) + 0.04
	hp = float(stats.max_hp)
	xp = 0.0
	xp_needed = 8.0
	level = 1
	round_number = 1
	wave_time = 55.0
	elapsed = 0.0
	spawn_clock = 0.6
	attack_clock = 0.2
	contact_clock = 0.0
	boss_spawned = false
	infinite_mode = false
	xp_multiplier = 1.0
	coin_multiplier = 1.0
	xp_boost_timer = 0.0
	coin_boost_timer = 0.0
	player.position = Vector3.ZERO
	var body: MeshInstance3D = player.get_child(1)
	body.material_override = _material(char_data.color, 0.2)
	_build_arena(selected_map)
	_run_active_set(true)
	menu_root.visible = false
	get_node("CanvasLayer/GameHUD").visible = true
	_update_hud()
	_show_toast("%s deployed • starter roll: %s" % [char_data.name, run_weapon])

func _run_active_set(value: bool) -> void:
	run_active = value
	get_tree().paused = not value
	get_tree().paused = false

func _spawn_enemy(is_boss: bool) -> void:
	var angle := rng.randf_range(0.0, TAU)
	var spawn_pos := player.global_position + Vector3(cos(angle) * 28.0, 0.0, sin(angle) * 28.0)
	var enemy := Node3D.new()
	enemy.position = spawn_pos
	var is_elite := not is_boss and round_number >= 3 and rng.randf() < minf(0.28, 0.035 + round_number * 0.009)
	var hp_scale: float = Data.hp_scale(round_number, selected_map)
	var health := (100.0 * Data.boss_scale(round_number, selected_map)) if is_boss else ((34.0 if is_elite else 20.0) * hp_scale)
	var radius := 1.5 if is_boss else (0.82 if is_elite else 0.62)
	var mesh_instance := MeshInstance3D.new()
	var shape_mesh := CapsuleMesh.new()
	shape_mesh.radius = radius * 0.62
	shape_mesh.height = radius * 2.4
	mesh_instance.mesh = shape_mesh
	mesh_instance.position.y = radius
	var enemy_color := Color("#ff536e") if is_boss else (Color("#ffb55f") if is_elite else Color("#d77985"))
	mesh_instance.material_override = _material(enemy_color, 0.2, 0.0, 0.2 if is_boss else 0.0)
	enemy.add_child(mesh_instance)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = radius * 0.35
	crown.mesh = crown_mesh
	crown.position.y = radius * 2.1
	crown.material_override = _material(Color("#ffd36b"), 0.25, 0.0, 0.55)
	if is_boss:
		enemy.add_child(crown)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = radius * 0.74
	ring_mesh.outer_radius = radius * 0.9
	ring.mesh = ring_mesh
	ring.position.y = 0.12
	ring.material_override = _material(enemy_color.darkened(0.1), 0.45, 0.0, 0.45)
	enemy.add_child(ring)
	enemy_root.add_child(enemy)
	enemies.append({"node":enemy,"hp":health,"max_hp":health,"speed":(4.0 + round_number * 0.06) * (1.18 if is_boss else (1.12 if is_elite else 1.0)),"damage":(14.0 + round_number * 0.8) * (1.8 if is_boss else 1.0),"boss":is_boss,"elite":is_elite,"radius":radius,"attack_cd":0.0,"color":enemy_color})
	if is_boss:
		_show_toast("ELITE BOSS  •  ROUND %02d" % round_number)

func _auto_attack() -> void:
	if enemies.is_empty():
		return
	var target_index := -1
	var nearest := 99999.0
	var reach := 13.5 * float(stats.range)
	for i in range(enemies.size()):
		var distance := player.global_position.distance_squared_to(enemies[i].node.global_position)
		if distance < nearest and distance <= reach * reach:
			nearest = distance
			target_index = i
	if target_index < 0:
		return
	var target: Dictionary = enemies[target_index]
	var critical := rng.randf() < float(stats.crit)
	var damage := float(stats.damage) * (2.0 if critical else 1.0)
	target.hp = float(target.hp) - damage
	_spawn_beam(player.global_position + Vector3.UP, target.node.global_position + Vector3.UP * float(target.radius), Data.MAPS[selected_map].accent)
	if float(target.hp) <= 0.0:
		_kill_enemy(target_index)

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		var node: Node3D = enemy.node
		if not is_instance_valid(node):
			enemies.remove_at(i)
			continue
		var toward := player.global_position - node.global_position
		toward.y = 0.0
		var distance := toward.length()
		if distance > 0.02:
			node.position += toward.normalized() * float(enemy.speed) * delta
			node.rotation.y = atan2(toward.x, toward.z)
		if distance < float(enemy.radius) + 1.1:
			enemy.attack_cd = float(enemy.attack_cd) - delta
			if enemy.attack_cd <= 0.0:
				enemy.attack_cd = 0.8 if enemy.boss else 1.05
				_take_damage(float(enemy.damage))

func _kill_enemy(index: int) -> void:
	var enemy: Dictionary = enemies[index]
	var node: Node3D = enemy.node
	var at: Vector3 = node.global_position
	var reward := (18 if enemy.boss else (7 if enemy.elite else 2))
	coins += int(round(reward * coin_multiplier * (1.0 + float(stats.luck))))
	_spawn_pickup("xp", at, 4.0 if enemy.boss else (2.2 if enemy.elite else 1.0))
	if enemy.boss:
		coins += 20 * round_number
		_spawn_pickup("heal", at + Vector3(1.0, 0, 0), 0.0)
	for kind in Data.DROP_CHANCES:
		var chance: float = float(Data.DROP_CHANCES[kind]) * (1.0 + float(stats.luck))
		if rng.randf() < chance:
			_spawn_pickup(kind, at + Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9)), 0.0)
	node.queue_free()
	enemies.remove_at(index)
	_update_coin_label()

func _spawn_pickup(kind: String, at: Vector3, value: float) -> void:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.34 if kind == "xp" else 0.48
	mesh.height = mesh.radius * 2.0
	node.mesh = mesh
	node.position = at + Vector3.UP * 0.55
	var color := {"xp":Color("#7debd2"),"magnet":Color("#72bfff"),"bomb":Color("#ff646f"),"xp_boost":Color("#c89aff"),"coin_boost":Color("#ffcf68"),"heal":Color("#73e49b")}.get(kind, Color.WHITE)
	node.material_override = _material(color, 0.24, 0.0, 0.7)
	pickup_root.add_child(node)
	pickups.append({"node":node,"kind":kind,"value":value,"age":0.0})

func _update_pickups(delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pickup: Dictionary = pickups[i]
		var node: Node3D = pickup.node
		if not is_instance_valid(node):
			pickups.remove_at(i)
			continue
		pickup.age = float(pickup.age) + delta
		node.position.y = 0.5 + sin(float(pickup.age) * 3.3) * 0.18
		node.rotation.y += delta * 1.6
		var offset := player.global_position - node.global_position
		offset.y = 0.0
		var distance := offset.length()
		var radius := float(stats.magnet) + (18.0 if pickup.kind == "magnet" else 0.0)
		if distance < radius and distance > 0.4:
			node.position += offset.normalized() * (8.0 + (radius - distance) * 1.3) * delta
		elif distance < 1.15:
			_collect_pickup(pickup)
			node.queue_free()
			pickups.remove_at(i)

func _collect_pickup(pickup: Dictionary) -> void:
	match pickup.kind:
		"xp":
			xp += float(pickup.value) * float(stats.xp_gain) * xp_multiplier * (1.5 if xp_boost_timer > 0.0 else 1.0)
			while xp >= xp_needed:
				xp -= xp_needed
				xp_needed = ceil(xp_needed * 1.24 + 3.0)
				level += 1
				_show_upgrade_menu()
		"magnet":
			for item in pickups:
				if item.kind == "xp":
					var to_player: Vector3 = player.global_position - item.node.global_position
					item.node.position += to_player * 0.96
			_show_toast("MAGNET  •  XP pulled in")
		"bomb":
			var slain := 0
			for j in range(enemies.size() - 1, -1, -1):
				var enemy: Dictionary = enemies[j]
				if camera.is_position_in_frustum(enemy.node.global_position):
					_spawn_burst(enemy.node.global_position, Color("#ff6d68"), 1.6)
					_kill_enemy(j)
					slain += 1
			_show_toast("RIFT BOMB  •  %d targets erased" % slain)
		"xp_boost":
			xp_boost_timer = 18.0
			_show_toast("XP SURGE  •  +50% for 18 seconds")
		"coin_boost":
			coin_boost_timer = 20.0
			coin_multiplier = 2.0
			_show_toast("GOLD RUSH  •  double coins for 20 seconds")
		"heal":
			hp = minf(float(stats.max_hp), hp + 28.0)
			_show_toast("HEALTH RESTORED")

func _finish_round() -> void:
	if round_number >= 50 and not infinite_mode:
		_round_50_victory()
		return
	if round_number % 5 == 0 and not boss_spawned:
		boss_spawned = true
		_spawn_enemy(true)
		wave_time = 1.0
		return
	round_number += 1
	wave_time = maxf(34.0, 55.0 - round_number * 0.35)
	boss_spawned = false
	coins += 10 + round_number * 2
	_save_profile()
	_show_toast("ROUND CLEAR  •  +%d coins" % (10 + round_number * 2))
	if round_number % 2 == 0:
		_show_upgrade_menu()

func _take_damage(amount: float) -> void:
	if contact_clock > 0.0:
		return
	contact_clock = 0.42
	hp -= maxf(1.0, amount - float(stats.armor))
	_spawn_burst(player.global_position, Color("#ff657d"), 0.75)
	if hp <= 0.0:
		hp = 0.0
		_game_over()

func _show_upgrade_menu() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = _make_overlay("LEVEL %02d  •  CHOOSE AN UPGRADE" % level, "Your run pauses while you shape this build.")
	var cards := HBoxContainer.new()
	cards.position = Vector2(55, 190)
	cards.size = Vector2(1090, 230)
	cards.add_theme_constant_override("separation", 18)
	overlay.add_child(cards)
	var choices: Array = Data.UPGRADE_POOL.duplicate()
	choices.shuffle()
	for i in range(3):
		var upgrade: Dictionary = choices[i]
		var card := _panel(cards, Rect2(0, 0, 345, 215))
		card.custom_minimum_size = Vector2(345, 215)
		var name_label := _label(card, upgrade.name.to_upper(), 18, Color("#78e0c8"))
		name_label.position = Vector2(20, 20)
		name_label.size = Vector2(300, 36)
		var desc := _label(card, upgrade.desc, 14, Color("#bfcee2"))
		desc.position = Vector2(20, 70)
		desc.size = Vector2(300, 55)
		var apply := _button(card, "TAKE UPGRADE", Vector2(18, 142), Vector2(300, 50), Color("#385b66"))
		apply.pressed.connect(func(): _apply_upgrade(upgrade); overlay.queue_free(); overlay = null)
	_run_active_set(false)
	get_node("CanvasLayer/GameHUD").visible = true

func _apply_upgrade(upgrade: Dictionary) -> void:
	var key: String = upgrade.stat
	if key == "max_hp":
		stats.max_hp = float(stats.max_hp) + float(upgrade.amount)
		hp = minf(float(stats.max_hp), hp + float(upgrade.amount))
	else:
		stats[key] = float(stats[key]) + float(upgrade.amount)
	_run_active_set(true)
	_update_hud()

func _round_50_victory() -> void:
	_run_active_set(false)
	overlay = _make_overlay("RIFT CONQUERED", "You survived all 50 rounds of %s.\nYour legend is written in the arena." % Data.MAPS[selected_map].name)
	var menu_button := _button(overlay, "EXIT TO MENU", Vector2(350, 390), Vector2(250, 62), Color("#405372"))
	menu_button.pressed.connect(func(): overlay.queue_free(); overlay = null; _show_main_menu())
	var infinite_button := _button(overlay, "INFINITE MODE  ∞", Vector2(630, 390), Vector2(285, 62), Color("#58d8bd"))
	infinite_button.pressed.connect(func(): infinite_mode = true; round_number = 51; wave_time = 55.0; overlay.queue_free(); overlay = null; _run_active_set(true))

func _game_over() -> void:
	_run_active_set(false)
	_save_profile()
	overlay = _make_overlay("RUN ENDED", "Reached round %02d • Level %d\nCoins collected are saved to your profile." % [round_number, level])
	var result := _label(overlay, "◈  %d coins  •  %d enemies remain" % [coins, enemies.size()], 17, Color("#f4cb70"))
	result.position = Vector2(440, 325)
	var retry := _button(overlay, "RETURN TO HANGAR", Vector2(440, 405), Vector2(310, 62), Color("#58d8bd"))
	retry.pressed.connect(func(): overlay.queue_free(); overlay = null; _show_main_menu())

func _pause_run() -> void:
	if overlay != null and is_instance_valid(overlay):
		return
	_run_active_set(false)
	overlay = _make_overlay("PAUSED", "Take a breath. The rift can wait.")
	var resume := _button(overlay, "RESUME RUN", Vector2(445, 330), Vector2(270, 58), Color("#58d8bd"))
	resume.pressed.connect(func(): overlay.queue_free(); overlay = null; _run_active_set(true))
	var abandon := _button(overlay, "ABANDON RUN", Vector2(445, 405), Vector2(270, 52), Color("#49566e"))
	abandon.pressed.connect(func(): overlay.queue_free(); overlay = null; _show_main_menu())

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and run_active:
		_pause_run()

func _make_overlay(title: String, description: String) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.04, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var panel := _panel(root, Rect2(220, 145, 1160, 570))
	var head := _label(panel, title, 26, Color("#edf4ff"))
	head.position = Vector2(40, 28)
	var desc := _label(panel, description, 15, Color("#aebed6"))
	desc.position = Vector2(42, 85)
	desc.size = Vector2(1050, 62)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return root

func _spawn_beam(from: Vector3, to: Vector3, color: Color) -> void:
	var beam := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.045
	mesh.bottom_radius = 0.045
	mesh.height = from.distance_to(to)
	beam.mesh = mesh
	beam.material_override = _material(color, 0.12, 0.0, 0.85)
	beam.global_position = (from + to) * 0.5
	beam.look_at_from_position(beam.global_position, to, Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	effect_root.add_child(beam)
	effects.append({"node":beam,"time":0.12})

func _spawn_burst(at: Vector3, color: Color, size: float) -> void:
	var burst := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	burst.mesh = mesh
	burst.position = at + Vector3.UP * 0.8
	burst.material_override = _material(color, 0.18, 0.0, 0.8)
	effect_root.add_child(burst)
	effects.append({"node":burst,"time":0.32})

func _update_effects(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i].time = float(effects[i].time) - delta
		if effects[i].time <= 0.0:
			effects[i].node.queue_free()
			effects.remove_at(i)

func _update_hud() -> void:
	if health_bar == null:
		return
	health_bar.max_value = float(stats.max_hp)
	health_bar.value = hp
	xp_bar.max_value = xp_needed
	xp_bar.value = xp
	wave_label.text = "ROUND %02d     LEVEL %02d" % [round_number, level]
	status_label.text = "%s  •  %d enemies%s" % [Data.MAPS[selected_map].name, enemies.size(), "  •  BOSS" if round_number % 5 == 0 else ""]
	var remaining := maxi(0, int(ceil(wave_time)))
	timer_label.text = "%02d:%02d     %s" % [remaining / 60, remaining % 60, "XP SURGE" if xp_boost_timer > 0 else ("GOLD RUSH" if coin_boost_timer > 0 else "")]
	_update_coin_label()

func _update_coin_label() -> void:
	if coin_label != null and is_instance_valid(coin_label):
		coin_label.text = "◈  %d" % coins

func _show_toast(message: String) -> void:
	var toast := _label(hud, message, 14, Color("#eff5ff"))
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.offset_left = -260
	toast.offset_right = 260
	toast.offset_top = 115
	toast.offset_bottom = 149
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_shadow_color", Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x", 2)
	toast.add_theme_constant_override("shadow_offset_y", 2)
	effects.append({"node":toast,"time":1.9})

func _material(color: Color, roughness: float = 0.55, metallic: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material

func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	return style

func _panel(parent: Control, rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _style(Color(0.07, 0.095, 0.145, 0.97)))
	parent.add_child(panel)
	return panel

func _label(parent: Node, content: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.size = Vector2(420, maxf(32.0, size * 1.8))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Control, content: String, at: Vector2, dimensions: Vector2, color: Color) -> Button:
	var button := Button.new()
	button.text = content
	button.position = at
	button.size = dimensions
	button.custom_minimum_size = dimensions
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#f2f6ff"))
	button.add_theme_stylebox_override("normal", _style(color.darkened(0.42)))
	button.add_theme_stylebox_override("hover", _style(color.darkened(0.18)))
	button.add_theme_stylebox_override("pressed", _style(color))
	parent.add_child(button)
	return button

func _clear_children(parent: Node, keep_first: int = 0) -> void:
	for i in range(parent.get_child_count() - 1, keep_first - 1, -1):
		parent.get_child(i).queue_free()

func _clear_run_nodes() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy.node): enemy.node.queue_free()
	for pickup in pickups:
		if is_instance_valid(pickup.node): pickup.node.queue_free()
	for effect in effects:
		if is_instance_valid(effect.node): effect.node.queue_free()
	enemies.clear()
	pickups.clear()
	effects.clear()
	if overlay != null and is_instance_valid(overlay): overlay.queue_free()
	overlay = null

func _load_save() -> void:
	if save.load(SAVE_PATH) == OK:
		coins = int(save.get_value("profile", "coins", 0))
		unlocked.assign(save.get_value("profile", "unlocked", [0]))
	if not unlocked.has(0): unlocked.push_front(0)

func _save_profile() -> void:
	save.set_value("profile", "coins", coins)
	save.set_value("profile", "unlocked", unlocked)
	save.save(SAVE_PATH)

func _exit_tree() -> void:
	_save_profile()

