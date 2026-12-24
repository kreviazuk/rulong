extends RefCounted

func build(s):
 var q = int(clampf(float(s.quality), 0.0, 2.0))
 var rng = RandomNumberGenerator.new()
 rng.seed = 428633
 _place_models(s)
 _place_lights(s)
 _build_static_structures(s, q, rng)
 _build_fruit_trees(s, q, rng)
 _build_flowers(s, q, rng)

func _place_models(s):
 s.model("fountain", Vector3(86.0, 0.15, -33.0), 0.0, 1.0, 0)
 s.obstacles.append([Vector2(86.0, -33.0), 2.28 * 2.28])
 s.model("tree_a", Vector3(74.6, 0.15, -42.0), 0.45, 1.02, 3)
 s.model("tree_a", Vector3(97.4, 0.15, -41.8), 1.85, 0.98, 3)
 s.model("tree_a", Vector3(97.2, 0.15, -24.2), -1.10, 1.00, 3)
 s.model("bench", Vector3(82.1, 0.15, -36.9), atan2(3.9, 3.9), 1.0, 0)
 s.model("bench", Vector3(89.9, 0.15, -29.1), atan2(-3.9, -3.9), 1.0, 0)
 s.model("bench", Vector3(94.2, 0.15, -36.3), 0.0, 1.0, 0)
 s.model("bench", Vector3(77.8, 0.15, -29.7), PI, 1.0, 0)
 var lamps = [
  [89.1, -36.1, -0.78],
  [82.9, -29.9, 2.35],
  [83.0, -41.6, 1.57],
  [96.8, -29.9, 3.14]
 ]
 for i in range(lamps.size()):
  var lp = lamps[i]
  s.model("lamp", Vector3(lp[0], 0.15, lp[1]), lp[2], 1.0, 0)
  s.obstacles.append([Vector2(lp[0], lp[1]), 0.38 * 0.38])
 var planters = [
  [81.0, -22.2, 0.0, 0.92],
  [91.0, -22.2, 0.0, 0.92]
 ]
 for i in range(planters.size()):
  var pl = planters[i]
  s.model("planter", Vector3(pl[0], 0.37, pl[1]), pl[2], pl[3], 3)
  s.obstacles.append([Vector2(pl[0], pl[1]), 0.86 * 0.86])
 var bushes = [
  [72.6, -43.5, 0.80, 0.90],
  [99.2, -37.2, 1.25, 0.90],
  [72.6, -24.0, 0.50, 0.94],
  [94.6, -22.5, -0.65, 0.90]
 ]
 for i in range(bushes.size()):
  var b = bushes[i]
  s.model("coastal_bush", Vector3(b[0], 0.15, b[1]), b[2], b[3], 3)
  var br = 0.88 * b[3]
  s.obstacles.append([Vector2(b[0], b[1]), br * br])
 s.model("hedge", Vector3(72.1, 0.15, -37.8), PI * 0.5, 1.0, 3)
 s.obstacles.append([Vector2(72.1, -38.55), 0.68 * 0.68])
 s.obstacles.append([Vector2(72.1, -37.05), 0.68 * 0.68])
 s.model("hedge", Vector3(76.4, 0.15, -22.2), 0.0, 1.0, 3)
 s.obstacles.append([Vector2(75.65, -22.2), 0.68 * 0.68])
 s.obstacles.append([Vector2(77.15, -22.2), 0.68 * 0.68])
 s.model("verge", Vector3(93.8, 0.15, -43.5), PI * 0.5, 1.0, 3)
 s.obstacles.append([Vector2(92.85, -43.5), 0.88 * 0.88])
 s.obstacles.append([Vector2(94.75, -43.5), 0.88 * 0.88])

func _place_lights(s):
 s.bulb(Vector3(86.0, 3.72, -23.0), "ffb869", 5.0, 4.2)
 s.bulb(Vector3(89.1, 3.00, -36.1), "ffb869", 5.0, 4.0)
 s.bulb(Vector3(82.9, 3.00, -29.9), "ffb869", 5.0, 4.0)
 s.bulb(Vector3(83.0, 3.00, -41.6), "ffb869", 5.0, 4.0)

