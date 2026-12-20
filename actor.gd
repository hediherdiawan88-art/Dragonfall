extends Node3D
var model:Node3D
var anim:AnimationPlayer
var health:float=100
var max_health:float=100
var power:float=10
var speed:float=4
var elite:bool=false
var boss:bool=false
var title_text:String=""
var attack_cd:float=0
var stun:float=0
var bar:Label3D
var base_scale:Vector3
var clock:float=0
var nav_wait:float=0
var nav_target:Vector3
var weapon:Node3D
var current_motion:String=""
func setup(path:String,height:float) -> void:
 var res=load("res://assets/"+path)
 if res is PackedScene:
  model=res.instantiate()
 elif res is Mesh:
  var mi=MeshInstance3D.new()
  mi.mesh=res
  if path.begins_with("monsters56"):
   var m=StandardMaterial3D.new()
   m.albedo_texture=load("res://assets/"+path.replace(".obj",".png"))
   m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
   mi.material_override=m
  model=mi
 else:
  model=MeshInstance3D.new()
  model.mesh=CapsuleMesh.new()
 add_child(model)
 var bounds=AABB()
 var found=false
 for part in model.find_children("*","MeshInstance3D",true,false)+([model] if model is MeshInstance3D else []):
  if part.mesh:
   var a=global_transform.affine_inverse()*part.global_transform*part.get_aabb()
   bounds=a if not found else bounds.merge(a)
   found=true
 if found and bounds.size.y>0.001:
  var s=height/bounds.size.y
  model.scale*=s
  model.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*s
 base_scale=model.scale
 var aplayers=model.find_children("*","AnimationPlayer",true,false)
 if not aplayers.is_empty(): anim=aplayers[0]
 bar=Label3D.new()
 bar.position=Vector3(0,height+0.4,0)
 bar.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 bar.font_size=35
 bar.pixel_size=0.012
 bar.outline_size=9
 add_child(bar)
 motion("idle")
func motion(type:String) -> void:
 if current_motion==type: return
 current_motion=type
 if not is_instance_valid(anim):return
 var keys={"idle":["idle","standing"],"run":["run","walk","fly","bounce"],"attack":["attack","punch","bite","shoot","slam","headbutt","charge","chop"]}
 for k in keys.get(type,[]):
  for a in anim.get_animation_list():
   if k in String(a).to_lower():
    var clip=anim.get_animation(a)
    clip.loop_mode=Animation.LOOP_LINEAR if type!="attack" else Animation.LOOP_NONE
    anim.play(a,0.12)
    return
func face(dir:Vector3) -> void:
 if dir.length_squared()>0.001: rotation.y=atan2(dir.x,dir.z)
func step(dt:float,moving:bool) -> void:
 clock+=dt
 attack_cd=maxf(0,attack_cd-dt)
 stun=maxf(0,stun-dt)
 if not is_instance_valid(anim):
  model.scale=base_scale*(1+sin(clock*9)*0.035)
  model.rotation.z=sin(clock*9)*0.065 if moving else 0
 if attack_cd<0.22:motion("run" if moving else "idle")
func update_bar() -> void:
 if not is_instance_valid(bar):return
 bar.text=title_text+"\n"+str(int(ceil(health)))+"/"+str(int(max_health))
 bar.modulate=Color("#ffb36d") if boss else (Color("#ffe78a") if elite else Color("#e3e7ef"))
