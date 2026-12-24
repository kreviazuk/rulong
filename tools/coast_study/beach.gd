extends RefCounted

const FLOOR_Y = 0.15

func build(s):
 var q = int(clampf(float(s.quality), 0., 2.))
 var seg_m = 8 + q * 2
 var seg_s = 6 + q * 2
 var main_b = {}
 var micro_b = {}
 s.model("palm_a", Vector3(-15.6, FLOOR_Y, -58.8), 0.62, 0.96, 3)
 s.model("palm_a", Vector3(-34.2, FLOOR_Y, -40.0), -2.15, 1.04, 3)
 s.model("bench", Vector3(-13.0, FLOOR_Y, -56.0), -PI * 0.5, 1., 0)
 s.model("bench", Vector3(-13.4, FLOOR_Y, -40.6), -PI * 0.5 + 0.22, 1., 0)
 var bushes = [
  [Vector3(-13.3, FLOOR_Y, -59.3), 0.4, 0.92, 0.92],
  [Vector3(-17.9, FLOOR_Y, -59.5), 1.9, 0.78, 0.78],
  [Vector3(-12.2, FLOOR_Y, -39.0), -0.6, 0.85, 0.85]
 ]
 for i in range(bushes.size()):
  var bu = bushes[i]
  s.model("coastal_bush", bu[0], bu[1], bu[2], 3)
  s.obstacles.append([Vector2(bu[0].x, bu[0].z), bu[3] * bu[3]])
 var planters = [
  [Vector3(-11.8, 0.37, -53.0), PI * 0.5],
  [Vector3(-11.8, 0.37, -43.0), PI * 0.5]
 ]
 for i in range(planters.size()):
  var pl = planters[i]
  s.model("planter", pl[0], pl[1], 1., 3)
  s.obstacles.append([Vector2(pl[0].x, pl[0].z), 0.92 * 0.92])
 var lamps = [
  Vector3(-11.6, FLOOR_Y, -50.8),
  Vector3(-11.6, FLOOR_Y, -45.2)
 ]
 for i in range(lamps.size()):
  var lp = lamps[i]
  s.model("lamp", lp, 0., 1., 0)
  s.obstacles.append([Vector2(lp.x, lp.z), 0.32 * 0.32])
  s.bulb(Vector3(lp.x, 2.85, lp.z), "ffb869", 5., 4.)
 s.bulb(Vector3(-21.2, 1.35, -55.2), "ffb869", 4.2, 3.6)
 s.bulb(Vector3(-18.5, 1.35, -42.2), "ffb869", 4.2, 3.6)
 var umbrellas = [
  [Vector3(-22.2, FLOOR_Y, -55.2), 0.25, 0.08, -0.05, "e86f68"],
  [Vector3(-29.5, FLOOR_Y, -57.0), -0.4, 0.07, 0.05, "68b892"],
  [Vector3(-19.5, FLOOR_Y, -42.2), 0.15, -0.07, -0.05, "f2ca62"],
  [Vector3(-26.8, FLOOR_Y, -41.9), -0.25, -0.08, 0.04, "66a8d6"],
  [Vector3(-31.8, FLOOR_Y, -43.6), 0.55, -0.06, -0.06, "f2a29b"]
 ]
 for i in range(umbrellas.size()):
  var u = umbrellas[i]
  _build_umbrella(s, u[0], u[1], u[2], u[3], u[4], q)
 _add_boardwalk(main_b, s)
 _add_surf_rack(main_b, s, Vector3(-13.8, FLOOR_Y, -52.2), -0.22, seg_s)
 var loungers = [
  [Vector3(-21.6, FLOOR_Y, -53.5), -PI * 0.5 + 0.14, "68b892"],
  [Vector3(-21.9, FLOOR_Y, -56.9), -PI * 0.5 - 0.16, "e86f68"],
  [Vector3(-28.8, FLOOR_Y, -55.5), -PI * 0.5 - 0.10, "f2ca62"],
  [Vector3(-18.9, FLOOR_Y, -43.8), -PI * 0.5 + 0.15, "66a8d6"],
  [Vector3(-19.2, FLOOR_Y, -40.5), -PI * 0.5 - 0.14, "e86f68"],
  [Vector3(-26.2, FLOOR_Y, -43.5), -PI * 0.5 + 0.08, "f2a29b"]
 ]
 for i in range(loungers.size()):
  var lg = loungers[i]
  _add_lounger(main_b, s, lg[0], lg[1], lg[2], seg_s)
 var tables = [
  [Vector3(-21.2, FLOOR_Y, -55.2), 0.3, "e86f68", true],
  [Vector3(-18.5, FLOOR_Y, -42.2), -0.5, "66a8d6", true],
  [Vector3(-25.9, FLOOR_Y, -41.9), 0.9, "68b892", true]
 ]
 for i in range(tables.size()):
  var tb = tables[i]
  _add_side_table(main_b, s, tb[0], tb[1], tb[2], tb[3], seg_m)
 var towels = [
  [Vector3(-25.0, FLOOR_Y, -52.8), 0.22, "66a8d6", "e86f68"],
  [Vector3(-30.3, FLOOR_Y, -58.8), -0.18, "f2a29b", "f2ca62"],
  [Vector3(-28.0, FLOOR_Y, -39.9), 0.28, "68b892", "e86f68"],
  [Vector3(-33.4, FLOOR_Y, -43.8), -0.14, "e86f68", "f2ca62"]
 ]
 for i in range(towels.size()):
  var tw = towels[i]
  _add_towel(main_b, s, tw[0], tw[1], tw[2], tw[3], seg_s)
 _add_sandcastle(main_b, s, Vector3(-33.6, FLOOR_Y, -53.2), 0.35, seg_m)
 _add_bucket_shovel(main_b, s, Vector3(-32.2, FLOOR_Y, -52.4), -0.5, seg_s)
 _add_cooler(main_b, s, Vector3(-25.4, FLOOR_Y, -40.5), 0.42)
 _add_lifebuoy(main_b, s, Vector3(-27.6, FLOOR_Y, -42.4), 0.65, 0.26, q)
 _add_beach_ball(main_b, s, Vector3(-27.8, FLOOR_Y, -58.3), 0.24, 0.4, q)
 _add_beach_ball(main_b, s, Vector3(-23.2, FLOOR_Y, -43.6), 0.25, -1.1, q)
 _add_driftwood(main_b, s, Vector3(-31.4, FLOOR_Y, -39.8), 0.24, seg_s)
 var stars = [
  [Vector3(-35.6, FLOOR_Y, -51.4), 0.3, 0.21, "e86f68"],
  [Vector3(-34.8, FLOOR_Y, -54.8), 1.4, 0.17, "f2ca62"],
  [Vector3(-35.9, FLOOR_Y, -44.9), 2.1, 0.20, "f2a29b"],
  [Vector3(-35.2, FLOOR_Y, -41.6), 0.8, 0.18, "e86f68"],
  [Vector3(-30.5, FLOOR_Y, -40.4), 1.7, 0.16, "f2ca62"],
  [Vector3(-24.0, FLOOR_Y, -51.6), -0.6, 0.17, "f2a29b"],
  [Vector3(-22.4, FLOOR_Y, -44.6), 0.9, 0.16, "e86f68"],
  [Vector3(-35.8, FLOOR_Y, -57.2), -1.2, 0.19, "f2ca62"]
 ]
 var star_n = stars.size()
 if q == 0:
  star_n = 5
 for i in range(star_n):
  var st_d = stars[i]
  _add_starfish(micro_b, s, st_d[0], st_d[1], st_d[2], st_d[3])
 var shells = [
  [Vector3(-35.1, FLOOR_Y, -52.2), 0.5, 0.13, "f6efe4"],
  [Vector3(-35.5, FLOOR_Y, -53.6), 2.2, 0.11, "f2a29b"],
  [Vector3(-34.4, FLOOR_Y, -51.3), -1.1, 0.12, "f6efe4"],
  [Vector3(-35.7, FLOOR_Y, -43.2), 1.3, 0.13, "f2a29b"],
  [Vector3(-34.6, FLOOR_Y, -45.1), 0.2, 0.11, "f6efe4"],
  [Vector3(-32.8, FLOOR_Y, -41.4), 2.7, 0.12, "f6efe4"],
  [Vector3(-29.1, FLOOR_Y, -51.8), -0.4, 0.11, "f2a29b"],
  [Vector3(-26.3, FLOOR_Y, -54.5), 1.8, 0.12, "f6efe4"],
  [Vector3(-24.1, FLOOR_Y, -42.5), -2.0, 0.12, "f2a29b"],
  [Vector3(-36.1, FLOOR_Y, -55.9), 0.9, 0.13, "f6efe4"]
 ]
 var sh_n = shells.size()
 if q == 0:
  sh_n = 6
 for i in range(sh_n):
  var sh = shells[i]
  _add_scallop(micro_b, s, sh[0], sh[1], sh[2], sh[3])
 var conchs = [
  [Vector3(-35.3, FLOOR_Y, -50.6), 0.7, 0.16, "f6efe4"],
  [Vector3(-35.0, FLOOR_Y, -43.9), -1.4, 0.15, "f2a29b"],
  [Vector3(-32.6, FLOOR_Y, -54.5), 2.0, 0.14, "f6efe4"],
  [Vector3(-29.6, FLOOR_Y, -40.8), 0.3, 0.15, "f2a29b"],
  [Vector3(-35.9, FLOOR_Y, -40.7), -0.8, 0.16, "f6efe4"]
 ]
 var co_n = conchs.size()
 if q == 0:
  co_n = 3
 for i in range(co_n):
  var co = conchs[i]
  _add_conch(micro_b, s, co[0], co[1], co[2], co[3])
 var peb_spots = [
  [Vector3(-14.6, FLOOR_Y, -59.0), 0.5],
  [Vector3(-16.8, FLOOR_Y, -59.2), 1.9],
  [Vector3(-33.1, FLOOR_Y, -40.4), -0.7],
  [Vector3(-13.2, FLOOR_Y, -39.4), 2.4],
  [Vector3(-12.5, FLOOR_Y, -51.4), 0.9],
  [Vector3(-12.5, FLOOR_Y, -44.6), -1.3]
 ]
 var peb_n = peb_spots.size()
 if q == 0:
  peb_n = 3
 for i in range(peb_n):
  var pb = peb_spots[i]
  _add_pebble_cluster(micro_b, s, pb[0], pb[1], seg_s)
 var mi_main = _commit_batch(main_b, Vector3.ZERO, 56. + float(q) * 18., 4., true)
 s.add_child(mi_main)
 var mi_micro = _commit_batch(micro_b, Vector3.ZERO, 22. + float(q) * 12., 3., false)
 s.add_child(mi_micro)