func _build_static_structures(s, q, rng):
 var keys = ["wood", "cream", "terra", "green_dark", "foliage", "rose_pink", "rose_blush", "rose_peach", "glow"]
 var mats = {
  "wood": s.pigment("734f3a", 0.0),
  "cream": s.pigment("f2e6d3", 0.0),
  "terra": s.pigment("c76b4c", 0.0),
  "green_dark": s.pigment("3b7251", 0.0),
  "foliage": s.pigment("4f8948", 0.0),
  "rose_pink": s.pigment("e86a7c", 0.0),
  "rose_blush": s.pigment("fad4d8", 0.0),
  "rose_peach": s.pigment("f3a26d", 0.0),
  "glow": s.pigment("ffd17a", 1.6)
 }
 var sts = {}
 for i in range(keys.size()):
  var st = SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  sts[keys[i]] = st
 _geom_rose_arch(s, sts, q, rng)
 _geom_notice_board(s, sts)
 _geom_birdhouse(s, sts)
 _geom_bed_curbs(sts, q)
 var mesh = ArrayMesh.new()
 for i in range(keys.size()):
  var k = keys[i]
  var st = sts[k]
  st.set_material(mats[k])
  st.commit(mesh)
 var node = MeshInstance3D.new()
 node.mesh = mesh
 node.visibility_range_end = 85.0 + float(q) * 28.0
 s.add_child(node)

