# Standalone smoke test of pause, scenic toggle and restart, using physical key events.
extends SceneTree
var scene
var failed:=false
func _initialize():
	call_deferred("run")

func check(label:String,ok:bool):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failed=true

func press(code,down):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func tap(code):
	press(code,true)
	press(code,false)
func picture(name:String):
	await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../checks") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("../checks").simplify_path()
	check("write "+name,root.get_texture().get_image().save_png(dir.path_join("display_"+name+".png"))==OK)
func run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	for k in 30: await process_frame
	check("title shown",not scene.paused and not scene.scenic and scene.d.state=="idle")
	press(KEY_W,true)
	while scene.d.s<61.8: await process_frame
	await picture("driving")
	press(KEY_W,false)
	var loc:float=scene.d.s
	tap(KEY_F2)
	for k in 12: await process_frame
	check("F2 hides display while coasting",scene.scenic and scene.d.s>loc)
	await picture("scenic")
	tap(KEY_ESCAPE)
	await process_frame
	loc=scene.d.s
	for k in 10: await process_frame
	check("guide pauses simulation",scene.paused and scene.d.s==loc)
	await picture("guide")
	tap(KEY_ESCAPE)
	tap(KEY_F2)
	for k in 3: await process_frame
	check("back to driving and restored HUD",not scene.scenic and not scene.paused and scene.d.s>loc)
	press(KEY_C,true)
	for k in 54: await process_frame
	check("side view",scene.orbit>.87)
	press(KEY_C,false)
	tap(KEY_F2)
	tap(KEY_R)
	for k in 8: await process_frame
	check("display reset",not scene.scenic and not scene.paused and scene.orbit==0. and scene.d.state=="idle")
	quit(1 if failed else 0)
