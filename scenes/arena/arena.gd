extends Node2D
class_name Arena

@onready var wave_label: Label = %WaveLabel
@onready var wave_time: Label = %WaveTime
@onready var spawner: Spawner = $Spawner
@onready var upgrade_panel: UpgradPanel = $GameUI/UpgradePanel
@onready var shop_panel: ShopPanel = $GameUI/ShopPanel
@onready var coins_bag: CoinsBag = $GameUI/CoinsBag
@onready var selection_panel: SelectionPanel = $GameUI/SelectionPanel
@onready var bg_music: AudioStreamPlayer = $BGMusic
@onready var pause_menu: Panel = $GameUI/PauseMenu
@onready var menu_button: Button = $GameUI/MenuButton
@onready var resume_button: Button = $GameUI/PauseMenu/MarginContainer/Control/ResumeButton
@onready var new_game_button: Button = $GameUI/PauseMenu/MarginContainer/Control/NewGameButton
@onready var virtual_joystick: VirtualJoystick = $"GameUI/MobileBtns/Virtual Joystick"
@onready var shootbtn: TouchScreenButton = $GameUI/MobileBtns/Shoot
@onready var dashbtn: TouchScreenButton = $GameUI/MobileBtns/Dash
@onready var mobile_btns: Control = $GameUI/MobileBtns

@export var normal_color: Color
@export var blocked_color: Color
@export var critical_color: Color
@export var hp_color: Color

var gold_list : Array[Coins]
var is_dead = false
var os = OS.get_name()

func _process(delta: float) -> void:
	wave_label.text = spawner.get_wave_text()
	wave_time.text = spawner.get_wave_timer_text()
	set_volume()
	show_menu_btn()
	var touch_available = DisplayServer.is_touchscreen_available()
	var menu_open = selection_panel.visible or upgrade_panel.visible or shop_panel.visible or pause_menu.visible
	var is_desktop = os in ["Windows", "macOS", "Linux"]
	var is_web_pc = (os == "Web" and not touch_available)
	if menu_open || is_desktop || is_web_pc:
		mobile_btns.visible = false
	else:
		mobile_btns.visible = true 

func _ready() -> void:
	Global.on_create_block_text.connect(_on_create_block_text)
	Global.on_create_damage_text.connect(_on_create_damage_text)
	Global.on_upgrade_selected.connect(_on_upgrade_selected)
	Global.on_create_heal_text.connect(_on_create_heal_text)
	Global.on_enemy_died.connect(_on_enemy_died)
	selection_panel.visible = true

func start_new_wave() -> void:
	Global.game_paused = false
	Global.player.on_new_wave()
	spawner.wave_index += 1
	spawner.start_wave()

func create_floating_text(unit: Node2D) -> FloatingText:
	var instance := Global.FLOATING_TEXT_SCENE.instantiate() as FloatingText
	get_tree().root.add_child(instance)
	var random_pos := randf_range(0, TAU) * 35
	var spawn_pos := unit.global_position + Vector2.RIGHT.rotated(random_pos)
	instance.global_position = spawn_pos
	return instance


func _on_create_block_text(unit: Node2D) -> void:
	var text := create_floating_text(unit)
	text.setup("Blocked!", blocked_color)


func _on_create_damage_text(unit: Node2D, hitbox: HitboxComponent) -> void:
	var text := create_floating_text(unit)
	var color := critical_color if hitbox.critical else normal_color
	text.setup(str(hitbox.damage), color)

func _on_create_heal_text(unit : Node2D, heal: float) -> void:
	var text := create_floating_text(unit)
	text.setup("+ %s" % heal, hp_color)


func show_upgrades() -> void:
	if not spawner.wave_index == 15:
		Global.game_paused = true
		upgrade_panel.load_upgrades(spawner.wave_index)
		upgrade_panel.show()
		bg_music.volume_db = -40.0

func _on_upgrade_selected() -> void:
	await get_tree().create_timer(0.6).timeout
	upgrade_panel.hide()
	shop_panel.load_panel(spawner.wave_index)
	shop_panel.show()