func _geom_rose_arch(s, sts, q, rng):
 var cx = 86.0
 var cz = -23.0
 var half_w = 2.75
 var post_y0 = 0.68
 var post_y1 = 2.52
 var arch_ry = 1.98
 var dz_half = 0.34
 var seg_s = 6 if q == 0 else 8
 var sides = [-1.0, 1.0]
 for si in range(2):
  var sd = sides[si]
  var px = cx + sd * half_w
  s.obstacles.append([Vector2(px, cz), 0.58 * 0.58])
  _add_box(sts["cream"], Vector3(px, 0.19, cz), Vector3(0.92, 0.08, 1.12), 0.0)
  _add_box(sts["cream"], Vector3(px, 0.42, cz), Vector3(0.84, 0.50, 1.04), 0.0)
  _add_box(sts["terra"], Vector3(px, 0.67, cz), Vector3(0.94, 0.10, 1.14), 0.0)
  _add_box(sts["wood"], Vector3(px, 0.68, cz), Vector3(0.76, 0.06, 0.96), 0.0)
  var z_pair = [cz - dz_half, cz + dz_half]
  for zi in range(2):
   var pz = z_pair[zi]
   _add_tube(sts["cream"], Vector3(px, post_y0, pz), Vector3(px, post_y1, pz), 0.068, 0.064, seg_s, true, false, 0.15)
   var ix = px - sd * 0.27
   _add_tube(sts["cream"], Vector3(ix, post_y0, pz), Vector3(ix, post_y1, pz), 0.042, 0.040, seg_s, true, false, 0.15)
  for ri in range(5):
   var ry = 1.02 + float(ri) * 0.37
   _add_tube(sts["cream"], Vector3(px, ry, cz - dz_half), Vector3(px, ry, cz + dz_half), 0.032, 0.032, 6, true, true, 0.15)
   var ix2 = px - sd * 0.27
   _add_tube(sts["cream"], Vector3(px, ry, cz - dz_half), Vector3(ix2, ry, cz - dz_half), 0.026, 0.026, 5, true, true, 0.15)
   _add_tube(sts["cream"], Vector3(px, ry, cz + dz_half), Vector3(ix2, ry, cz + dz_half), 0.026, 0.026, 5, true, true, 0.15)
 var arch_segs = 12 if q == 0 else 16
 var inner_rx = half_w - 0.27
 var inner_ry = arch_ry - 0.26
 var z_list = [cz - dz_half, cz + dz_half]
 for i in range(arch_segs):
  var a0 = PI * float(i) / float(arch_segs)
  var a1 = PI * float(i + 1) / float(arch_segs)
  var ox0 = cx + cos(a0) * half_w
  var oy0 = post_y1 + sin(a0) * arch_ry
  var ox1 = cx + cos(a1) * half_w
  var oy1 = post_y1 + sin(a1) * arch_ry
  var ix0 = cx + cos(a0) * inner_rx
  var iy0 = post_y1 + sin(a0) * inner_ry
  var ix1 = cx + cos(a1) * inner_rx
  var iy1 = post_y1 + sin(a1) * inner_ry
  for zi in range(2):
   var pz = z_list[zi]
   _add_tube(sts["cream"], Vector3(ox0, oy0, pz), Vector3(ox1, oy1, pz), 0.062, 0.062, 6, false, false, 0.15)
   _add_tube(sts["cream"], Vector3(ix0, iy0, pz), Vector3(ix1, iy1, pz), 0.038, 0.038, 5, false, false, 0.15)
   if i > 0 and i % 2 == 0:
    _add_tube(sts["cream"], Vector3(ox0, oy0, pz), Vector3(ix0, iy0, pz), 0.026, 0.026, 5, true, true, 0.15)
  if i > 0:
   _add_tube(sts["cream"], Vector3(ox0, oy0, cz - dz_half - 0.04), Vector3(ox0, oy0, cz + dz_half + 0.04), 0.032, 0.032, 6, true, true, 0.15)
 var rose_keys = ["rose_pink", "rose_blush", "rose_peach"]
 var puff_u = 6 if q == 0 else 8
 var puff_v = 4 if q == 0 else 6
 var pillar_steps = 6 if q == 0 else 8
 for si in range(2):
  var sd = sides[si]
  var px = cx + sd * half_w
  for bi in range(4):
   var ba = TAU * float(bi) / 4.0 + 0.4
   var bp = Vector3(px + cos(ba) * 0.28, 0.78 + rng.randf_range(0.0, 0.08), cz + sin(ba) * 0.34)
   _add_ellipsoid(sts["foliage"], bp, Vector3(0.24, 0.17, 0.24), puff_u, puff_v, 0.15)
   var rk0 = rose_keys[(si + bi) % 3]
   _add_ellipsoid(sts[rk0], bp + Vector3(cos(ba) * 0.12, 0.10, sin(ba) * 0.12), Vector3(0.09, 0.075, 0.09), 6, 4, 0.15)
  for pi in range(pillar_steps):
   var t = float(pi) / float(pillar_steps - 1)
   var py = 0.92 + t * 1.62
   var z_off = (0.34 if pi % 2 == 0 else -0.34) + rng.randf_range(-0.08, 0.08)
   var x_off = sd * rng.randf_range(-0.14, 0.18)
   var r_xy = rng.randf_range(0.22, 0.31)
   var fpos = Vector3(px + x_off, py, cz + z_off)
   var fk = "green_dark" if pi % 3 == 0 else "foliage"
   _add_ellipsoid(sts[fk], fpos, Vector3(r_xy, r_xy * 0.85, r_xy * 0.95), puff_u, puff_v, 0.15)
   var bloom_n = 1 if q == 0 else 2
   for ri in range(bloom_n):
    var out_z = (1.0 if z_off >= 0.0 else -1.0) * rng.randf_range(0.14, 0.24)
    var rpos = fpos + Vector3(sd * rng.randf_range(-0.08, 0.18), rng.randf_range(-0.10, 0.14), out_z)
    var rsz = rng.randf_range(0.085, 0.125)
    var rk = rose_keys[(pi * 2 + ri + si) % 3]
    _add_ellipsoid(sts[rk], rpos, Vector3(rsz, rsz * 0.82, rsz), 6, 4, 0.15)
 var arch_puffs = 13 if q == 0 else 19
 for i in range(arch_puffs):
  var t = float(i) / float(arch_puffs - 1)
  var a = PI * (0.04 + t * 0.92)
  var ca = cos(a)
  var sa = sin(a)
  var ax = cx + ca * (half_w - 0.06)
  var ay = post_y1 + sa * (arch_ry - 0.02)
  var fullness = 1.0 + 0.32 * sa
  var z_side = -0.28 if i % 2 == 0 else 0.28
  var rad = rng.randf_range(0.26, 0.36) * fullness
  var cpos = Vector3(ax + ca * 0.08, ay + sa * 0.08, cz + z_side + rng.randf_range(-0.08, 0.08))
  _add_ellipsoid(sts["foliage"], cpos, Vector3(rad * 1.10, rad * 0.84, rad * 0.96), puff_u, puff_v, 0.15)
  if i % 2 == 1:
   var dpos = Vector3(ax - ca * 0.12, ay - sa * 0.06, cz - z_side * 0.7)
   _add_ellipsoid(sts["green_dark"], dpos, Vector3(rad * 0.86, rad * 0.72, rad * 0.84), puff_u, puff_v, 0.15)
  var blooms = 2 if q == 0 else 3
  for bi in range(blooms):
   var fz = -1.0 if bi % 2 == 0 else 1.0
   var r_off = Vector3(ca * rng.randf_range(-0.10, 0.24) + rng.randf_range(-0.16, 0.16), sa * rng.randf_range(-0.08, 0.24) + rng.randf_range(-0.10, 0.10), fz * rng.randf_range(0.24, 0.44))
   var rsz = rng.randf_range(0.095, 0.135)
   var rk = rose_keys[(i + bi) % 3]
   _add_ellipsoid(sts[rk], Vector3(ax, ay, cz) + r_off, Vector3(rsz, rsz * 0.82, rsz), 6, 4, 0.15)
 var lant_angles = [PI * 0.23, PI * 0.77]
 for li in range(2):
  var la = lant_angles[li]
  var lx = cx + cos(la) * inner_rx
  var ly_top = post_y1 + sin(la) * inner_ry
  var ly_bulb = ly_top - 0.36
  _add_tube(sts["wood"], Vector3(lx, ly_top + 0.02, cz), Vector3(lx, ly_bulb + 0.12, cz), 0.018, 0.016, 5, true, true, 0.15)
  _add_tube(sts["terra"], Vector3(lx, ly_bulb + 0.16, cz), Vector3(lx, ly_bulb + 0.07, cz), 0.025, 0.145, 8, true, true, 0.15)
  _add_ellipsoid(sts["glow"], Vector3(lx, ly_bulb, cz), Vector3(0.105, 0.12, 0.105), 8, 6, 0.15)
  _add_tube(sts["wood"], Vector3(lx, ly_bulb - 0.11, cz), Vector3(lx, ly_bulb - 0.14, cz), 0.055, 0.030, 6, true, true, 0.15)
 var fairy_n = 7 if q == 0 else 11
 for fi in range(fairy_n):
  var fa = PI * (0.14 + 0.72 * float(fi) / float(fairy_n - 1))
  var fx = cx + cos(fa) * (inner_rx - 0.04)
  var fy = post_y1 + sin(fa) * (inner_ry - 0.06)
  var fz = cz + (0.24 if fi % 2 == 0 else -0.24)
  _add_ellipsoid(sts["glow"], Vector3(fx, fy, fz), Vector3(0.042, 0.042, 0.042), 5, 4, 0.15)

