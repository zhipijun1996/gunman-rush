extends RefCounted
## All four shelves use the real flat seam and their own polygonal underside.
## u increases from west tip to east tip. The gills return to the throat at
## v=1, even where the eastern cap has grown into the rock.
var rim := PackedVector2Array()
var size: float
var heat: float
var root: Vector2
var neck: Vector2
var bend: float
var count: int
var bounds: Rect2
var fringe := PackedFloat32Array()

func _init(points: Array, anchor: Vector2, arch: float, warmth: float, folds: int) -> void:
	for point in points:
		rim.append(FixedWorldProvider.point(point))
	root = anchor
	heat = warmth
	bend = arch
	count = folds
	size = rim[2].x-rim[-1].x
	neck = lower(.5)
	bounds = Rect2(rim[-1].x,rim[0].y,size,root.y-rim[0].y)
	for i in count+1:
		var u := (i+.22*sin(i*2.37+neck.x)*sin(PI*i/count))/count
		fringe.append(.44*u+.28-.28*cos(PI*u))

func top(u: float) -> Vector2:
	return rim[0].lerp(rim[1],u)

func lower(u: float) -> Vector2:
	var x := rim[-1].x+size*u
	for i in range(rim.size()-1,2,-1):
		var a := rim[i]
		var b := rim[i-1]
		if x<=b.x:
			return a.lerp(b,(x-a.x)/(b.x-a.x))
	return rim[2]

func hem(u: float) -> Vector2:
	var q := rim[-1].lerp(rim[2],u)
	var roll := 1.98*sin(u*16.+neck.x)+1.6*sin(u*33.+neck.y)+.57*cos(u*86.)
	q.y += (roll-.146*(neck.y-rim[0].y))*sin(u*PI)
	return q

func back(u: float, depth: float) -> Vector2:
	return top(u).lerp(hem(u),depth)

func fold(u: float, depth: float) -> Vector2:
	var end := lower(.398+.204*u)
	var start := hem(u)
	var q := start.lerp(end,depth)
	# Each flute runs nearly flat out of the rolled margin, then
	# drops away into the flared socket just above the stipe.
	var outside := absf(2.*u-1.)
	q.y -= depth*(1.-depth)*(.21+.47*outside)*(end.y-start.y)
	return q
