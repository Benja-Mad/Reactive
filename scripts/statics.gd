class_name Statics
extends Node


const MAX_CLIENTS: int = 3
const PORT: int = 5409 # Number between 1024 and 65535.


enum Role {
	NONE,
	SUPPORT,
	DAMAGE,
}


## What a cast is made of. Everyone has the bolt (fire for Damage, ice that slows for Support);
## ring and lance belong to Damage, mend and guard to Support.
enum Attack { BOLT, RING, MEND, GUARD, LANCE }
## What a cast does, written attack.action(). Every action applies to every attack.
enum Action { BURST, HOLD, CHASE, CARRY, TRAP, WIDEN }

const ATTACK_NAMES: PackedStringArray = ["bolt", "ring", "mend", "guard", "lance"]
const ATTACK_ROLE: Array[Role] = [Role.NONE, Role.DAMAGE, Role.SUPPORT, Role.SUPPORT, Role.DAMAGE]
const ATTACK_HINTS: PackedStringArray = [
	"A shot of your element: fire burns, ice hits softer and slows. Drop it, then give it an action.",
	"A ring of fire on the ground that burns every enemy in it. Drop it, then give it an action.",
	"A ring that heals the allies it touches. Drop it, then give it an action.",
	"A ring that halves the damage allies inside it take. Drop it, then give it an action.",
	"A heavy shot that goes through every enemy in its way. Drop it, then give it an action.",
]
const ACTION_NAMES: PackedStringArray = ["burst", "hold", "chase", "carry", "trap", "widen"]
const ACTION_HINTS: PackedStringArray = [
	"Goes off at once, from where you stand.",
	"Stays where you cast it.",
	"Goes after the nearest target and stays on it.",
	"Travels with you.",
	"Waits, and goes off when a target comes close.",
	"Spreads out: a ring grows, a bolt becomes three.",
]
## The budget is the price list: a cast costs its attack plus its action.
const ATTACK_COST: PackedInt32Array = [1, 3, 3, 2, 2]
const ACTION_COST: PackedInt32Array = [0, 0, 1, 1, 0, 1]


static func attack_allowed(attack: Attack, role: Role) -> bool:
	return role == Role.NONE or ATTACK_ROLE[attack] in [Role.NONE, role]


## Price of attack.action(): the one place the budget reads prices from.
static func cast_cost(attack: Attack, action: Action) -> int:
	return ATTACK_COST[attack] + ACTION_COST[action]


static func get_role_name(role: Role) -> String:
	match role:
		Role.NONE:
			return "None"
		Role.SUPPORT:
			return "Support"
		Role.DAMAGE:
			return "Damage"
	return "Unknown"


## Head and shoulders of the character a role plays, cut from its idle frame; null until a role is picked.
static func get_role_portrait(role: Role) -> Texture2D:
	var bust := AtlasTexture.new()
	match role:
		Role.SUPPORT:
			bust.atlas = load("res://materials/harbor_crew/support.png")
			bust.region = Rect2(1360 + 48, 148 + 16, 48, 48)
		Role.DAMAGE:
			bust.atlas = load("res://materials/harbor_crew/damage.png")
			bust.region = Rect2(1360 + 50, 148 + 14, 48, 48)
		_:
			return null
	return bust


class PlayerData:
	var id: int
	var name: String
	# Position relative to other players
	var index: int = -1
	var role: Role
	var vote: bool = false
	
	func _init(new_id: int, new_name: String, new_index: int = -1, new_role: Role = Role.NONE) -> void:
		id = new_id
		name = new_name
		index = new_index
		role = new_role
	
	func _to_string() -> String:
		return "Player: {id: %d, name: %s, index: %d, role: %d}" % [id, name, index, Statics.get_role_name(role)]
	
	func to_dict() -> Dictionary:
		return {
			"id": id,
			"name": name,
			"index": index,
			"role": role,
			"vote": vote
		}
	
	static func from_dict(data: Dictionary) -> PlayerData:
		var player: PlayerData = PlayerData.new(data.id, data.name, data.index, data.role)
		player.vote = data.vote
		return player
	
	func update(player_data: PlayerData) -> void:
		if id != player_data.id:
			return
		name = player_data.name
		index = player_data.index
		role = player_data.role
		vote = player_data.vote