func _geom_notice_board(s, sts):
 var cx = 81.8
 var cz = -26.4
 var yaw = 0.42
 s.obstacles.append([Vector2(cx, cz), 0.65 * 0.65])
 var p_l = _rot_y(Vector3(-0.54, 0.0, 0.0), yaw)
 var p_r = _rot_y(Vector3(0.54, 0.0, 0.0), yaw)
 _add_tube(sts["wood"], Vector3(cx + p_l.x, 0.15, cz + p_l.z), Vector3(cx + p_l.x, 1.88, cz + p_l.z), 0.058, 0.052, 6, true, true, 0.15)
 _add_tube(sts["wood"], Vector3(cx + p_r.x, 0.15, cz + p_r.z), Vector3(cx + p_r.x, 1.88, cz + p_r.z), 0.058, 0.052, 6, true, true, 0.15)
 _add_box(sts["wood"], Vector3(cx, 1.26, cz), Vector3(1.22, 0.82, 0.10), yaw)
 _add_box(sts["cream"], Vector3(cx, 1.26, cz), Vector3(1.06, 0.66, 0.13), yaw)
 var map_fwd = _rot_y(Vector3(0.0, 0.0, 0.072), yaw)
 var dot_a = _rot_y(Vector3(-0.24, 0.06, 0.072), yaw)
 var dot_b = _rot_y(Vector3(0.22, -0.05, 0.072), yaw)
 _add_box(sts["foliage"], Vector3(cx + map_fwd.x, 1.26, cz + map_fwd.z), Vector3(0.76, 0.44, 0.02), yaw)
 _add_box(sts["terra"], Vector3(cx + dot_a.x, 1.26 + dot_a.y, cz + dot_a.z), Vector3(0.14, 0.12, 0.03), yaw)
 _add_box(sts["rose_pink"], Vector3(cx + dot_b.x, 1.26 + dot_b.y, cz + dot_b.z), Vector3(0.12, 0.10, 0.03), yaw)
 var aw_steps = 4
 for ai in range(aw_steps):
  var t = float(ai) / float(aw_steps - 1)
  var loc = _rot_y(Vector3(0.0, 1.96 - t * 0.22, -0.14 + t * 0.44), yaw)
  _add_box(sts["green_dark"], Vector3(cx + loc.x, loc.y, cz + loc.z), Vector3(1.44, 0.09, 0.22), yaw)
 var val_loc = _rot_y(Vector3(0.0, 1.67, 0.36), yaw)
 _add_box(sts["green_dark"], Vector3(cx + val_loc.x, val_loc.y, cz + val_loc.z), Vector3(1.44, 0.13, 0.05), yaw)
 var light_loc = _rot_y(Vector3(0.0, 1.72, 0.16), yaw)
 _add_box(sts["glow"], Vector3(cx + light_loc.x, light_loc.y, cz + light_loc.z), Vector3(0.46, 0.05, 0.05), yaw)

func _geom_birdhouse(s, sts):
 var cx = 77.0
 var cz = -39.4
 var yaw = 0.35
 s.obstacles.append([Vector2(cx, cz), 0.32 * 0.32])
 _add_tube(sts["wood"], Vector3(cx, 0.15, cz), Vector3(cx, 1.62, cz), 0.062, 0.048, 6, true, true, 0.15)
 _add_box(sts["wood"], Vector3(cx, 1.63, cz), Vector3(0.42, 0.05, 0.40), yaw)
 _add_box(sts["cream"], Vector3(cx, 1.84, cz), Vector3(0.34, 0.38, 0.32), yaw)
 var hole_off = _rot_y(Vector3(0.0, 0.0, 0.162), yaw)
 _add_ellipsoid(sts["wood"], Vector3(cx + hole_off.x, 1.88, cz + hole_off.z), Vector3(0.055, 0.055, 0.025), 6, 4, 0.15)
 var perch_p0 = _rot_y(Vector3(0.0, 0.0, 0.15), yaw)
 var perch_p1 = _rot_y(Vector3(0.0, 0.0, 0.26), yaw)
 _add_tube(sts["wood"], Vector3(cx + perch_p0.x, 1.76, cz + perch_p0.z), Vector3(cx + perch_p1.x, 1.76, cz + perch_p1.z), 0.016, 0.014, 5, true, true, 0.15)
 for ri in range(4):
  var t = float(ri) / 3.0
  var w = 0.48 - t * 0.34
  var ry = 2.04 + t * 0.18
  _add_box(sts["terra"], Vector3(cx, ry, cz), Vector3(w, 0.07, 0.44), yaw)

