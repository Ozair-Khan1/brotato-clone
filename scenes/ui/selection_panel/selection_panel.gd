extends Panel
class_name SelectionPanel

signal on_selection_completed

@export var Players : Array[UnitStats]
@export var Start_Weapon : Array[ItemWeapon]

@onready var player_container: HBoxContainer = %PlayerContainer
@onready var weapon_container: HBoxContainer = %WeaponContainer
@onready var player_icon: TextureRect = %PlayerIcon
@onready var player_name: Label = %PlayerName
@onready var player_title: Label = %PlayerTitle
@onready var player_description: RichTextLabel = %PlayerDescription
@onready var bg_music: AudioStreamPlayer = $"../../BGMusic"


func _ready() -> void:
	for child in player_container.get_children() : child.queue_free()
	for child in weapon_container.get_children() : child.queue_free()
	load_players()
	show_player_info(false)
	load_weapons()
	Global.game_paused = true


func show_player_info(value : bool) -> void:
	player_icon.visible = value
	player_name.visible = value
	player_title.visible = value
	if Global.main_player_selected && Global.main_weapon_selected:
		player_description.visible = value


func load_players() -> void:
	if Players.is_empty():
		return
	
	for player : UnitStats in Players:
		var card : SelectionCard = Global.SELECTION_CARD_SCENE.instantiate()
		card.pressed.connect(on_player_selection.bind(player))
		player_container.add_child(card)
		card.set_icon(player.icon)


func load_weapons() -> void:
	if Start_Weapon.is_empty():
		return
	
	for weapon : ItemWeapon in Start_Weapon:
		var card : SelectionCard = Global.SELECTION_CARD_SCENE.instantiate()
		card.pressed.connect(on_weapon_selection.bind(weapon))
		weapon_container.add_child(card)
		card.icon = weapon.item_icon

func on_player_selection(player : UnitStats) -> void:
	Global.main_player_selected = player
	show_player_info(true)
	
	player_icon.texture = player.icon
	player_name.text = player.name
	player_description.text = "[code]Health: [color=green]%s[/color]\nDamage: [color=red]%s[/color]\nSpeed: [color=green]%s[/color]\nLuck: [color=green]%s[/color]\nBlock Chance: [color=green]%s%%[/color][/code]" % [player.health, player.damage, player.speed, player.luck, player.block_chance]

func on_weapon_selection(weapon : ItemWeapon) -> void:
	Global.main_weapon_selected = weapon


func _on_continue_button_pressed() -> void:
	SoundManager.play_sound(SoundManager.Sound.UI)
	if not Global.main_player_selected || not Global.main_weapon_selected:
		if not Global.main_player_selected:
			player_description.text = 'Please Select Your Player'
		elif not Global.main_weapon_selected :
			player_description.text = 'Please Select Your Weapon'
		return
	on_selection_completed.emit()
	hide()
	bg_music.volume_db = -40.0


func _on_continue_button_mouse_entered() -> void:
	SoundManager.play_sound(SoundManager.Sound.UI)
