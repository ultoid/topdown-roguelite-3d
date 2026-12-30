extends CanvasLayer

enum Service { STANDARD, WELCOME, ENTRANCE, REST, TOWN_SAVE }

const ARIA_DIALOGUE_LIGHT_MASK := 1 << 19

var service := Service.STANDARD
var player: CharacterBody3D
var npc: Node3D
var dialogue_camera: Camera3D
var previous_camera: Camera3D
var dialogue_animations: Node
var manual_idle_players: Array[AnimationPlayer] = []
var npc_rotation := Vector3.ZERO
var npc_process_mode: ProcessMode
var player_animation_speed := 1.0
var previous_visibility: Dictionary = {}
var weapon_visibility: Dictionary = {}
var original_weapon_id := ""
var restored := false
@onready var description: Label = $Panel/Margin/VBox/Description
@onready var options: VBoxContainer = $Panel/Margin/VBox/Options
@onready var back_button: Button = $Panel/Margin/VBox/Back

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 $Panel/Margin/VBox/Options/Class.pressed.connect(_choose_class)
 $Panel/Margin/VBox/Options/Heal.pressed.connect(_heal)
 $Panel/Margin/VBox/Options/Info.pressed.connect(_show_info)
 $Panel/Margin/VBox/Options/Close.pressed.connect(_close)
 $Panel/Margin/VBox/Options/Save.pressed.connect(_save_game)
 $Panel/Margin/VBox/Options/Replay.pressed.connect(_replay)
 $Panel/Margin/VBox/Options/Town.pressed.connect(_return_to_town)
 back_button.pressed.connect(_back)
 back_button.hide()
 $Panel/Margin/VBox/Options/Save.visible = service in [Service.ENTRANCE, Service.REST, Service.TOWN_SAVE]
 $Panel/Margin/VBox/Options/Info.visible = service in [Service.STANDARD, Service.ENTRANCE]
 $Panel/Margin/VBox/Options/Replay.visible = service == Service.REST
 $Panel/Margin/VBox/Options/Town.visible = service == Service.REST
 if service == Service.WELCOME:
  description.text = "Selamat datang. Pilih class, lalu akan kuberikan senjata dan bekal."
  $Panel/Margin/VBox/Options/Class.text = "Pilih class"
  $Panel/Margin/VBox/Options/Heal.hide()
  $Panel/Margin/VBox/Options/Close.hide()
 elif service == Service.REST:
  description.text = "Minotaur sudah tumbang. Ada yang bisa kubantu?"
 elif service == Service.TOWN_SAVE:
  description.text = "Cahayaku akan menuntunmu kembali ke desa. Mau menyimpan perjalananmu?"
  $Panel/Margin/VBox/Options/Class.hide()
  $Panel/Margin/VBox/Options/Heal.hide()
 _focus_service()
 _begin_presentation()

func _choose_class() -> void:
 var menu := preload("res://Scenes/UI/class_changer_menu.tscn").instantiate()
 if service == Service.WELCOME:
  menu.selection_required = true
  menu.class_selected.connect(_on_starter_class_selected)
 get_tree().current_scene.add_child(menu)
 $Panel.hide()
 menu.tree_exiting.connect(_on_class_menu_closed, CONNECT_ONE_SHOT)

func _on_starter_class_selected(character_class: String) -> void:
 npc.starter_class_selected.emit(character_class)
 _heal()

func _begin_presentation() -> void:
 if not is_instance_valid(player) or not is_instance_valid(npc): return
 previous_camera = get_viewport().get_camera_3d()
 npc_process_mode = npc.process_mode
 npc.process_mode = Node.PROCESS_MODE_ALWAYS
 var forward := npc.global_position - player.global_position
 forward.y = 0.0
 if forward.length_squared() < 0.01: forward = -player.global_basis.z
 forward = forward.normalized()
 var right := forward.cross(Vector3.UP).normalized()
 player.velocity = Vector3.ZERO
 player.last_direction = forward
 if player.sprite:
  player.sprite.rotation.y = atan2(-forward.z, forward.x) + PI / 2.0
 if player.animation_player:
  player_animation_speed = player.animation_player.speed_scale
  player.animation_player.speed_scale = 1.0
 original_weapon_id = Global.equipment.get("main_weapon", "")
 for weapon_name in ["Sword", "Staff", "LongBow"]:
  var weapon := player.find_child(weapon_name, true, false) as Node3D
  if weapon:
   weapon_visibility[weapon] = weapon.visible
   weapon.visible = false
 if player.state_machine:
  player.state_machine.start("Idle", true)
 else:
  player.play_anim("Idle")
 var npc_visual := npc.get_node_or_null("Visuals") as Node3D
 if npc_visual:
  npc_rotation = npc_visual.rotation
  var facing := player.global_position - npc.global_position
  facing.y = 0.0
  if not facing.is_zero_approx(): npc_visual.look_at(npc_visual.global_position + facing, Vector3.UP)
 dialogue_animations = preload("res://Scripts/System/dialogue_animation_scope.gd").new()
 add_child(dialogue_animations)
 dialogue_animations.begin(get_tree().current_scene)
 var ui := npc.get_parent().get_node_or_null("DungeonUI") as CanvasLayer
 var hud := get_node_or_null("/root/PlayerHUD") as CanvasLayer
 for layer in [ui, hud]:
  if layer:
   previous_visibility[layer] = layer.visible
   layer.visible = false
 dialogue_camera = Camera3D.new()
 dialogue_camera.name = "AriaDialogueCamera"
 dialogue_camera.process_mode = Node.PROCESS_MODE_ALWAYS
 dialogue_camera.fov = 46.0
 add_child(dialogue_camera)
 var camera_origin := player.global_position - forward * 1.8 + right * 1.35 + Vector3.UP * 1.55
 var camera_focus := npc.global_position + Vector3.UP * 1.25 - right * 0.5
 var exclusions: Array[RID] = [player.get_rid()]
 for enemy in get_tree().get_nodes_in_group("Enemy"):
  if enemy is CollisionObject3D: exclusions.append(enemy.get_rid())
 var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.35, camera_origin, 1, exclusions)
 var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty(): camera_origin = hit.position + hit.normal * 0.2
 dialogue_camera.global_position = camera_origin
 dialogue_camera.look_at(camera_focus, Vector3.UP)
 dialogue_camera.make_current()
 _add_face_light(forward, right)

