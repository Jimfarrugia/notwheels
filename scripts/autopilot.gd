class_name Autopilot
extends RefCounted
## A careful driver, for tests and speed measurements.

var limit := PackedFloat32Array()   # fastest safe speed at each track sample


func _init(track: Track, care := 0.9) -> void:
	var n := track.pos.size()
	for i in n:
		var right := track.fwd[i].cross(track.up[i])
		var side := track.bend[i].dot(right)
		var hold := care * RaceCar.GRIP - signf(side) * RaceCar.GRAVITY * right.y
		limit.append(RaceCar.TOP_SPEED if absf(side) < 0.001 else minf(RaceCar.TOP_SPEED, sqrt(hold / absf(side))))
		limit[i] = minf(limit[i], sqrt(care) * track.take_off_speed(track.length * i / n))
	for lap in 2:   # leave room to coast down before each bend
		for i in range(n - 1, -1, -1):
			var next := limit[(i + 1) % n]
			var slowing := RaceCar.FRICTION + RaceCar.DRAG * next + RaceCar.GRAVITY * track.fwd[i].y
			limit[i] = minf(limit[i], sqrt(maxf(0, next * next + 2 * slowing * Track.STEP)))


func gas(car: RaceCar) -> bool:
	return car.speed < limit[int(fposmod(car.dist, car.track.length) / car.track.length * limit.size()) % limit.size()]
