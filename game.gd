extends Node3D
const D=preload("res://data.gd")
const Actor=preload("res://actor.gd")
const Depths=preload("res://depths.gd")
const Terrain=preload("res://terrain.gd")
var ground_profile=Terrain.new()
const SAVE="user://dragonfall_01.json"
var hero:Node3D
var world:Node3D
var cam:Camera3D
var env:WorldEnvironment
var hud:CanvasLayer
var panel:PanelContainer
var top:Label
var quest:Label
var message:Label
var hpbar:ProgressBar
var mpbar:ProgressBar
var map:Control
var action_buttons:Array=[]
var items:Array=[]
var stash:Array=[]
var gold:int=120
var bank:int=0
var hero_class:int=0
var equip:int=0
var lvl:int=1
var xp:int=0
var points:int=0
var skill_points:int=0
var stats:Array=[0,0,0,0,0,0]
var skills:Array=[0,0,0,0]
var passive:int=0
var potions:int=4
var scrolls:int=3
var mana:float=100
var zone:int=0
var unlocked:int=1
var kills:int=0
var zone_kills:int=0
var cleared:Array=[]
var last_day:String=""
var login_streak:int=0
var dungeon:bool=false
var depths=Depths.new()
var dungeon_floor:int=1
var deepest:int=0
var relics:int=0
var dungeon_boss_slain:bool=false
var dungeon_seed:int=0
var return_floor:int=1
var return_seed:int=0
var traps:Array=[]
var chests:Array=[]
var talents:Array=[0,0,0,0]
var nav_clock:float=0
var entry_pos:Vector3
var floor_exit:Vector3
var floor_goal:Vector3
var training:bool=false
var train_ai:bool=false
var return_zone:int=1
var return_dungeon:bool=false
var return_pos:Vector3=Vector3.ZERO
var has_return:bool=false
var cooldown:Array=[0.0,0.0,0.0,0.0]
var dodge_cd:float=0
var save_timer:float=0
var message_timer:float=0
var wave_timer:float=0
var enemies:Array=[]
var minions:Array=[]
var shrines:Array=[]
var merchants:Array=[]
var loot:Array=[]
var blockers:Array=[]
var joystick:Vector2=Vector2.ZERO
var attack_held:bool=false
var started:bool=false
var rng=RandomNumberGenerator.new()
var sound:AudioStreamPlayer
var music:AudioStreamPlayer
var graphics:int=1
var home_heal:float=0
var boss_spawned:bool=false
var dialog_open:bool=false
var dragging:bool=false
var touch_id:int=-1
var menu_bar:HBoxContainer
var combat_ui:Control
var zoom_ui:Control
var auto_status:Label
var modal_veil:ColorRect
var mobile_buttons:Array[Button]=[]
var actions_by_finger:Dictionary={}
var attack_button:Button
var camera_size:float=27.0
var auto_combat:bool=false
var stick:Control
var flash:ColorRect
var session_claimed:bool=false
var timer_text:Label

func _ready():
 rng.randomize()
 setup_scene()
 setup_ui()
 if read_save():
  started=true
  enter_zone(0)
  daily_reward()
  sync_gameplay_ui()
 else:
  enter_zone(0)
  show_classes()
 if "--smoke-test" in OS.get_cmdline_user_args():
  call_deferred("smoke_test")

func setup_scene():
 env=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("#253244")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("#bdd5e4")
 env.environment.ambient_light_energy=0.75
 env.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.environment.fog_enabled=true
 env.environment.fog_density=0.008
 env.environment.fog_light_color=Color("#8294a5")
 add_child(env)
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-55,-35,0)
 light.light_color=Color("#fff1d4")
 light.light_energy=1.25
 light.shadow_enabled=true
 add_child(light)
 cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=camera_size
 cam.current=true
 add_child(cam)
 sound=AudioStreamPlayer.new()
 add_child(sound)
 music=AudioStreamPlayer.new()
 music.stream=load("res://assets/music.wav")
 music.volume_db=-21
 add_child(music)
 music.finished.connect(func():music.play())
 music.play()

func style(bg:Color,border:Color,r:int=9)->StyleBoxFlat:
 var s=StyleBoxFlat.new()
 s.bg_color=bg
 s.border_color=border
 s.set_border_width_all(1)
 s.set_corner_radius_all(r)
 s.content_margin_left=12
 s.content_margin_right=12
 s.content_margin_top=7
 s.content_margin_bottom=7
 return s

func label(txt:String,size:int=18,col:Color=Color("#f1e6d0"))->Label:
 var l=Label.new()
 l.text=txt
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",col)
 return l

func button(txt:String,cb:Callable)->Button:
 var b=Button.new()
 b.text=txt
 b.custom_minimum_size=Vector2(0,42)
 b.add_theme_font_size_override("font_size",17)
 b.add_theme_stylebox_override("normal",style(Color(0.10,0.17,0.24,0.95),Color("#65879f"))) 
 b.add_theme_color_override("font_color",Color("#fff7e7"))
 b.add_theme_stylebox_override("hover",style(Color(0.19,0.30,0.40,0.98),Color("#e2bc75")))
 b.add_theme_stylebox_override("pressed",style(Color(0.23,0.36,0.47,1.0),Color("#ffd78d")))
 b.pressed.connect(cb)
 return b

class RoundAction:
 extends Button
 func _has_point(point:Vector2)->bool:
  return point.distance_to(size*0.5)<=minf(size.x,size.y)*0.5

func anchor_rect(control:Control,anchor:Vector2,offset:Vector2,extent:Vector2):
 control.anchor_left=anchor.x
 control.anchor_right=anchor.x
 control.anchor_top=anchor.y
 control.anchor_bottom=anchor.y
 control.offset_left=offset.x
 control.offset_top=offset.y
 control.offset_right=offset.x+extent.x
 control.offset_bottom=offset.y+extent.y

func round_action(parent:Control,short_name:String,full_name:String,offset:Vector2,diameter:int,accent:Color,callback:Callable)->Button:
 var b=RoundAction.new()
 b.text=short_name
 b.tooltip_text=full_name
 b.focus_mode=Control.FOCUS_NONE
 b.size=Vector2(diameter,diameter)
 b.position=offset
 b.add_theme_font_size_override("font_size",18 if diameter>=80 else (15 if diameter>=70 else 14))
 b.add_theme_color_override("font_color",Color("#fff7e4"))
 b.add_theme_color_override("font_disabled_color",Color("#b8c2ca"))
 for state in ["normal","hover","pressed","disabled","focus"]:
  var bg=Color(0.055,0.105,0.16,0.93)
  if state=="hover" or state=="focus":bg=Color(0.13,0.23,0.31,0.98)
  if state=="pressed":bg=accent.darkened(0.55)
  if state=="disabled":bg=Color(0.07,0.10,0.14,0.88)
  var ring=style(bg,accent if state!="disabled" else Color("#536477"),diameter/2)
  ring.set_border_width_all(2)
  ring.content_margin_left=0
  ring.content_margin_right=0
  ring.content_margin_top=0
  ring.content_margin_bottom=0
  b.add_theme_stylebox_override(state,ring)
 b.pressed.connect(callback)
 parent.add_child(b)
 mobile_buttons.append(b)
 return b