func _st(batch, s, hex, glow = 0.):
 var k = hex + "_" + str(int(roundf(glow * 10.)))
 if not batch.has(k):
  var st = SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var mat = s.pigment(hex, glow)
  batch[k] = [st, mat]
 return batch[k][0]

func _commit_batch(batch, pos, cull_dist, margin, cast_sh):
 var mesh = ArrayMesh.new()
 var keys = batch.keys()
 for i in range(keys.size()):
  var entry = batch[keys[i]]
  var st = entry[0]
  var mat = entry[1]
  st.set_material(mat)
  var idx = mesh.get_surface_count()
  st.commit(mesh)
  if mesh.get_surface_count() > idx:
   mesh.surface_set_material(idx, mat)
 var mi = MeshInstance3D.new()
 mi.mesh = mesh
 mi.position = pos
 mi.visibility_range_end = cull_dist
 mi.visibility_range_end_margin = margin
 if not cast_sh:
  mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return mi

func _add_v(st, v, n, min_y):
 var vv = Vector3(v.x, maxf(v.y, min_y), v.z)
 st.set_normal(n)
 st.set_uv(Vector2(vv.x * 0.5, vv.z * 0.5))
 st.add_vertex(vv)

func _tri(st, a, b, c, out_dir, min_y = 0.15):
 var n = (c - a).cross(b - a)
 var nl = n.length()
 if nl < 0.000001:
  return
 n = n / nl
 if n.dot(out_dir) < 0.:
  var tmp = b
  b = c
  c = tmp
  n = -n
 _add_v(st, a, n, min_y)
 _add_v(st, b, n, min_y)
 _add_v(st, c, n, min_y)

func _tri_s(st, a, b, c, na, nb, nc, min_y = 0.15):
 var fn = (c - a).cross(b - a)
 if fn.length_squared() < 0.0000000001:
  return
 if fn.dot(na + nb + nc) < 0.:
  var tb = b
  b = c
  c = tb
  var tnb = nb
  nb = nc
  nc = tnb
 _add_v(st, a, na.normalized(), min_y)
 _add_v(st, b, nb.normalized(), min_y)
 _add_v(st, c, nc.normalized(), min_y)

func _quad(st, a, b, c, d, out_dir, min_y = 0.15):
 _tri(st, a, b, c, out_dir, min_y)
 _tri(st, a, c, d, out_dir, min_y)

func _quad_s(st, a, b, c, d, na, nb, nc, nd, min_y = 0.15):
 _tri_s(st, a, b, c, na, nb, nc, min_y)
 _tri_s(st, a, c, d, na, nc, nd, min_y)

