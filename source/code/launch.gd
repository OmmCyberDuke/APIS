extends Node

# The real scene (including all geometry and textures) is loaded only
# after the user has chosen how to recover from an interrupted session.
const Startup=preload("startup.gd")
var session
var prompt
var world

func _ready():
	if Startup.test_run(OS.get_cmdline_user_args()):
		_load_world(false)
		return
	session=Startup.new()
	session.load_options()
	if not session.begin():push_warning("APIS could not track this session.")
	if session.interrupted and DisplayServer.get_name()!="headless":
		get_viewport().disable_3d=true
		# Keep both choices reachable on a laptop with a small work area.
		var window:=get_window()
		var usable:=DisplayServer.screen_get_usable_rect(window.current_screen)
		if window.mode==Window.MODE_WINDOWED and usable.has_area():
			var space:=usable.size-Vector2i(24,62)
			if window.size.x>space.x or window.size.y>space.y:
				window.size=Startup.Graphics.new().window_size(space,900)
				window.move_to_center()
		prompt=load("res://code/recovery.gd").new()
		prompt.configure(session.options)
		prompt.chosen.connect(_load_world,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
		add_child(prompt)
		print("APIS recovery choice pending")
	else:
		_load_world(false)

func _load_world(economy:bool):
	if world!=null:return
	if prompt:
		prompt.hide()
		prompt.queue_free()
	if session and economy:session.use_economy()
	world=load("res://main.tscn").instantiate()
	world.startup=session
	add_child(world)

func _exit_tree():
	if session:session.finish(world==null and session.interrupted)