func setup_ui():
 hud=CanvasLayer.new()
 add_child(hud)
 var root=Control.new()
 hud.add_child(root)
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var header=PanelContainer.new()
 header.position=Vector2(18,14)
 header.size=Vector2(420,112)
 header.mouse_filter=Control.MOUSE_FILTER_IGNORE
 header.add_theme_stylebox_override("panel",style(Color(0.052,0.092,0.14,0.88),Color("#b79760"),14))
 root.add_child(header)
 var v=VBoxContainer.new()
 header.add_child(v)
 top=label("",20)
 v.add_child(top)
 hpbar=ProgressBar.new()
 hpbar.custom_minimum_size=Vector2(0,19)
 hpbar.show_percentage=false
 hpbar.add_theme_stylebox_override("background",style(Color("#202c3e"),Color("#3f4b5b"),5))
 hpbar.add_theme_stylebox_override("fill",style(Color("#ce535d"),Color("#ff8c86"),5))
 v.add_child(hpbar)
 mpbar=ProgressBar.new()
 mpbar.custom_minimum_size=Vector2(0,12)
 mpbar.show_percentage=false
 mpbar.add_theme_stylebox_override("background",style(Color("#202c3e"),Color("#3f4b5b"),5))
 mpbar.add_theme_stylebox_override("fill",style(Color("#397fdc"),Color("#83c6ff"),5))
 v.add_child(mpbar)
 quest=label("",16,Color("#f2d5a2"))
 v.add_child(quest)
 menu_bar=HBoxContainer.new()
 root.add_child(menu_bar)
 anchor_rect(menu_bar,Vector2(1,0),Vector2(-492,16),Vector2(474,46))
 for a in [["World",show_world],["Gear",show_gear],["Skills",show_skills],["Base",show_base],["Menu",show_menu]]:
  var b=button(a[0],a[1])
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  menu_bar.add_child(b)
 message=label("",24,Color("#ffe3a1"))
 message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 message.mouse_filter=Control.MOUSE_FILTER_IGNORE
 message.add_theme_color_override("font_outline_color",Color("#14212c"))
 message.add_theme_constant_override("outline_size",7)
 root.add_child(message)
 anchor_rect(message,Vector2(0.5,0),Vector2(-280,146),Vector2(560,44))

 combat_ui=Control.new()
 combat_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(combat_ui)
 anchor_rect(combat_ui,Vector2(1,1),Vector2(-322,-267),Vector2(308,253))
 var accents=[Color("#d798ff"),Color("#79c5ff"),Color("#7de0b2"),Color("#f2af7e")]
 for i in range(4):
  var offsets=[Vector2(7,35),Vector2(78,6),Vector2(166,6),Vector2(237,35)]
  var b=round_action(combat_ui,["Skill","Chain","Heal","Ally"][i],["Skill utama","Chain lightning","Recover","Summon"][i],offsets[i],62,accents[i],func():cast(i))
  action_buttons.append(b)
 var atk=round_action(combat_ui,"Attack","Serang; tahan untuk terus menyerang",Vector2(101,76),104,Color("#f2bf73"),attack)
 attack_button=atk
 atk.button_down.connect(func():attack_held=true)
 atk.button_up.connect(func():attack_held=false)
 round_action(combat_ui,"Dodge","Menghindar",Vector2(224,104),78,Color("#7dc5fa"),dodge)
 round_action(combat_ui,"Interact","Berinteraksi",Vector2(6,104),78,Color("#96dcc1"),interact)
 round_action(combat_ui,"Potion","Pakai potion",Vector2(64,181),62,Color("#f793a7"),drink)
 round_action(combat_ui,"Return","Pulang memakai return scroll",Vector2(186,181),62,Color("#ccafd9"),teleport)

 stick=Control.new()
 stick.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stick.draw.connect(draw_stick)
 root.add_child(stick)
 anchor_rect(stick,Vector2(0,1),Vector2(20,-208),Vector2(188,188))
 map=Control.new()
 map.mouse_filter=Control.MOUSE_FILTER_IGNORE
 map.draw.connect(draw_map)
 root.add_child(map)
 anchor_rect(map,Vector2(1,0),Vector2(-167,82),Vector2(150,150))

 zoom_ui=Control.new()
 zoom_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(zoom_ui)
 anchor_rect(zoom_ui,Vector2(1,0),Vector2(-151,240),Vector2(136,45))
 round_action(zoom_ui,"−","Zoom out",Vector2(0,0),45,Color("#9bb7d2"),func():adjust_zoom(3.0))
 round_action(zoom_ui,"+","Zoom in",Vector2(83,0),45,Color("#9bb7d2"),func():adjust_zoom(-3.0))
 auto_status=label("",16,Color("#9aebbf"))
 auto_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 auto_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(auto_status)
 anchor_rect(auto_status,Vector2(1,0),Vector2(-168,288),Vector2(149,24))

 timer_text=label("WASD / panah  •  Spasi serang  •  1-4 skill  •  E interaksi",15,Color("#fff2db"))
 timer_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 timer_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
 timer_text.add_theme_color_override("font_outline_color",Color("#182331"))
 timer_text.add_theme_constant_override("outline_size",7)
 root.add_child(timer_text)
 anchor_rect(timer_text,Vector2(0.5,1),Vector2(-260,-33),Vector2(520,22))

 modal_veil=ColorRect.new()
 modal_veil.color=Color(0.02,0.04,0.075,0.57)
 modal_veil.mouse_filter=Control.MOUSE_FILTER_STOP
 root.add_child(modal_veil)
 modal_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 modal_veil.hide()
 panel=PanelContainer.new()
 panel.add_theme_stylebox_override("panel",style(Color(0.055,0.105,0.16,0.97),Color("#c5a365"),18))
 panel.hide()
 root.add_child(panel)
 anchor_rect(panel,Vector2(0.5,0.5),Vector2(-309,-254),Vector2(618,508))
 sync_gameplay_ui()

func sync_gameplay_ui():
 var active=started and not dialog_open
 for c in [menu_bar,combat_ui,stick,zoom_ui,timer_text,auto_status]:c.visible=active
 if active:auto_status.text="AUTO AKTIF" if auto_combat else ""

func draw_stick():
 var center=stick.size*0.5
 stick.draw_circle(center,81,Color(0.045,0.092,0.145,0.68))
 stick.draw_arc(center,81,0,TAU,64,Color("#d4b07e"),2,true)
 stick.draw_arc(center,43,0,TAU,48,Color(0.67,0.79,0.9,0.27),1,true)
 stick.draw_circle(center+joystick*55,26,Color("#587b94"))
 stick.draw_circle(center+joystick*55,10,Color("#ffe2a3"))

func reset_controls():
 touch_id=-1
 dragging=false
 actions_by_finger.clear()
 joystick=Vector2.ZERO
 attack_held=false
 if is_instance_valid(stick):stick.queue_redraw()

func _notification(what:int):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
  reset_controls()

func control_point(c:Control,p:Vector2)->Vector2:
 return c.get_global_transform_with_canvas().affine_inverse()*p

func point_in_circle(c:Control,p:Vector2)->bool:
 return c.is_visible_in_tree() and control_point(c,p).distance_to(c.size*0.5)<=minf(c.size.x,c.size.y)*0.5

func circle_at(p:Vector2)->Button:
 for b in mobile_buttons:
  if point_in_circle(b,p):return b
 return null

func apply_stick(p:Vector2):
 joystick=((control_point(stick,p)-stick.size*0.5)/55.0).limit_length()
 stick.queue_redraw()

func _input(event:InputEvent):
 if not started or dialog_open: return
 if event is InputEventScreenTouch:
  if event.pressed:
   if touch_id==-1 and point_in_circle(stick,event.position):
    touch_id=event.index
    apply_stick(event.position)
    get_viewport().set_input_as_handled()
    return
   var action_btn:=circle_at(event.position)
   if action_btn!=null:
    actions_by_finger[event.index]=action_btn
    if action_btn==attack_button and not action_btn.disabled:
     attack_held=true
     attack()
    get_viewport().set_input_as_handled()
  elif event.index==touch_id:
   touch_id=-1
   joystick=Vector2.ZERO
   stick.queue_redraw()
   get_viewport().set_input_as_handled()
  elif actions_by_finger.has(event.index):
   var b:Button=actions_by_finger[event.index]
   actions_by_finger.erase(event.index)
   if b==attack_button:attack_held=actions_by_finger.values().has(attack_button)
   elif not event.canceled and not b.disabled and point_in_circle(b,event.position):b.pressed.emit()
   get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag:
  if event.index==touch_id:
   apply_stick(event.position)
   get_viewport().set_input_as_handled()
  elif actions_by_finger.has(event.index):get_viewport().set_input_as_handled()
 elif event is InputEventMouse:
  if event.device==InputEvent.DEVICE_ID_EMULATION:
   if touch_id>=0 or circle_at(event.position)!=null or point_in_circle(stick,event.position):
    get_viewport().set_input_as_handled()
   return
  if event is InputEventMouseButton:
   if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    adjust_zoom(-2.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 2.0)
    get_viewport().set_input_as_handled()
   elif event.button_index==MOUSE_BUTTON_LEFT and (dragging or event.pressed and point_in_circle(stick,event.position)):
    dragging=event.pressed
    if dragging:apply_stick(event.position)
    else:joystick=Vector2.ZERO;stick.queue_redraw()
    get_viewport().set_input_as_handled()
  elif event is InputEventMouseMotion and dragging:
   apply_stick(event.position)
   get_viewport().set_input_as_handled()

func draw_map():
 map.draw_style_box(style(Color(0.065,0.105,0.15,0.88),Color("#b39862")),Rect2(Vector2.ZERO,map.size))
 var transform_pos=func(p:Vector3):return Vector2(75+p.x*1.1,75+p.z*1.1)
 for e in enemies:
  if is_instance_valid(e):map.draw_circle(transform_pos.call(e.position),4 if e.boss else 2,Color("#ee6e54"))
 for p in shrines:map.draw_circle(transform_pos.call(p),3,Color("#6decaa"))
 for p in merchants:map.draw_circle(transform_pos.call(p),3,Color("#ffcc6a"))
 if is_instance_valid(hero):map.draw_circle(transform_pos.call(hero.position),4,Color("#f7f5e8"))

func open_panel(title:String)->VBoxContainer:
 dialog_open=true
 reset_controls()
 modal_veil.show()
 sync_gameplay_ui()
 for c in panel.get_children():panel.remove_child(c);c.queue_free()
 var outer=VBoxContainer.new()
 outer.add_theme_constant_override("separation",12)
 panel.add_child(outer)
 var head=HBoxContainer.new()
 outer.add_child(head)
 var t=label(title,27,Color("#ffdb95"))
 t.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 head.add_child(t)
 if started:
  var dismiss:=button("Tutup ✕",close_panel)
  dismiss.custom_minimum_size=Vector2(105,44)
  head.add_child(dismiss)
 var scroll=ScrollContainer.new()
 scroll.custom_minimum_size=Vector2(0,0)
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 outer.add_child(scroll)
 var v=VBoxContainer.new()
 v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 v.add_theme_constant_override("separation",7)
 scroll.add_child(v)
 panel.show()
 return v

