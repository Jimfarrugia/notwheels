class_name Track
extends RefCounted
## A closed toy track: an evenly sampled centre line, and the plastic built around it.
## World scale is 1 unit = 10 cm.

const STEP := 0.1
const PIECE := 6.0        # length of one plastic section
const GAP := 0.004         # left open at each end of a section
const LANE := 0.52        # inner width of one lane
const RAIL := 0.05
const RAIL_H := 0.13
const BASE := 0.04
const LONGEST_JUMP := 30.0   # no car is still in the air this far past a gap's edge. With the rocket on it's about 20

var pos := PackedVector3Array()
var fwd := PackedVector3Array()
var up := PackedVector3Array()
var bend := PackedVector3Array()  # how sharply the path curves (1 / radius), pointing to the inside of the curve
var length := 0.0
var ridges: Array[Ridge] = []   # where a car going too fast takes off. With any, cars that come off may also land back on it. Only on the Roof

var gaps: Array[Gap] = []       # holes in the track, in the order they come. See jump()

# Raw path while drawing; bank is in radians, positive leans into a right turn.
var _p := PackedVector3Array()
var _u := PackedVector3Array()
var _b := PackedFloat32Array()
var _holes: Array[Vector2i] = []   # the first point of each gap, and the first one after it


func line(a: Vector3, b: Vector3, bank := 0.0) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / STEP))
	for i in n:
		var t := float(i) / n
		_add(Vector3(lerpf(a.x, b.x, t), lerpf(a.y, b.y, smoothstep(0, 1, t)), lerpf(a.z, b.z, t)), Vector3.UP, bank)


## Flat arc from angle a0 to a1 (degrees, measured from +X towards +Z), height easing from y0 to y1.
func arc(cx: float, cz: float, r: float, a0: float, a1: float, y0: float, y1: float, bank: float) -> void:
	var n := roundi(deg_to_rad(absf(a1 - a0)) * r / STEP)
	for i in n:
		var t := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, t))
		_add(Vector3(cx + cos(a) * r, lerpf(y0, y1, smoothstep(0, 1, t)), cz + sin(a) * r), Vector3.UP, deg_to_rad(bank))


## Vertical loop for a car travelling `ahead`, drifting to the right by shift so the exit clears the entry, and coming out this much lower.
func loop(entry: Vector3, r: float, shift: float, lower := 0.0, ahead := Vector3.RIGHT) -> void:
	var n := roundi(TAU * r / STEP)
	var right := ahead.cross(Vector3.UP)
	for i in n:
		var t := float(i) / n
		var a := t * TAU
		var gone := smoothstep(0, 1, t)
		_add(entry + ahead * (sin(a) * r) + Vector3.UP * ((1 - cos(a)) * r - gone * lower) + right * (gone * shift), ahead * -sin(a) + Vector3.UP * cos(a), 0.0)


## A jump, straight ahead from a to b: a ramp this long and high that gets steeper up to its edge, a gap this long, and from the
## same height a way down to b that gets flatter. Lengths are over the ground. Before the next bend or loop, leave room for the longest flight.
## tools/test_jumps.gd says what each jump of a level needs, and whether it has it.
func jump(a: Vector3, b: Vector3, ramp: float, high: float, gap: float) -> void:
	var ahead := (b - a) * Vector3(1, 0, 1)
	var long := ahead.length()
	var down := long - ramp - gap
	var top := a.y + high
	var climb := 2 * high / ramp * gap                # how steep either edge is, over the length of the gap
	var drop := -2 * (top - b.y) / down * gap
	var n := roundi(long / STEP)
	for i in n:
		var x := long * i / n
		var y := a.y + high * (x / ramp) ** 2
		if x >= ramp + gap:
			y = b.y + (top - b.y) * ((long - x) / down) ** 2
		elif x >= ramp:   # an arch from edge to edge, close to how a car flies over that only just makes it
			var t := (x - ramp) / gap
			y = top + t * (1 - t) * ((1 - t) * climb - t * drop)
		if x >= ramp and (i == 0 or long * (i - 1) / n < ramp):
			_holes.append(Vector2i(_p.size(), _p.size() + roundi(gap / long * n)))
		_add(Vector3(a.x, y, a.z) + ahead * (x / long), Vector3.UP, 0.0)