func _box(st, center, b, sz, min_y = 0.15):
 var hx = sz.x * 0.5
 var hy = sz.y * 0.5
 var hz = sz.z * 0.5
 var p000 = center + b * Vector3(-hx, -hy, -hz)
 var p100 = center + b * Vector3(hx, -hy, -hz)
 var p110 = center + b * Vector3(hx, hy, -hz)
 var p010 = center + b * Vector3(-hx, hy, -hz)
 var p001 = center + b * Vector3(-hx, -hy, hz)
 var p101 = center + b * Vector3(hx, -hy, hz)
 var p111 = center + b * Vector3(hx, hy, hz)
 var p011 = center + b * Vector3(-hx, hy, hz)
 var ux = b * Vector3(1., 0., 0.)
 var uy = b * Vector3(0., 1., 0.)
 var uz = b * Vector3(0., 0., 1.)
 _quad(st, p010, p110, p111, p011, uy, min_y)
 _quad(st, p001, p101, p100, p000, -uy, min_y)
 _quad(st, p100, p101, p111, p110, ux, min_y)
 _quad(st, p001, p000, p010, p011, -ux, min_y)
 _quad(st, p001, p011, p111, p101, uz, min_y)
 _quad(st, p100, p110, p010, p000, -uz, min_y)

func _cyl(st, p0, p1, r0, r1, segs, cap0, cap1, min_y = 0.15):
 var axis = p1 - p0
 var h = axis.length()
 if h < 0.0001:
  return
 var up = axis / h
 var ref = Vector3(1., 0., 0.)
 if absf(up.x) > 0.9:
  ref = Vector3(0., 0., 1.)
 var right = up.cross(ref).normalized()
 var fwd = right.cross(up).normalized()
 var slope = (r0 - r1) / h
 for i in range(segs):
  var a0 = float(i) * TAU / float(segs)
  var a1 = float(i + 1) * TAU / float(segs)
  var d0 = right * cos(a0) + fwd * sin(a0)
  var d1 = right * cos(a1) + fwd * sin(a1)
  var n0 = (d0 + up * slope).normalized()
  var n1 = (d1 + up * slope).normalized()
  var b0 = p0 + d0 * r0
  var b1 = p0 + d1 * r0
  var t0 = p1 + d0 * r1
  var t1 = p1 + d1 * r1
  _quad_s(st, b0, b1, t1, t0, n0, n1, n1, n0, min_y)
  if cap0 and r0 > 0.001:
   _tri(st, p0, b1, b0, -up, min_y)
  if cap1 and r1 > 0.001:
   _tri(st, p1, t0, t1, up, min_y)

func _ellipsoid(st, center, b, rx, ry, rz, segs, rings, min_y = 0.15):
 var grid = []
 var ngrid = []
 for ri in range(rings + 1):
  var phi = -PI * 0.5 + float(ri) * PI / float(rings)
  var cp = cos(phi)
  var sp = sin(phi)
  var row = []
  var nrow = []
  for si in range(segs):
   var th = float(si) * TAU / float(segs)
   var ct = cos(th)
   var st_a = sin(th)
   var lp = Vector3(cp * ct * rx, sp * ry, cp * st_a * rz)
   var ln = Vector3(cp * ct / maxf(rx, 0.001), sp / maxf(ry, 0.001), cp * st_a / maxf(rz, 0.001)).normalized()
   row.append(center + b * lp)
   nrow.append((b * ln).normalized())
  grid.append(row)
  ngrid.append(nrow)
 for ri in range(rings):
  var r0 = grid[ri]
  var r1 = grid[ri + 1]
  var n0 = ngrid[ri]
  var n1 = ngrid[ri + 1]
  for si in range(segs):
   var sj = (si + 1) % segs
   if ri == 0:
    _tri_s(st, r0[si], r1[sj], r1[si], n0[si], n1[sj], n1[si], min_y)
   elif ri == rings - 1:
    _tri_s(st, r0[si], r0[sj], r1[si], n0[si], n0[sj], n1[si], min_y)
   else:
    _quad_s(st, r0[si], r0[sj], r1[sj], r1[si], n0[si], n0[sj], n1[sj], n1[si], min_y)

func _round_box(st, center, b, sx, sy, sz, cr, min_y = 0.15):
 var hx = sx * 0.5
 var hy = sy * 0.5
 var hz = sz * 0.5
 var r = minf(cr, minf(hx * 0.8, hz * 0.8))
 var bv = minf(r * 0.65, hy * 0.45)
 var ix = hx - r
 var iz = hz - r
 var corners = [Vector2(ix, iz), Vector2(-ix, iz), Vector2(-ix, -iz), Vector2(ix, -iz)]
 var angs = [0., PI * 0.5, PI, PI * 1.5]
 var loop = []
 var norms = []
 for c in range(4):
  var cc = corners[c]
  var a_s = angs[c]
  for k in range(3):
   var a = a_s + float(k) * (PI * 0.25)
   var dx = cos(a)
   var dz = sin(a)
   loop.append(Vector2(cc.x + dx * r, cc.y + dz * r))
   norms.append(Vector2(dx, dz))
 var npts = loop.size()
 var ys = [-hy, -hy + bv, hy - bv, hy]
 var ins = [bv, 0., 0., bv]
 var nyv = [-0.7, -0.15, 0.15, 0.7]
 var rings = []
 var rnorms = []
 for ri in range(4):
  var ring = []
  var rn = []
  var yv = ys[ri]
  var iv = ins[ri]
  var ny = nyv[ri]
  for i in range(npts):
   var lp = loop[i]
   var ln = norms[i]
   var p = Vector3(lp.x - ln.x * iv, yv, lp.y - ln.y * iv)
   ring.append(center + b * p)
   rn.append((b * Vector3(ln.x, ny, ln.y)).normalized())
  rings.append(ring)
  rnorms.append(rn)
 for ri in range(3):
  var ra = rings[ri]
  var rb = rings[ri + 1]
  var na = rnorms[ri]
  var nb = rnorms[ri + 1]
  for i in range(npts):
   var j = (i + 1) % npts
   _quad_s(st, ra[i], ra[j], rb[j], rb[i], na[i], na[j], nb[j], nb[i], min_y)
 var bot_c = center + b * Vector3(0., -hy, 0.)
 var top_c = center + b * Vector3(0., hy, 0.)
 var up_d = b * Vector3(0., 1., 0.)
 var r0 = rings[0]
 var r3 = rings[3]
 for i in range(npts):
  var j = (i + 1) % npts
  _tri(st, bot_c, r0[j], r0[i], -up_d, min_y)
  _tri(st, top_c, r3[i], r3[j], up_d, min_y)

