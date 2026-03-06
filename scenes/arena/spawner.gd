extends Node2D
class_name Spawner
@onready var spawn_timer: Timer = $SpawnTimer
@onready var wave_timer: Timer = $WaveTimer
@onready var pause_menu: Panel = $"../GameUI/PauseMenu"
@onready var shop_panel: ShopPanel = $"../GameUI/ShopPanel"
@export var wave_data : Array[WaveData]
@export var enemy_collection : Array[UnitStats]
@export var spawn_area_size = Vector2(1000, 500)
signal on_wave_completed
signal game_paused
signal game_resumed
signal Select_btn_pressed
signal new_game



var wave_index = 1
var current_wave_data : WaveData
var spawn_enemies : Array[Enemy] = []

func _process(delta: float) -> void:
	if not is_instance_valid(Global.player) and pause_menu.visible == true:
		spawn_timer.paused = true
		wave_timer.paused = true



func find_wave_data() -> WaveData:
	for wave in wave_data:
		if wave and wave.is_valid_index(wave_index):
			return wave
	return null

func start_wave() -> void:
	current_wave_data = find_wave_data()
	if not current_wave_data:
		printerr("No Walid Wave")
		spawn_timer.stop()
		wave_timer.stop()
		return
	
	wave_timer.wait_time = current_wave_data.wave_time
	wave_timer.start()
	
	set_spawn_timer()


func set_spawn_timer() -> void:
	match current_wave_data.spawn_type:
		WaveData.SpawnType.FIXED:
			spawn_timer.wait_time = current_wave_data.fixed_spawn_time
		WaveData.SpawnType.RANDOM:
			var mint_t = current_wave_data.min_spawn_time
			var max_t = current_wave_data.max_spawn_time
			spawn_timer.wait_time = randf_range(mint_t, max_t)
	
	if spawn_timer.is_stopped():
		spawn_timer.start()

func get_random_spawn_positon() -> Vector2:
	var random_x = randf_range(-spawn_area_size.x, spawn_area_size.x)
	var random_y = randf_range(-spawn_area_size.y, spawn_area_size.y)
	return Vector2(random_x, random_y)

func spawn_enemy() -> void:
	var enemy_scene = current_wave_data.get_random_unit_scene() as PackedScene
	if enemy_scene:
		var spawn_pos = get_random_spawn_positon()
		
		var spawn_anim = Global.SPAWN_EFFECT_SCENE.instantiate()
		get_parent().add_child(spawn_anim)
		spawn_anim.global_position = spawn_pos
		await spawn_anim.anim_player.animation_finished
		spawn_anim.queue_free()
		
		var enemy_instance = enemy_scene.instantiate() as Enemy
		enemy_instance.global_position = spawn_pos
		get_parent().add_child(enemy_instance)
		spawn_enemies.append(enemy_instance)
	
	set_spawn_timer()


func _on_spawn_timer_timeout() -> void:
	if not current_wave_data or wave_timer.is_stopped():
		spawn_timer.stop()
		return
	spawn_enemy()


func get_wave_text() -> String:
	return "Wave %s" % wave_index


func get_wave_timer_text() -> String:
	return str(max(0, int(wave_timer.time_left)))


func _on_wave_timer_timeout() -> void:
	Global.game_paused = true
	Global.get_harvesting_coins()
	wave_timer.stop()
	clear_enemies()
	on_wave_completed.emit()
	if is_instance_valid(Global.player):
		Global.player.game_paused()
	update_enemies_new_wave()
	

func update_enemies_new_wave() -> void:
	for stat : UnitStats in enemy_collection:
		stat.health += stat.health_increase_per_wave
		stat.damage += stat.damage_increase_per_wave


func clear_enemies() -> void:
	if spawn_enemies.size() > 0:
		for enemy: Enemy in spawn_enemies:
			if is_instance_valid(enemy):
				enemy.destroy_enemies()
	spawn_enemies.clear()


func _on_select_button_pressed() -> void:
	if is_instance_valid(Global.player):
		Global.game_paused = true
		clear_enemies()
		Select_btn_pressed.emit()
		shop_panel._ready()
	elif not is_instance_valid(Global.player):
		clear_enemies()
		Select_btn_pressed.emit()
		shop_panel._ready()

func _on_select_button_mouse_entered() -> void:
	SoundManager.play_sound(SoundManager.Sound.UI)


func _on_menu_button_pressed() -> void:
	if is_instance_valid(Global.player):
		Global.game_paused = true
		spawn_timer.paused = true
		wave_timer.paused = true
		game_paused.emit()


func _on_menu_button_mouse_entered() -> void:
	SoundManager.play_sound(SoundManager.Sound.UI)


func _on_resume_button_pressed() -> void:
	if is_instance_valid(Global.player):
		Global.game_paused = false
		spawn_timer.paused = false
		wave_timer.paused = false
		game_resumed.emit()
	if not is_instance_valid(Global.player):
		queue_free()


func _on_resume_button_mouse_entered() -> void:
	SoundManager.play_sound(SoundManager.Sound.UI)


func _on_quit_button_pressed() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = 'https://ok-folio.vercel.app/Work'")
	else:
		get_tree().quit()


func _on_quit_button_mouse_entered() -> void:
	SoundManager.play_sound(SoundManager.Sound.UI)


func _on_new_game_button_pressed() -> void:
	if not is_instance_valid(Global.player) and wave_index > 1:
		Global.game_paused = true
		clear_enemies()
		wave_index = 1
		new_game.emit()
		shop_panel._ready()