func _add(p: Vector3, u: Vector3, bank: float) -> void:
	_p.append(p)
	_u.append(u)
	_b.append(bank)


## Smooth the drawn path so bends ease in and out, then resample it evenly.
## A wider track needs its lean eased in over a longer distance (ease), or the outer lanes meet a ramp.
func finish(lanes := 2, ease := 10) -> void:
	var n := _p.size()
	for i in n:  # lean, lifting the centre so the low edge never sinks below the path
		var f := (_p[(i + 1) % n] - _p[posmod(i - 1, n)]).normalized()
		_u[i] = _u[i].rotated(f, _b[i])
		_p[i] += Vector3.UP * absf(sin(_b[i])) * (LANE + RAIL) * lanes / 2
	var sp := _smooth(_p, 7)
	var su := _smooth(_u, ease)
	var total := 0.0
	for i in n:
		total += sp[i].distance_to(sp[(i + 1) % n])
	var count := roundi(total / STEP)
	var want := total / count
	var walked := 0.0
	var along := []   # how far along the track each drawn point is
	for i in n:
		along.append(walked)
		var a := sp[i]
		var b := sp[(i + 1) % n]
		var d := a.distance_to(b)
		while pos.size() < count and pos.size() * want <= walked + d:
			var t := (pos.size() * want - walked) / d
			pos.append(a.lerp(b, t))
			up.append(su[i].lerp(su[(i + 1) % n], t))
		walked += d
	length = total
	for i in count:
		var f := (pos[(i + 1) % count] - pos[posmod(i - 1, count)]).normalized()
		fwd.append(f)
		up[i] = (up[i] - f * up[i].dot(f)).normalized()
	for i in count:
		bend.append((fwd[(i + 2) % count] - fwd[posmod(i - 2, count)]) / (4 * want))
	for hole in _holes:
		gaps.append(Gap.new(self, along[hole.x], along[hole.y % n]))


static func _smooth(v: PackedVector3Array, sigma: int) -> PackedVector3Array:
	var n := v.size()
	var out := PackedVector3Array()
	out.resize(n)
	var w := PackedFloat32Array()
	var sum := 0.0
	for k in range(-sigma * 3, sigma * 3 + 1):
		w.append(exp(-0.5 * k * k / float(sigma * sigma)))
		sum += w[-1]
	for i in n:
		var acc := Vector3.ZERO
		for k in w.size():
			acc += v[posmod(i + k - sigma * 3, n)] * w[k]
		out[i] = acc / sum
	return out


## Pose on the track surface at distance s, moved sideways by offset. -Z is forward.
func pose(s: float, offset := 0.0) -> Transform3D:
	var n := pos.size()
	var x := fposmod(s, length) / length * n
	var i := int(x) % n
	var j := (i + 1) % n
	var t := x - int(x)
	var f := fwd[i].lerp(fwd[j], t).normalized()
	var u := up[i].lerp(up[j], t).normalized()
	var r := f.cross(u).normalized()
	return Transform3D(Basis(r, r.cross(f), -f), pos[i].lerp(pos[j], t) + r * offset)


func bend_at(s: float) -> Vector3:
	return bend[int(fposmod(s, length) / length * bend.size()) % bend.size()]


## The fastest a car can go here without taking off.
func take_off_speed(s: float) -> float:
	if ridge_at(s):
		var u := pose(s).basis.y
		var falls := -bend_at(s).dot(u)
		return sqrt(RaceCar.GRAVITY * u.y / falls) if falls > 0 else INF
	return INF


func ridge_at(s: float) -> Ridge:
	var at := fposmod(s, length)
	for ridge in ridges:
		if at > ridge.from and at < ridge.to:
			return ridge
	return null