func clear_arena() -> void:
	if gold_list.size() > 0:
		var target_center_pos = coins_bag.global_position + coins_bag.size / 2
		for gold in gold_list:
			if is_instance_valid(gold):
				var gold_item = gold as Coins
				gold_item.set_collection_target(target_center_pos)
	gold_list.clear()
	spawner.clear_enemies()

func _on_spawner_on_wave_completed() -> void:
	if not is_instance_valid(Global.player): return
	clear_arena()
	await get_tree().create_timer(2).timeout
	if spawner.wave_index == 15:
		get_tree().change_scene_to_file("res://scenes/game_end.tscn")
	show_upgrades()
	clear_arena()


func _on_shop_panel_on_shop_next_wave() -> void:
	shop_panel.hide()
	bg_music.volume_db = -40.0
	Global.game_paused = true
	start_new_wave()


func _on_enemy_died(enemy : Enemy) -> void:
	spawn_coin(enemy)

func spawn_coin(enemy : Enemy) -> void:
	var random_angle = randf_range(0, TAU)
	var offset = Vector2.RIGHT.rotated(random_angle) * 35
	var spawn_pos = enemy.global_position + offset
	
	var gold_instance = Global.COINS.instantiate() as Coins
	gold_list.append(gold_instance)
	
	gold_instance.global_position = spawn_pos
	gold_instance.value = enemy.stats.gold_drop
	call_deferred("add_child", gold_instance)


func _on_selection_panel_on_selection_completed() -> void:
	var player = Global.get_selected_player()
	add_child(player)
	player.add_weapon(Global.main_weapon_selected)
	shop_panel.create_item_weapon(Global.main_weapon_selected)
	Global.equipped_weapon.append(Global.main_weapon_selected)
	shootbtn.visible = true
	dashbtn.visible = true
	spawner.start_wave()
	Global.game_paused = false

func set_volume() -> void:
	if Global.game_paused == true:
		bg_music.volume_db = -30.0
	elif Global.game_paused == false:
		bg_music.volume_db = -40.0


func _on_spawner_game_paused() -> void:
	pause_menu.visible = true
	Global.player.anim_player.stop()


func _on_spawner_select_btn_pressed() -> void:
	if is_instance_valid(Global.player):
		clear_arena()
		Global.player.queue_free()
		pause_menu.visible = false
		selection_panel.visible = true
		if Global.main_player_selected and Global.main_weapon_selected:
			spawner.wave_timer.paused = false
			spawner.spawn_timer.paused = false
	
	
	elif not is_instance_valid(Global.player):
		clear_arena()
		pause_menu.visible = false
		selection_panel.visible = true
		if Global.main_player_selected and Global.main_weapon_selected:
			spawner.wave_timer.paused = false
			spawner.spawn_timer.paused = false


func _on_spawner_game_resumed() -> void:
	pause_menu.visible = false


func show_menu_btn() -> void:
	if selection_panel.visible == true:
		menu_button.visible = false
	elif selection_panel.visible == false:
		menu_button.visible = true
	if pause_menu.visible == true:
		menu_button.visible = false
	if upgrade_panel.visible == true:
		menu_button.visible = false
	if shop_panel.visible == true:
		menu_button.visible = false
	if not is_instance_valid(Global.player) and not selection_panel.visible == true:
		pause_menu.visible = true
	if resume_button.visible == false and spawner.wave_index > 1:
		new_game_button.visible = true
	else:
		new_game_button.visible = false
	if not is_instance_valid(Global.player) and pause_menu.visible == true:
		resume_button.visible = false
	else:
		resume_button.visible = true


func _on_spawner_new_game() -> void:
	if resume_button.visible == false and selection_panel.visible == false:
		pause_menu.visible = false
		selection_panel.visible = true
		if Global.main_player_selected and Global.main_weapon_selected:
			spawner.wave_timer.paused = false
			spawner.spawn_timer.paused = false