func close_panel():
 panel.hide()
 modal_veil.hide()
 dialog_open=false
 reset_controls()
 sync_gameplay_ui()

func show_classes():
 var v=open_panel("DRAGONFALL  •  Choose your hero")
 v.add_child(label("Echoes of Eternity — six paths, one ancient enemy.",17))
 for i in range(D.HEROES.size()):
  var h=D.HEROES[i]
  v.add_child(button(h[0]+"    |    "+h[2]+"    •    "+h[3],func():new_game(i)))

func new_game(i:int):
 hero_class=i
 items=[D.item([3,4,5,6,7,8][i]),D.item(0)]
 started=true
 close_panel()
 enter_zone(0)
 daily_reward()
 notify("Welcome to the Last Sanctuary")
 save_game()

func show_menu():
 if not started:return
 var v=open_panel("Jurnal Petualangan")
 v.add_child(label("Total defeated: %d     Level: %d     Login streak: %d"%[kills,lvl,login_streak]))
 v.add_child(label("Campaign seals: %d / 6 • Deepest: %d • Relics: %d"%[cleared.size(),deepest,relics]))
 v.add_child(button("Daily reward",func():daily_reward();close_panel()))
 v.add_child(button("Pengaturan",show_settings))
 v.add_child(button("Save game",func():save_game();close_panel();notify("Progress saved")))
 v.add_child(button("Return to sanctuary",func():close_panel();teleport()))
 v.add_child(label("Keyboard: WASD, Space, 1–4, Q potion, E interact, R return, Shift dodge.",15))
 v.add_child(label("Sentuh joystick kiri untuk bergerak; tombol bulat di kanan.",16))

func show_settings():
 if not started:return
 var v=open_panel("Pengaturan")
 v.add_child(button("Auto Combat: "+("AKTIF" if auto_combat else "MATI"),func():
  auto_combat=not auto_combat
  save_game()
  show_settings()
 ))
 var note=label("Auto mendekati dan menyerang musuh di sekitar saat bertualang. Gerakan manual mengambil alih. Auto tidak memakai potion atau return scroll.",17)
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 v.add_child(note)
 v.add_child(button("Grafik: "+["Rendah","Sedang","Tinggi"][graphics],func():graphics=(graphics+1)%3;env.environment.fog_enabled=graphics>0;save_game();show_settings()))
 var zoom_row=HBoxContainer.new()
 v.add_child(zoom_row)
 var zoom_text=label("Zoom: %d%%"%roundi(2700.0/camera_size))
 zoom_row.add_child(zoom_text)
 for step in [3.0,-3.0,0.0]:
  var b=button("−" if step>0 else ("+" if step<0 else "Reset"),func():
   if step==0.0:camera_size=27.0;cam.size=camera_size;save_game()
   else:adjust_zoom(step)
   zoom_text.text="Zoom: %d%%"%roundi(2700.0/camera_size)
  )
  b.custom_minimum_size=Vector2(49,43)
  zoom_row.add_child(b)
 v.add_child(button("Kembali ke jurnal",show_menu))

func adjust_zoom(delta:float):
 camera_size=clampf(camera_size+delta,15.0,43.0)
 cam.size=camera_size
 save_game()


func show_world():
 var v=open_panel("Atlas of broken realms")
 for i in range(D.ZONES.size()):
  var b=button(D.ZONES[i][0]+("  ✓" if i in cleared else "")+("  • locked" if i>unlocked else ""),func():close_panel();enter_zone(i))
  b.disabled=i>unlocked or (zone!=0 and i!=zone) or training
  v.add_child(b)
 if zone>0 and not training:
  if dungeon:
   var next_b=button("Descend • Floor %d"%(dungeon_floor+1),descend_floor)
   next_b.disabled=not dungeon_ready()
   v.add_child(next_b)
  else:v.add_child(button("Enter the buried dungeon",func():close_panel();start_depths()))

func show_gear():
 if not started:return
 var v=open_panel("Equipment   •   "+str(gold)+" gold")
 for i in range(items.size()):
  var it=items[i]
  var w=D.WEAPONS[int(it.id)]
  var b=button(("%s  |  %.0f DMG  |  %s"%[D.item_name(it),D.damage(it),item_element(it)])+("  ✓" if i==equip else ""),func():equip=i;attach_weapon();show_gear();save_game())
  b.disabled=int(w[4])!=-1 and int(w[4])!=hero_class
  b.add_theme_color_override("font_color",D.COLORS[int(it.rarity)])
  v.add_child(b)
 v.add_child(button("Upgrade equipped  •  %d gold"%upgrade_cost(),func():upgrade_item();show_gear()))
 v.add_child(button("Enchant equipped",show_enchant))
 v.add_child(button("Switch weapon",func():swap_weapon();show_gear()))
 v.add_child(label("Potions %d  |  Return scrolls %d"%[potions,scrolls]))

func upgrade_cost()->int:
 return 30+int(items[equip].plus)*30 if not items.is_empty() else 30
func upgrade_item():
 if not at_service():notify("Upgrade at a merchant or Sanctuary");return
 if int(items[equip].plus)>=15:notify("Maximum refinement");return
 if gold<upgrade_cost():notify("Not enough gold");return
 gold-=upgrade_cost()
 items[equip].plus+=1
 attach_weapon()
 save_game()
 notify("Weapon reforged!")
func swap_weapon():
 for step in range(1,items.size()+1):
  var i=(equip+step)%items.size()
  var allowed=int(D.WEAPONS[int(items[i].id)][4])
  if allowed==-1 or allowed==hero_class:equip=i;attach_weapon();return

func show_skills():
 var v=open_panel("Ascension • Level %d"%lvl)
 v.add_child(label("Attribute points: %d   |   Skill points: %d"%[points,skill_points]))
 var stat_names=["Strength","Dexterity","Intelligence","Vitality","Endurance","Luck"]
 for i in range(6):
  var b=button(stat_names[i]+"   "+str(stats[i])+"    +",func():points-=1;stats[i]+=1;refresh_hp();save_game();show_skills())
  b.disabled=points<=0
  v.add_child(b)
 for i in range(4):
  var b=button(["Class spell","Chain lightning","Recovery","Summon guardian"][i]+" Lv."+str(skills[i]+1)+"    +",func():skill_points-=1;skills[i]+=1;save_game();show_skills())
  b.disabled=skill_points<=0
  v.add_child(b)
 var passive_b=button(D.HEROES[hero_class][4]+" (passive)  Lv."+str(passive+1)+"    +",func():passive+=1;skill_points-=1;save_game();show_skills())
 passive_b.disabled=skill_points<=0
 v.add_child(passive_b)
 for i in range(4):
  var b=button(["Vampiric • life steal","Fortune • rare loot","Iron Skin • armor","Focus • critical"][i]+" Lv."+str(talents[i])+"  +",func():skill_points-=1;talents[i]+=1;save_game();show_skills())
  b.disabled=skill_points<=0 or talents[i]>=10
  v.add_child(b)

func at_service()->bool:
 if zone==0 and not training:return true
 for p in merchants:
  if hero.position.distance_to(p)<7:return true
 return false
func show_base():
 if not started:return
 if zone!=0 or training:notify("Return to Sanctuary first");return
 var v=open_panel("Last Sanctuary")
 v.add_child(button("Blacksmith & Weapon Merchant",show_shop))
 v.add_child(button("Vault / Stash",show_stash))
 v.add_child(button("Healing altar • Free recovery",func():heal(999);mana=100;close_panel()))
 v.add_child(button("Training Arena • Boss",func():close_panel();enter_zone(0,false,true,false)))
 v.add_child(button("Training Arena • AI Duel",func():close_panel();enter_zone(0,false,true,true)))
 v.add_child(button("Campaign / Missions",show_world))
 if has_return:v.add_child(button("Return portal to last expedition",resume_expedition))

func show_shop():
 if not at_service():return
 var v=open_panel("Merchant    •    "+str(gold)+" gold")
 v.add_child(button("Health potion  +1 • 12g",func():if gold>=12:gold-=12;potions+=1;save_game();show_shop()))
 v.add_child(button("Teleport scroll +1 • 20g",func():if gold>=20:gold-=20;scrolls+=1;save_game();show_shop()))
 for i in range(D.WEAPONS.size()):
  var w=D.WEAPONS[i]
  var b=button("%s  |  %s damage  |  %s g"%[w[0],w[1],w[6]],func():if gold>=int(D.WEAPONS[i][6]):gold-=int(D.WEAPONS[i][6]);items.append(D.item(i,1));save_game();show_shop())
  b.disabled=gold<int(w[6]) or (int(w[4])!=-1 and int(w[4])!=hero_class)
  v.add_child(b)
 v.add_child(button("Sell last unequipped item",func():sell_item();show_shop()))

func sell_item():
 for i in range(items.size()-1,-1,-1):
  if i!=equip:
   gold+=int(D.damage(items[i]))
   items.remove_at(i)
   if i<equip:equip-=1
   save_game()
   return

