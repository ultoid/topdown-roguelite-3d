extends Node

func _ready() -> void:
 var view := SubViewport.new()
 view.size = Vector2i(1280, 720)
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 add_child(view)
 var hud := preload("res://Scenes/UI/player_hud.tscn").instantiate()
 var dungeon := preload("res://Scenes/Dungeons/horde_dungeon.tscn").instantiate()
 view.add_child(hud)
 dungeon.story_enabled = false
 view.add_child(dungeon)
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
  var objective: Rect2 = dungeon.get_node("DungeonUI/Objective").get_rect()
  var minimap: Rect2 = dungeon.get_node("DungeonUI/Minimap").get_rect()
  if not is_equal_approx(exp_rect.end.y, size.y) or not is_equal_approx(class_rect.end.y, size.y):
   return _fail("EXP bar tidak menempel di bawah pada %s" % size)
  if not is_equal_approx(exp_rect.end.x, size.x * 0.5 - 4) or not is_equal_approx(class_rect.position.x, size.x * 0.5):
   return _fail("Lebar EXP bar tidak mengikuti jendela pada %s" % size)
  if not is_equal_approx((first_slot.position.x + last_slot.end.x) * 0.5, size.x * 0.5 + 1.5):
   return _fail("Slot skill tidak berada di tengah pada %s" % size)
  if not is_equal_approx(first_slot.end.y, size.y - 30) or not is_equal_approx(item.end.y, size.y - 90) or not is_equal_approx(dash.end.y, size.y - 50):
   return _fail("Slot atau ikon tidak mengikuti tepi bawah pada %s" % size)
  if not is_equal_approx(objective.get_center().x, size.x * 0.5) or not is_equal_approx(minimap.end.x, size.x - 10):
   return _fail("Objective atau minimap tidak mengikuti tepi pada %s" % size)
 if ProjectSettings.get_setting("display/window/stretch/mode") != "canvas_items" or ProjectSettings.get_setting("display/window/stretch/aspect") != "expand":
  return _fail("Pengaturan skala jendela tidak sesuai")
 print("HUD RESIZE AUDIT PASS: bottom, center, edges and stretch")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("HUD RESIZE AUDIT FAIL: " + message)
 get_tree().quit(1)
