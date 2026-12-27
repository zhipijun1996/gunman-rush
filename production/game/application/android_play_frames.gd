extends RefCounted
## Keep whole drawn-frame intervals, including stalls. Five seconds at
## 240 Hz fits comfortably. Only opening pause walks the fixed-size buffer.
const CAPACITY := 2048
var _intervals := PackedInt64Array()
var _next := 0
var _count := 0
var _last := -1

func _init() -> void:
	_intervals.resize(CAPACITY)

func reset() -> void:
	_count = 0
	_next = 0
	interrupt()

func interrupt() -> void:
	_last = -1

func draw(now_usec: int) -> void:
	if _last >= 0 and now_usec > _last:
		_intervals[_next] = now_usec - _last
		_next = (_next + 1) % CAPACITY
		_count = mini(_count + 1,CAPACITY)
	_last = now_usec

func summary(room: String) -> String:
	var elapsed := 0
	var slowest := 0
	var frames := 0
	while frames < _count and elapsed < 5_000_000:
		frames += 1
		var usec := _intervals[posmod(_next-frames,CAPACITY)]
		elapsed += usec
		slowest = maxi(slowest,usec)
	if elapsed < 1_000_000: return room + "　帧率采样中"
	var seconds := elapsed / 1_000_000.0
	return "%s　近 %.1f 秒　平均 %.1f 帧/秒　最慢一帧 %d 毫秒" % [
		room,seconds,frames/seconds,roundi(slowest/1000.0)]
