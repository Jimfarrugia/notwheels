# The Laundry: plan

Approved by Jim on 28 December 2026, from [this sketch](laundry_sketch.jpg): "I like the Laundry sketch." Not built yet. How to plug it in: "Adding a level" in [project.md](project.md#adding-a-level). The coloured blocks in the sketch stand in for real models.

## The lap

A washer, a dryer and a sink side by side, pulled out from the wall, in a room of about 42 × 32 units.

1. The start line is on a long straight along the front of the machines, facing left.
2. The track turns left round a basket of washing, climbing to 4.
3. It crosses over its own start straight and drops through the washer's open door.
4. **Twice round the inside of the barrel,** further in each time.
5. Out through the back of the washer, which has its back panel off.
6. Along behind the machines, among lost socks and pipes.
7. Round the sink, and back to the front.

It crosses itself once, so left and right turns cancel out. Changing one bend means changing another.

**It goes in at the door and out at the back** because a track that winds round inside a barrel can't come out where it went in without crossing its own loops.

## Getting round the barrel

- A car needs speed for the loops, but has to turn sharply through the door first. So the washer's track isn't leaned by hand like the other bends. `lean()` leans it so that a car at a speed of 15.5 feels no push to either side, as on a roller coaster.
- **Keep that lean quick to change** (the 5 in its last `_smooth`). Eased over a longer stretch, the way in gets too slow for the loops and careful drivers fall off the top.
- The bends after the barrel are wide for the same reason. When they were tighter, the robot braked inside the second loop and fell.

## The replay

The machines hide a lot: from the best spot found, at (22, 13, 6), 53% of the track is in plain sight. **Jim doesn't mind that,** so the washer stays whole. Hiding its casing would have made it 80%.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 129 units, the shortest (the living room's is 188) |
| Robot, 3 laps | about 25 seconds (38 in the living room) |
| Lanes differ by | 0.11 with two, 0.7 with three, 1.4 with four |
| Holding space all the way | Flies off round the basket in the first lap |

The track keeps clear of itself. From a standstill anywhere, or after a crash anywhere, a car can get round. A car that stops at the very top of a loop drops, as in the living room. Not checked: whether the real models leave room for the cars.

## The path

