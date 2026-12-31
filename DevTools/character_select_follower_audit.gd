extends SceneTree

const Maps := preload("res://Scripts/World/map_transfer.gd")
const FOLLOWER_PATH := "res://Scripts/Player/companion_follower.gd"
const DETECTION_PATH := "res://Scripts/Enemy/enemy_detection.gd"
const ENEMY_PATH := "res://Scenes/Entities/Enemies/enemy.tscn"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var state = root.get_node("Global")
	var hud = root.get_node("PlayerHUD")
	var Follower = load(FOLLOWER_PATH)
	var Detection = load(DETECTION_PATH)
	var ENEMY_SCENE = load(ENEMY_PATH)
	var save_path := "user://char-follower-audit-%d.json" % OS.get_process_id()
	state.character_save_path = save_path

	# 1. Title -> Character Select -> Back -> Character Select -> Select Cassian -> Town
	change_scene_to_file(Maps.TITLE)
	await scene_changed
	current_scene.get_node("Menu/NewGame").pressed.emit()
	await scene_changed
	if current_scene.scene_file_path != Maps.CHARACTER_SELECT:
		return _fail("New Game did not navigate to Character Select")
	if not current_scene.has_node("AvalerionCastle3D"):
		return _fail("Character Select missing 3D low-poly Castle Avalerion")
	var castle3d := current_scene.get_node("AvalerionCastle3D")
	if not castle3d.has_node("GrandCitadel") or not castle3d.has_node("ViaductBridge") or not castle3d.has_node("GoldenBeaconSpire"):
		return _fail("Castle Avalerion 3D missing architectural landmarks")
	current_scene.back_button.pressed.emit()
	await scene_changed
	if current_scene.scene_file_path != Maps.TITLE:
		return _fail("Back button did not return to Title Screen")

	current_scene.get_node("Menu/NewGame").pressed.emit()
	await scene_changed
	current_scene.select_hero("cassian", true)
	current_scene.start_button.pressed.emit()
	await scene_changed
	if current_scene.scene_file_path != Maps.TOWN:
		return _fail("Selecting Cassian did not enter Small Town")
	if state.selected_hero != "cassian" or state.current_class != "apprentice":
		return _fail("Cassian did not initialize as apprentice")
	if current_scene.has_node("Hector"):
		return _fail("Static Hector NPC still exists in Small Town")
	var follower = current_scene.get_node_or_null("CompanionFollower")
	if follower == null or follower.hero_id != "hector" or not follower.is_melee:
		return _fail("Hector melee follower did not spawn for Cassian")
	# Verify follower AnimationPlayer stays active during TownIntro so walk anim plays
	await process_frame
	if current_scene.has_node("TownIntro"):
		if follower.animation_player.process_mode != Node.PROCESS_MODE_ALWAYS:
			return _fail("Follower AnimationPlayer is disabled during TownIntro (dragging bug)")
		follower.play_cutscene_locomotion(true)
		var pos_before: float = follower.animation_player.current_animation_position
		await create_timer(0.12).timeout
		if follower.animation_player.current_animation != "ally/walk" or follower.animation_player.current_animation_position <= pos_before:
			return _fail("Follower walk animation did not advance during TownIntro")

	# 2. Live 2-hero switch, independent inventory/stats/equipment/skills, menus & dual HUD
	state.start_hero_new_game("hector")
	state.town_intro_pending = false
	change_scene_to_file(Maps.TOWN)
	await scene_changed
	await process_frame
	var town := current_scene
	var player = town.get_node("Player")
	follower = town.get_node_or_null("CompanionFollower")
	if state.selected_hero != "hector" or state.current_class != "fighter":
		return _fail("Hector did not initialize as fighter")
	if not player.find_child("HectorBody", true, false):
		return _fail("Player visual did not swap to HectorBody")
	if follower == null or follower.hero_id != "cassian" or follower.is_melee:
		return _fail("Cassian ranged follower did not spawn for Hector")

	# Verify Hector starts with separate Silver Sword & Silver Shield items,
	# Practice Sword restores original w021 model, and unequipping Silver Shield hides shield mesh
	if state.equipment["main_weapon"] != "silver_sword" or state.equipment["secondary_weapon"] != "silver_shield":
		return _fail("Hector did not start with separate silver_sword and silver_shield equipment")
	var silver_sword_node := player.find_child("SilverSword", true, false) as Node3D
	var practice_sword_node := player.find_child("Sword", true, false) as Node3D
	var shield_node := player.find_child("SilverShield", true, false) as Node3D
	if silver_sword_node == null or practice_sword_node == null or shield_node == null:
		return _fail("Hector visual missing SilverSword, Sword (w021), or SilverShield nodes")
	if not silver_sword_node.visible or practice_sword_node.visible or not shield_node.visible:
		return _fail("Initial Hector weapon/shield visibility mismatch")

	var sword_mesh := player.find_child("SilverSwordMesh", true, false) as MeshInstance3D
	if sword_mesh == null:
		return _fail("Hector player missing SilverSwordMesh")
	player.animation_player.play("base/sword_idle")
	player.animation_player.advance(0.0)
	player.general_skeleton.force_update_all_bone_transforms()
	var s_aabb := sword_mesh.mesh.get_aabb()
	var hilt_w := sword_mesh.global_transform * Vector3.ZERO
	var tip_w := sword_mesh.global_transform * Vector3(0.0, 0.0, s_aabb.position.z + s_aabb.size.z)
	if (tip_w - hilt_w).y < -0.2 or hilt_w.distance_to(tip_w) < 0.9:
		return _fail("Hector SilverSword orientation still pointing abnormally into ground")

	# Swap Hector to practice_sword & unequip silver_shield -> original w021 Sword shows, SilverSword & SilverShield hide
	state.equipment["main_weapon"] = "practice_sword"
	state.equipment["secondary_weapon"] = ""
	player.update_equipped_weapon()
	if silver_sword_node.visible or not practice_sword_node.visible or shield_node.visible:
		return _fail("Equipping practice_sword / unequipping silver_shield did not swap to original Sword model and hide shield")
	# Restore Hector's silver_sword + silver_shield
	state.equipment["main_weapon"] = "silver_sword"
	state.equipment["secondary_weapon"] = "silver_shield"
	player.update_equipped_weapon()

	# Verify follower standing between player and camera does NOT trigger camera wall zoom,
	# and overlapping characters trigger smooth sidestep separation
	var cam_before: Vector3 = player._cam3d.global_position
	var between_pos: Vector3 = player.global_position + Vector3(0.0, 0.0, 0.6)
	follower.global_position = between_pos
	for _f in range(5):
		await physics_frame
	var expected_cam_dist: float = player._cam_offset.length()
	var actual_cam_dist: float = player._cam3d.global_position.distance_to(player.global_position)
	if actual_cam_dist < expected_cam_dist * 0.8:
		return _fail("Camera zoomed in when follower stood between player and camera (dist=%.2f vs %.2f)" % [actual_cam_dist, expected_cam_dist])

	follower.global_position = player.global_position + Vector3(0.2, 0.0, 0.0)
	for _s in range(25):
		await physics_frame
	var sep_dist := Vector2(follower.global_position.x - player.global_position.x, follower.global_position.z - player.global_position.z).length()
	if sep_dist < 0.75:
		return _fail("Follower did not gently sidestep away from overlapping player (sep=%.2f)" % sep_dist)

	# Dual HUD verification
	hud.show()
	await process_frame
	if not hud.follower_panel.visible or hud.follower_portrait_hero != "cassian":
		return _fail("Dual HUD did not display Cassian follower portrait and frame")

	# Grant shared bag items + separate stat/skill points and edit Cassian via Menus while controlling Hector
	state.inventory["iron_sword"] = 1
	state.inventory["leather_armor"] = 1
	player.stat_points = 1
	state.stat_points = 1
	state.party_data["cassian"]["stat_points"] = 2
	state.party_data["cassian"]["class_skill_points"]["apprentice"] = 2
	var cassian_dmg_before: int = follower.basic_damage

	# CharacterMenu: switch to Cassian tab, allocate 2 INT, confirm, close
	player.player_ui_manager.toggle_menu()
	await process_frame
	var char_menu = town.get_node_or_null("CharacterMenu")
	if char_menu == null or char_menu.party_tabs == null:
		return _fail("CharacterMenu missing PartyTabBar")
	char_menu.party_tabs.buttons["cassian"].pressed.emit()
	char_menu.ui_stats["INT"]["btn_up"].pressed.emit()
	char_menu.ui_stats["INT"]["btn_up"].pressed.emit()
	char_menu.btn_confirm.pressed.emit()
	char_menu._close_menu()
	await process_frame
	if player.stat_int != 0 or state.party_data["cassian"]["perm_stat_int"] != 2:
		return _fail("Allocating Cassian INT via CharacterMenu did not stay isolated per character")
	if follower.basic_damage <= cassian_dmg_before:
		return _fail("Follower basic_damage did not update after allocating partner INT")

	# SkillMenu: switch to Cassian tab, unlock fire_bolt, confirm, close
	player.player_ui_manager._open_skill_menu()
	await process_frame
	var skill_menu = town.get_node_or_null("SkillMenu")
	if skill_menu == null or skill_menu.party_tabs == null:
		return _fail("SkillMenu missing PartyTabBar")
	skill_menu.party_tabs.buttons["cassian"].pressed.emit()
	skill_menu._on_plus_pressed("fire_bolt")
	skill_menu._on_confirm()
	skill_menu._close_menu()
	await process_frame
	if state.unlocked_skills.has("fire_bolt") or state.party_data["cassian"]["unlocked_skills"].get("fire_bolt", 0) != 1:
		return _fail("SkillMenu did not isolate Cassian unlocked_skills from Hector")

	# InventoryMenu: test shared party inventory while equipment stays per-hero
	player.player_ui_manager.toggle_menu()
	await process_frame
	char_menu = town.get_node_or_null("CharacterMenu")
	char_menu.party_tabs.buttons["cassian"].pressed.emit()
	char_menu.party_tabs.section_buttons["inventory"].pressed.emit()
	await process_frame
	var inv_menu = town.get_node_or_null("InventoryMenu")
	if inv_menu == null or inv_menu.party_tabs == null:
		return _fail("Section nav did not open InventoryMenu")
	if inv_menu.party_tabs.current_hero != "cassian":
		return _fail("Switching from Status to Inventory did not preserve selected partner Cassian")
	if not state.inventory.has("iron_sword") or not state.inventory.has("leather_armor"):
		return _fail("Shared inventory missing party items on Cassian tab")
	# Equip leather_armor onto Cassian from shared inventory
	inv_menu.current_selected_item = "leather_armor"
	inv_menu.current_selected_is_equipped = false
	inv_menu._on_popup_pressed(0)
	if state.equipment.get("armor", "") != "leather_armor" or state.inventory.has("leather_armor"):
		return _fail("Equipping from shared inventory onto Cassian failed")
	inv_menu.party_tabs.buttons["hector"].pressed.emit()
	if state.equipment.get("armor", "") != "" or not state.inventory.has("iron_sword"):
		return _fail("Hector equipment was contaminated or lost shared iron_sword")
	inv_menu._close_menu()
	await process_frame

	# In-place live switch Hector -> Cassian
	player.global_position = Vector3(-2.0, player.global_position.y, 8.0)
	follower.global_position = Vector3(2.5, follower.global_position.y, 8.0)
	if not player.switch_character():
		return _fail("Live switch_character() Hector -> Cassian failed")
	if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(2.5, 8.0)) > 0.25 or Vector2(follower.global_position.x, follower.global_position.z).distance_to(Vector2(-2.0, 8.0)) > 0.25:
		return _fail("Switching characters did not swap positions in-place")
	await process_frame
	if state.selected_hero != "cassian" or state.current_class != "apprentice":
		return _fail("Switching to Cassian did not activate Cassian class/hero")
	if follower.hero_id != "hector" or not follower.is_melee:
		return _fail("Follower did not reconfigure to Hector melee after switch")
	if player.stat_int != 2 or state.equipment.get("armor", "") != "leather_armor" or not state.inventory.has("iron_sword") or state.unlocked_skills.get("fire_bolt", 0) != 1:
		return _fail("Cassian did not retain own stats/equipment/skills or shared inventory after switch")
	if hud.follower_portrait_hero != "hector":
		return _fail("Follower HUD portrait did not swap to Hector")

	# Save & Load preserves shared inventory + separate Hector and Cassian equipment/stats/skills
	if state.save_dungeon_checkpoint(player) != OK:
		return _fail("Failed to save 2-hero party checkpoint")
	state.start_new_game()
	if state.load_selected_checkpoint() != OK:
		return _fail("Failed to load 2-hero party checkpoint")
	if state.selected_hero != "cassian" or state.inventory.get("iron_sword", 0) != 1 or state.party_data["cassian"]["equipment"].get("armor", "") != "leather_armor" or state.party_data["hector"]["equipment"].get("armor", "") != "" or state.party_data["cassian"]["perm_stat_int"] != 2:
		return _fail("Save/Load did not preserve shared inventory + separate Hector & Cassian equipment/stats")

	# Downed follower blocks switch
	follower.take_damage(follower.max_health + 200, Vector3.ZERO)
	if player.switch_character():
		return _fail("switch_character() should be blocked when partner is downed")
	follower.restore_full()
	if not player.switch_character() or state.selected_hero != "hector":
		return _fail("switch_character() back to Hector failed after partner recovered")

	# 3. Follower combat, enemy targeting, downed state & revive in isolated arena
	var arena := Node3D.new()
	arena.name = "FollowerCombatArena"
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40, 1, 40)
	floor_col.shape = floor_box
	floor_col.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var test_player := load("res://Scenes/Entities/Player/player.tscn").instantiate() as CharacterBody3D
	test_player.position = Vector3(-8, 0, 0)
	arena.add_child(test_player)

	change_scene_to_node(arena)
	await physics_frame
	await physics_frame

	# 3a. Hector melee follower attacks goblin
	var goblin = ENEMY_SCENE.instantiate()
	goblin.position = Vector3(0, 0, 0)
	goblin.max_health = 200
	arena.add_child(goblin)
	var hector_ally = Follower.attach_to_scene(arena, test_player, "hector")
	hector_ally.global_position = Vector3(-2.5, 0, 0)
	test_player.global_position = Vector3(-7.0, 0, 0)
	var initial_hp: int = goblin.current_health
	var t := 0.0
	while t < 3.0 and goblin.current_health == initial_hp:
		await physics_frame
		t += 1.0 / 60.0
	if goblin.current_health >= initial_hp:
		return _fail("Hector melee follower did not deal basic attack damage to goblin")

	# 3b. Enemy targets closer follower & damages follower -> downed -> enemy switches to player -> revives
	if Detection.choose_target(goblin, test_player) != hector_ally:
		return _fail("Enemy did not prioritize closer live follower")
	var ally_hp_before: int = hector_ally.current_health
	hector_ally.take_damage(ally_hp_before + 50, goblin.global_position)
	if not hector_ally.is_downed or not hector_ally.is_dead or hector_ally.current_health != 0:
		return _fail("Follower did not enter downed state at 0 HP")
	if Detection.choose_target(goblin, test_player) != test_player:
		return _fail("Enemy still targeted downed follower instead of player")
	hector_ally.revive_timer = 0.05
	for _i in range(10):
		await physics_frame
	if hector_ally.is_downed or hector_ally.is_dead or hector_ally.current_health <= 0:
		return _fail("Follower did not revive after countdown")

	# 3c. Cassian ranged follower fires staff basic attack and damages goblin
	hector_ally.queue_free()
	await physics_frame
	var cassian_ally = Follower.attach_to_scene(arena, test_player, "cassian")
	cassian_ally.global_position = Vector3(-5.5, 0, 0)
	goblin.global_position = Vector3(0, 0, 0)
	var hp_before_magic: int = goblin.current_health
	t = 0.0
	while t < 3.5 and goblin.current_health == hp_before_magic:
		await physics_frame
		t += 1.0 / 60.0
	if goblin.current_health >= hp_before_magic:
		return _fail("Cassian ranged follower did not deal basic staff damage to goblin")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + ".bak"))
	print("CHARACTER SELECT & 2-HERO PARTY AUDIT PASS: select UI, live switch, dual 3D HUD, per-hero menus/stats/inv/skills, party save/load, follower combat, downed & revive")
	quit()

func _fail(message: String) -> void:
	push_error("CHARACTER SELECT & 2-HERO PARTY AUDIT FAIL: " + message)
	quit(1)