func show_stash():
 var v=open_panel("Vault   •   "+str(bank)+" stored gold")
 v.add_child(label("Carried: "+str(gold)+" gold"))
 v.add_child(button("Deposit all gold",func():bank+=gold;gold=0;save_game();show_stash()))
 v.add_child(button("Withdraw all gold",func():gold+=bank;bank=0;save_game();show_stash()))
 for i in range(items.size()):
  var b=button("Store  "+D.item_name(items[i]),func():
   stash.append(items[i])
   items.remove_at(i)
   if i<equip:equip-=1
   save_game()
   show_stash())
  b.disabled=i==equip
  v.add_child(b)
 for i in range(stash.size()):
  v.add_child(button("Withdraw  "+D.item_name(stash[i]),func():items.append(stash[i]);stash.remove_at(i);save_game();show_stash()))

func daily_reward():
 var today=Time.get_date_string_from_system()
 if last_day==today:
  if not session_claimed:
   session_claimed=true
   potions+=1
   notify("Welcome back • one health potion")
   save_game()
  else:notify("Daily gift already claimed")
  return
 session_claimed=true
 last_day=today
 login_streak+=1
 gold+=60+mini(login_streak,7)*10
 potions+=2
 scrolls+=1
 notify("Daily gift: gold, potions & return scroll")
 save_game()

func notify(s:String):
 message.text=s
 message_timer=4.0
func sfx(path:String):
 sound.stream=load("res://assets/"+path)
 sound.play()

func mat(c:Color,emission:float=0.0)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_color=c
 m.roughness=0.87
 if emission>0:
  m.emission_enabled=true
  m.emission=c
  m.emission_energy_multiplier=emission
 return m

func mesh_at(m:Mesh,p:Vector3,col:Color,emission:float=0.0,parent:Node3D=null)->MeshInstance3D:
 var n=MeshInstance3D.new()
 n.mesh=m
 n.material_override=mat(col,emission)
 (world if parent==null else parent).add_child(n)
 n.position=p
 return n

func box_at(p:Vector3,size:Vector3,col:Color,parent:Node3D=null)->MeshInstance3D:
 var b=BoxMesh.new()
 b.size=size
 return mesh_at(b,p,col,0,parent)

func cylinder_at(p:Vector3,r:float,h:float,col:Color,em:float=0.0)->MeshInstance3D:
 var c=CylinderMesh.new()
 c.top_radius=r
 c.bottom_radius=r
 c.height=h
 c.radial_segments=12
 return mesh_at(c,p,col,em)

func ground_height(x:float,z:float)->float:
 if dungeon:return 0.0
 return ground_profile.height(zone,training,x,z)

func place_model(path:String,p:Vector3,h:float)->Node3D:
 var a=Actor.new()
 world.add_child(a)
 a.position=p
 a.setup(path,h)
 a.bar.hide()
 return a

func terrain():
 world.add_child(ground_profile.build(zone,training,D.ZONES[zone][1]))

func enter_zone(i:int,is_dungeon:bool=false,is_training:bool=false,ai:bool=false):
 if not is_instance_valid(world):pass
 else:remove_child(world);world.queue_free()
 world=Node3D.new()
 add_child(world)
 zone=clampi(i,0,6)
 dungeon=is_dungeon
 training=is_training
 train_ai=ai
 enemies.clear();minions.clear();shrines.clear();merchants.clear();loot.clear();blockers.clear();traps.clear();chests.clear()
 zone_kills=0
 boss_spawned=false
 dungeon_boss_slain=false
 var accent:Color=D.ZONES[zone][2]
 env.environment.fog_light_color=accent.darkened(0.35)
 env.environment.background_color=accent.darkened(0.75)
 if dungeon:
  if dungeon_seed==0:dungeon_seed=rng.randi()
  build_depths(accent)
 else:terrain()
 var rand=RandomNumberGenerator.new()
 rand.seed=8822+zone*813 if not dungeon else rng.randi()
 if not dungeon:
  # Stone boundary, fragmented ruins and weathered paving.
  for n in range(26):
   var p=Vector3(rand.randf_range(-55,55),0,rand.randf_range(-55,55))
   if p.length()<12:continue
   p.y=ground_height(p.x,p.z)
   var rock_color=D.ZONES[zone][1].lightened(0.22)
   if n%3==0:
    for j in range(3):
     var pos=p+Vector3(j*1.5,0,0)
     pos.y=ground_height(pos.x,pos.z)
     var h=rand.randf_range(0.8,3.8)
     var stone=box_at(pos+Vector3(0,h/2,0),Vector3(1.35,h,1.25),rock_color)
     stone.rotation.y=rand.randf_range(-0.13,0.13)
     blockers.append([pos,0.9])
    var pillar=cylinder_at(p+Vector3(-1.3,2,0),0.55,4,rock_color.lightened(0.1))
    pillar.rotation.z=0.08
   elif not dungeon and zone in [0,1,4]:
    var tree=place_model("quaternius/Tree.gltf",p,rand.randf_range(3,5.5))
    tree.rotation.y=rand.randf_range(0,TAU)
    blockers.append([p,0.8])
   else:
    var stone=place_model("quaternius/Rock_1.gltf",p,rand.randf_range(0.8,2.4))
    stone.rotation.y=rand.randf_range(0,TAU)
    blockers.append([p,0.8])
  for n in range(35):
   var p=Vector3(rand.randf_range(-55,55),0,rand.randf_range(-55,55))
   if p.length()<8:continue
   p.y=ground_height(p.x,p.z)
   if dungeon or zone>=5:
    var shard=PrismMesh.new()
    shard.size=Vector3(0.4,rand.randf_range(0.5,2),0.4)
    mesh_at(shard,p+Vector3.UP*0.5,accent,0.65).rotation.y=rand.randf_range(0,TAU)
   elif zone in [0,1,4]:
    place_model("quaternius/Bush.gltf",p,0.65)
   else:box_at(p+Vector3.UP*0.1,Vector3(1.2,0.2,0.75),D.ZONES[zone][1].lightened(0.16))
  for n in range(9):
   var p=Vector3(0,ground_height(0,n*3-12)+0.03,n*3-12)
   box_at(p,Vector3(3.5,0.10,2.4),Color("#7b786b"))
  if dungeon:
   for z in [-34,-12,14,36]:
    var gap=rand.randi_range(-4,4)*3
    for x in range(-48,49,3):
     if abs(x-gap)<7:continue
     var p=Vector3(x,0,z)
     box_at(p+Vector3.UP*1.25,Vector3(2.85,2.5,1.05),D.ZONES[zone][1].lightened(0.15))
     blockers.append([p,1.25])
     if x%12==0:cylinder_at(p+Vector3.UP*1.65,0.62,3.3,Color("#697178"))
  elif zone in [1,4]:
   var water_color=Color("#2b7f8b") if zone==1 else Color("#617a43")
   for z in range(-54,55,4):
    var x=-27+sin(z*0.10)*3.5
    var p=Vector3(x,ground_height(x,z)+0.10,z)
    box_at(p,Vector3(3.5,0.07,4.3),water_color)
   for j in range(8):
    box_at(Vector3(-30+j*0.88,0.65,0),Vector3(0.8,0.2,3.6),Color("#866240"))
   for side in [-1,1]:
    box_at(Vector3(-27,1.1,side*1.65),Vector3(6.6,0.15,0.18),Color("#533d2d"))
  if zone==0 and not training:
   place_model("riverguard/lodge.glb",Vector3(-10,0,-8),6)
   place_model("riverguard/cottage.glb",Vector3(11,0,-8),5)
   place_model("riverguard/mill.glb",Vector3(-12,0,9),6)
   blockers.append([Vector3(-10,0,-8),3.8])
   blockers.append([Vector3(11,0,-8),3.3])
   add_merchant(Vector3(-5,0,-5))
   add_shrine(Vector3(5,0,3))
   add_gate(Vector3(0,0,-12),"ATLAS GATE",accent)
   add_gate(Vector3(-4,0,7),"VAULT / STASH",Color("#e4c578"))
   add_gate(Vector3(7,0,-5),"TRAINING",Color("#e4c578"))
   for j in range(4):
    place_model("riverguard/pillar.glb",Vector3(-7+j*4.6,0,-12),3.5)
  else:
   var count=10+zone*2+int(dungeon)*5
   if training:count=0
   for j in range(count):
    var angle=rand.randf_range(0,TAU)
    var rad=rand.randf_range(13,48)
    var p=Vector3(cos(angle)*rad,0,sin(angle)*rad)
    spawn_enemy(p,j%6==0,false,j)
   if training:
    spawn_enemy(Vector3(0,0,-12),true,true,0)
    boss_spawned=true
   else:
    spawn_enemy(Vector3(0,0,-42),true,true,0)
    boss_spawned=true
    add_shrine(Vector3(rand.randf_range(12,22),0,rand.randf_range(9,19)))
    add_shrine(Vector3(rand.randf_range(-33,-24),0,rand.randf_range(-22,-12)))
    var merchant_pos=Vector3(rand.randf_range(-18,-8),0,rand.randf_range(3,9))
    add_merchant(merchant_pos)
    add_gate(Vector3(0,0,8),"DUNGEON EXIT" if dungeon else "BURIED DUNGEON",accent)
 else:
  for j in range(9):
   if j==6 or j==2:continue
   var center=depths.pos(depths.rooms[j])
   spawn_enemy(center+Vector3(2,0,0),j%3==0,false,j)
   spawn_enemy(center+Vector3(-2,0,1),j%3==1,false,j+9)
  spawn_enemy(floor_goal,true,true,0)
  boss_spawned=true
  add_shrine(entry_pos+Vector3(2,0,2))
  add_merchant(entry_pos+Vector3(-2,0,2))
  add_gate(entry_pos+Vector3(0,0,4),"RETURN TO SANCTUARY",accent)
  add_gate(floor_exit,"DESCENT SEAL",accent)
 hero=Actor.new()
 world.add_child(hero)
 hero.setup(D.HEROES[hero_class][1],2.15)
 hero.title_text=D.HEROES[hero_class][0]
 hero.bar.hide()
 refresh_hp()
 hero.health=hero.max_health
 hero.position=entry_pos if dungeon else Vector3(0,ground_height(0,3),3)
 attach_weapon()
 mana=100
 home_heal=0
 update_camera(1.0)
 notify(D.ZONES[zone][0]+(" • Dungeon" if dungeon else (" • Arena" if training else "")))
 refresh_hud(0.0)
 if started:save_game()

