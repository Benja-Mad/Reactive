extends Node3D

@export var support_scene: PackedScene
@export var damage_scene: PackedScene
@export var enemy_scene: PackedScene
## Enemigo secundario; sale uno de cada `lunger_every` spawns (0 = nunca).
@export var lunger_scene: PackedScene
@export var lunger_every: int = 3
@export_group("Oleadas")
@export var waves: int = 5
@export var first_wave_size: int = 6
@export var wave_growth: int = 3
## Segundos entre un enemigo y el siguiente dentro de la misma oleada.
@export var spawn_gap: float = 0.9
## Calma antes de la primera oleada.
@export var breather: float = 4.0
## Segundos tras el último spawn de una oleada hasta que entra la siguiente, queden enemigos o no:
## las oleadas van por reloj y los rezagados se suman. Solo la última hay que limpiarla.
@export var wave_gap: float = 5.0
@onready var spawn_points: Node3D = $SpawnPoints
## Los de cuchilla entran por el callejón y los extremos de la calle; los cangrejos, por los extremos.
@onready var street_gates: Node3D = $EnemyGates/Street
@onready var crab_gates: Node3D = $EnemyGates/Crab
@onready var players: Node3D = $Players
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var enemy_spawner: MultiplayerSpawner = $EnemySpawner
@onready var wait_panel: Control = $DeathUI/WaitPanel
@onready var end_panel: Control = $DeathUI/EndPanel
@onready var end_title: Label = $DeathUI/EndPanel/Block/Title
@onready var end_note: Label = $DeathUI/EndPanel/Block/Note
@onready var wave_line: Label = $DeathUI/Wave/Line
@onready var wave_note: Label = $DeathUI/Wave/Note
@onready var retry_button: Button = $DeathUI/EndPanel/Block/Choices/RetryButton
@onready var lobby_button: Button = $DeathUI/EndPanel/Block/Choices/LobbyButton

var enemy_count: int = 0
var current_wave: int = 0
var match_over := false
var _clock: Timer
var _last_wave_state: Array = []


func _ready() -> void:
	player_spawner.spawn_function = _spawn_player
	enemy_spawner.spawn_function = _spawn_enemy
	wait_panel.hide()
	end_panel.hide()
	wave_line.text = ""
	wave_note.text = ""
	retry_button.pressed.connect(func() -> void: _restart.rpc())
	lobby_button.pressed.connect(func() -> void: Lobby.instance.go_to_lobby())
	for button: Button in [retry_button, lobby_button]:
		button.mouse_entered.connect(button.grab_focus)
	if not multiplayer.is_server():
		return
	# A child timer dies with the scene, so a retry never resumes an old wave loop.
	_clock = Timer.new()
	_clock.one_shot = true
	add_child(_clock)
	await _pause(0.2)

	for player_data: Statics.PlayerData in Game.instance.players:
		player_spawner.spawn(player_data.to_dict())
	_run_waves()


func _pause(seconds: float) -> void:
	_clock.start(seconds)
	await _clock.timeout


func _run_waves() -> void:
	if not await _count_down(1, breather, "starts in %d s"):
		return
	# Two players face half again as many: one program each, but they cover each other.
	var crowd: float = 0.5 + 0.5 * Game.instance.players.size()
	for wave: int in range(1, waves + 1):
		for i in ceili((first_wave_size + wave_growth * (wave - 1)) * crowd):
			_spawn_next_enemy()
			_publish_wave(wave, "")
			await _pause(spawn_gap)
			if match_over:
				return
		if wave < waves and not await _count_down(wave, wave_gap, "next wave in %d s"):
			return
	while _enemies_alive() > 0:
		_publish_wave(waves, "%d left" % _enemies_alive())
		await _pause(0.25)
		if match_over:
			return
	_finish.rpc(true)


## Counts a pause down on the HUD; false when the match ended meanwhile.
func _count_down(wave: int, seconds: float, note: String) -> bool:
	while seconds > 0.0:
		_publish_wave(wave, note % ceili(seconds))
		await _pause(0.25)
		seconds -= 0.25
		if match_over:
			return false
	return true


func _enemies_alive() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func _publish_wave(wave: int, note: String) -> void:
	var state := [wave, note]
	if state == _last_wave_state:
		return
	_last_wave_state = state
	_show_wave.rpc(wave, note)


@rpc("authority", "call_local", "reliable")
func _show_wave(wave: int, note: String) -> void:
	current_wave = wave
	wave_line.text = "Wave %d of %d" % [wave, waves]
	wave_note.text = note


@rpc("authority", "call_local", "reliable")
func _finish(won: bool) -> void:
	if match_over:
		return
	match_over = true
	wait_panel.hide()
	wave_line.text = ""
	wave_note.text = ""
	end_title.text = "The street held" if won else "The street was lost"
	end_note.text = "" if won else "on wave %d" % maxi(current_wave, 1)
	end_note.visible = not won
	end_panel.show()
	var scrim := $DeathUI/EndPanel/Scrim as ColorRect
	scrim.create_tween().tween_method(func(v: float) -> void:
		(scrim.material as ShaderMaterial).set_shader_parameter("strength", v), 0.0, 1.0, 0.7)
	retry_button.grab_focus()


@rpc("any_peer", "call_local", "reliable")
func _restart() -> void:
	get_tree().change_scene_to_packed(Game.instance.main_scene)


func _spawn_player(data: Dictionary) -> Node:
	var player_data : Statics.PlayerData = Statics.PlayerData.from_dict(data)

	var player_inst

	if player_data.role == Statics.Role.DAMAGE:
		player_inst = damage_scene.instantiate()
	else:
		player_inst = support_scene.instantiate()

	player_inst.set_multiplayer_authority(player_data.id)
	player_inst.name = str(player_data.id)
	player_inst.hp_changed.connect(_check_alive_players)

	player_inst.position = spawn_points.get_child(player_data.index).global_position
	return player_inst


func _check_alive_players() -> void:
	if match_over:
		return
	var total: int = 0
	var alive: int = 0
	for node: Node in players.get_children():
		var player := node as Character
		if player == null:
			continue
		total += 1
		if not player.is_dead:
			alive += 1
	if total == 0:
		return
	if alive == 0:
		# Every peer sees the same HP, so each one closes its own match.
		_finish(false)
		return
	var me := _my_character()
	wait_panel.visible = me != null and me.is_dead


func _my_character() -> Character:
	for node: Node in players.get_children():
		var player := node as Character
		if player != null and player.is_multiplayer_authority():
			return player
	return null


func _spawn_next_enemy() -> void:
	var lunger := lunger_scene != null and lunger_every > 0 and (enemy_count + 1) % lunger_every == 0
	var gates := crab_gates if lunger else street_gates
	var gate := gates.get_child(randi() % gates.get_child_count()) as Node3D
	var spread := Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.6, 0.6))
	var data := {"kind": "lunger" if lunger else "enemy", "pos": gate.global_position + spread}
	var lead := gate.get_node_or_null("Lead") as Node3D
	if lead:
		data.lead = lead.global_position
	enemy_spawner.spawn(data)


func _spawn_enemy(data: Dictionary) -> Node:
	var scene := lunger_scene if data.get("kind", "enemy") == "lunger" and lunger_scene != null else enemy_scene
	var enemy_inst: Node3D = scene.instantiate()
	enemy_count += 1
	enemy_inst.position = data.get("pos", Vector3.ZERO)
	if data.has("lead"):
		enemy_inst.lead = data.lead
	return enemy_inst
