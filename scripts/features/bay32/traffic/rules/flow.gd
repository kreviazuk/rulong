extends RefCounted

# Match _bridge.point(u, y, v) in horizon_south.py. Local +X is the nose.
const DECK := Vector3(-75.0, 9.09, 176.0)
const AXIS := Basis(Vector3.UP, -7.0 * PI / 180.0)
const REVERSE := Basis(-AXIS.x, AXIS.y, -AXIS.z)
const HALF_LENGTH := [2.10, 2.70, 3.25]
const LOOP := 140.0
const SWAY_RATE := TAU / 10.0

# Direction, initial distance along its lane, body type, paint. Gaps vary
# from 12 to 26 m. Individual speed changes can close a gap by at most 2 m.
const FLEET := [
    [1,  2.0, 0, Color("c54736")],
    [1, 17.0, 1, Color("509ba0")],
    [1, 39.0, 0, Color("ffefcb")],
    [1, 51.0, 0, Color("e39a44")],
    [1, 70.0, 2, Color("498b79")],
    [1, 94.0, 0, Color("91b6cd")],
    [1,107.0, 1, Color("e9ce92")],
    [1,127.0, 0, Color("496585")],
    [-1,  9.0, 1, Color("d07f59")],
    [-1, 34.0, 0, Color("8bbab4")],
    [-1, 47.0, 0, Color("bf4e42")],
    [-1, 64.0, 0, Color("fff1d0")],
    [-1, 88.0, 2, Color("e9a844")],
    [-1,114.0, 1, Color("6384a8")],
    [-1,128.0, 0, Color("59927b")],
]

var cars: Array[Dictionary] = []
var _seconds := 0.0

func reset() -> void:
    _seconds = 0.0
    cars.clear()
    for i in FLEET.size():
        var spec: Array = FLEET[i]
        cars.append({
            "id": i, "kind": spec[2], "dir": spec[0], "v": 1.55 * spec[0],
            "tint": spec[3], "u": 0.0, "speed": 0.0, "fade": 0.0,
            "pose": Transform3D.IDENTITY,
        })
    _sample()

func advance(dt: float) -> void:
    if dt <= 0.0 or not is_finite(dt):
        return
    # Both 8 and 7 m/s complete whole laps in 140 s, as does the 10 s wave.
    _seconds = fposmod(_seconds + dt, LOOP)
    _sample()

func _sample() -> void:
    for car in cars:
        var cruise := 8.0 if car.dir == 1 else 7.0
        var phase: float = SWAY_RATE * _seconds + car.id * 2.4
        var travel: float = FLEET[car.id][1] + cruise * _seconds + sin(phase)
        var u: float = car.dir * (fposmod(travel, LOOP) - LOOP * 0.5)
        car.u = u
        car.speed = cruise + SWAY_RATE * cos(phase)
        # The anchor face is at 66.25 m. Even the bus clears it before
        # recycling out of sight, with identical margins at either end.
        var edge: float = 66.20 - HALF_LENGTH[car.kind]
        car.fade = 1.0 - smoothstep(edge - 1.8, edge, absf(u))
        car.pose = Transform3D(AXIS if car.dir == 1 else REVERSE,
            DECK + AXIS.x * u + AXIS.z * car.v)