func _build_umbrella(s, pos, yaw, tilt_x, tilt_z, hex_candy, q):
 var ub = {}
 var st_c = _st(ub, s, hex_candy, 0.)
 var st_w = _st(ub, s, "f6efe4", 0.)
 var seg_p = 8
 var panels = 12
 if q == 0:
  seg_p = 6
  panels = 10
 _cyl(st_w, Vector3(0., 0., 0.), Vector3(0., 0.09, 0.), 0.15, 0.11, seg_p, true, true, 0.)
 var piv = Vector3(0., 0.06, 0.)
 var tb = Basis(Vector3.RIGHT, tilt_x) * Basis(Vector3.FORWARD, tilt_z)
 var p_top = piv + tb * Vector3(0., 2.16, 0.)
 _cyl(st_w, piv, p_top, 0.036, 0.028, seg_p, false, true, 0.)
 _cyl(st_w, piv + tb * Vector3(0., 1.56, 0.), piv + tb * Vector3(0., 1.66, 0.), 0.056, 0.056, seg_p, true, true, 0.)
 var rad = 1.24
 var h0 = 2.18
 var h_rim = 1.84
 var ts = [0., 0.34, 0.68, 1.]
 var thick = tb * Vector3(0., -0.015, 0.)
 var up_t = tb * Vector3(0., 1., 0.)
 for p in range(panels):
  var st_p = st_w
  if (p % 2) == 0:
   st_p = st_c
  var a0 = float(p) * TAU / float(panels)
  var a1 = float(p + 1) * TAU / float(panels)
  var am = (a0 + a1) * 0.5
  var pts0 = []
  var ptsm = []
  var pts1 = []
  for ri in range(4):
   var tv = ts[ri]
   var rv = rad * tv
   var hv = h0 - (h0 - h_rim) * pow(tv, 1.72)
   var puff = 0.022 * sin(tv * PI)
   pts0.append(piv + tb * Vector3(cos(a0) * rv, hv, sin(a0) * rv))
   ptsm.append(piv + tb * Vector3(cos(am) * (rv * 1.015), hv + puff, sin(am) * (rv * 1.015)))
   pts1.append(piv + tb * Vector3(cos(a1) * rv, hv, sin(a1) * rv))
  var apex = pts0[0]
  var mid_d = (tb * Vector3(cos(am) * 0.35, 0.94, sin(am) * 0.35)).normalized()
  _tri(st_p, apex, pts0[1], ptsm[1], mid_d, 0.)
  _tri(st_p, apex, ptsm[1], pts1[1], mid_d, 0.)
  _tri(st_p, apex + thick, ptsm[1] + thick, pts0[1] + thick, -mid_d, 0.)
  _tri(st_p, apex + thick, pts1[1] + thick, ptsm[1] + thick, -mid_d, 0.)
  for ri in range(1, 3):
   var out_u = (tb * Vector3(cos(am) * 0.48, 0.88, sin(am) * 0.48)).normalized()
   _quad(st_p, pts0[ri], pts0[ri + 1], ptsm[ri + 1], ptsm[ri], out_u, 0.)
   _quad(st_p, ptsm[ri], ptsm[ri + 1], pts1[ri + 1], pts1[ri], out_u, 0.)
   _quad(st_p, pts0[ri] + thick, ptsm[ri] + thick, ptsm[ri + 1] + thick, pts0[ri + 1] + thick, -out_u, 0.)
   _quad(st_p, ptsm[ri] + thick, pts1[ri] + thick, pts1[ri + 1] + thick, ptsm[ri + 1] + thick, -out_u, 0.)
  var v0 = piv + tb * Vector3(cos(a0) * (rad + 0.015), h_rim - 0.105, sin(a0) * (rad + 0.015))
  var vm = piv + tb * Vector3(cos(am) * (rad + 0.025), h_rim - 0.165, sin(am) * (rad + 0.025))
  var v1 = piv + tb * Vector3(cos(a1) * (rad + 0.015), h_rim - 0.105, sin(a1) * (rad + 0.015))
  var rad_d = (tb * Vector3(cos(am), -0.05, sin(am))).normalized()
  var in_off = rad_d * (-0.012)
  _quad(st_p, pts0[3], v0, vm, ptsm[3], rad_d, 0.)
  _quad(st_p, ptsm[3], vm, v1, pts1[3], rad_d, 0.)
  _quad(st_p, pts0[3] + in_off, ptsm[3] + in_off, vm + in_off, v0 + in_off, -rad_d, 0.)
  _quad(st_p, ptsm[3] + in_off, pts1[3] + in_off, v1 + in_off, vm + in_off, -rad_d, 0.)
  if (p % 2) == 0:
   var rib_a = piv + tb * Vector3(0., 1.62, 0.)
   var rib_b = piv + tb * Vector3(cos(a0) * (rad * 0.84), h_rim + 0.04, sin(a0) * (rad * 0.84))
   _cyl(st_w, rib_a, rib_b, 0.012, 0.01, 4, false, false, 0.)
 _ellipsoid(st_c, piv + tb * Vector3(0., h0 + 0.048, 0.), tb, 0.055, 0.068, 0.055, seg_p, 4, 0.)
 _cyl(st_w, piv + tb * Vector3(0., h0 - 0.01, 0.), piv + tb * Vector3(0., h0 + 0.015, 0.), 0.085, 0.07, seg_p, false, true, 0.)
 var mi = _commit_batch(ub, pos, 58. + float(q) * 18., 4., true)
 mi.rotation.y = yaw
 s.add_child(mi)
 s.trees.append([mi, Vector2(pos.x, pos.z)])
 s.obstacles.append([Vector2(pos.x, pos.z), 0.42 * 0.42])