func add_gate(p:Vector3,txt:String,col:Color):
 p.y=ground_height(p.x,p.z)
 cylinder_at(p+Vector3.UP*0.14,1.7,0.26,Color("#5d6270"))
 var tor=TorusMesh.new()
 tor.inner_radius=1.08
 tor.outer_radius=1.40
 var ring=mesh_at(tor,p+Vector3.UP*0.32,col,1.8)
 ring.rotation.x=PI/2
 var lab=Label3D.new()
 lab.text=txt
 lab.position=p+Vector3.UP*2.1
 lab.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 lab.pixel_size=0.014
 lab.font_size=32
 world.add_child(lab)

func add_shrine(p:Vector3):
 p.y=ground_height(p.x,p.z)
 shrines.append(p)
 add_gate(p,"HEALING ALTAR",Color("#71ffbf"))
 var crystal=SphereMesh.new()
 crystal.radius=0.5;crystal.height=1.0
 mesh_at(crystal,p+Vector3.UP*1.2,Color("#6bffc1"),2)
 var l=OmniLight3D.new()
 l.position=p+Vector3.UP*1.5
 l.light_color=Color("#6bffc1")
 l.omni_range=6
 l.light_energy=1.2
 world.add_child(l)

func add_merchant(p:Vector3):
 p.y=ground_height(p.x,p.z)
 merchants.append(p)
 var a=place_model("hooded.glb",p,2.1)
 a.bar.show()
 a.bar.text="MERCHANT"
 a.bar.modulate=Color("#ffce7c")

func refresh_hp():
 if is_instance_valid(hero):
  hero.max_health=100+lvl*8+int(stats[3])*14+passive*3
  hero.health=minf(hero.health+12,hero.max_health)

func attach_weapon():
 if not is_instance_valid(hero) or items.is_empty():return
 if is_instance_valid(hero.weapon):hero.weapon.queue_free()
 var w=D.WEAPONS[int(items[equip].id)]
 var holder=Node3D.new()
 hero.add_child(holder)
 hero.weapon=holder
 holder.position=Vector3(0.78,0.83,0.12)
 var elem=element_color(item_element(items[equip]))
 if "Bow" in w[0] or w[0]=="Crossbow":
  var bow=place_weapon_model("trail/forge_bow.glb" if int(items[equip].plus)>2 else "trail/wood_bow.glb",holder)
  if bow!=null:bow.scale=Vector3.ONE*0.95
 elif w[0]=="Axe":
  var a=place_weapon_model("trail/battle_axe.glb",holder)
  if a==null:box_at(Vector3(0,0.5,0),Vector3(0.65,0.3,0.2),elem,holder)
 elif w[0]=="Grimoire":
  box_at(Vector3(0,0.46,0),Vector3(0.58,0.74,0.18),elem,holder)
 else:
  var length=0.65 if "Dagger"==w[0] else (1.65 if "Spear" in w[0] or "Staff" in w[0] else 1.2)
  box_at(Vector3.ZERO,Vector3(0.13,0.34,0.13),Color("#825e40"),holder)
  box_at(Vector3(0,0.25,0),Vector3(0.52,0.10,0.15),Color("#d3aa65"),holder)
  var blade=box_at(Vector3(0,0.35+length*0.5,0),Vector3(0.19,length,0.10),elem,holder)
  if item_element(items[equip])!="Steel" or int(items[equip].plus)>2:blade.material_override=mat(elem,1.5)
 holder.rotation.z=-0.65
func place_weapon_model(path:String,parent:Node3D):
 var res=load("res://assets/"+path)
 if not res is PackedScene:return null
 var n=res.instantiate()
 parent.add_child(n)
 n.scale=Vector3.ONE*0.6
 return n

func element_color(e:String)->Color:
 return {"Steel":Color("#c5d4df"),"Fire":Color("#ff7149"),"Ice":Color("#8fe5ff"),"Storm":Color("#bc9cff"),"Holy":Color("#ffe3a1"),"Spirit":Color("#83ffce"),"Arcane":Color("#bb96ff"),"Venom":Color("#b5f477"),"Wind":Color("#85d9ba")}.get(e,Color.WHITE)

func spawn_enemy(p:Vector3,elite:bool,boss:bool,index:int):
 var a=Actor.new()
 world.add_child(a)
 a.position=Vector3(p.x,ground_height(p.x,p.z),p.z)
 a.elite=elite
 a.boss=boss
 var id=(zone*3+index)%D.MOBS.size()
 var path=D.MOBS[id]
 if index%3==2 and not boss:path="monsters56/m%02d.obj"%((zone*9+index)%56+1)
 if boss:
  path="crossover/fire-dragon.glb" if zone>=3 or training else ("trail/stone_golem.glb" if zone==1 else "bestiary/spider-queen.glb")
 if boss and dungeon:path="crossover/fire-dragon.glb" if dungeon_floor%4==0 else ("bestiary/spider-queen.glb" if dungeon_floor%2==0 else "trail/stone_golem.glb")
 if train_ai:path=D.HEROES[(hero_class+1)%6][1]
 a.setup(path,4.8 if boss and not train_ai else (2.35 if elite else 1.45))
 if boss and path.ends_with("fire-dragon.glb"):
  var tint:Color=D.ZONES[zone][2]
  for part in a.model.find_children("*","MeshInstance3D",true,false):
   if part.mesh==null:continue
   for j in range(part.mesh.get_surface_count()):
    var original=part.get_active_material(j)
    if original is StandardMaterial3D:
     var material=original.duplicate()
     material.albedo_color=original.albedo_color.lerp(tint,0.45)
     part.set_surface_override_material(j,material)

 a.title_text=("Arena Rival" if train_ai else ("Arena Guardian" if training else D.ZONES[zone][3])) if boss else ("Elite" if elite else "Wanderer")
 a.max_health=(300+zone*95 if boss else 45+zone*26)*(1.5 if elite and not boss else 1.0)*(1.28 if dungeon else 1.0)
 if boss and dungeon:
  a.title_text="Drakath • Eternal King" if dungeon_floor%12==0 else (["Ember Warden","Crystal Wyrm","Storm Wyrm"][(dungeon_floor/4-1)%3] if dungeon_floor%4==0 else "Depths Guardian %d"%dungeon_floor)
 if dungeon:a.max_health*=1.0+minf(dungeon_floor-1,30)*0.12
 a.health=a.max_health
 a.power=(24+zone*4 if boss else 7+zone*2)*(1.25 if elite and not boss else 1.0)
 a.speed=4.5 if boss else (4.1 if elite else 3.1)
 a.update_bar()
 enemies.append(a)

func can_move(p:Vector3)->bool:
 if absf(p.x)>59 or absf(p.z)>59:return false
 if dungeon:return depths.walk(p)
 for b in blockers:
  if Vector2(p.x-b[0].x,p.z-b[0].z).length()<float(b[1]):return false
 return true