class Ridge:
	var from: float      # along the track
	var to: float
	var kick: Vector2    # least and most that it throws a car upwards, for each unit of speed
	var dive: float      # how fast the car's nose drops as it takes off, in radians a second

	func _init(begins: float, ends: float, throws: Vector2, drops: float) -> void:
		from = begins
		to = ends
		kick = throws
		dive = drops


## Nothing is built between its two ends, which are plain cuts. To dress them up, a level's build script can put things at
## pose(from) and pose(to).
class Gap:
	var from: float      # along the track
	var to: float
	var edge: Transform3D   # where cars take off
	var steep: float     # how much they climb there for each unit ahead
	var slowest: float   # a car that leaves the edge at this speed or above always lands on the other side

	func _init(track: Track, begins: float, ends: float) -> void:
		from = begins
		to = ends
		edge = track.pose(from)
		steep = -edge.basis.z.y / edge.basis.y.y
		for s: float in [to, to + ToyCar.LENGTH / 2]:   # its back wheels have to get there too
			var at := track.pose(s).origin
			var far := Track._over_ground(edge.origin, at)
			var room := edge.origin.y + far * steep - at.y
			slowest = maxf(slowest, far * sqrt(RaceCar.GRAVITY / 2 / room) / edge.basis.y.y if room > 0 else INF)
		if slowest >= RaceCar.TOP_SPEED:
			push_error("No car is fast enough for the gap at %.0f" % from)


