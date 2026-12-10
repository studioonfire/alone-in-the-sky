class_name AtomicFile
extends RefCounted
## Writes a file so that a crash at any moment leaves either the old or the new
## content, never half of one (ADR 0008): write `<path>.tmp`, copy the current
## file to `<path>.bak`, then rename the `.tmp` over the file.

const TMP_SUFFIX: String = ".tmp"
const BACKUP_SUFFIX: String = ".bak"


## Writes [param text] to [param path] atomically; with [param rotate_backup]
## the previous file becomes [code]<path>.bak[/code] first.
static func write_text(path: String, text: String, rotate_backup: bool = true) -> Error:
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp: String = path + TMP_SUFFIX
	if error == OK:
		error = _write_file(tmp, text)
	if error == OK and rotate_backup and FileAccess.file_exists(path):
		error = DirAccess.copy_absolute(path, backup_of(path))
	if error == OK:
		error = DirAccess.rename_absolute(tmp, path)
	return error


## The file's text; [code]""[/code] when it does not exist.
static func read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


## The backup path of [param path].
static func backup_of(path: String) -> String:
	return path + BACKUP_SUFFIX


static func _write_file(path: String, text: String) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_string(text)
	file.close()
	return OK if stored else ERR_FILE_CANT_WRITE