func _physics_process(dt:float):
 if not started or dialog_open or not is_instance_valid(hero):return
 for i in range(cooldown.size()):cooldown[i]=maxf(0,cooldown[i]-dt)
 dodge_cd=maxf(0,dodge_cd-dt)
 mana=minf(100+stats[2]*4,mana+dt*(5+passive*0.4))
 var movement=joystick
 if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):movement.x-=1
 if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):movement.x+=1
 if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):movement.y-=1
 if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):movement.y+=1
 movement=movement.limit_length()
 # Match the joystick's vertical and horizontal axes to the camera.
 var dir=Vector3(movement.x,0,movement.y).rotated(Vector3.UP,PI/4)
 var auto_attack:=false
 if dir.length()<=0.1 and auto_combat and (zone>0 or training) and not items.is_empty():
  var e=nearest(hero.position,20.0)
  if e!=null:
   var separation:Vector3=e.position-hero.position
   if separation.length()<float(D.WEAPONS[int(items[equip].id)][2])-0.2:auto_attack=true
   elif separation.length()>0.1:
    separation.y=0
    dir=separation.normalized()
 var speed=7.4+stats[1]*0.11
 if dir.length()>0.1:
  hero.face(dir)
  var p=hero.position+dir*speed*dt
  if can_move(p):hero.position=p
  else:
   var px=hero.position+Vector3(dir.x,0,0)*speed*dt
   var pz=hero.position+Vector3(0,0,dir.z)*speed*dt
   if can_move(px):hero.position=px
   elif can_move(pz):hero.position=pz
  hero.position.y=ground_height(hero.position.x,hero.position.z)
 hero.step(dt,dir.length()>0.1)
 if attack_held or auto_attack or Input.is_physical_key_pressed(KEY_SPACE):attack()
 for e in enemies.duplicate():
  if not is_instance_valid(e):continue
  var dist=e.position.distance_to(hero.position)
  var moving=false
  if dist<(23 if e.boss else (16 if e.elite else 11)) and e.stun<=0:
   var target_pos=hero.position
   if dungeon and not depths.line_clear(e.position,hero.position):
    if e.nav_wait<=0.0:
     e.nav_target=depths.route(e.position,hero.position)
     e.nav_wait=0.32
    target_pos=e.nav_target
   var d=(target_pos-e.position);d.y=0;d=d.normalized()
   e.face(d)
   var phase_two=e.boss and e.health<e.max_health*0.5
   var range_attack=(6.0 if phase_two else 4.0) if e.boss else 1.9
   if dist>range_attack or (dungeon and not depths.line_clear(e.position,hero.position)):
    var p=e.position+d*e.speed*dt
    if can_move(p):e.position=p
    else:
     var side=d.rotated(Vector3.UP,PI/2)
     var alt=e.position+side*e.speed*dt
     if can_move(alt):e.position=alt
    e.position.y=ground_height(e.position.x,e.position.z)
    moving=true
   elif e.attack_cd<=0:
    e.attack_cd=(1.15 if phase_two else 1.7) if e.boss else 1.15
    e.motion("attack")
    effect_ring(e.position,6.5 if phase_two else (4.5 if e.boss else 1.6),D.ZONES[zone][2] if e.boss else Color("#ff755a"))
    if phase_two:burst(e.position+Vector3.UP*2,D.ZONES[zone][2],10)
    if dodge_cd<0.48:
     hero.health-=maxf(1,e.power*(1.35 if phase_two else 1.0)-stats[4]*1.2-passive*0.6-talents[2]*1.1)
     floating(hero.position+Vector3.UP*2.5,"-"+str(int(e.power)),Color("#ff786c"))
     if hero.health<=0:die();return
  e.nav_wait=maxf(0,e.nav_wait-dt)
  e.step(dt,moving)
 for m in minions.duplicate():
  if not is_instance_valid(m):continue
  var target=nearest(m.position,15)
  var p=hero.position+Vector3(2,0,2) if target==null else target.position
  var d=p-m.position;d.y=0
  if d.length()>1.7:
   if dungeon and not depths.line_clear(m.position,p):d=depths.route(m.position,p)-m.position
   var proposed=m.position+d.normalized()*6*dt
   if can_move(proposed):m.position=proposed
   m.position.y=ground_height(m.position.x,m.position.z)
   m.face(d);m.step(dt,true)
  else:
   m.step(dt,false)
   if target!=null and m.attack_cd<=0:
    m.attack_cd=0.7;m.motion("attack");hurt(target,12+skills[3]*5+passive*2,Color("#9cffc9"))
 for i in range(loot.size()-1,-1,-1):
  var li=loot[i]
  if hero.position.distance_to(li.node.position)<2.4:
   gold+=int(li.gold)
   if li.has("item"):items.append(li.item);notify("Loot: "+D.item_name(li.item))
   li.node.queue_free()
   loot.remove_at(i)
   sfx("loot.wav")
 for p in shrines:
  if hero.position.distance_to(p)<2.8 and home_heal<=0:
   heal(35);mana=minf(100+stats[2]*4,mana+40);home_heal=3.0;notify("Altar restores your strength")
 home_heal=maxf(0,home_heal-dt)
 if dungeon:depths_tick(dt)
 update_camera(dt)
 refresh_hud(dt)
 save_timer+=dt
 if save_timer>20:save_timer=0;save_game()

func update_camera(dt:float):
 var target=hero.position+Vector3(15,22,15)
 cam.position=cam.position.lerp(target,minf(1.0,dt*7))
 cam.look_at(hero.position+Vector3.UP*0.8,Vector3.UP)

func refresh_hud(dt:float):
 top.text="%s  •  LV %d  •  %d gold  •  %d XP"%[D.HEROES[hero_class][0],lvl,gold,xp]
 hpbar.max_value=hero.max_health;hpbar.value=hero.health
 mpbar.max_value=100+stats[2]*4;mpbar.value=mana
 quest.text=("Sanctuary  |  Market, stash & arena" if zone==0 and not training else "%s%s  |  Defeated: %d  |  %s"%[D.ZONES[zone][0]," / Depths %d"%dungeon_floor if dungeon else "",zone_kills,"Boss remains" if enemies.any(func(e):return is_instance_valid(e) and e.boss) else "Boss defeated"])
 for i in range(4):
  action_buttons[i].text=(["Skill","Chain","Heal","Ally"][i] if cooldown[i]<=0 else "%.1fs"%cooldown[i])
  action_buttons[i].disabled=cooldown[i]>0
 action_buttons[0].tooltip_text=D.HEROES[hero_class][3]
 message_timer-=dt
 if message_timer<=0:message.text=""
 map.queue_redraw()

func _unhandled_key_input(event:InputEvent):
 if not event is InputEventKey or not event.pressed or event.echo or not started:return
 if event.keycode==KEY_ESCAPE:
  if dialog_open:close_panel()
  else:show_menu()
  return
 if dialog_open:return
 match event.keycode:
  KEY_1:cast(0)
  KEY_2:cast(1)
  KEY_3:cast(2)
  KEY_4:cast(3)
  KEY_Q:drink()
  KEY_R:teleport()
  KEY_E:interact()
  KEY_SHIFT:dodge()
  KEY_TAB:show_gear()
  KEY_F:swap_weapon()
  KEY_M:show_world()
  KEY_EQUAL,KEY_KP_ADD:adjust_zoom(-3.0)
  KEY_MINUS,KEY_KP_SUBTRACT:adjust_zoom(3.0)

func nearest(p:Vector3,reach:float):
 var target=null
 var best=reach
 for e in enemies:
  if not is_instance_valid(e):continue
  var d=p.distance_to(e.position)
  if d<best and (not dungeon or depths.line_clear(p,e.position)):best=d;target=e
 return target

func attack():
 if not started or dialog_open or items.is_empty() or hero.attack_cd>0:return
 var item=items[equip];var w=D.WEAPONS[int(item.id)]
 var reach=float(w[2])
 var target=nearest(hero.position,reach)
 hero.attack_cd=maxf(0.18,float(w[3])-stats[1]*0.012)
 hero.motion("attack")
 var c=element_color(item_element(item))
 if target!=null:hero.face(target.position-hero.position)
 if reach>6:
  var end=target.position+Vector3.UP*0.8 if target!=null else hero.position+Vector3(sin(hero.rotation.y),0,cos(hero.rotation.y))*reach+Vector3.UP
  beam(hero.position+Vector3.UP*1.2,end,c)
 else:
  effect_ring(hero.position,reach*0.85,c)
 if is_instance_valid(hero.weapon):
  var tw=hero.weapon.create_tween()
  tw.tween_property(hero.weapon,"rotation:x",-1.6,0.10)
  tw.tween_property(hero.weapon,"rotation:x",0.0,0.18)
 sfx("attack.wav")
 var damage=D.damage(item)+stats[0]*2+passive*1.5
 if target!=null:
  var crit=rng.randf()<minf(0.75,0.10+stats[5]*0.015+talents[3]*0.025)
  hurt(target,damage*(1.8 if crit else 1.0),c)
  if talents[0]>0:hero.health=minf(hero.max_health,hero.health+damage*0.025*talents[0])
  if is_instance_valid(target) and target in enemies:
   match item_element(item):
    "Ice":target.stun=maxf(target.stun,0.7)
    "Fire":hurt(target,damage*0.25,c)
    "Venom":hurt(target,damage*0.16,c)
    "Storm":
     for nearby in enemies.duplicate():
      if nearby!=target and nearby.position.distance_to(target.position)<5:
       beam(target.position+Vector3.UP,nearby.position+Vector3.UP,c);hurt(nearby,damage*0.35,c);break
  if reach<6:
   for e in enemies.duplicate():
    if e!=target and e.position.distance_to(hero.position)<reach*0.8 and (not dungeon or depths.line_clear(hero.position,e.position)):hurt(e,damage*0.55,c)
 elif reach>6:notify("No target in range")

