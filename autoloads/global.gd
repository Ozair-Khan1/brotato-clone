extends Node

signal on_create_block_text(unit: Node2D)
signal on_create_damage_text(unit: Node2D, hitbox: HitboxComponent)
signal on_create_heal_text(unit : Node2D, heal : float)
signal on_upgrade_selected
signal on_enemy_died(enemy : Enemy)
const FLASH_MATERIAL = preload("uid://coi4nu8ohpgeo")
const FLOATING_TEXT_SCENE = preload("uid://bmy2qb3fuvnts")
const COMMON_STYLE = preload("uid://b7iw4gfl1li76")
const EPIC_STYLE = preload("uid://dx0d2q4mrje6o")
const LEGENDARY_STYLE = preload("uid://b1p3tp3dcv3e2")
const RARE_STYLE = preload("uid://cgnxbqxcfrra")
const ITEM_CARD_SCENE = preload("uid://d4ahqxku4821t")
const SELECTION_CARD_SCENE = preload("uid://dnablojs1s8")
const SPAWN_EFFECT_SCENE = preload("uid://g6q3rwan55f1")

var COINS = load("res://coins/coins.tscn")

var available_players : Dictionary[String, PackedScene] = {
	"Well Rounded" : preload("uid://bwo04frw2wqoy"),
	"Brawler" : preload("uid://b6emn4n6ogmg8"),
	"Bunny" : preload("uid://dx5yb8804ik6x"),
	"Crazy" : preload("uid://dkjqu0ys4k662"),
	"Knight" : preload("uid://cecw4o0onlxq8"),
}

const UPGRADE_PROBABILITY_CONFIG = {
	"rare" : { "start_wave": 2, "base_multi": 0.06 },
	"epic" : { "start_wave": 4, "base_multi": 0.02 },
	"legendary" : { "start_wave": 7, "base_multi": 0.0023 }
}

const TIER_COLOR : Dictionary[UpgradeTier, Color] = {
	UpgradeTier.RARE : Color(0.0, 0.557, 0.741),
	UpgradeTier.EPIC : Color(0.478, 0.251, 0.71),
	UpgradeTier.LEGENDARY : Color(0.906, 0.212, 0.212)
}

const SHOP_PROBABILITY_CONFIG = {
	"rare" : { "start_wave": 2, "base_multi": 0.10 },
	"epic" : { "start_wave": 4, "base_multi": 0.06 },
	"legendary" : { "start_wave": 7, "base_multi": 0.01 }
}

enum UpgradeTier{
	COMMON,
	RARE,
	EPIC,
	LEGENDARY
}

var coins : int 
var player: Player
var enemy : Enemy
var game_paused = false
var equipped_weapon : Array[ItemWeapon]
var main_player_selected : UnitStats
var main_weapon_selected : ItemWeapon

func get_harvesting_coins() -> void:
	if is_instance_valid(player):
		coins += player.stats.harvesting
	else:
		return

func get_selected_player() -> Player:
	var player_scene = available_players[main_player_selected.name]
	var player_instance = player_scene.instantiate()
	player = player_instance
	return player

func get_chance_sucess(chance: float) -> bool:
	var random := randf_range(0, 1.0)
	if random < chance:
		return true
	return false

func calculate_tier_probabilities(current_wave : int, config : Dictionary) -> Array[float]:
	var common_chance = 0.0
	var rare_chance = 0.0
	var epic_chance = 0.0
	var legendary_chance = 0.0
	
	#Rare increases on wave 2
	if current_wave >= config.rare.start_wave:
		rare_chance = min(1.0, (current_wave - 1) * config.rare.base_multi)
	
	#Epic increases on wave 4
	if current_wave >= config.epic.start_wave:
		epic_chance = min(1.0, (current_wave - 3) * config.epic.base_multi)
	
	#Legendary increases on wave 7
	if current_wave >= config.legendary.start_wave:
		legendary_chance = min(1.0, (current_wave - 6) * config.legendary.base_multi)
	
	#Player luck increases to find higher tiers
	var luck_factor = 1.0 + (Global.player.stats.luck / 100.0)
	rare_chance *= luck_factor
	epic_chance *= luck_factor
	legendary_chance *= luck_factor
	
	#normalizing probabilities
	var total_non_common_chances = rare_chance + epic_chance + legendary_chance
	if total_non_common_chances > 1.0:
		var scale_down = 1.0 / total_non_common_chances
		rare_chance *= scale_down
		epic_chance *= scale_down
		legendary_chance *= scale_down
		total_non_common_chances = 1.0
	
	
	#Common take the remaining 
	common_chance = 1.0 - total_non_common_chances
	
	print("Wave: %d, Luck:, %.1f => Chances: C:%.2f R:%.2f E:%.2f L:%.2f" %
	[current_wave, Global.player.stats.luck, common_chance, rare_chance, epic_chance, legendary_chance])
	return [
		max(0.0, common_chance),
		max(0.0, rare_chance),
		max(0.0, epic_chance),
		max(0.0, legendary_chance)
	] 

func select_items_for_offer(item_pool : Array, current_wave : int, config : Dictionary) -> Array:
	var tier_chances = calculate_tier_probabilities(current_wave, config)
	
	var legendary_limit = tier_chances[3]
	var epic_limit = legendary_limit + tier_chances[2]
	var rare_limit = epic_limit + tier_chances[1]
	
	var offered_item : Array = []
	while offered_item.size() < 4:
		var roll = randf()
		var chosen_tier = 0
		if roll < legendary_limit:
			chosen_tier = 3
		elif roll < epic_limit:
			chosen_tier = 2
		elif roll < rare_limit:
			chosen_tier = 1
		
		var potential_item : Array = []
		var current_search_tier_index = chosen_tier
		
		while potential_item.is_empty() and current_search_tier_index >= 0:
			potential_item = item_pool.filter(func(item: ItemBase): return item.item_tier == current_search_tier_index)
			
			if potential_item.is_empty():
				current_search_tier_index -= 1
			else:
				break
		
		if not potential_item.is_empty():
			var selected_item = potential_item.pick_random()
			
			if not offered_item.has(selected_item):
				offered_item.append(selected_item)
	return offered_item

func get_tier_style(tier : UpgradeTier) -> StyleBoxFlat:
	match tier:
		UpgradeTier.COMMON:
			return COMMON_STYLE
		UpgradeTier.RARE:
			return RARE_STYLE
		UpgradeTier.EPIC:
			return EPIC_STYLE
		_:
			return LEGENDARY_STYLE
