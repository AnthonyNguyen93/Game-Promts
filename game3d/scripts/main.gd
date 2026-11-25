class_name MainScene
extends Node3D

## Root P1 scene orchestrator connecting IslandWorld, AudioSynth,
## PlayerController, and DiveHud.

var world: IslandWorld
var player: PlayerController
var hud: DiveHud
var audio: AudioSynth


func _ready() -> void:
	InputSetup.ensure_actions()

	audio = AudioSynth.new()
	audio.name = "AudioSynth"
	add_child(audio)

	world = IslandWorld.new()
	world.name = "IslandWorld"
	add_child(world)

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.bind_world(world, audio)

	hud = DiveHud.new()
	hud.name = "DiveHud"
	add_child(hud)
	hud.bind_player(player)
