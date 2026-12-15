extends Node
const BANK={"owl":preload("res://bell/owl.ogg"),"bell":preload("res://bell/bell.ogg"),"note":preload("res://bell/note.ogg"),"wings":preload("res://bell/wings.ogg"),"drop":preload("res://bell/drop.ogg")}
var variations=[]
var pad:AudioStreamPlayer
var melody:AudioStreamPlayer
func start(stream,vol,repeat):
	var channel=AudioStreamPlayer.new()
	channel.stream=stream
	channel.stream.loop=repeat
	channel.volume_db=vol
	channel.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	add_child(channel)
	if not repeat:channel.finished.connect(channel.queue_free)
	channel.play()
	return channel
func _exit_tree():
	for ch in get_children():ch.stop()
func _ready():
	pad=start(preload("res://bell/lake.ogg"),-11,true)
	melody=start(preload("res://bell/glass.ogg"),-52,true)
	variations=[start(preload("res://bell/barley.ogg"),-72,true),start(preload("res://bell/courtyard.ogg"),-72,true)]
func cue(s):start(BANK[s],-5 if s!="drop" else -13,false)
func mix(k,mill,garden):
	var tracks=[pad,melody,variations[0],variations[1]]
	var levels=[-11,-48+35*k,-72,-72]
	if mill:levels=[-29,-72,-9,-72]
	if garden:levels=[-24,-72,-72,-8]
	for i in 4:
		var ch=tracks[i]
		ch.volume_db=move_toward(ch.volume_db,levels[i],.64)
func suspend(b):
	for c in get_children():c.stream_paused=b