func _geom_bed_curbs(sts, q):
 var beds = [
  [78.4, -37.0, 2.55, 1.35],
  [93.4, -38.8, 2.65, 1.35],
  [75.6, -27.8, 2.25, 1.25],
  [93.6, -26.8, 2.65, 1.45]
 ]
 var segs = 16 if q == 0 else 22
 for bi in range(beds.size()):
  var b = beds[bi]
  for i in range(segs):
   var a = TAU * float(i) / float(segs)
   var px = b[0] + cos(a) * b[2]
   var pz = b[1] + sin(a) * b[3]
   var ph = 0.14 + (0.03 if i % 2 == 0 else 0.0)
   var k = "wood" if i % 4 != 0 else "cream"
   _add_tube(sts[k], Vector3(px, 0.15, pz), Vector3(px, 0.15 + ph, pz), 0.072, 0.065, 6, false, true, 0.15)

func _build_fruit_trees(s, q, rng):
 var trees = [
  [79.6, -40.2, 1.02, "558c47", "f28c2e", 0.48],
  [91.8, -41.0, 0.95, "5f944a", "f59c42", 0.46],
  [79.2, -26.2, 0.96, "4e874a", "e35454", 0.46]
 ]
 var mat_trunk = s.pigment("7a543e", 0.0)
 var lobe_u = 8 if q == 0 else 10
 var lobe_v = 5 if q == 0 else 7
 var fruit_u = 6 if q == 0 else 8
 var fruit_v = 4 if q == 0 else 5
 for ti in range(trees.size()):
  var td = trees[ti]
  var sc = td[2]
  var st_t = SurfaceTool.new()
  var st_l = SurfaceTool.new()
  var st_f = SurfaceTool.new()
  st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
  st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
  st_f.begin(Mesh.PRIMITIVE_TRIANGLES)
  var lean_x = rng.randf_range(-0.08, 0.08) * sc
  var lean_z = rng.randf_range(-0.08, 0.08) * sc
  _add_tube(st_t, Vector3(0.0, 0.0, 0.0), Vector3(lean_x * 0.4, 0.72 * sc, lean_z * 0.4), 0.25 * sc, 0.165 * sc, 8, false, false, 0.0)
  _add_tube(st_t, Vector3(lean_x * 0.4, 0.70 * sc, lean_z * 0.4), Vector3(lean_x, 1.56 * sc, lean_z), 0.165 * sc, 0.135 * sc, 8, false, true, 0.0)
  var br_ang = [0.2, 2.35, 4.45]
  for bi in range(3):
   var ba = br_ang[bi] + float(ti) * 0.7
   var bp0 = Vector3(lean_x, 1.38 * sc, lean_z)
   var bp1 = Vector3(lean_x + cos(ba) * 0.56 * sc, 2.12 * sc, lean_z + sin(ba) * 0.56 * sc)
   _add_tube(st_t, bp0, bp1, 0.095 * sc, 0.065 * sc, 6, true, true, 0.0)
  var lobes = [
   [0.00, 2.95, 0.00, 1.08, 0.88, 1.08],
   [0.72, 2.52, 0.34, 0.82, 0.68, 0.80],
   [-0.70, 2.58, 0.38, 0.80, 0.66, 0.82],
   [0.12, 2.50, -0.74, 0.84, 0.68, 0.80],
   [-0.52, 2.98, -0.44, 0.74, 0.64, 0.74],
   [0.54, 3.06, -0.32, 0.72, 0.62, 0.72],
   [0.02, 3.48, 0.06, 0.72, 0.56, 0.72]
  ]
  for li in range(lobes.size()):
   var lb = lobes[li]
   var c = Vector3(lean_x + lb[0] * sc, lb[1] * sc, lean_z + lb[2] * sc)
   var r = Vector3(lb[3] * sc, lb[4] * sc, lb[5] * sc)
   _add_ellipsoid(st_l, c, r, lobe_u, lobe_v, 0.0)
  var fruit_n = 10 if q == 0 else 14
  for fi in range(fruit_n):
   var a = TAU * float(fi) / float(fruit_n) + float(ti) * 0.9
   var ring_y = 2.38 + (0.48 if fi % 2 == 0 else 0.06) + rng.randf_range(-0.10, 0.14)
   var ring_r = (1.18 if fi % 2 == 1 else 0.98) + rng.randf_range(-0.08, 0.08)
   var fpos = Vector3(lean_x + cos(a) * ring_r * sc, ring_y * sc, lean_z + sin(a) * ring_r * sc)
   var fr = rng.randf_range(0.105, 0.132) * sc
   _add_ellipsoid(st_f, fpos, Vector3(fr, fr * 0.96, fr), fruit_u, fruit_v, 0.0)
  var mesh = ArrayMesh.new()
  st_t.set_material(mat_trunk)
  st_t.commit(mesh)
  st_l.set_material(s.pigment(td[3], 0.0))
  st_l.commit(mesh)
  st_f.set_material(s.pigment(td[4], 0.0))
  st_f.commit(mesh)
  var node = MeshInstance3D.new()
  node.mesh = mesh
  node.position = Vector3(td[0], 0.15, td[1])
  node.visibility_range_end = 90.0 + float(q) * 30.0
  s.add_child(node)
  s.trees.append([node, Vector2(td[0], td[1])])
  s.obstacles.append([Vector2(td[0], td[1]), td[5] * td[5]])

