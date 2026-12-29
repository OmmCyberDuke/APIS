extends RefCounted

# A small file per running instance is present until the launcher leaves the tree.
# An unrelated live instance, an editor test or a dismissed prompt must not clear it.
const Graphics=preload("graphics.gd")
const CONFIG="user://apis.cfg"
const PREFIX="apis-running-"
const EXT=".pending"
const REVISION=1
const SAFE_LINES=720
const SAFE_LIMIT=30
var options:=ConfigFile.new()
var pending_save:=false
var marker:=""
var held:FileAccess
var interrupted:=false

static func test_run(args)->bool:
	for a in args:
		if a=="selftest" or (a.begins_with("capture=") and a!="capture=") or (a.begins_with("album=") and a!="album="):
			return true
	return false

func load_options(path:=CONFIG):
	options=ConfigFile.new()
	if options.load(path)!=OK:options.clear()
	prepare()

func prepare():
	var q=options.get_value("display","quality",Graphics.DEFAULT_PROFILE)
	var lines=options.get_value("display","lines",Graphics.DEFAULT_LINES)
	if not q is int or q<0 or q>=Graphics.PRESETS.size():q=Graphics.DEFAULT_PROFILE
	if not lines is int or lines not in Graphics.HEIGHTS:lines=Graphics.DEFAULT_LINES
	# Older builds could save Maximum/Automatic even when the only change
	# was audio or mouse speed. Only migrate that exact stock combination.
	var old=options.get_value("display","startup_revision",0)==0
	var stock=old and q==2 and options.get_value("display","lines",-1)==-1
	if stock:
		for i in Graphics.NAMES.size():
			var previous=Graphics.PRESETS[2][i]
			if options.get_value("graphics",Graphics.NAMES[i],previous)!=previous:
				stock=false
				break
	pending_save=old or q!=options.get_value("display","quality",-99) or lines!=options.get_value("display","lines",-99)
	if stock:
		set_profile(Graphics.DEFAULT_PROFILE,Graphics.DEFAULT_LINES)
	else:
		options.set_value("display","quality",q)
		options.set_value("display","lines",lines)
	options.set_value("display","startup_revision",REVISION)

func set_profile(profile:int,lines:int):
	options.set_value("display","quality",profile)
	options.set_value("display","lines",lines)
	for i in Graphics.NAMES.size():
		options.set_value("graphics",Graphics.NAMES[i],Graphics.PRESETS[profile][i])
	pending_save=true

func use_economy():
	set_profile(0,SAFE_LINES)
	options.set_value("display","fps_cap",SAFE_LIMIT)

static func save(config:ConfigFile,path:String)->Error:
	# Keep the old file intact until a complete replacement is on disk.
	var tmp=path+".writing-"+str(OS.get_process_id())
	var status=config.save(tmp)
	if status==OK:status=DirAccess.rename_absolute(tmp,path)
	if status!=OK and FileAccess.file_exists(tmp):DirAccess.remove_absolute(tmp)
	return status

# Windows denies unlinking an open Godot file. Keep one small handle for
# this instance, so launching APIS twice never diagnoses the other as a crash.
# There is no timer, and no disk traffic while the world is running.
func begin()->bool:
	var pid=OS.get_process_id()
	var path="user://"+PREFIX+str(pid)+EXT
	# Windows may reuse the ID of an earlier process.
	interrupted=FileAccess.file_exists(path)
	held=FileAccess.open(path,FileAccess.WRITE_READ)
	if not held:return false
	marker=path
	held.store_line("APIS "+str(ProjectSettings.get_setting("application/config/version","")))
	held.flush()
	for file in DirAccess.get_files_at("user://"):
		if not file.begins_with(PREFIX) or not file.ends_with(EXT):continue
		var text=file.trim_prefix(PREFIX).trim_suffix(EXT)
		if not text.is_valid_int() or text.length()>10:continue
		var previous=int(text)
		if previous<=0 or previous==pid or str(previous)!=text:continue
		if OS.get_name()!="Windows" and OS.is_process_running(previous):continue
		if DirAccess.remove_absolute("user://"+file)==OK:interrupted=true
	return true

func finish(keep_prompt:=false):
	if held:
		held.close()
		held=null
	if not keep_prompt and not marker.is_empty() and FileAccess.file_exists(marker):
		DirAccess.remove_absolute(marker)
	marker=""
