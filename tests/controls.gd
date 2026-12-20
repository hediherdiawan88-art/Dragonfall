extends SceneTree

func _initialize():
 call_deferred("run")

func fail_unless(ok:bool,message:String)->bool:
 if ok:
  print("PASS: "+message)
  return true
 push_error(message)
 quit(1)
 return false

func touch(p:Vector2,id:int,down:bool):
 var ev:=InputEventScreenTouch.new()
 ev.position=p;ev.index=id;ev.pressed=down
 root.push_input(ev,true)

func swipe(p:Vector2,id:int,offset:Vector2):
 var ev:=InputEventScreenDrag.new()
 ev.position=p;ev.index=id;ev.relative=offset
 root.push_input(ev,true)

func midpoint(c:Control)->Vector2:
 return c.get_global_transform_with_canvas()*Vector2(c.size*0.5)

func run():
 root.size=Vector2i(1680,756)
 var scene:PackedScene=load("res://main.tscn")
 var g=scene.instantiate()
 root.add_child(g)
 await process_frame
 await process_frame
 if not fail_unless(not g.started and g.dialog_open and not g.menu_bar.visible,"fresh launch keeps hero selection open without the journal trap"):return
 g.show_menu()
 if not fail_unless(not g.started and g.panel.get_child(0).get_child(0).get_child(0).text.contains("Choose your hero"),"journal cannot replace hero selection"):return
 g.new_game(0)
 await process_frame
 if not fail_unless(g.menu_bar.visible and not g.dialog_open and g.stick.visible,"hero can play immediately after selection"):return
 var origin:Vector3=g.hero.position
 var stick_center:=midpoint(g.stick)
 touch(stick_center+Vector2(47,0),0,true)
 await physics_frame
 await physics_frame
 await physics_frame
 if not fail_unless(g.touch_id==0 and g.hero.position.distance_to(origin)>.1,"viewport touch moves hero"):return
 var attack:=midpoint(g.attack_button)
 touch(attack,1,true)
 if not fail_unless(g.attack_held and g.touch_id==0,"attack and joystick are independent fingers"):return
 var travel_from:Vector3=g.hero.position
 swipe(stick_center+Vector2(125,0),0,Vector2(78,0))
 for _i in range(6):await physics_frame
 if not fail_unless(g.hero.position.distance_to(travel_from)>.2,"joystick keeps capture when finger leaves its circle"):return
 touch(attack,1,false)
 if not fail_unless(not g.attack_held and g.touch_id==0,"releasing attack preserves movement"):return
 touch(stick_center+Vector2(125,0),0,false)
 if not fail_unless(g.joystick.is_zero_approx() and g.touch_id==-1,"releasing outside joystick stops movement"):return

 g.show_menu()
 await process_frame
 if not fail_unless(g.dialog_open and g.modal_veil.visible and not g.stick.visible,"journal is modal and dimmed"):return
 if not fail_unless(g.panel.get_theme_stylebox("panel").bg_color.a>0.94 and g.panel.get_child(0).get_child(0).get_child(1).text.contains("Tutup"),"glass has contrast and a visible Close button"):return
 g.close_panel()
 for b in g.mobile_buttons:
  if not fail_unless(absf(b.size.x-b.size.y)<1.0 and b.get_global_rect().end.x<=root.get_visible_rect().end.x+1,"circular action fits the landscape viewport: "+b.text):return

 var initial:float=g.cam.size
 var zoom_in:Button=g.mobile_buttons[-1]
 var z:=midpoint(zoom_in)
 touch(z,2,true);touch(z,2,false)
 if not fail_unless(g.cam.size<initial,"mobile zoom-in button changes camera"):return
 var zoom_out:Button=g.mobile_buttons[-2]
 z=midpoint(zoom_out)
 touch(z,2,true);touch(z,2,false)
 if not fail_unless(is_equal_approx(g.cam.size,initial),"mobile zoom-out button changes camera"):return
 g.adjust_zoom(-100)
 if not fail_unless(is_equal_approx(g.cam.size,15.0),"zoom has a safe lower limit"):return

 g.show_settings()
 await process_frame
 var box=g.panel.get_child(0).get_child(1).get_child(0)
 var auto_btn=g.mobile_buttons[0]
 for b in box.get_children():
  if b is Button and b.text.begins_with("Auto Combat:"):auto_btn=b
 auto_btn.pressed.emit()
 if not fail_unless(g.auto_combat,"Auto can be enabled in Settings"):return
 g.close_panel()
 var rest:Vector3=g.hero.position
 await physics_frame
 await physics_frame
 if not fail_unless(rest.is_equal_approx(g.hero.position),"Auto does not walk around the sanctuary"):return
 if not fail_unless(is_zero_approx(g.ground_height(-10,-8)) and is_zero_approx(g.ground_height(11,-8)),"sanctuary buildings keep their ground level"):return
 g.enter_zone(1)
 await process_frame
 var field:MeshInstance3D=g.world.get_node_or_null("OpenWorldHeightfield")
 if not fail_unless(field!=null and field.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==4225,"smooth indexed terrain present"):return
 if not fail_unless(is_zero_approx(g.ground_height(-27,0)) and absf(g.ground_height(25,31)-(g.ground_height(24,30)+g.ground_height(26,32))*0.5)<0.001,"mesh height matches walking height and preserves bridge landing"):return
 for e in g.enemies:e.position=Vector3(-40,0,-40)
 var near=g.enemies[0]
 near.position=g.hero.position+Vector3(0,0,-2)
 near.speed=0
 var hp:float=near.health
 for _i in range(8):await physics_frame
 if not fail_unless(not g.enemies.has(near) or near.health<hp,"Auto attacks nearby enemies outside base"):return
 g.save_game()
 var state=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
 if not fail_unless(state.auto_combat and state.camera_size==15.0,"zoom and Auto saved"):return
 g.queue_free()
 await process_frame
 var reload=scene.instantiate()
 root.add_child(reload)
 await process_frame
 if not fail_unless(reload.auto_combat and is_equal_approx(reload.cam.size,15.0) and reload.menu_bar.visible,"Auto and zoom restored from save and play controls return"):return
 print("DRAGONFALL_CONTROLS_OK")
 reload.sound.stop()
 reload.music.stop()
 reload.sound.stream=null
 reload.music.stream=null
 reload.queue_free()
 await process_frame
 quit(0)
