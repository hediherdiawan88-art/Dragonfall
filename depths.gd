extends RefCounted
# Connected chamber / corridor concept adapted from Hedi's Realms of Ash.
const CELL=1.65
var tiles={}
var rooms:Array[Vector2i]=[]
var nav=AStarGrid2D.new()
var rng=RandomNumberGenerator.new()
func carve(c:Vector2i,w:int,h:int):
 for x in range(c.x-w,c.x+w+1):
  for y in range(c.y-h,c.y+h+1):tiles[Vector2i(x,y)]=true
func corridor(a:Vector2i,b:Vector2i):
 var corner=Vector2i(a.x,b.y) if rng.randf()<0.5 else Vector2i(b.x,a.y)
 for pair in [[a,corner],[corner,b]]:
  for x in range(mini(pair[0].x,pair[1].x)-2,maxi(pair[0].x,pair[1].x)+3):
   for y in range(mini(pair[0].y,pair[1].y)-2,maxi(pair[0].y,pair[1].y)+3):tiles[Vector2i(x,y)]=true
func generate(seed_value:int):
 rng.seed=seed_value
 tiles.clear();rooms.clear()
 for y in range(3):
  for x in range(3):
   var p=Vector2i(-20+x*20,-20+y*20)+Vector2i(rng.randi_range(-2,2),rng.randi_range(-2,2))
   rooms.append(p);carve(p,rng.randi_range(5,7),rng.randi_range(5,7))
 var reached:Array[int]=[6]
 while reached.size()<9:
  var edges=[]
  for a in reached:
   for b in range(9):
    if b not in reached and absi(a/3-b/3)+absi(a%3-b%3)==1:edges.append([a,b])
  var edge=edges[rng.randi_range(0,edges.size()-1)]
  corridor(rooms[edge[0]],rooms[edge[1]]);reached.append(edge[1])
 for n in range(3):
  var a=rng.randi_range(0,7)
  if a%3!=2:corridor(rooms[a],rooms[a+1])
 nav.region=Rect2i(-32,-32,65,65)
 nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 nav.update()
 for x in range(-32,33):
  for y in range(-32,33):nav.set_point_solid(Vector2i(x,y),not tiles.has(Vector2i(x,y)))
func cell(p:Vector3)->Vector2i:return Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))
func pos(c:Vector2i)->Vector3:return Vector3(c.x*CELL,0,c.y*CELL)
func walk(p:Vector3)->bool:return tiles.has(cell(p))
func route(a:Vector3,b:Vector3)->Vector3:
 var ca=cell(a);var cb=cell(b)
 if not tiles.has(ca) or not tiles.has(cb):return a
 var path=nav.get_id_path(ca,cb)
 return pos(path[1]) if path.size()>1 else b
func line_clear(a:Vector3,b:Vector3)->bool:
 var steps=maxi(1,ceili(a.distance_to(b)*2))
 for n in range(steps+1):
  if not walk(a.lerp(b,float(n)/steps)):return false
 return true
func connected()->bool:
 for c in rooms:
  if nav.get_id_path(rooms[6],c).is_empty():return false
 return true