func _add_lounger(batch, s, pos, yaw, hex_fabric, segs):
 var st_wood = _st(batch, s, "b87a52", 0.)
 var st_fab = _st(batch, s, hex_fabric, 0.)
 var st_cr = _st(batch, s, "f6efe4", 0.)
 var st_ir = _st(batch, s, "4a525a", 0.)
 var b = Basis(Vector3.UP, yaw)
 var sides = [-0.32, 0.32]
 for i in range(2):
  var sx = sides[i]
  var f_bot = pos + b * Vector3(sx, 0., 0.56)
  var f_top = pos + b * Vector3(sx, 0.27, 0.34)
  var m_bot = pos + b * Vector3(sx, 0., 0.28)
  var m_top = pos + b * Vector3(sx, 0.27, 0.54)
  var r_bot = pos + b * Vector3(sx, 0., -0.58)
  var r_top = pos + b * Vector3(sx, 0.27, -0.34)
  var b_bot = pos + b * Vector3(sx, 0., -0.26)
  var b_top = pos + b * Vector3(sx, 0.27, -0.56)
  _cyl(st_wood, f_bot, f_top, 0.02, 0.02, 5, true, true)
  _cyl(st_wood, m_bot, m_top, 0.02, 0.02, 5, true, true)
  _cyl(st_wood, r_bot, r_top, 0.02, 0.02, 5, true, true)
  _cyl(st_wood, b_bot, b_top, 0.02, 0.02, 5, true, true)
  _cyl(st_wood, pos + b * Vector3(sx, 0.27, 0.78), pos + b * Vector3(sx, 0.27, -0.20), 0.024, 0.024, 6, true, true)
  var bk_a = pos + b * Vector3(sx, 0.27, -0.18)
  var bk_b = pos + b * Vector3(sx, 0.80, -0.78)
  _cyl(st_wood, bk_a, bk_b, 0.022, 0.022, 6, true, true)
  var prop_a = pos + b * Vector3(sx, 0.27, -0.64)
  var prop_b = pos + b * Vector3(sx, 0.56, -0.51)
  _cyl(st_wood, prop_a, prop_b, 0.016, 0.016, 5, true, true)
  _cyl(st_ir, pos + b * Vector3(sx - 0.024, 0.14, 0.44), pos + b * Vector3(sx + 0.024, 0.14, 0.44), 0.014, 0.014, 5, true, true)
  _cyl(st_ir, pos + b * Vector3(sx - 0.024, 0.14, -0.44), pos + b * Vector3(sx + 0.024, 0.14, -0.44), 0.014, 0.014, 5, true, true)
 _cyl(st_wood, pos + b * Vector3(-0.34, 0.27, 0.78), pos + b * Vector3(0.34, 0.27, 0.78), 0.024, 0.024, 6, true, true)
 _cyl(st_wood, pos + b * Vector3(-0.34, 0.27, -0.64), pos + b * Vector3(0.34, 0.27, -0.64), 0.02, 0.02, 6, true, true)
 _cyl(st_wood, pos + b * Vector3(-0.34, 0.80, -0.78), pos + b * Vector3(0.34, 0.80, -0.78), 0.024, 0.024, 6, true, true)
 _round_box(st_fab, pos + b * Vector3(0., 0.315, 0.29), b, 0.58, 0.072, 0.96, 0.06)
 _round_box(st_cr, pos + b * Vector3(-0.18, 0.322, 0.29), b, 0.075, 0.068, 0.94, 0.02)
 _round_box(st_cr, pos + b * Vector3(0.18, 0.322, 0.29), b, 0.075, 0.068, 0.94, 0.02)
 var bk_ang = atan2(0.53, 0.60)
 var b_bk = b * Basis(Vector3.RIGHT, bk_ang)
 var bk_c = pos + b * Vector3(0., 0.555, -0.46)
 _round_box(st_fab, bk_c, b_bk, 0.58, 0.072, 0.78, 0.06)
 _round_box(st_cr, bk_c + b_bk * Vector3(-0.18, 0.006, 0.), b_bk, 0.075, 0.068, 0.76, 0.02)
 _round_box(st_cr, bk_c + b_bk * Vector3(0.18, 0.006, 0.), b_bk, 0.075, 0.068, 0.76, 0.02)
 var pil_a = pos + b * Vector3(-0.22, 0.72, -0.61)
 var pil_b = pos + b * Vector3(0.22, 0.72, -0.61)
 _cyl(st_cr, pil_a, pil_b, 0.062, 0.062, segs, false, false)
 _ellipsoid(st_cr, pil_a, b, 0.045, 0.062, 0.062, segs, 4)
 _ellipsoid(st_cr, pil_b, b, 0.045, 0.062, 0.062, segs, 4)
 var c1 = pos + b * Vector3(0., 0., 0.38)
 var c2 = pos + b * Vector3(0., 0., -0.38)
 s.obstacles.append([Vector2(c1.x, c1.z), 0.46 * 0.46])
 s.obstacles.append([Vector2(c2.x, c2.z), 0.46 * 0.46])

func _add_towel(batch, s, pos, yaw, hex_candy, hex_acc, segs):
 var st_c = _st(batch, s, hex_candy, 0.)
 var st_w = _st(batch, s, "f6efe4", 0.)
 var st_a = _st(batch, s, hex_acc, 0.)
 var b = Basis(Vector3.UP, yaw)
 var bands = [
  [-0.75, 0.24, st_w],
  [-0.48, 0.30, st_c],
  [0.0, 0.66, st_w],
  [0.48, 0.30, st_c],
  [0.75, 0.24, st_w]
 ]
 for i in range(bands.size()):
  var bd = bands[i]
  _round_box(bd[2], pos + b * Vector3(bd[0], 0.015, 0.), b, bd[1], 0.022, 0.94, 0.02)
 for side in range(2):
  var sx = -0.89
  if side == 1:
   sx = 0.89
  for k in range(5):
   var sz = -0.36 + float(k) * 0.18
   _box(st_w, pos + b * Vector3(sx, 0.012, sz), b, Vector3(0.06, 0.014, 0.035))
 var pc = pos + b * Vector3(0.60, 0.075, 0.)
 _ellipsoid(st_w, pc, b, 0.14, 0.062, 0.28, segs, 4)
 _box(st_a, pos + b * Vector3(0.60, 0.076, 0.), b, Vector3(0.285, 0.025, 0.07))
 var f1 = pos + b * Vector3(-0.72, 0.016, 0.60)
 var f2 = pos + b * Vector3(-0.62, 0.016, 0.72)
 var bf1 = Basis(Vector3.UP, yaw + 0.35)
 var bf2 = Basis(Vector3.UP, yaw + 0.12)
 _round_box(st_a, f1, bf1, 0.22, 0.022, 0.095, 0.035)
 _round_box(st_a, f2, bf2, 0.22, 0.022, 0.095, 0.035)

func _add_boardwalk(batch, s):
 var st_w = _st(batch, s, "b87a52", 0.)
 var st_d = _st(batch, s, "c59e6a", 0.)
 _box(st_d, Vector3(-14.0, FLOOR_Y + 0.008, -49.05), Basis.IDENTITY, Vector3(5.6, 0.016, 0.12))
 _box(st_d, Vector3(-14.0, FLOOR_Y + 0.008, -46.95), Basis.IDENTITY, Vector3(5.6, 0.016, 0.12))
 for i in range(14):
  var px = -11.45 - float(i) * 0.40
  var jit_y = sin(float(i) * 1.7) * 0.02
  var st_p = st_w
  if (i % 3) == 1:
   st_p = st_d
  var bp = Basis(Vector3.UP, jit_y)
  _round_box(st_p, Vector3(px, FLOOR_Y + 0.014, -48.0), bp, 0.29, 0.024, 2.52, 0.03)