func cast(i:int):
 if not started or dialog_open or cooldown[i]>0:return
 var costs=[24,20,18,35]
 if mana<costs[i]:notify("Not enough mana");return
 mana-=costs[i];cooldown[i]=[5.0,4.0,8.0,16.0][i]
 sfx("spell.wav")
 var power=32+lvl*3+stats[2]*3+skills[i]*12
 if i==0:
  var c=element_color(["Steel","Wind","Arcane","Venom","Spirit","Holy"][hero_class])
  var radius=[6.5,11.0,8.0,5.5,7.0,7.5][hero_class]+skills[0]*0.35
  effect_ring(hero.position,radius,c)
  burst(hero.position+Vector3.UP,c,16)
  for e in enemies.duplicate():
   if e.position.distance_to(hero.position)<radius and (not dungeon or depths.line_clear(hero.position,e.position)):
    e.stun=1.3 if hero_class==0 else 0.55
    if hero_class==1:beam(hero.position+Vector3.UP,e.position+Vector3.UP,c)
    hurt(e,power*(1.4 if hero_class==3 else 1.0),c)
  if hero_class==5:heal(power*0.65)
  if hero_class==2:mana=minf(100+stats[2]*4,mana+8)
  if hero_class==4:cooldown[3]=maxf(0,cooldown[3]-6)
 elif i==1:
  var target=nearest(hero.position,15)
  var start=hero.position+Vector3.UP
  var hit:Array=[]
  for j in range(4+mini(3,int(skills[1]))):
   if target==null:break
   var end=target.position+Vector3.UP
   hit.append(target)
   beam(start,end,Color("#b39dff"));burst(end,Color("#c9b6ff"),5)
   hurt(target,power*0.8,Color("#d8c5ff"))
   start=end
   target=null
   var best=8.0
   for e in enemies:
    if e not in hit and e.position.distance_to(end)<best and (not dungeon or depths.line_clear(end,e.position)):best=e.position.distance_to(end);target=e
 elif i==2:
  heal(40+skills[2]*15+stats[2]*2)
  effect_ring(hero.position,4,Color("#78ffb4"))
  burst(hero.position+Vector3.UP,Color("#8effc0"),10)
 else:
  var count=mini(4,1+int(skills[3])/2+(1 if hero_class==4 else 0))
  while minions.size()>=4:
   var old=minions.pop_front()
   if is_instance_valid(old):old.queue_free()
  for j in range(count):
   if minions.size()>=4:break
   var m=Actor.new();world.add_child(m)
   m.position=hero.position+Vector3(j*1.7+1,0,2)
   m.setup("bestiary/ghost-skull.glb",1.25)
   m.bar.text="Guardian"
   m.bar.modulate=Color("#85ffc5")
   minions.append(m)
   var lifetime=m.create_tween()
   lifetime.tween_interval(30+skills[3]*5)
   lifetime.tween_callback(func():if is_instance_valid(m):minions.erase(m);m.queue_free())
  effect_ring(hero.position,4.5,Color("#90f8d6"))

func heal(amount:float):
 hero.health=minf(hero.max_health,hero.health+amount)
 floating(hero.position+Vector3.UP*2.7,"+"+str(int(amount)),Color("#8bffba"))
func drink():
 if not started or dialog_open:return
 if potions<=0:notify("No potions");return
 potions-=1;heal(hero.max_health*0.55);save_game()
func dodge():
 if not started or dialog_open or dodge_cd>0:return
 dodge_cd=1.1
 var d=Vector3(sin(hero.rotation.y),0,cos(hero.rotation.y))
 for j in range(8):
  var p=hero.position+d*0.62
  if can_move(p):hero.position=p
 hero.position.y=ground_height(hero.position.x,hero.position.z)
 effect_ring(hero.position,2.4,Color("#9edcff"))
func hurt(e:Node3D,damage:float,c:Color):
 if not is_instance_valid(e) or e not in enemies:return
 e.health-=damage
 floating(e.position+Vector3.UP*(3.5 if e.boss else 1.9),str(int(damage)),c)
 e.update_bar()
 if e.health>0:return
 var p=e.position
 var is_boss=e.boss
 var is_elite=e.elite
 enemies.erase(e)
 e.queue_free()
 burst(p+Vector3.UP,c,12 if is_boss else 5)
 if training:
  if is_boss:notify("Arena conquered! No campaign reward.");sfx("chime.wav")
  return
 kills+=1;zone_kills+=1
 xp+=int((70 if is_boss else (22 if is_elite else 10))*(1+zone*0.32))
 var reward=12+zone*5+(100 if is_boss else (25 if is_elite else 0))
 var orb=SphereMesh.new();orb.radius=0.24;orb.height=0.48
 var n=mesh_at(orb,p+Vector3.UP*0.45,Color("#ffd57e"),2)
 var drop={"node":n,"gold":reward}
 if is_boss or is_elite or rng.randf()<minf(0.85,0.30+stats[5]*0.025+talents[1]*0.04):
  var rarity=clampi((2+zone/2 if is_boss else (1 if is_elite else 0))+int(rng.randf()<0.2),0,6)
  var ids=[]
  for k in range(D.WEAPONS.size()):
   if D.WEAPONS[k][4] in [-1,hero_class]:ids.append(k)
  drop.item=D.item(ids[rng.randi_range(0,ids.size()-1)],rarity)
  n.material_override=mat(D.COLORS[rarity],2)
 loot.append(drop)
 if is_boss:
  if dungeon:
   dungeon_boss_slain=true;deepest=maxi(deepest,dungeon_floor);relics+=1;skill_points+=1
   gold+=60+dungeon_floor*20
   notify("Depths guardian slain • relic earned")
  elif zone not in cleared:
   cleared.append(zone)
   unlocked=mini(6,maxi(unlocked,zone+1))
   gold+=int(reward*0.5)
   notify("Realm seal secured! "+("Dragon King defeated!" if zone==6 else "New realm unlocked."))
  else:notify("Dungeon boss defeated!")
 while xp>=lvl*75:
  xp-=lvl*75;lvl+=1;points+=3;skill_points+=1;refresh_hp();hero.health=hero.max_health;mana=100
  effect_ring(hero.position,6,Color("#ffe899"));notify("LEVEL UP • "+str(lvl))
 save_game()

func effect_ring(p:Vector3,r:float,c:Color):
 var t=TorusMesh.new();t.inner_radius=0.77;t.outer_radius=0.85
 var n=mesh_at(t,p+Vector3.UP*0.25,c,2.0)
 n.scale=Vector3.ONE*0.35
 var tw=n.create_tween()
 tw.tween_property(n,"scale",Vector3(r,0.18,r),0.26)
 tw.tween_property(n,"scale",Vector3(r*1.16,0.04,r*1.16),0.14)
 tw.tween_callback(n.queue_free)
func beam(a:Vector3,b:Vector3,c:Color):
 var line=CylinderMesh.new();line.top_radius=0.075;line.bottom_radius=0.075
 line.height=maxf(0.1,a.distance_to(b))
 var node=mesh_at(line,(a+b)*0.5,c,3)
 var dir=(b-a).normalized()
 if dir.length_squared()>0.1:node.quaternion=Quaternion(Vector3.UP,dir)
 var tw=node.create_tween();tw.tween_interval(0.18);tw.tween_callback(node.queue_free)
func burst(p:Vector3,c:Color,count:int):
 for j in range(count if graphics>0 else count/2):
  var s=SphereMesh.new();s.radius=0.10;s.height=0.2;s.radial_segments=6;s.rings=3
  var n=mesh_at(s,p,c,2.2)
  var end=p+Vector3(rng.randf_range(-2,2),rng.randf_range(0.5,2.5),rng.randf_range(-2,2))
  var tw=n.create_tween();tw.tween_property(n,"position",end,0.35);tw.parallel().tween_property(n,"scale",Vector3.ONE*0.05,0.35);tw.tween_callback(n.queue_free)
func floating(p:Vector3,txt:String,c:Color):
 var l=Label3D.new();world.add_child(l);l.position=p;l.text=txt;l.modulate=c;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.font_size=52;l.pixel_size=0.011;l.outline_size=10
 var tw=l.create_tween();tw.tween_property(l,"position",p+Vector3.UP*1.3,0.55);tw.tween_callback(l.queue_free)

func teleport():
 if not started:return
 if zone==0 and not training:show_base();return
 if training:enter_zone(0);return
 if scrolls<=0:notify("Need a return scroll!");return
 scrolls-=1;return_zone=zone;return_dungeon=dungeon;return_pos=hero.position;has_return=true;return_floor=dungeon_floor;return_seed=dungeon_seed
 close_panel();enter_zone(0)
func resume_expedition():
 var r=return_pos
 var z=return_zone
 var d=return_dungeon
 has_return=false
 dungeon_floor=return_floor;dungeon_seed=return_seed
 close_panel();enter_zone(z,d)
 hero.position=r
func interact():
 if not started or dialog_open:return
 if zone==0 and not training:
  if hero.position.distance_to(Vector3(0,0,-12))<5:show_world()
  else:show_base()
  return
 if dungeon:
  if hero.position.distance_to(floor_exit)<5:descend_floor()
  elif hero.position.distance_to(entry_pos+Vector3(0,0,4))<2.5:teleport()
  elif at_service():show_shop()
  else:notify("Find the descent seal or return gate")
 elif at_service():show_shop()
 elif not training and hero.position.distance_to(Vector3(0,ground_height(0,8),8))<5:start_depths()
 else:notify("Approach a merchant, altar or dungeon gate")
func die():
 gold=int(gold*0.9)
 enter_zone(0)
 notify("Returned to Sanctuary • 10% carried gold lost")
 sfx("defeat.wav")
 save_game()

