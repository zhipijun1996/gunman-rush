extends "pigment.gd"
## Non-solid stalks return to the same ledge as the nearby little lamps.
## Keep reflected light inside the tissue: no dark contour on these shapes.
const Cap := preload("profile.gd")
var cap: Cap

func _spine(t: float) -> Vector2:
	var top := cap.neck-Vector2(0,13.)
	return top.bezier_interpolate(top+Vector2(.12*cap.bend,cap.bounds.size.y*.38),
		cap.root+Vector2(1.33*cap.bend,-cap.bounds.size.y*.25),cap.root,t)

func _point(t: float, side: float) -> Vector2:
	var w := .081+.086*exp(-12.*t)+.114*pow(t,4.)+.008*sin(6.*t+1.)
	var fibre := side+.056*sin(t*7.+side*2.)+.011*cos(t*19.-side*4.)
	return _spine(t)+Vector2(fibre*cap.size*w,0)

func _draw() -> void:
	rng.seed = int(cap.neck.x)
	var start := cap.neck
	var radii := Vector2(.93*cap.size,cap.bounds.size.y)
	light(start,radii,Color("58eedc",.26))
	light(start+Vector2(0,8),radii*Vector2(.71,.45),Color("62ffd9",.28))
	var body := Color("575376").lerp(Color("487484"),cap.heat)
	var blue := Color("343755").lerp(Color("3a5266"),cap.heat)
	var glint := Color("beeddb")
	var rib := Color("54aea9")
	var bands := [-1.,-.91,-.69,-.44,.12,.53,.7,.86,1.]
	var tones := [rib,body,body,blue,body,body,body.lerp(rib,.49),body,blue]
	for i in bands.size()-1:
		var u: float = bands[i]
		var v: float = bands[i+1]
		var a := _point(0,u)
		var b := _point(0,v)
		var heat := .5
		for k in range(1,29):
			var t := k/28.
			var c := _point(t,u)
			var d := _point(t,v)
			var under := .55*(1.-smoothstep(.016,.52,t))*(.8-.35*u)
			marks.face([a,b,d,c],[tones[i].lerp(glint,heat),tones[i+1].lerp(glint,heat),
				tones[i+1].lerp(glint,under),tones[i].lerp(glint,under)])
			heat = under
			a = c
			b = d
	for i in 118:
		var u := jitter(-.93,.98)
		var t := jitter(.01,.97)
		var b := minf(1.,t+jitter(.07,.46))
		var tinta := glint if i%3==1 else blue
		var strength := jitter(.08,.35)
		var w := jitter(.16,1.76)
		var m := _point(t,u)
		for j in range(1,6):
			var q := _point(lerpf(t,b,j/5.),u)
			thread(m,q,w*sin((j-1)*PI/5.),w*sin(j*PI/5.),Color(tinta,strength))
			m = q
	# Sloughed skin at the neck catches light, then falls into soft rags.
	var old := _point(.09,-1.04)
	var base := _point(.32,-1.28)
	for j in range(1,19):
		var u := 2.*j/18.-1.+.038*sin(6.9*j)
		var t := .27+.09*sin(3.*u+cap.neck.x)+jitter(-.026,.065)
		var a := _point(.104+.044*sin(2.*u),u)
		var b := _point(t,u*1.26)
		wash(old,a,b,base,Color("4e6b87",.05),Color("81cec7",jitter(.27,.64)))
		flick(old,base,jitter(.46,1.32),Color("c8f5df",jitter(.09,.31)),.8)
		thread(base,b,.64,.49,Color("a3e6d7",jitter(.21,.67)))
		old = a
		base = b
	marks.finish(self)
	light(cap.root,Vector2(.7*cap.size,cap.bounds.size.y*.91),Color("282d5b",.38))