func _add_surf_rack(batch, s, pos, yaw, segs):
 var st_w = _st(batch, s, "b87a52", 0.)
 var st_tile = _st(batch, s, "b85d46", 0.)
 var st_grn = _st(batch, s, "68b892", 0.)
 var st_cr = _st(batch, s, "f6efe4", 0.)
 var st_cor = _st(batch, s, "e86f68", 0.)
 var st_yel = _st(batch, s, "f2ca62", 0.)
 var st_ir = _st(batch, s, "4a525a", 0.)
 var st_gl = _st(batch, s, "ffcf7d", 2.2)
 var b = Basis(Vector3.UP, yaw)
 _cyl(st_w, pos + b * Vector3(-0.52, 0., 0.), pos + b * Vector3(-0.52, 1.74, 0.), 0.048, 0.042, 6, true, true)
 _cyl(st_w, pos + b * Vector3(0.52, 0., 0.), pos + b * Vector3(0.52, 1.74, 0.), 0.048, 0.042, 6, true, true)
 _box(st_w, pos + b * Vector3(0., 0.12, 0.), b, Vector3(1.18, 0.07, 0.14))
 _box(st_w, pos + b * Vector3(0., 0.92, 0.), b, Vector3(1.16, 0.06, 0.08))
 _round_box(st_cr, pos + b * Vector3(0., 1.38, 0.), b, 0.96, 0.34, 0.06, 0.03)
 _box(st_grn, pos + b * Vector3(0., 1.56, 0.), b, Vector3(1.12, 0.055, 0.12))
 var r_l = b * Basis(Vector3.RIGHT, 0.42)
 var r_r = b * Basis(Vector3.RIGHT, -0.42)
 _round_box(st_tile, pos + b * Vector3(0., 1.74, 0.17), r_l, 1.24, 0.06, 0.38, 0.025)
 _round_box(st_tile, pos + b * Vector3(0., 1.74, -0.17), r_r, 1.24, 0.06, 0.38, 0.025)
 _cyl(st_tile, pos + b * Vector3(-0.62, 1.83, 0.), pos + b * Vector3(0.62, 1.83, 0.), 0.042, 0.042, 6, true, true)
 _cyl(st_w, pos + b * Vector3(0.52, 1.56, 0.), pos + b * Vector3(0.88, 1.56, 0.), 0.024, 0.02, 5, true, true)
 var l_pos = pos + b * Vector3(0.82, 1.40, 0.)
 _cyl(st_ir, pos + b * Vector3(0.82, 1.56, 0.), pos + b * Vector3(0.82, 1.48, 0.), 0.01, 0.01, 4, true, true)
 _cyl(st_ir, l_pos + Vector3(0., 0.06, 0.), l_pos + Vector3(0., 0.10, 0.), 0.075, 0.03, 6, true, true)
 _ellipsoid(st_gl, l_pos, b, 0.062, 0.075, 0.062, segs, 4)
 _cyl(st_ir, l_pos + Vector3(0., -0.09, 0.), l_pos + Vector3(0., -0.06, 0.), 0.045, 0.065, 6, true, true)
 _add_surfboard(st_grn, st_cr, pos + b * Vector3(-0.22, 0.80, 0.22), b * Basis(Vector3.RIGHT, -0.22) * Basis(Vector3.FORWARD, 0.08))
 _add_surfboard(st_cr, st_cor, pos + b * Vector3(0.24, 0.80, 0.22), b * Basis(Vector3.RIGHT, -0.24) * Basis(Vector3.FORWARD, -0.10))
 _box(st_yel, pos + b * Vector3(0.24, 0.84, 0.22), b * Basis(Vector3.RIGHT, -0.24) * Basis(Vector3.FORWARD, -0.10), Vector3(0.41, 0.12, 0.078))
 s.obstacles.append([Vector2(pos.x, pos.z), 0.86 * 0.86])

func _add_surfboard(st_body, st_stripe, center, b):
 var rings = []
 var rnorms = []
 var stations = 7
 var sec = 8
 for si in range(stations + 1):
  var t = -1. + 2. * float(si) / float(stations)
  var ly = t * 0.78
  var env = pow(maxf(0.03, 1. - t * t), 0.55)
  var hw = 0.22 * env * (1. + 0.12 * t)
  var ht = 0.032 * maxf(0.35, env)
  var rock = 0.04 * t * t
  var ring = []
  var rn = []
  for k in range(sec):
   var a = float(k) * TAU / float(sec)
   var px = cos(a) * hw
   var pz = sin(a) * ht + rock
   ring.append(center + b * Vector3(px, ly, pz))
   rn.append((b * Vector3(cos(a) / maxf(hw, 0.01), t * 0.25, sin(a) / maxf(ht, 0.01))).normalized())
  rings.append(ring)
  rnorms.append(rn)
 for si in range(stations):
  var r0 = rings[si]
  var r1 = rings[si + 1]
  var n0 = rnorms[si]
  var n1 = rnorms[si + 1]
  for k in range(sec):
   var kn = (k + 1) % sec
   var st_u = st_body
   if k == 1 or k == 2 or k == 5 or k == 6:
    st_u = st_stripe
   _quad_s(st_u, r0[k], r0[kn], r1[kn], r1[k], n0[k], n0[kn], n1[kn], n1[k])

func _add_side_table(batch, s, pos, yaw, hex_cup, has_lantern, segs):
 var st_w = _st(batch, s, "b87a52", 0.)
 var st_ir = _st(batch, s, "4a525a", 0.)
 var st_gl = _st(batch, s, "ffcf7d", 2.2)
 var st_cup = _st(batch, s, hex_cup, 0.)
 var st_cr = _st(batch, s, "f6efe4", 0.)
 var b = Basis(Vector3.UP, yaw)
 _cyl(st_w, pos + Vector3(0., 0.34, 0.), pos + Vector3(0., 0.385, 0.), 0.27, 0.28, segs, true, true)
 for i in range(3):
  var a = yaw + float(i) * TAU / 3.
  var p_bot = pos + Vector3(cos(a) * 0.21, 0., sin(a) * 0.21)
  var p_top = pos + Vector3(cos(a) * 0.13, 0.35, sin(a) * 0.13)
  _cyl(st_w, p_bot, p_top, 0.02, 0.022, 5, true, true)
 if has_lantern:
  var lp = pos + b * Vector3(-0.07, 0.385, 0.03)
  _cyl(st_ir, lp, lp + Vector3(0., 0.028, 0.), 0.068, 0.062, 6, true, true)
  _cyl(st_gl, lp + Vector3(0., 0.028, 0.), lp + Vector3(0., 0.155, 0.), 0.052, 0.056, 6, false, false)
  _cyl(st_ir, lp + Vector3(0., 0.155, 0.), lp + Vector3(0., 0.205, 0.), 0.078, 0.024, 6, true, true)
 var cp = pos + b * Vector3(0.11, 0.385, -0.05)
 _cyl(st_cup, cp, cp + Vector3(0., 0.115, 0.), 0.032, 0.042, 6, true, true)
 _cyl(st_cr, cp + Vector3(0., 0.11, 0.), cp + Vector3(0.025, 0.175, 0.01), 0.006, 0.006, 4, false, true)
 s.obstacles.append([Vector2(pos.x, pos.z), 0.36 * 0.36])