static func _over_ground(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func gap_at(s: float) -> Gap:
	var at := fposmod(s, length)
	for gap in gaps:
		if at > gap.from and at < gap.to:
			return gap
	return null


## Is there plastic here, and this far to either side?
func is_whole(s: float, reach: float) -> bool:
	return gaps.all(func(gap: Gap) -> bool: return fposmod(s + reach - gap.from, length) > gap.to - gap.from + 2 * reach)


## Of a car that jumped the last gap and passes here at this speed: how high above the track it is, and how much it climbs for each
## unit ahead. It needs nothing else, because nothing speeds a car up or slows it down in the air. Zero or below, it has landed.
func flight(s: float, speed: float) -> Vector2:
	var gap: Gap = null
	for each in gaps:
		if fposmod(s - each.from, length) < (fposmod(s - gap.from, length) if gap else LONGEST_JUMP):
			gap = each
	if not gap:
		return Vector2.ZERO
	var here := pose(s)
	var far := _over_ground(gap.edge.origin, here.origin)
	var ahead := maxf(speed * here.basis.y.y, 0.01)   # its speed over the ground
	var falls := RaceCar.GRAVITY * far / (ahead * ahead)
	return Vector2(gap.edge.origin.y + far * (gap.steep - falls / 2) - here.origin.y, gap.steep - falls)


## From the centre line to the outside edge of the plastic.
static func half_width(lanes: int) -> float:
	return (lanes * LANE + (lanes - 1) * RAIL) / 2 + RAIL * 1.25


static func lane_offset(lanes: int, lane: int) -> float:
	return (lane - (lanes - 1) / 2.0) * (LANE + RAIL)


# --- plastic ---

## Outline of the track section as (sideways, height) points, clockwise seen from behind.
static func _profile(lanes: int) -> PackedVector2Array:
	var half := lanes * LANE / 2 + (lanes - 1) * RAIL / 2
	var o := PackedVector2Array([Vector2(half + RAIL * 0.7, -BASE), Vector2(-half - RAIL * 0.7, -BASE)])
	o.append_array(_rail(-half - RAIL / 2, RAIL_H, true))
	for l in range(1, lanes):
		o.append_array(_rail(-half + l * (LANE + RAIL) - RAIL / 2, RAIL_H, false))
	o.append_array(_rail(half + RAIL / 2, RAIL_H, false, true))
	return o


static func _rail(x: float, h: float, open_left: bool, open_right := false) -> PackedVector2Array:
	var r := RAIL / 2
	var o := PackedVector2Array()
	if open_left:
		o.append_array([Vector2(x - r * 1.5, -BASE), Vector2(x - r * 1.5, -BASE * 0.2), Vector2(x - r, 0.0)])
	else:
		o.append_array([Vector2(x - r - 0.012, 0), Vector2(x - r, 0.012)])
	for k in 7:
		var a := PI - PI * k / 6.0
		o.append(Vector2(x + cos(a) * r, h - r + sin(a) * r))
	if open_right:
		o.append_array([Vector2(x + r, 0.0), Vector2(x + r * 1.5, -BASE * 0.2), Vector2(x + r * 1.5, -BASE)])
	else:
		o.append_array([Vector2(x + r, 0.012), Vector2(x + r + 0.012, 0)])
	return o


## Extrude an outline from s0 to s1, with end caps.
func extrude(outline: PackedVector2Array, s0: float, s1: float, step := 0.15) -> ArrayMesh:
	var m := outline.size()
	var rings := maxi(2, ceili((s1 - s0) / step) + 1)
	var nrm := PackedVector2Array()
	for k in m:
		var e := outline[(k + 1) % m] - outline[k]
		nrm.append(Vector2(-e.y, e.x).normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poses: Array[Transform3D] = []
	for r in rings:
		poses.append(pose(lerpf(s0, s1, float(r) / (rings - 1))))
	var along := 0.0
	for k in m:
		var e0 := outline[k]
		var e1 := outline[(k + 1) % m]
		if e0.is_equal_approx(e1):
			continue
		# Round shallow corners, keep sharp ones crisp.
		var n0 := nrm[k]
		var n1 := nrm[k]
		if nrm[posmod(k - 1, m)].dot(nrm[k]) > 0.75:
			n0 = (nrm[posmod(k - 1, m)] + nrm[k]).normalized()
		if nrm[(k + 1) % m].dot(nrm[k]) > 0.75:
			n1 = (nrm[(k + 1) % m] + nrm[k]).normalized()
		var wide := e0.distance_to(e1)
		for r in rings - 1:
			var a := poses[r]
			var b := poses[r + 1]
			var va := lerpf(s0, s1, float(r) / (rings - 1))
			var vb := lerpf(s0, s1, float(r + 1) / (rings - 1))
			for q in [[a, e0, n0, va, along], [b, e0, n0, vb, along], [b, e1, n1, vb, along + wide],
					[a, e0, n0, va, along], [b, e1, n1, vb, along + wide], [a, e1, n1, va, along + wide]]:
				st.set_normal(q[0].basis * Vector3(q[2].x, q[2].y, 0))
				st.set_uv(Vector2(q[4], q[3]))
				st.add_vertex(q[0] * Vector3(q[1].x, q[1].y, 0))
		along += wide
	var tris := Geometry2D.triangulate_polygon(outline)
	for cap in 2:
		var x := poses[0] if cap == 0 else poses[-1]
		for t in range(0, tris.size(), 3):
			var tri := [outline[tris[t]], outline[tris[t + 1]], outline[tris[t + 2]]]
			var cw: bool = (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0
			if cw != (cap == 1):
				tri.reverse()
			for c: Vector2 in tri:
				st.set_normal(x.basis.z if cap == 0 else -x.basis.z)
				st.set_uv(c)
				st.add_vertex(x * Vector3(c.x, c.y, 0))
	st.index()
	st.generate_tangents()
	return st.commit()


## Two sections meet every PIECE or so, but not at a gap or right beside one. Nor does a clip or a pillar belong there.
func has_joint(s: float) -> bool:
	return is_whole(s, 1)


func pieces(lanes: int) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	var n := roundi(length / PIECE)
	var cuts := range(n + 1).map(func(i: int) -> float: return length * i / n).filter(has_joint)
	for gap in gaps:
		cuts.append_array([gap.from, gap.to])
	cuts.sort()
	for i in cuts.size() - 1:
		if gap_at((cuts[i] + cuts[i + 1]) / 2):
			continue
		var from: float = cuts[i] + GAP
		var to: float = cuts[i + 1] - GAP
		out.append(extrude(_profile(lanes), from, to))
		out[-1].set_meta("ends", [pose(from), pose(to)])   # for close_gap()
	return out


## The same piece, but reaching its neighbours. For Low, where the gaps are thinner than a pixel and flicker.
static func close_gap(piece: ArrayMesh) -> ArrayMesh:
	var ends: Array = piece.get_meta("ends")
	var arrays := piece.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for end in 2:
		var pose: Transform3D = ends[end]
		var reach := GAP + 0.001   # they overlap a little, or single dots still show through
		var out := pose.basis.z * (reach if end == 0 else -reach)
		var local: PackedVector3Array = pose.affine_inverse() * verts
		for i in local.size():
			if absf(local[i].z) < 0.002 and local[i].length_squared() < 4:
				verts[i] += out
	arrays[Mesh.ARRAY_VERTEX] = verts
	var closed := ArrayMesh.new()
	closed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return closed


## A plain strip inside the plastic, all the way round but for the gaps. On Low it throws the track's shadow: the rails are thinner than a
## dot of its shadow map, so their own came out as saw teeth.
func shade(lanes: int) -> ArrayMesh:
	var w := half_width(lanes)
	var out := ArrayMesh.new()
	for i in gaps.size() + 1:
		var from := gaps[i - 1].to if i > 0 else 0.0
		var to := gaps[i].from if i < gaps.size() else length
		var solid := extrude(PackedVector2Array([Vector2(w, -0.03), Vector2(-w, -0.03), Vector2(-w, -0.01), Vector2(w, -0.01)]), from, to, 0.3)
		var arrays := solid.surface_get_arrays(0)
		for kind in Mesh.ARRAY_MAX:   # a shadow needs nothing but the shape
			if kind not in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_INDEX]:
				arrays[kind] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Coloured clips under each joint, moulded like a connector: rounded corners, a bevelled rim and a groove over the joint.
func joints(lanes: int) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	var w := lanes * LANE / 2 * 0.42 + 0.02
	# From end to end: how far from the joint, how much narrower than w, and how deep
	var shape: Array[Vector3] = [Vector3(-0.3, 0.08, 0.035), Vector3(-0.275, 0.022, 0.055), Vector3(-0.22, 0, 0.055),
		Vector3(-0.035, 0, 0.055), Vector3(0, 0, 0.04), Vector3(0.035, 0, 0.055),
		Vector3(0.22, 0, 0.055), Vector3(0.275, 0.022, 0.055), Vector3(0.3, 0.08, 0.035)]
	var n := roundi(length / PIECE)
	for i in n:
		var rings: Array[PackedVector3Array] = []
		for at in shape:
			var h := w - at.y
			var low := -BASE - at.z
			rings.append(pose(length * i / n + at.x) * PackedVector3Array([Vector3(h - 0.02, low, 0), Vector3(0.02 - h, low, 0),
				Vector3(-h, -BASE - 0.035, 0), Vector3(-h, -BASE + 0.001, 0), Vector3(h, -BASE + 0.001, 0), Vector3(h, -BASE - 0.035, 0)]))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)   # flat faces, so the bevels stay crisp
		for r in rings.size() - 1:
			var a := rings[r]
			var b := rings[r + 1]
			for k in 6:
				var l := (k + 1) % 6
				for v: Vector3 in [a[k], b[k], b[l], a[k], b[l], a[l]]:
					st.add_vertex(v)
		for k in range(1, 5):   # the two ends
			for v: Vector3 in [rings[0][0], rings[0][k + 1], rings[0][k], rings[-1][0], rings[-1][k], rings[-1][k + 1]]:
				st.add_vertex(v)
		st.generate_normals()
		st.index()
		out.append(st.commit())
	return out