```gdscript
const LO := 0.1
const WX := -1.5      # middle of the washer
const YB := 1.6     # bottom of the barrel
const R := 2.5       # of the loops
const PITCH := 2.6   # further in with each time round
const Z1 := -1.75
const RT := 3.2     # turns into and out of the barrel...
const E := 60.0      # ...by this much
const Q := 1.3       # the loops start and end this far to the side of the bottom
const EO := 45.0     # the turn out of it, and its size
const RO := 5.0
const HI := 4.0      # over the front straight
const RB := 5.0     # round the basket
const ZF := 3.8      # the front straight
const SILL := 0.8    # the track drops this much on its way in
var t: Track
func path(lanes: int) -> Track:
	t = Track.new()
	var e := deg_to_rad(E)
	var up := asin(Q / R)                                               # the loops start this far up the side
	var y0 := YB + R * (1 - cos(up))
	var a_c := Vector2(WX + Q, Z1 + RT)                                  # turn into the barrel
	var a_p := a_c + RT * Vector2.from_angle(-PI / 2 - e)
	var dir := Vector2(cos(e), -sin(e))
	var end_z := ZF + RB + RB * sin(PI / 2 - e)                          # where the turn round the basket ends
	var run := (end_z - a_p.y) / sin(e)
	var b_p := a_p - dir * run
	var b_c := Vector2(b_p.x - RB * cos(PI / 2 - e), ZF + RB)
	var out_z := Z1 - 2 * PITCH
	var eo := deg_to_rad(EO)
	var dir_o := Vector2(cos(eo), -sin(eo))
	var o_c := Vector2(WX - Q, out_z - RO)                                 # turn out of it
	var o_p := o_c + RO * Vector2.from_angle(PI / 2 - eo)
	var r2 := 5.6
	var rk := 6.0
	var gone := 1.5
	var k_p := o_p + dir_o * gone
	var k_c := k_p - rk * Vector2.from_angle(-PI / 2 - eo)
	var back := k_c.y - rk
	var side := WX + 19.0
	t.line(Vector3(side - r2, LO, ZF), Vector3(b_c.x, LO, ZF))            # along the front, start line
	t.arc(b_c.x, b_c.y, RB, -90, -270 - (90 - E), LO, HI, -24)   # left round the basket, climbing
	t.line(Vector3(b_p.x, HI, b_p.y), Vector3(a_p.x, y0 + SILL, a_p.y))   # over the front straight and down to the door
	t.arc(a_c.x, a_c.y, RT, -90 - E, -90, y0 + SILL, y0, 0)            # right, into the barrel
	var n := roundi((2 * TAU - 2 * up) * R / Track.STEP)
	for i in n:
		var a := lerpf(up, 2 * TAU - up, float(i) / n)
		t._add(Vector3(WX + sin(a) * R, YB + (1 - cos(a)) * R, lerpf(Z1, out_z, float(i) / n)), Vector3(-sin(a), cos(a), 0), 0.0)
	t.arc(o_c.x, o_c.y, RO, 90, 90 - EO, y0, YB + 0.2, 0)              # left, out of the back
	t.line(Vector3(o_p.x, YB + 0.2, o_p.y), Vector3(k_p.x, YB, k_p.y))
	t.arc(k_c.x, k_c.y, rk, -90 - EO, -90, YB, 0.9, 0)               # right, behind the dryer
	t.line(Vector3(k_c.x, 0.9, back), Vector3(maxf(side - r2, k_c.x + 0.5), LO, back))
	t.arc(side - r2, back + r2, r2, -90, 0, LO, LO, 28)
	t.line(Vector3(side, LO, back + r2), Vector3(side, LO, ZF - r2))
	t.arc(side - r2, ZF - r2, r2, 0, 90, LO, LO, 28)                      # right, back to the front
	t.finish(lanes, 10 if lanes < 3 else 20)
	lean()
	return t
## In and near the washer, lean the track so that a car at speed V feels no push to either side, as on a roller coaster.
func lean() -> void:
	var n := t.pos.size()
	var v := 15.5
	var want := PackedVector3Array()
	for i in n:
		var share := smoothstep(2.6, 1.4, t.pos[i].z) * smoothstep(9.0, 9.0 - 2, t.pos[i].x) if absf(t.pos[i].x - WX) < 5 or t.pos[i].z < -8.4 else 0.0
		want.append(t.up[i].lerp((t.bend[i] * v * v + Vector3.UP * RaceCar.GRAVITY).normalized(), share))
	want = Track._smooth(want, int(5))
	for i in n: t.up[i] = (want[i] - t.fwd[i] * want[i].dot(t.fwd[i])).normalized()
```

## Still to work out

- **Three and four lanes aren't quite fair.** The outer lanes are up to 1.4 longer, about a tenth of a second a lap, because the leaning track twists quickly. The other levels stay within 0.21, and `tools/test_tracks.gd` allows 0.64 here, so both fail it as they are. They may need a path of their own, as in the living room.
- **The chase camera** inside the barrel, and light in there and behind the machines.
- **A 3-lap race is short.** Unlocking asks for 3 laps.
- **The washer's size:** 77 cm wide and 86 deep, bigger than most, with a barrel 64 across. The door opening is 62 across, so its door is folded back against the dryer.

## Art

**From Poly Haven,** CC0, about 25 MB. Jim approved it on 28 December 2026. Anything else needs asking again.

- Models at 1K (12 MB): `all_purpose_cleaner`, `bleach_bottle`, `multi_cleaner_5_litre`, `drain_cleaner`, `plunger`, `WetFloorSign_01`, `plastic_container`, `plastic_crate_02`, `wall_clock`
- Texture at 2K (3 MB): `floor_tiles_06` for the floor, recoloured to the blue and white of the sketch
- Textures at 1K (11 MB), for the washing: `terry_cloth`, `waffle_pique_cotton`, `gingham_check`, `denim_fabric`

**Already in the project:** `wicker_basket_01`, `cardboard_box_01`, `plastic_broom`, `rubber_duck_toy`, `painted_plaster_wall`, `rough_linen`.

**Made in Blender:** the washer, dryer, sink, pipes, and the washing and socks.