func _build_flowers(s, q, rng):
 var stem_xfs = []
 var coral_xfs = []
 var yellow_xfs = []
 var pink_xfs = []
 var daisy_w_xfs = []
 var daisy_c_xfs = []
 var mul = 0.62 if q == 0 else (0.82 if q == 1 else 1.0)
 var patches = [
  [78.4, -37.0, 2.25, 1.12, int(52.0 * mul), 0.70],
  [93.4, -38.8, 2.35, 1.12, int(52.0 * mul), 0.38],
  [75.6, -27.8, 1.95, 1.02, int(42.0 * mul), 0.65],
  [93.6, -26.8, 2.35, 1.22, int(54.0 * mul), 0.56],
  [82.4, -24.1, 0.68, 0.52, int(12.0 * mul), 0.45],
  [89.6, -24.1, 0.68, 0.52, int(12.0 * mul), 0.45],
  [82.2, -43.2, 0.85, 0.62, int(12.0 * mul), 0.30],
  [89.8, -40.8, 0.85, 0.62, int(12.0 * mul), 0.35]
 ]
 for pi in range(patches.size()):
  var p = patches[pi]
  var cnt = p[4]
  for i in range(cnt):
   var ang = rng.randf_range(0.0, TAU)
   var rr = sqrt(rng.randf_range(0.04, 0.96))
   var fx = p[0] + cos(ang) * p[2] * rr
   var fz = p[1] + sin(ang) * p[3] * rr
   if fx > 83.6 and fx < 88.4:
    continue
   if fz > -35.4 and fz < -30.6:
    continue
   var yaw = rng.randf_range(0.0, TAU)
   var is_tulip = rng.randf() < p[5]
   if is_tulip:
    var sc = rng.randf_range(0.86, 1.18)
    var stem_h = 0.33 * sc
    stem_xfs.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), Vector3(fx, 0.15, fz)))
    var head_xf = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), Vector3(fx, 0.15 + stem_h, fz))
    var pick = (i + pi) % 3
    if pick == 0:
     coral_xfs.append(head_xf)
    elif pick == 1:
     yellow_xfs.append(head_xf)
    else:
     pink_xfs.append(head_xf)
   else:
    var sc2 = rng.randf_range(0.76, 1.06)
    var stem_h2 = 0.25 * sc2
    stem_xfs.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc2 * 0.9, sc2 * 0.76, sc2 * 0.9)), Vector3(fx, 0.15, fz)))
    var head_xf2 = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc2, sc2, sc2)), Vector3(fx, 0.15 + stem_h2, fz))
    daisy_w_xfs.append(head_xf2)
    daisy_c_xfs.append(head_xf2)
 var cull = 42.0 + float(q) * 16.0
 var m_stem = _proto_stem()
 var m_tulip = _proto_tulip()
 var m_daisy_w = _proto_daisy_petals()
 var m_daisy_c = _proto_daisy_center()
 _spawn_mm(s, m_stem, s.pigment("4d8846", 0.0), stem_xfs, cull)
 _spawn_mm(s, m_tulip, s.pigment("e65d68", 0.0), coral_xfs, cull)
 _spawn_mm(s, m_tulip, s.pigment("f6c94d", 0.0), yellow_xfs, cull)
 _spawn_mm(s, m_tulip, s.pigment("f7a6b9", 0.0), pink_xfs, cull)
 _spawn_mm(s, m_daisy_w, s.pigment("fbf7ee", 0.0), daisy_w_xfs, cull)
 _spawn_mm(s, m_daisy_c, s.pigment("f4be3c", 0.0), daisy_c_xfs, cull)

