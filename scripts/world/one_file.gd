extends ResourceFormatLoader
## Whatever has to be read behind the running game, as if it were one file: the engine reads it on one of its threads, where `work` does the reading.
## A thread of the game's own would not do. It gets a material only once the main thread has gone round again, and when the program is closed the main
## thread stops to wait for it, so neither would ever end. What is read while another file is being read is given at once.
## (No class_name: whoever wants it preloads it.)

## Nothing lies there, and no other has the same: several may be read at a time.
var _path := "res://%d.one_file" % get_instance_id()
var _work: Callable
var _over := false


## Begins at once.
func _init(work: Callable) -> void:
	_work = work
	ResourceLoader.add_resource_format_loader(self)
	ResourceLoader.load_threaded_request(_path, "", false, ResourceLoader.CACHE_MODE_IGNORE)


func is_over() -> bool:
	if not _over and ResourceLoader.load_threaded_get_status(_path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		ResourceLoader.load_threaded_get(_path)
		ResourceLoader.remove_resource_format_loader(self)
		_over = true
	return _over


## Stands still until it is over: for when the program is being closed and nothing goes round any more.
func wait() -> void:
	while not is_over():
		RenderingServer.force_sync()											# the thread waits for what it hands to the renderer
		OS.delay_msec(1)


func _recognize_path(path: String, _type: StringName) -> bool:
	return path == _path


func _load(_path_asked: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	_work.call()
	return Resource.new()
