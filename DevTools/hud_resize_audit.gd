extends Node

func _ready() -> void:
 var view := SubViewport.new()
 view.size = Vector2i(1280, 720)
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 add_child(view)
 var hud := preload("res://Scenes/UI/player_hud.tscn").instantiate()
 var dungeon := preload("res://Scenes/Maps/MinotaurDungeon/horde_dungeon.tscn").instantiate()
 view.add_child(hud)
 dungeon.story_enabled = false
 view.add_child(dungeon)
 var guide = dungeon.get_node("DungeonUI")
 var panel: PanelContainer = guide.get_node("ObjectivePanel")
 var content: VBoxContainer = panel.get_node("Content")
 var long_notice := "Gerbang terkunci. Kalahkan semua musuh yang tersisa untuk membukanya dan lanjut ke ruang boss."
 guide._show_notice(long_notice, 30.0, 3)
 for size in [Vector2i(1280, 720), Vector2i(1280, 790), Vector2i(1600, 900)]:
  view.size = size
  await get_tree().process_frame
  await get_tree().process_frame
  var exp_rect: Rect2 = hud.get_node("ExpBar").get_rect()
  var class_rect: Rect2 = hud.get_node("ClassExpBar").get_rect()
  var first_slot: Rect2 = hud.get_node("SkillSlot0").get_rect()
  var last_slot: Rect2 = hud.get_node("SkillSlot7").get_rect()
  var item: Rect2 = hud.get_node("ItemSlot0").get_rect()
  var dash: Rect2 = hud.get_node("DashIcon").get_rect()
  var objective: Rect2 = dungeon.get_node("DungeonUI/ObjectivePanel").get_rect()
  var minimap: Rect2 = dungeon.get_node("DungeonUI/Minimap").get_rect()
  if not is_equal_approx(exp_rect.end.y, size.y) or not is_equal_approx(class_rect.end.y, size.y):
   return _fail("EXP bar tidak menempel di bawah pada %s" % size)
  if not is_equal_approx(exp_rect.end.x, size.x * 0.5 - 4) or not is_equal_approx(class_rect.position.x, size.x * 0.5):
   return _fail("Lebar EXP bar tidak mengikuti jendela pada %s" % size)
  if not is_equal_approx((first_slot.position.x + last_slot.end.x) * 0.5, size.x * 0.5):
   return _fail("Slot skill tidak berada di tengah pada %s" % size)
  if not is_equal_approx(first_slot.end.y, size.y - 30) or not is_equal_approx(item.end.y, size.y - 78) or not is_equal_approx(dash.end.y, size.y - 50):
   return _fail("Slot atau ikon tidak mengikuti tepi bawah pada %s" % size)
  if not is_equal_approx(objective.end.x, size.x - 16) or not is_equal_approx(minimap.get_center().x, size.x * 0.5):
   return _fail("Objective atau minimap tidak mengikuti tepi pada %s" % size)
  var previous_end := objective.position.y
  for label in content.get_children():
   if not label.visible:
    continue
   var bounds: Rect2 = label.get_global_rect()
   if not objective.encloses(bounds) or bounds.position.y < previous_end:
    return _fail("Teks objektif keluar dari panel atau bertumpuk pada %s" % size)
   previous_end = bounds.end.y
 var expanded_height := panel.size.y
 guide.notice.hide()
 for frame in range(3):
  await get_tree().process_frame
 if panel.size.y >= expanded_height:
  return _fail("Panel objektif tidak mengecil setelah petunjuk hilang")
 if ProjectSettings.get_setting("display/window/stretch/mode") != "canvas_items" or ProjectSettings.get_setting("display/window/stretch/aspect") != "expand":
  return _fail("Pengaturan skala jendela tidak sesuai")
 print("HUD RESIZE AUDIT PASS: bottom, center, edges and stretch")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("HUD RESIZE AUDIT FAIL: " + message)
 get_tree().quit(1)