func _spawn_mm(s, proto_mesh, mat, xfs, cull):
 if xfs.size() == 0:
  return
 var mm = MultiMesh.new()
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.instance_count = xfs.size()
 mm.mesh = proto_mesh
 for i in range(xfs.size()):
  mm.set_instance_transform(i, xfs[i])
 var mmi = MultiMeshInstance3D.new()
 mmi.multimesh = mm
 mmi.material_override = mat
 mmi.visibility_range_end = cull
 s.add_child(mmi)

func _proto_stem():
 var st = SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _add_tube(st, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.34, 0.0), 0.022, 0.018, 5, false, true, 0.0)
 _add_tube(st, Vector3(0.0, 0.02, 0.0), Vector3(0.095, 0.21, 0.02), 0.032, 0.012, 5, true, true, 0.0)
 _add_tube(st, Vector3(0.0, 0.03, 0.0), Vector3(-0.088, 0.19, -0.02), 0.030, 0.012, 5, true, true, 0.0)
 return st.commit()

func _proto_tulip():
 var st = SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var segs = 6
 var rings = [
  [0.00, 0.022],
  [0.04, 0.072],
  [0.10, 0.078],
  [0.16, 0.064]
 ]
 for ri in range(rings.size() - 1):
  var y0 = rings[ri][0]
  var r0 = rings[ri][1]
  var y1 = rings[ri + 1][0]
  var r1 = rings[ri + 1][1]
  for i in range(segs):
   var a0 = TAU * float(i) / float(segs)
   var a1 = TAU * float(i + 1) / float(segs)
   var p00 = Vector3(cos(a0) * r0, y0, sin(a0) * r0)
   var p10 = Vector3(cos(a1) * r0, y0, sin(a1) * r0)
   var p01 = Vector3(cos(a0) * r1, y1, sin(a0) * r1)
   var p11 = Vector3(cos(a1) * r1, y1, sin(a1) * r1)
   var n0 = Vector3(cos(a0), 0.18, sin(a0)).normalized()
   var n1 = Vector3(cos(a1), 0.18, sin(a1)).normalized()
   _tri_smooth(st, p00, p10, p11, n0, n1, n1)
   _tri_smooth(st, p00, p11, p01, n0, n1, n0)
 var top_c = Vector3(0.0, 0.115, 0.0)
 for i in range(segs):
  var a0 = TAU * float(i) / float(segs)
  var a1 = TAU * float(i + 1) / float(segs)
  var p0 = Vector3(cos(a0) * 0.064, 0.16, sin(a0) * 0.064)
  var p1 = Vector3(cos(a1) * 0.064, 0.16, sin(a1) * 0.064)
  _tri(st, p0, p1, top_c, Vector3(0.0, 1.0, 0.0))
 return st.commit()

func _proto_daisy_petals():
 var st = SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var petals = 7
 for i in range(petals):
  var a = TAU * float(i) / float(petals)
  var p0 = Vector3(cos(a) * 0.022, 0.008, sin(a) * 0.022)
  var p1 = Vector3(cos(a) * 0.102, 0.024, sin(a) * 0.102)
  _add_tube(st, p0, p1, 0.018, 0.024, 5, true, true, 0.0)
 return st.commit()

func _proto_daisy_center():
 var st = SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _add_ellipsoid(st, Vector3(0.0, 0.026, 0.0), Vector3(0.040, 0.024, 0.040), 6, 4, 0.0)
 return st.commit()

func _rot_y(v, yaw):
 var c = cos(yaw)
 var sn = sin(yaw)
 return Vector3(v.x * c + v.z * sn, v.y, -v.x * sn + v.z * c)

func _tri(st, a, b, c, n):
 if (b - a).cross(c - a).dot(n) > 0.0:
  st.set_normal(n)
  st.add_vertex(a)
  st.set_normal(n)
  st.add_vertex(c)
  st.set_normal(n)
  st.add_vertex(b)
 else:
  st.set_normal(n)
  st.add_vertex(a)
  st.set_normal(n)
  st.add_vertex(b)
  st.set_normal(n)
  st.add_vertex(c)

func _tri_smooth(st, a, b, c, na, nb, nc):
 var avg = na + nb + nc
 if (b - a).cross(c - a).dot(avg) > 0.0:
  st.set_normal(na)
  st.add_vertex(a)
  st.set_normal(nc)
  st.add_vertex(c)
  st.set_normal(nb)
  st.add_vertex(b)
 else:
  st.set_normal(na)
  st.add_vertex(a)
  st.set_normal(nb)
  st.add_vertex(b)
  st.set_normal(nc)
  st.add_vertex(c)

func _add_quad(st, a, b, c, d, n):
 _tri(st, a, b, c, n)
 _tri(st, a, c, d, n)