func _add_sandcastle(batch, s, pos, yaw, segs):
 var st_s = _st(batch, s, "dfbe8c", 0.)
 var st_d = _st(batch, s, "c59e6a", 0.)
 var st_cor = _st(batch, s, "e86f68", 0.)
 var st_yel = _st(batch, s, "f2ca62", 0.)
 var st_cr = _st(batch, s, "f6efe4", 0.)
 var b = Basis(Vector3.UP, yaw)
 _cyl(st_s, pos, pos + Vector3(0., 0.13, 0.), 0.94, 0.72, segs, false, true)
 _round_box(st_s, pos + Vector3(0., 0.34, 0.), b, 0.62, 0.44, 0.62, 0.09)
 _cyl(st_s, pos + Vector3(0., 0.54, 0.), pos + Vector3(0., 0.74, 0.), 0.20, 0.17, segs, false, true)
 _cyl(st_d, pos + Vector3(0., 0.73, 0.), pos + Vector3(0., 0.96, 0.), 0.21, 0.015, segs, true, true)
 _add_flag(st_cr, st_cor, pos + Vector3(0., 0.94, 0.), b, 0.22)
 var offs = [
  Vector3(-0.32, 0., -0.32),
  Vector3(0.32, 0., -0.32),
  Vector3(0.32, 0., 0.32),
  Vector3(-0.32, 0., 0.32)
 ]
 for i in range(4):
  var tp = pos + b * offs[i]
  var th = 0.50 + float(i % 2) * 0.06
  _cyl(st_s, tp + Vector3(0., 0.06, 0.), tp + Vector3(0., th, 0.), 0.175, 0.145, segs, false, true)
  _cyl(st_d, tp + Vector3(0., th - 0.01, 0.), tp + Vector3(0., th + 0.19, 0.), 0.175, 0.015, segs, true, true)
  if (i % 2) == 0:
   _add_flag(st_cr, st_yel, tp + Vector3(0., th + 0.17, 0.), b, 0.16)
 for i in range(4):
  var ma = float(i) * PI * 0.5
  var mp = pos + b * Vector3(cos(ma) * 0.26, 0.58, sin(ma) * 0.26)
  _round_box(st_s, mp, b, 0.13, 0.10, 0.13, 0.03)
 _round_box(st_d, pos + b * Vector3(0., 0.24, 0.31), b, 0.18, 0.22, 0.05, 0.05)
 _round_box(st_d, pos + b * Vector3(0.31, 0.39, 0.), b, 0.05, 0.12, 0.11, 0.03)
 _round_box(st_d, pos + b * Vector3(-0.31, 0.39, 0.), b, 0.05, 0.12, 0.11, 0.03)
 s.obstacles.append([Vector2(pos.x, pos.z), 1.05 * 1.05])

func _add_flag(st_pole, st_cloth, base, b, h):
 _cyl(st_pole, base, base + Vector3(0., h, 0.), 0.008, 0.006, 4, false, true)
 var a = base + Vector3(0., h, 0.)
 var c = base + Vector3(0., h - 0.085, 0.)
 var tip = base + b * Vector3(0.14, h - 0.042, 0.02)
 var n = b * Vector3(0., 0., 1.)
 _tri(st_cloth, a, tip, c, n)
 _tri(st_cloth, a, c, tip, -n)

func _add_bucket_shovel(batch, s, pos, yaw, segs):
 var st_r = _st(batch, s, "b85d46", 0.)
 var st_cr = _st(batch, s, "f6efe4", 0.)
 var st_y = _st(batch, s, "f2ca62", 0.)
 var b = Basis(Vector3.UP, yaw)
 _cyl(st_r, pos, pos + Vector3(0., 0.21, 0.), 0.105, 0.14, segs, true, true)
 _cyl(st_cr, pos + Vector3(0., 0.195, 0.), pos + Vector3(0., 0.225, 0.), 0.146, 0.148, segs, true, true)
 var sp0 = pos + b * Vector3(0.24, 0.02, 0.05)
 var sp1 = pos + b * Vector3(0.12, 0.28, -0.02)
 _cyl(st_y, sp0, sp1, 0.014, 0.014, 5, true, true)
 _round_box(st_y, sp0 + b * Vector3(0.03, 0.015, 0.01), b * Basis(Vector3.FORWARD, -0.55), 0.11, 0.022, 0.085, 0.025)

func _add_cooler(batch, s, pos, yaw):
 var st_bl = _st(batch, s, "66a8d6", 0.)
 var st_cr = _st(batch, s, "f6efe4", 0.)
 var st_ir = _st(batch, s, "4a525a", 0.)
 var b = Basis(Vector3.UP, yaw)
 _round_box(st_bl, pos + Vector3(0., 0.18, 0.), b, 0.56, 0.36, 0.34, 0.05)
 _round_box(st_cr, pos + Vector3(0., 0.385, 0.), b, 0.59, 0.075, 0.37, 0.04)
 _box(st_ir, pos + b * Vector3(0., 0.32, 0.18), b, Vector3(0.08, 0.06, 0.025))
 _cyl(st_cr, pos + b * Vector3(-0.30, 0.36, 0.), pos + b * Vector3(-0.30, 0.49, 0.), 0.015, 0.015, 5, true, true)
 _cyl(st_cr, pos + b * Vector3(0.30, 0.36, 0.), pos + b * Vector3(0.30, 0.49, 0.), 0.015, 0.015, 5, true, true)
 _cyl(st_cr, pos + b * Vector3(-0.30, 0.49, 0.), pos + b * Vector3(0.30, 0.49, 0.), 0.016, 0.016, 5, true, true)
 s.obstacles.append([Vector2(pos.x, pos.z), 0.38 * 0.38])

func _add_lifebuoy(batch, s, pos, yaw, tilt, q):
 var st_r = _st(batch, s, "e86f68", 0.)
 var st_w = _st(batch, s, "f6efe4", 0.)
 var maj = 16
 var mn = 8
 if q == 0:
  maj = 12
  mn = 6
 var rad = 0.28
 var tr = 0.082
 var b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
 var cy = pos.y + rad * absf(sin(tilt)) + tr
 var c = Vector3(pos.x, cy, pos.z)
 for i in range(maj):
  var st_u = st_w
  if ((i / 2) % 2) == 0:
   st_u = st_r
  var a0 = float(i) * TAU / float(maj)
  var a1 = float(i + 1) * TAU / float(maj)
  var c0 = Vector3(cos(a0), 0., sin(a0))
  var c1 = Vector3(cos(a1), 0., sin(a1))
  for j in range(mn):
   var b0 = float(j) * TAU / float(mn)
   var b1 = float(j + 1) * TAU / float(mn)
   var n00 = c0 * cos(b0) + Vector3(0., sin(b0), 0.)
   var n01 = c0 * cos(b1) + Vector3(0., sin(b1), 0.)
   var n10 = c1 * cos(b0) + Vector3(0., sin(b0), 0.)
   var n11 = c1 * cos(b1) + Vector3(0., sin(b1), 0.)
   var p00 = c + b * (c0 * rad + n00 * tr)
   var p01 = c + b * (c0 * rad + n01 * tr)
   var p10 = c + b * (c1 * rad + n10 * tr)
   var p11 = c + b * (c1 * rad + n11 * tr)
   _quad_s(st_u, p00, p10, p11, p01, b * n00, b * n10, b * n11, b * n01)

