extends Node
## Preserve exact physics ticks at presentation alongside the shared RGBA pipe.
var pipe: Node
var draws: FileAccess

func begin(view: Window) -> void:
	pipe = load(OS.get_environment("R1_STREAM")).new()
	draws = FileAccess.open(OS.get_environment("M7_OUT")+"/draw.csv",FileAccess.WRITE)
	draws.store_line("index,frame,tick")
	pipe.begin(view)
	RenderingServer.frame_post_draw.connect(record)

func record() -> void:
	draws.store_csv_line([str(pipe.frames-1),str(Engine.get_process_frames()),str(Engine.get_physics_frames())])

func finish() -> void:
	await pipe.finish()
	RenderingServer.frame_post_draw.disconnect(record)
	draws.close()