func _add_box(st, center, size, yaw):
 var hx = size.x * 0.5
 var hy = size.y * 0.5
 var hz = size.z * 0.5
 var pts = [
  Vector3(-hx, -hy, -hz),
  Vector3(hx, -hy, -hz),
  Vector3(hx, hy, -hz),
  Vector3(-hx, hy, -hz),
  Vector3(-hx, -hy, hz),
  Vector3(hx, -hy, hz),
  Vector3(hx, hy, hz),
  Vector3(-hx, hy, hz)
 ]
 var w = []
 for i in range(8):
  var p = center + _rot_y(pts[i], yaw)
  p.y = maxf(p.y, 0.15)
  w.append(p)
 var nf = _rot_y(Vector3(0.0, 0.0, 1.0), yaw)
 var nb = _rot_y(Vector3(0.0, 0.0, -1.0), yaw)
 var nr = _rot_y(Vector3(1.0, 0.0, 0.0), yaw)
 var nl = _rot_y(Vector3(-1.0, 0.0, 0.0), yaw)
 _add_quad(st, w[4], w[5], w[6], w[7], nf)
 _add_quad(st, w[1], w[0], w[3], w[2], nb)
 _add_quad(st, w[5], w[1], w[2], w[6], nr)
 _add_quad(st, w[0], w[4], w[7], w[3], nl)
 _add_quad(st, w[3], w[7], w[6], w[2], Vector3(0.0, 1.0, 0.0))
 _add_quad(st, w[0], w[1], w[5], w[4], Vector3(0.0, -1.0, 0.0))

func _add_tube(st, p0, p1, r0, r1, segs, cap0, cap1, min_y):
 var diff = p1 - p0
 var length = diff.length()
 if length < 0.0001:
  return
 var axis = diff / length
 var ref = Vector3(0.0, 1.0, 0.0)
 if absf(axis.dot(ref)) > 0.92:
  ref = Vector3(1.0, 0.0, 0.0)
 var u = axis.cross(ref).normalized()
 var v = axis.cross(u).normalized()
 for i in range(segs):
  var a0 = TAU * float(i) / float(segs)
  var a1 = TAU * float(i + 1) / float(segs)
  var d0 = u * cos(a0) + v * sin(a0)
  var d1 = u * cos(a1) + v * sin(a1)
  var v00 = p0 + d0 * r0
  var v10 = p0 + d1 * r0
  var v01 = p1 + d0 * r1
  var v11 = p1 + d1 * r1
  v00.y = maxf(v00.y, min_y)
  v10.y = maxf(v10.y, min_y)
  v01.y = maxf(v01.y, min_y)
  v11.y = maxf(v11.y, min_y)
  _tri_smooth(st, v00, v10, v11, d0, d1, d1)
  _tri_smooth(st, v00, v11, v01, d0, d1, d0)
  if cap0:
   var c0 = Vector3(p0.x, maxf(p0.y, min_y), p0.z)
   _tri(st, c0, v10, v00, -axis)
  if cap1:
   var c1 = Vector3(p1.x, maxf(p1.y, min_y), p1.z)
   _tri(st, c1, v01, v11, axis)

func _add_ellipsoid(st, center, radii, seg_u, seg_v, min_y):
 for i in range(seg_v):
  var t0 = PI * float(i) / float(seg_v)
  var t1 = PI * float(i + 1) / float(seg_v)
  var sy0 = cos(t0)
  var sr0 = sin(t0)
  var sy1 = cos(t1)
  var sr1 = sin(t1)
  for j in range(seg_u):
   var p0 = TAU * float(j) / float(seg_u)
   var p1 = TAU * float(j + 1) / float(seg_u)
   var n00 = Vector3(sr0 * cos(p0), sy0, sr0 * sin(p0))
   var n10 = Vector3(sr0 * cos(p1), sy0, sr0 * sin(p1))
   var n01 = Vector3(sr1 * cos(p0), sy1, sr1 * sin(p0))
   var n11 = Vector3(sr1 * cos(p1), sy1, sr1 * sin(p1))
   var v00 = center + Vector3(n00.x * radii.x, n00.y * radii.y, n00.z * radii.z)
   var v10 = center + Vector3(n10.x * radii.x, n10.y * radii.y, n10.z * radii.z)
   var v01 = center + Vector3(n01.x * radii.x, n01.y * radii.y, n01.z * radii.z)
   var v11 = center + Vector3(n11.x * radii.x, n11.y * radii.y, n11.z * radii.z)
   v00.y = maxf(v00.y, min_y)
   v10.y = maxf(v10.y, min_y)
   v01.y = maxf(v01.y, min_y)
   v11.y = maxf(v11.y, min_y)
   if i > 0:
    _tri_smooth(st, v00, v10, v11, n00, n10, n11)
   if i < seg_v - 1:
    _tri_smooth(st, v00, v11, v01, n00, n11, n01)
