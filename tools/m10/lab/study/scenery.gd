extends Node2D
# 晨潮 / dawn meadow. One camera, independent of input and simulation.
const Soil = preload("res://study/scenery_soil.gd")
const Landscape = preload("res://study/scenery_dawn.gd")
var soil: Node2D
var drift: Node2D
var sails: Array[Sprite2D] = []
var t := 0.0

# Supersample dry brush marks once. The three spindles turn independently.
func sheet(paint: Node2D, size_px: Vector2i, matte: bool=false) -> Sprite2D:
	var buffer := SubViewport.new()
	buffer.size = size_px*2
	buffer.transparent_bg = true
	buffer.disable_3d = true
	buffer.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(buffer)
	buffer.add_child(paint)
	paint.scale = Vector2.ONE*2
	var plate := Sprite2D.new()
	plate.texture = buffer.get_texture()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	plate.scale = Vector2.ONE*0.5
	plate.centered = false
	add_child(plate)
	if matte:
		var pigment := ShaderMaterial.new()
		var ink := Shader.new()
		ink.code = """
shader_type canvas_item;
render_mode unshaded;
float dither(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx)*0.1031);
	p3 += dot(p3, p3.yzx+33.33);
	return fract((p3.x + p3.y)*p3.z)-.5;
}
void fragment(){
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float n = dither(floor(p));
	float g = dither(floor(p*vec2(.163,.272)));
	vec2 dx = vec2(1.3, -.32) * TEXTURE_PIXEL_SIZE;
	vec2 uv = UV + vec2(n + .4*g, g - n) * TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE,uv).rgb*.54 + (texture(TEXTURE,uv+dx).rgb+texture(TEXTURE,uv-dx).rgb)*.23;
	COLOR = vec4(c + vec3(n*.023+g*.012),1.);
}"""
		pigment.shader = ink
		plate.material = pigment
	else:
		var pigment := CanvasItemMaterial.new()
		pigment.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		plate.material = pigment
	return plate

func setup(data: Dictionary):
	z_index = -100
	process_priority = 300
	var dawn := Landscape.new()
	sheet(dawn,Vector2i(800,450),true)
	for mill in dawn.mills:
		var layer := Node2D.new()
		layer.draw.connect(dawn.sail.bind(layer,mill))
		var blade := sheet(layer,Vector2i(214,214))
		blade.centered = true
		blade.position = Vector2(mill.x,mill.y)
		blade.scale *= mill.z
		sails.append(blade)
	drift = Node2D.new()
	drift.draw.connect(air)
	add_child(drift)
	soil = Soil.new()
	soil.setup(data)
	sheet(soil,Vector2i(800,450))
	add_child(soil.grass)

func _process(_delta: float):
	if not RenderingServer.render_loop_enabled: return
	t = get_parent().get_meta("tick",0)/60.0
	for i in sails.size():
		sails[i].rotation = (0.21+i*.73) + t*(.22+i*.049)
	drift.queue_redraw()
	soil.wind(t)

func air():
	for i in 24:
		var p:=Vector2(fposmod(i*107.37-t*(14+i%7*2.1),822)-11,14+fposmod(i*59.22,365)+5*sin(1.8*i+t*1.5))
		var lum:=.22+.22*sin(i*2.4+t*1.8)
		drift.draw_line(p,p+Vector2(2+i%4,-.3+sin(t*1.3+i)),Color(1,1,.87,lum),1.2,true)