func _add_beach_ball(batch, s, pos, rad, yaw, q):
 var hexes = ["e86f68", "f6efe4", "66a8d6", "f6efe4", "f2ca62", "f6efe4"]
 var rings = 6
 if q == 0:
  rings = 5
 var b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.48) * Basis(Vector3.FORWARD, 0.32)
 var c = Vector3(pos.x, pos.y + rad, pos.z)
 for si in range(6):
  var st_u = _st(batch, s, hexes[si], 0.)
  var a0 = float(si) * TAU / 6.
  var a1 = float(si + 1) * TAU / 6.
  var am = (a0 + a1) * 0.5
  var angs = [a0, am, a1]
  for ri in range(rings):
   var p0 = -PI * 0.5 + float(ri) * PI / float(rings)
   var p1 = -PI * 0.5 + float(ri + 1) * PI / float(rings)
   for k in range(2):
    var th0 = angs[k]
    var th1 = angs[k + 1]
    var d00 = Vector3(cos(p0) * cos(th0), sin(p0), cos(p0) * sin(th0))
    var d01 = Vector3(cos(p0) * cos(th1), sin(p0), cos(p0) * sin(th1))
    var d10 = Vector3(cos(p1) * cos(th0), sin(p1), cos(p1) * sin(th0))
    var d11 = Vector3(cos(p1) * cos(th1), sin(p1), cos(p1) * sin(th1))
    var v00 = c + b * (d00 * rad)
    var v01 = c + b * (d01 * rad)
    var v10 = c + b * (d10 * rad)
    var v11 = c + b * (d11 * rad)
    if ri == 0:
     _tri_s(st_u, v00, v11, v10, b * d00, b * d11, b * d10)
    elif ri == rings - 1:
     _tri_s(st_u, v00, v01, v10, b * d00, b * d01, b * d10)
    else:
     _quad_s(st_u, v00, v01, v11, v10, b * d00, b * d01, b * d11, b * d10)
 var st_w = _st(batch, s, "f6efe4", 0.)
 _ellipsoid(st_w, c + b * Vector3(0., rad * 0.96, 0.), b, rad * 0.22, rad * 0.08, rad * 0.22, 6, 3)

func _add_driftwood(batch, s, pos, yaw, segs):
 var st_d = _st(batch, s, "c59e6a", 0.)
 var b = Basis(Vector3.UP, yaw)
 var pts = [
  [Vector3(-0.92, 0.13, 0.08), 0.125],
  [Vector3(-0.32, 0.145, -0.02), 0.14],
  [Vector3(0.30, 0.135, 0.04), 0.125],
  [Vector3(0.92, 0.105, -0.05), 0.085]
 ]
 for i in range(3):
  var a = pos + b * pts[i][0]
  var c = pos + b * pts[i + 1][0]
  _cyl(st_d, a, c, pts[i][1], pts[i + 1][1], segs, i == 0, i == 2)
 var br_a = pos + b * Vector3(0.18, 0.15, 0.03)
 var br_b = pos + b * Vector3(0.56, 0.29, 0.28)
 _cyl(st_d, br_a, br_b, 0.068, 0.038, 6, false, true)
 var o1 = pos + b * Vector3(-0.42, 0., 0.)
 var o2 = pos + b * Vector3(0.42, 0., 0.)
 s.obstacles.append([Vector2(o1.x, o1.z), 0.36 * 0.36])
 s.obstacles.append([Vector2(o2.x, o2.z), 0.36 * 0.36])

func _add_starfish(batch, s, pos, yaw, rad, hex):
 var st = _st(batch, s, hex, 0.)
 var apex = pos + Vector3(0., 0.052, 0.)
 var up = Vector3(0., 1., 0.)
 var pts = []
 var base = []
 for i in range(10):
  var a = yaw + float(i) * TAU / 10.
  var rv = rad * 0.42
  var hv = 0.026
  if (i % 2) == 0:
   rv = rad
   hv = 0.014
  pts.append(pos + Vector3(cos(a) * rv, hv, sin(a) * rv))
  base.append(pos + Vector3(cos(a) * (rv * 1.03), 0., sin(a) * (rv * 1.03)))
 for i in range(10):
  var j = (i + 1) % 10
  var mid_o = (pts[i] + pts[j]) * 0.5 - pos
  var out_n = Vector3(mid_o.x, 0.08, mid_o.z).normalized()
  _tri(st, apex, pts[i], pts[j], up)
  _quad(st, pts[i], base[i], base[j], pts[j], out_n)

func _add_scallop(batch, s, pos, yaw, rad, hex):
 var st = _st(batch, s, hex, 0.)
 var b = Basis(Vector3.UP, yaw)
 var hinge = pos + b * Vector3(0., 0.016, -rad * 0.52)
 var up = Vector3(0., 1., 0.)
 var ribs = 6
 var rim = []
 var rim_b = []
 for i in range(ribs + 1):
  var a = -1.05 + float(i) * (2.10 / float(ribs))
  var h_wave = 0.012 + float(i % 2) * 0.011
  var px = sin(a) * rad
  var pz = cos(a) * rad - rad * 0.48
  rim.append(pos + b * Vector3(px, h_wave, pz))
  rim_b.append(pos + b * Vector3(px * 1.02, 0., pz * 1.02))
 var dome = pos + b * Vector3(0., 0.044, -rad * 0.08)
 for i in range(ribs):
  _tri(st, hinge, dome, rim[i], up)
  _tri(st, dome, rim[i + 1], rim[i], up)
  var out_n = ((rim[i] + rim[i + 1]) * 0.5 - pos).normalized()
  _quad(st, rim[i], rim_b[i], rim_b[i + 1], rim[i + 1], out_n)

func _add_conch(batch, s, pos, yaw, len_v, hex):
 var st = _st(batch, s, hex, 0.)
 var b = Basis(Vector3.UP, yaw)
 var r_base = len_v * 0.32
 var p0 = pos + b * Vector3(-len_v * 0.45, r_base, 0.)
 var p1 = pos + b * Vector3(-len_v * 0.08, r_base * 1.05, 0.008)
 var p2 = pos + b * Vector3(len_v * 0.25, r_base * 0.72, -0.006)
 var p3 = pos + b * Vector3(len_v * 0.52, r_base * 0.35, 0.)
 _cyl(st, p0, p1, r_base * 0.75, r_base, 6, true, false)
 _cyl(st, p1, p2, r_base, r_base * 0.58, 6, false, false)
 _cyl(st, p2, p3, r_base * 0.58, 0.008, 6, false, true)

func _add_pebble_cluster(batch, s, pos, seed_a, segs):
 var st_g = _st(batch, s, "c59e6a", 0.)
 var st_w = _st(batch, s, "f6efe4", 0.)
 for i in range(3):
  var a = seed_a + float(i) * 2.15
  var d = 0.14 + float(i) * 0.12
  var rx = 0.09 + float((i + 1) % 3) * 0.035
  var ry = 0.045 + float(i % 2) * 0.02
  var rz = rx * 0.78
  var cp = pos + Vector3(cos(a) * d, ry * 0.85, sin(a) * d)
  var st_u = st_g
  if i == 1:
   st_u = st_w
  _ellipsoid(st_u, cp, Basis(Vector3.UP, a), rx, ry, rz, segs, 3)
