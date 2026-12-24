extends Node
## Lossless in-memory transport. Never sample wall time or skip renders.
var window: Window
var sink: FileAccess
var encoder: Dictionary
var frames := 0
var start := 0
var before := -1

func begin(view: Window) -> void:
	window = view
	start = Time.get_ticks_msec()
	var args := PackedStringArray(["-n", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgba",
		"-s", OS.get_environment("M7_SIZE"), "-r", "30", "-i", "pipe:0", "-an",
		"-c:v", "libx264", "-threads", "2", "-preset", "veryfast", "-crf", "16",
		"-pix_fmt", "yuv420p", "-movflags", "+faststart", OS.get_environment("M7_RAW")])
	print("FFMPEG ", JSON.stringify(args))
	encoder = OS.execute_with_pipe("ffmpeg", args)
	sink = encoder.stdio
	assert(sink != null, "Cannot open capture stream")
	RenderingServer.frame_post_draw.connect(_emit)

func _emit() -> void:
	var at := Engine.get_process_frames()
	assert(before < 0 or at == before + 1, "Render skipped")
	before = at
	var frame := window.get_texture().get_image()
	if frame.get_format() != Image.FORMAT_RGBA8:
		frame.convert(Image.FORMAT_RGBA8)
	if frames == 0:
		print("FILM BEGIN frame=",at," size=",frame.get_size())
		assert(OS.get_environment("M7_SIZE") == "%dx%d" % [frame.get_width(),frame.get_height()])
	sink.store_buffer(frame.get_data())
	frames += 1
	if frames % 150 == 0:
		print("FILM CHECK frames=",frames," elapsed_ms=", Time.get_ticks_msec()-start)

func finish() -> void:
	await RenderingServer.frame_post_draw
	RenderingServer.frame_post_draw.disconnect(_emit)
	sink.close()
	while OS.is_process_running(encoder.pid):
		OS.delay_msec(10)
	print("FFMPEG EXIT ", OS.get_process_exit_code(encoder.pid))
	var errors: FileAccess = encoder.stderr
	if errors.get_length() > 0: push_error(errors.get_as_text())
	print("FILM END frames=",frames," last=",before," elapsed_ms=", Time.get_ticks_msec()-start)
	queue_free()
