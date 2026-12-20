extends RefCounted
const SIZE := 65
const EDGE := 64.0
const STEP := 2.0
var cached_zone := -1
var cached_training := false
var heights := PackedFloat32Array()
var broad := FastNoiseLite.new()
var fine := FastNoiseLite.new()

func x_trail(z: float) -> float:
 return 2.9 * sin(z * 0.095)

func z_trail(x: float) -> float:
 return 2.4 * sin(x * 0.082 - 0.4)

func prepare(zone: int, training: bool) -> void:
 if cached_zone == zone and cached_training == training:
  return
 cached_zone = zone
 cached_training = training
 broad.seed = 11071 + zone * 137
 broad.frequency = 0.021
 broad.fractal_octaves = 3
 fine.seed = 17137 + zone * 311
 fine.frequency = 0.068
 fine.fractal_octaves = 2
 heights.resize(SIZE * SIZE)
 for j in range(SIZE):
  var z := j * STEP - EDGE
  for i in range(SIZE):
   var x := i * STEP - EDGE
   var value := 0.0
   if zone != 0 and not training:
    var hill: float = broad.get_noise_2d(x, z) * 4.4
    var rolling: float = 0.72 * sin(x * 0.085 + float(zone)) * sin(z * 0.101)
    var grain: float = fine.get_noise_2d(x, z) * 0.65
    var trail := minf(absf(x - x_trail(z)), absf(z - z_trail(x)))
    var trail_relief := lerpf(0.29, 1.0, smoothstep(1.4, 6.0, trail))
    var entry_relief := smoothstep(4.0, 15.0, Vector2(x, z - 5.0).length())
    value = (hill + rolling + grain) * trail_relief * entry_relief
    if zone in [1, 4]:
     value *= smoothstep(4.0, 10.0, Vector2(x + 27.0, z).length())
   heights[j * SIZE + i] = value

func at(i: int, j: int) -> float:
 return heights[clampi(j, 0, SIZE - 1) * SIZE + clampi(i, 0, SIZE - 1)]

func height(zone: int, training: bool, x: float, z: float) -> float:
 if zone == 0 or training:
  return 0.0
 prepare(zone, training)
 var u := clampf((x + EDGE) / STEP, 0.0, float(SIZE - 1))
 var v := clampf((z + EDGE) / STEP, 0.0, float(SIZE - 1))
 var i := mini(floori(u), SIZE - 2)
 var j := mini(floori(v), SIZE - 2)
 var fx := u - float(i)
 var fz := v - float(j)
 var a := at(i, j)
 var c := at(i + 1, j + 1)
 if fx >= fz:
  var b := at(i + 1, j)
  return a + (b - a) * fx + (c - b) * fz
 var d := at(i, j + 1)
 return a + (c - d) * fx + (d - a) * fz

func build(zone: int, training: bool, base: Color) -> MeshInstance3D:
 prepare(zone, training)
 var vertices := PackedVector3Array()
 var normals := PackedVector3Array()
 var colors := PackedColorArray()
 var indices := PackedInt32Array()
 vertices.resize(SIZE * SIZE)
 normals.resize(SIZE * SIZE)
 colors.resize(SIZE * SIZE)
 indices.resize((SIZE - 1) * (SIZE - 1) * 6)
 var warm := base.lerp(Color("#907b58"), 0.43)
 if zone == 3:
  warm = base.lerp(Color("#af9e91"), 0.22)
 var ix := 0
 for j in range(SIZE):
  var z := j * STEP - EDGE
  for i in range(SIZE):
   var x := i * STEP - EDGE
   var id := j * SIZE + i
   var y := at(i, j)
   vertices[id] = Vector3(x, y, z)
   var normal := Vector3(at(i - 1, j) - at(i + 1, j), 2.0 * STEP, at(i, j - 1) - at(i, j + 1)).normalized()
   normals[id] = normal
   var band: float = broad.get_noise_2d(x + 24.0, z - 43.0)
   var speckle: float = fine.get_noise_2d(x, z)
   var tint := clampf(band * 0.23 + speckle * 0.07 + y * 0.022, -0.31, 0.3)
   var ground := base.darkened(maxf(0.0, -tint)).lightened(maxf(0.0, tint))
   var trail := minf(absf(x - x_trail(z)), absf(z - z_trail(x)))
   var trail_mix := (1.0 - smoothstep(0.8, 3.8, trail)) * 0.52
   if zone == 0 or training:
    trail_mix *= 0.63
   var rock_mix := clampf((1.0 - normal.y) * 3.8, 0.0, 0.36)
   colors[id] = ground.lerp(warm, trail_mix).lerp(base.lerp(Color("#857d71"), 0.45), rock_mix)
   if i < SIZE - 1 and j < SIZE - 1:
    indices[ix] = id
    indices[ix + 1] = id + 1
    indices[ix + 2] = id + SIZE + 1
    indices[ix + 3] = id
    indices[ix + 4] = id + SIZE + 1
    indices[ix + 5] = id + SIZE
    ix += 6
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_COLOR] = colors
 arrays[Mesh.ARRAY_INDEX] = indices
 var surface := ArrayMesh.new()
 surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = 1.0
 var node := MeshInstance3D.new()
 node.name = "OpenWorldHeightfield"
 node.mesh = surface
 node.material_override = material
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return node

