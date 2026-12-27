extends Node2D
## Shared brushwork and sound for the young guide and adult sentry.
const Plumage = preload("bell_plumage.gd")
var t := -1
var dawn := false
var bell: AudioStreamPlayer
static var sound: AudioStreamWAV

func install_chime() -> void:
	bell = AudioStreamPlayer.new()
	add_child(bell)
	if not sound: sound = _make_sound()
	bell.stream = sound

static func _make_sound() -> AudioStreamWAV:
	var tone_clip:=AudioStreamWAV.new()
	tone_clip.format=AudioStreamWAV.FORMAT_16_BITS
	tone_clip.mix_rate=22050
	var wav:=PackedByteArray()
	wav.resize(22050)
	for i in 11025:
		var s:=i/22050.
		var tone:=sin(TAU*836*s)+.35*sin(TAU*1698*s)+.2*sin(TAU*2591*s)
		wav.encode_s16(2*i,roundi(5300*tone*exp(-10*s)*minf(1,500*s)))
	tone_clip.data=wav
	return tone_clip

func ring(pitch:float):
	if bell:
		bell.pitch_scale=pitch
		bell.play()

func polygon(a:Array,color:String):
	draw_colored_polygon(PackedVector2Array(a),Color(color))

func flash(origin:Vector2,d:Vector2,f:int):
	if f<0 or f>=17: return
	var a:=1.-f/17.
	draw_set_transform(origin,d.angle(),Vector2(1,1))
	if f<9:
		draw_circle(Vector2.ZERO,23*a,Color(1,.68,.21,.34))
		polygon([Vector2(0,-3),Vector2(9,-17)*a,Vector2(9,-5)*a,Vector2(42,0)*a,Vector2(11,4)*a,Vector2(3,16)*a,Vector2(0,4)],"fff7b0")
	for j in 7:
		var pos:=Vector2(f*(5+j*.65),sin(5*j)*(j+f))
		draw_line(pos,pos-Vector2(a*26,0),Color(1,.99,.76,a),2.4,true)
		draw_circle(pos,3*a,Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func bird(pos:Vector2,side:float,young:bool,flap:bool,charge:float,ruffled:bool,rest:bool,fall:float=0.):
	var scale:=.84 if young else 1.
	var ink:=Color("35283c")
	var plum:=Color("276e7c" if young else "993833")
	var wing:=Color("4bb6a3" if young else "ef6b36")
	var lift:=sin(t*.135)*1.35+(5. if rest else 0.)
	var tilt:=-side*fall*1.52
	var size:=scale*(1.-smoothstep(.6,1.,fall))
	var foot:=pos+Vector2(0,lift)
	if fall>0.:
		foot+=Vector2(-side*fall*36,-16-26*sin(PI*fall))+Vector2(0,16*size).rotated(tilt)
	draw_set_transform(foot,tilt,Vector2(side*size,size))
	for x in [-6,5]:
		draw_line(Vector2(x,-9),Vector2(x,-2-lift),ink,3)
		draw_line(Vector2(x-2,-1-lift),Vector2(x+5,-1-lift),ink,2)
	polygon([Vector2(-10,-11),Vector2(-31,-14),Vector2(-23,-17),Vector2(-29,-23),Vector2(-6,-20)],"30384b")
	draw_circle(Vector2(0,-17),16,ink)
	draw_circle(Vector2(0,-17),14,plum)
	if dawn: Plumage.coat(self,young)
	var crest:=Vector2(5,-24)
	if rest: crest+=Vector2(5,8)
	if ruffled: crest+=Vector2(sin(t*1.3)*3,3)
	for i in 3:
		draw_line(crest+Vector2(-2,-2),crest+Vector2(-12+i*6,-12-3*(i%2)),ink,5,true)
	draw_circle(crest,12,ink)
	draw_circle(crest,10,wing)
	if dawn: Plumage.face(self,crest,young,side)
	draw_circle(crest+Vector2(4,-2),5,ink)
	draw_circle(crest+Vector2(5,-3),2,Color.WHITE)
	polygon([crest+Vector2(9,-1),crest+Vector2(22,3),crest+Vector2(9,6)],"572e2c")
	polygon([crest+Vector2(11,0),crest+Vector2(19,3),crest+Vector2(11,4)],"ffd164")
	var sac:=Vector2(9,-14)
	var radius:=5.+7.*charge
	draw_circle(sac,radius+1.5,ink)
	draw_circle(sac,radius,Color("ffdf98").lerp(Color("fffbe0"),charge))
	if charge>0:
		draw_circle(sac,radius*2.3,Color(1,.2,.05,.27*charge))
		draw_arc(sac,16+15*(1-charge),-1.4,1.4,24,Color("ca3933"),2,true)
		draw_circle(sac,radius*.69,Color("ff9032").lerp(Color.WHITE,charge))
	var w:=Vector2(-14,(-15 if not flap else -23+sin(.6*t)*12))
	draw_line(w,Vector2(-6,-16),ink,16,true)
	draw_line(w,Vector2(-6,-16),wing,12,true)
	draw_line(w+Vector2(0,-2),Vector2(-8,-17),Color("ffd67f"),2,true)
	if dawn: Plumage.flights(self,w,young)
	var b:=Vector2(-15,-24+sin(t*.17)*2)
	draw_circle(b,7,ink)
	draw_circle(b,5.4,Color("f9b447"))
	if dawn: Plumage.brass(self,b,side)
	draw_line(b-Vector2(6,-2),b+Vector2(6,2),ink,2)
	draw_circle(b+Vector2(-1,-2),2,Color("ffffbb"))
	draw_set_transform(Vector2.ZERO)

func feather(p:Vector2,angle:float):
	draw_set_transform(p,angle)
	draw_line(Vector2(-6,-4),Vector2(6,5),Color("3a6b64"),3.3,true)
	for i in 4:
		var q:=Vector2(i*2-4,i*1.5-2)
		draw_line(q,q+Vector2(-3,1),Color("fff8cf"),2,true)
		draw_line(q,q+Vector2(0,-3),Color("ffffe7"),2,true)
	draw_set_transform(Vector2.ZERO)