func _add_face_light(forward: Vector3, right: Vector3) -> void:
 # Light the front of Aria's face without changing the dungeon lighting.
 var face_light := OmniLight3D.new()
 face_light.name = "AriaFaceLight"
 face_light.light_cull_mask = ARIA_DIALOGUE_LIGHT_MASK
 face_light.light_energy = 0.9
 face_light.light_specular = 0.0
 face_light.shadow_enabled = false
 face_light.omni_range = 3.2
 dialogue_camera.add_child(face_light)
 face_light.global_position = npc.global_position - forward * 1.25 + right * 0.45 + Vector3.UP * 1.65

func _on_class_menu_closed() -> void:
 _restore_presentation()
 if service == Service.WELCOME and is_instance_valid(npc):
  npc.starter_dialogue_finished.emit()
 queue_free()

func _restore_presentation() -> void:
 if restored: return
 restored = true
 if is_instance_valid(previous_camera): previous_camera.make_current()
 if is_instance_valid(dialogue_camera): dialogue_camera.queue_free()
 if is_instance_valid(dialogue_animations):
  dialogue_animations.restore()
  dialogue_animations.queue_free()
  dialogue_animations = null
 if is_instance_valid(player):
  if is_instance_valid(player.animation_player):
   player.animation_player.speed_scale = player_animation_speed
  if Global.equipment.get("main_weapon", "") == original_weapon_id:
   for weapon in weapon_visibility:
    if is_instance_valid(weapon): weapon.visible = weapon_visibility[weapon]
 for layer in previous_visibility:
  if is_instance_valid(layer): layer.visible = previous_visibility[layer]
 if is_instance_valid(npc):
  npc.process_mode = npc_process_mode
  var visuals := npc.get_node_or_null("Visuals") as Node3D
  if visuals: visuals.rotation = npc_rotation

func _exit_tree() -> void:
 _restore_presentation()

func _heal() -> void:
 if not is_instance_valid(player) or player.is_dead: return
 Global.restore_resources(player)
 description.text = "HP, MP, dan EP sudah pulih."

func _show_info() -> void:
 description.text = "Kalahkan 12 musuh untuk membuka gerbang di utara. Di dalamnya menanti Minotaur.\n\nKalahkan boss untuk mendapat 30 EXP dan 50 koin, selain loot musuh. Gunakan peta untuk melihat area yang sudah dijelajahi."
 options.hide()
 back_button.show()
 back_button.grab_focus()

func _back() -> void:
 description.text = "Minotaur sudah tumbang. Ada yang bisa kubantu?" if service == Service.REST else "Ada yang bisa kubantu?"
 back_button.hide()
 options.show()
 _focus_service()

func _focus_service() -> void:
 var button := "Save" if service == Service.TOWN_SAVE else "Class"
 (options.get_node(button) as Button).grab_focus()

func _save_game() -> void:
 var result := Global.save_dungeon_checkpoint(player)
 match result:
  OK:
   description.text = "Progres karakter tersimpan. Saat dimuat, kamu kembali ke tempat ini."
  ERR_FILE_UNRECOGNIZED:
   description.text = "Versi save yang ada belum didukung. File save dipertahankan."
  _:
   description.text = "Progres gagal disimpan. Coba lagi. (%s)" % error_string(result)
 options.hide()
 back_button.show()
 back_button.grab_focus()

func _replay() -> void:
 _close()
 npc.replay_requested.emit()

func _return_to_town() -> void:
 _close()
 npc.town_requested.emit()

func _close() -> void:
 _restore_presentation()
 get_tree().paused = false
 queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
 if event.is_action_pressed("ui_cancel"):
  if service == Service.WELCOME or not $Panel.visible: return
  if back_button.visible: _back()
  else: _close()
  get_viewport().set_input_as_handled()
