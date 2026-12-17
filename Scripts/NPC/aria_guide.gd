@tool
extends Node3D

signal starter_class_selected(character_class: String)
signal starter_dialogue_finished
signal replay_requested
signal town_requested

const Service = preload("res://Scripts/UI/aria_services.gd").Service

@export var service: Service = Service.STANDARD
@export var interaction_range := 3.0
@export var hover_height := 0.22
@export var hover_amplitude := 0.1
@export var hover_speed := 2.0
@export var spirit := false
var hover_time := 0.0

@onready var visuals: Node3D = $Visuals
@onready var animation_player: AnimationPlayer = $Visuals/Aria/AnimationPlayer
@onready var interaction_prompt: Label3D = $InteractionPrompt
var nearby_player: Node3D

func _ready() -> void:
 if spirit:
  for child in visuals.find_children("*", "MeshInstance3D", true, false):
   var mesh := child as MeshInstance3D
   for surface in mesh.mesh.get_surface_count():
    var source := mesh.get_active_material(surface) as StandardMaterial3D
    if not source: continue
    var ghost := source.duplicate() as StandardMaterial3D
    ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ghost.albedo_color = Color(0.61, 0.9, 1.0, 0.55)
    ghost.emission_enabled = true
    ghost.emission = Color(0.16, 0.62, 0.95)
    ghost.emission_energy_multiplier = 0.55
    mesh.set_surface_override_material(surface, ghost)
   mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if animation_player and animation_player.has_animation("anim0"):
  animation_player.get_animation("anim0").loop_mode = Animation.LOOP_LINEAR
  animation_player.play("anim0")

func _process(delta: float) -> void:
 if Engine.is_editor_hint(): return
 hover_time += delta
 visuals.position.y = hover_height + sin(hover_time * hover_speed) * hover_amplitude
 if not is_instance_valid(nearby_player):
  nearby_player = get_tree().get_first_node_in_group("Player") as Node3D
 interaction_prompt.visible = is_instance_valid(nearby_player) and not get_tree().paused and nearby_player._get_closest_interactable() == self

func on_interact(player: Node3D) -> void:
 if Engine.is_editor_hint() or get_tree().paused or not is_instance_valid(player): return
 if player.global_position.distance_to(global_position) > interaction_range: return
 var level := get_tree().current_scene
 if not level or level.get_node_or_null("AriaServices"): return
 var menu := preload("res://Scenes/UI/aria_services.tscn").instantiate()
 menu.name = "AriaServices"
 menu.player = player
 menu.npc = self
 menu.service = service
 level.add_child(menu)
 get_tree().paused = true