func save_game():
 if not started or "--smoke-test" in OS.get_cmdline_user_args():return
 var data={"class":hero_class,"items":items,"stash":stash,"gold":gold,"bank":bank,"equip":equip,"lvl":lvl,"xp":xp,"points":points,"skill_points":skill_points,"stats":stats,"skills":skills,"passive":passive,"potions":potions,"scrolls":scrolls,"unlocked":unlocked,"kills":kills,"cleared":cleared,"last_day":last_day,"login_streak":login_streak,"graphics":graphics,"camera_size":camera_size,"auto_combat":auto_combat,"talents":talents,"deepest":deepest,"relics":relics}
 var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
 if f==null:return
 f.store_string(JSON.stringify(data));f.close()
 DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))
func read_save()->bool:
 if "--smoke-test" in OS.get_cmdline_user_args():return false
 if not FileAccess.file_exists(SAVE):return false
 var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
 if not data is Dictionary or not data.has("items") or data.items.is_empty():return false
 hero_class=clampi(int(data.get("class",0)),0,5)
 items=data.items;stash=data.get("stash",[])
 equip=clampi(int(data.get("equip",0)),0,items.size()-1)
 gold=int(data.get("gold",120));bank=int(data.get("bank",0));lvl=int(data.get("lvl",1));xp=int(data.get("xp",0))
 points=int(data.get("points",0));skill_points=int(data.get("skill_points",0));stats=data.get("stats",[0,0,0,0,0,0]);skills=data.get("skills",[0,0,0,0]);passive=int(data.get("passive",0))
 potions=int(data.get("potions",4));scrolls=int(data.get("scrolls",3));unlocked=int(data.get("unlocked",1));kills=int(data.get("kills",0));cleared=data.get("cleared",[])
 last_day=str(data.get("last_day",""));login_streak=int(data.get("login_streak",0));graphics=int(data.get("graphics",1))
 camera_size=clampf(float(data.get("camera_size",27.0)),15.0,43.0);cam.size=camera_size
 auto_combat=bool(data.get("auto_combat",false))
 talents=data.get("talents",[0,0,0,0]);deepest=int(data.get("deepest",0));relics=int(data.get("relics",0))
 return true

func smoke_test():
 new_game(2)
 assert(items.size()==2)
 assert(zone==0 and hero.max_health>0)
 show_shop();close_panel()
 show_gear();close_panel()
 show_stash();close_panel()
 show_skills();close_panel()
 upgrade_item()
 assert(int(items[equip].plus)==1)
 enter_zone(1)
 assert(enemies.size()>10)
 var e=enemies[0]
 hero.position=e.position+Vector3(1,0,0)
 attack()
 assert(e.health<e.max_health or e not in enemies)
 cooldown[0]=0;cast(0)
 mana=100;cast(3)
 assert(minions.size()>0)
 var boss=enemies.filter(func(a):return a.boss)[0]
 hurt(boss,999999,Color.WHITE)
 assert(unlocked>=2)
 teleport()
 assert(zone==0)
 resume_expedition()
 assert(zone==1)
 enter_zone(3,true)
 assert(dungeon and enemies.size()>10 and depths.connected())
 assert(depths.walk(hero.position))
 var db=enemies.filter(func(a):return a.boss)[0]
 hurt(db,999999,Color.WHITE)
 for de in enemies.duplicate().slice(0,6):hurt(de,999999,Color.WHITE)
 assert(dungeon_ready())
 descend_floor()
 assert(dungeon_floor==2 and depths.connected())
 enter_zone(0,false,true,true)
 assert(training and enemies.size()==1)
 print("DRAGONFALL_SMOKE_OK")
 sound.stop()
 music.stop()
 sound.stream=null
 music.stream=null
 await get_tree().create_timer(0.25).timeout
 get_tree().quit()

func item_element(it:Dictionary)->String:
 return str(it.get("enchant",D.WEAPONS[int(it.id)][5]))
func show_enchant():
 var v=open_panel("Enchantment • "+str(relics)+" relics")
 v.add_child(label("50 gold + 1 relic per enchantment"))
 for element in ["Fire","Ice","Storm","Venom"]:
  var b=button(element,func():
   if not at_service() or gold<50 or relics<1:return
   gold-=50;relics-=1;items[equip].enchant=element
   attach_weapon();save_game();show_gear())
  b.disabled=not at_service() or gold<50 or relics<1
  v.add_child(b)
func start_depths():
 dungeon_floor=1;dungeon_seed=rng.randi()
 enter_zone(maxi(zone,1),true)
func dungeon_ready()->bool:
 return dungeon and dungeon_boss_slain and zone_kills>=7
func descend_floor():
 if not dungeon_ready():
  notify("Defeat the guardian and six enemies to open the seal");return
 dungeon_floor+=1;dungeon_seed=rng.randi();close_panel();enter_zone(zone,true)
func build_depths(accent:Color):
 depths.generate(dungeon_seed)
 entry_pos=depths.pos(depths.rooms[6])
 floor_goal=depths.pos(depths.rooms[2])
 floor_exit=floor_goal+Vector3(3,0,3)
 var multi=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D;multi.use_colors=true
 var slab=BoxMesh.new();slab.size=Vector3(Depths.CELL-0.025,0.2,Depths.CELL-0.025)
 multi.mesh=slab;multi.instance_count=depths.tiles.size()
 var n=MultiMeshInstance3D.new();n.multimesh=multi
 var m=mat(Color.WHITE);m.vertex_color_use_as_albedo=true;n.material_override=m
 world.add_child(n)
 var i=0
 for cell in depths.tiles:
  multi.set_instance_transform(i,Transform3D(Basis.IDENTITY,depths.pos(cell)-Vector3.UP*0.1))
  multi.set_instance_color(i,Color("#4b4d5d").lerp(accent,0.08+rng.randf()*0.15).darkened(rng.randf()*0.15));i+=1
 # Merged boundary wall strips, only room border is rendered.
 for direction in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
  for fixed in range(-31,32):
   var run=-999
   for k in range(-31,33):
    var cell=Vector2i(fixed,k) if direction.x!=0 else Vector2i(k,fixed)
    var boundary=k<32 and depths.tiles.has(cell) and not depths.tiles.has(cell+direction)
    if boundary and run==-999:run=k
    if not boundary and run!=-999:
     var length=float(k-run)*Depths.CELL
     var center=float(run+k-1)*0.5*Depths.CELL
     var p=Vector3(fixed*Depths.CELL+direction.x*Depths.CELL*0.5,0.95,center) if direction.x!=0 else Vector3(center,0.95,fixed*Depths.CELL+direction.y*Depths.CELL*0.5)
     var sz=Vector3(0.36,1.9,length) if direction.x!=0 else Vector3(length,1.9,0.36)
     box_at(p,sz,Color("#414151").lerp(accent,0.15))
     run=-999
 for j in range(9):
  var p=depths.pos(depths.rooms[j])
  for offset in [Vector3(-4,0,-4),Vector3(4,0,4)]:
   cylinder_at(p+offset+Vector3.UP*1.05,0.48,2.1,Color("#686875"))
   var prism=PrismMesh.new();prism.size=Vector3(0.6,1.1,0.6)
   mesh_at(prism,p+offset+Vector3.UP*2.5,accent,2)
  if j in [2,6]:continue
  var trap_pos=p+Vector3(-2,0,2)
  var tor=TorusMesh.new();tor.inner_radius=0.8;tor.outer_radius=1.05
  var mark=mesh_at(tor,trap_pos+Vector3.UP*0.05,Color("#f17a60"),1.6)
  traps.append({"pos":trap_pos,"node":mark,"clock":rng.randf_range(0,4)})
  if j%2==1:
   var chest=Node3D.new();world.add_child(chest);chest.position=p+Vector3(3,0,-2)
   box_at(Vector3.UP*0.34,Vector3(1.3,0.65,0.85),Color("#805532"),chest)
   box_at(Vector3.UP*0.76,Vector3(1.35,0.23,0.90),Color("#bda46d"),chest)
   box_at(Vector3(0,0.40,0.44),Vector3(0.22,0.24,0.1),accent,chest)
   chests.append(chest)
func depths_tick(dt:float):
 for t in traps:
  t.clock=fmod(t.clock+dt,4.5)
  t.node.visible=t.clock>2.6
  if t.clock>=3.8 and t.clock-dt<3.8:
   effect_ring(t.pos,2.3,Color("#ff6d55"))
   if hero.position.distance_to(t.pos)<2.15:
    hero.health-=maxf(1,12+dungeon_floor*2-talents[2])
    if hero.health<=0:die();return
 for chest in chests.duplicate():
  if hero.position.distance_to(chest.position)<2.25:
   gold+=25+dungeon_floor*8
   if rng.randf()<0.25:relics+=1
   var valid:Array=[]
   for i in range(D.WEAPONS.size()):
    if D.WEAPONS[i][4] in [-1,hero_class]:valid.append(i)
   items.append(D.item(valid[rng.randi_range(0,valid.size()-1)],mini(5,1+dungeon_floor/4)))
   notify("Ancient chest • gear and gold")
   chest.queue_free();chests.erase(chest);save_game()
