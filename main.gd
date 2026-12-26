extends Node3D
## RIFTWINGS — main scene bootstrap (PC + Mac first, Godot 4.8).
## All shared state lives here; behaviour is split into scripts/ modules
## (world, player, dragon, wildlife, ui, game), each holding a `g`
## back-reference to this node. See docs/RIFTWINGS_FIX_PLAN.md.

const ISLAND_RADIUS := 150.0
const GRASS_BASE := Color(0.38, 0.76, 0.22)  # terrain = grass base: no seam
const GRASS_TIP := Color(0.64, 0.92, 0.34)

var knight: CharacterBody3D
var camera_rig: Node3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.35
var velocity_y := 0.0
var mouse_captured := false
var eggs: Array = []
var colliders: Array = []
var sun_light: DirectionalLight3D
var landing := false
var roll_t := -1.0
var egg_names := ["Verdant Wyrm", "Tide Serpent", "Ember Drake"]
var dragon: Node3D
var dragon_type := -1
var riding := false
var prompt: Label
var toast: Label
var knight_anim: AnimationPlayer
var knight_skel: Skeleton3D
var dragon_anim: AnimationPlayer
var dragon_skel: Skeleton3D
var seat_bone := -1
var saddle: Node3D
var knight_state := ""
var grass_mat: ShaderMaterial
var animals: Array = []
var animal_t := 0.0
var dragon_level := 1
var dragon_xp := 0
var xp_label: Label
var xp_bar: ProgressBar
var level_flash_t := 0.0
var breath_layers: Array = []
var breath_light: OmniLight3D
var hp_label: Label
var heat_bar: ProgressBar
var fps_label: Label
var pause_label: Label
var paused := false
var show_fps := false
var breath_heat := 0.0  # 0..1, overheats at 1.0
var breath_overheated := false
var boundary_warned := false
var quality := 1  # 0 Low, 1 Medium, 2 High (saved in user://settings.cfg)
var env_res: Environment
const OBJECTIVES := [
	"Repair the Sky Anchor (follow the marker, hold E)",
	"Hatch your dragon from an egg (E)",
	"Mount Veyra and take off (E, then Space)",
	"Destroy the 3 Covenant turrets with breath (hold LMB)",
	"Land and disable the restraint machine (hold E)",
	"Mount Veyra and fly through the escape ring",
]
var started := false
var objective_index := 0
var objective_label: Label
var objective_marker: MeshInstance3D
var player_hp := 100.0
var dragon_hp := 100.0
var checkpoint := Vector3(0, 1.2, 24)
var companion_mode := "stay"  # follow / stay / call (keys 1/2/3)
var call_target := Vector3.ZERO
var anchor_pos := Vector3(18, 0, 18)
var anchor_repaired := false
var anchor_progress := 0.0
var anchor_crystal_mat: StandardMaterial3D
var anchor_light: OmniLight3D
var anchor_beam: MeshInstance3D
var machine_pos := Vector3(-55, 0, -40)
var machine_disabled := false
var machine_progress := 0.0
var machine_crystal_mat: StandardMaterial3D
var ring_pos := Vector3(0, 38, -125)
var ring_node: MeshInstance3D
var turrets: Array = []
var projectiles: Array = []
var title_overlay: Control
var pause_buttons: VBoxContainer
var continue_button: Button

# Modules (scripts/*.gd). dragon_mod because `dragon` is the dragon node.
var world
var player
var dragon_mod
var wildlife
var ui
var game

func _ready() -> void:
	seed(20261227)  # same island layout every run; bugs stay reproducible
	process_mode = Node.PROCESS_MODE_ALWAYS  # so Esc/F2/F3 work while paused
	world = preload("res://scripts/world.gd").new()
	player = preload("res://scripts/player.gd").new()
	dragon_mod = preload("res://scripts/dragon.gd").new()
	wildlife = preload("res://scripts/wildlife.gd").new()
	ui = preload("res://scripts/ui.gd").new()
	game = preload("res://scripts/game.gd").new()
	for module in [world, player, dragon_mod, wildlife, ui, game]:
		module.g = self
	ui._load_settings()
	world._build_sky()
	world._build_distant_mountains()
	world._build_grass_blades()
	world._build_grass_clumps()
	world._build_clouds()
	world._build_island()
	dragon_mod._build_eggs()
	player._build_knight()
	wildlife._build_animals()
	game._build_slice()
	ui._build_ui()
	ui._build_title()
	ui._update_objective_hud()
	ui._update_hp_hud()
	player._place_camera(knight.position + Vector3(0, 3.4, 0), Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 14.0 + Vector3(0, 2, 0))
	# Wait on the title screen until New Game / Continue
	paused = true
	get_tree().paused = true
	mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	player._handle_input(event)

func _physics_process(delta: float) -> void:
	if paused:
		return
	if show_fps and fps_label:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	var firing: bool = dragon_mod._update_breath(delta)
	wildlife._update_animals(delta, firing)
	game._update_slice(delta, firing)
	dragon_mod._update_companion(delta)
	dragon_mod._update_saddle()
	if riding and dragon:
		dragon_mod._fly(delta)
		return
	player._update_on_foot(delta)
