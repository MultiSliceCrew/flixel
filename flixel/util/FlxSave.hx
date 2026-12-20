package flixel.util;

import flixel.util.FlxDestroyUtil.IFlxDestroyable;
import flixel.util.FlxSignal.FlxTypedSignal;
import haxe.Exception;
import openfl.net.SharedObject;
import openfl.net.SharedObjectFlushStatus;

/**
 * A class to help automate and simplify save game functionality. A simple wrapper for the OpenFl's
 * SharedObject, with a couple helpers. It's used automatically by various flixel utilities like
 * the sound tray, as well as some debugging features.
 *
 * ## Resources
 * - [Handbook - FlxSave](https://haxeflixel.com/documentation/flxsave/)
 * - [Demo - Save](https://haxeflixel.com/demos/Save/)
 *
 * ## Making your own
 * You can use a specific save name and path by calling the following,
 * ```haxe
 * FlxG.save.bind("myGameName", "myGameStudioName");
 * ```
 * It is recommended that you do so before creating an instance of FlxGame.
 *
 * Note: It is NOT recommended to make you own instance of `FlxSave`, one is made for you when
 * a FlxGame is created at `FlxG.save`. The default `name` and `path` is specified by your
 * Project.xml's "file" and "company", respectively. That said, nothing is stopping you from
 * instantiating your own instance.
 *
 * ## Default Paths
 * - Windows: ```"C:\Users\<username>\AppData\Roaming\<localPath>\<name>.sol"```
 * - Mac: ```"/Users/<username>/Library/Application Support/<localPath>/<name>.sol"```
 * - Linux: ```"/home/<username>/.local/share/<localPath>/<name>.sol"```
 * - Chrome: In the developer tools, go to the Application tab, and under
 *     `Storage->Local Storage->https://<url>.com` with the key:`<localPath>:<name>"`
 *
 * ## 5.0.0 Migration
 * In older version of flixel, a null path on html5 would use the current url. FlxSaves with a
 * null path will now look for that path, if the new default path is not found. If data is found
 * at the legacy, it is loaded, but `flush` calls will save to the new default path. The old save
 * is not deleted.
 *
 * Prior to 5.0.0, FlxG.save's default save name was `"flixel"`, now it uses the project name as
 * defined in Project.xml. FlxG.save will automatically look for the old default save if the new
 * one is not found, and any flush call will save to the new path and id.
 *
 * Previously, on desktop targets, saves were added to subfolders based on the project's name and
 * company, eg: `"/<app company>/<app title>/<localPath>/<name>.sol"`. This prevent separate
 * projects from referencing each others saves (this was OpenFL attempting to mirror Flash's
 * SharedObject behaviour). To allow cross-save referencing, the new location is simply:
 * `'/<localPath>/<name>.sol'`. If no data is found in this location, `FlxSave` will look in the
 * old location, any `flush` call will save to the new location. For example, a save named with the
 * old default name `"flixel"` may be saved at `"<...>/FooBarGames/PorbsAdventure/flixel.sol"`.
 * The new default save name "PorbsAdventure" would be at `"<...>/FooBarGames/PorbsAdventure.sol"`.
 * @see [Flixel 5.0.0 Migration guide](https://github.com/HaxeFlixel/flixel/wiki/Flixel-5.0.0-Migration-guide)
 */
@:allow(flixel.util.FlxSharedObject)
class FlxSave implements IFlxDestroyable
{
	static var invalidChars = ~/[ ~%&\\;:"',<>?#]+/g;
	
	/**
	 * Checks for `~%&\;:"',<>?#` or space characters
	 */
	static function hasInvalidChars(str:String)
	{
		#if html5
		// most chars are fine on browsers
		return true;
		#else
		return invalidChars.match(str);
		#end
	}
	
	/**
	 * Converts invalid characters to "-", producing a valid string for a FlxSave's name and path
	 */
	@:allow(flixel.FlxG.initSave)
	static function validate(str:String)
	{
		#if html5
		// most chars are fine on browsers
		return str;
		#else
		return invalidChars.split(str).join("-");
		#end
	}
	
	/**
	 * Converts invalid characters to "-", and logs a warning in debug mode
	 */
	static function validateAndWarn(str, fieldId:String)
	{
		var newStr = validate(str);
		#if debug
		if (newStr != str)
			FlxG.log.warn('FlxSave $fieldId: "$str" contains invalid characters, using "$newStr" instead');
		#end
		return newStr;
	}
	
	/**
	 * Allows you to directly access the data container in the local shared object.
	 */
	public var data(default, null):Dynamic;
	
	/**
	 * The name of the local shared object.
	 */
	public var name(get, never):String;
	
	/**
	 * The path of the local shared object.
	 * @since 4.6.0
	 */
	public var path(get, never):String;
	
	/**
	 * The current status of the save.
	 * @since 5.0.0
	 */
	public var status(default, null):FlxSaveStatus = EMPTY;
	
	/**
	 * Wether the save was successfully bound.
	 * @since 5.0.0
	 */
	public var isBound(get, never):Bool;
	
	/**
	 * The local shared object itself.
	 */
	var _sharedObject:SharedObject;
	
	public function new() {}
	
	/**
	 * Clean up memory.
	 */
	public function destroy():Void
	{
		_autoSaves.remove(this);
		dirty = false;
		_sharedObject = null;
		status = EMPTY;
		data = null;
	}
	
	/**
	 * Returns `true` if a save file exists at the given location.
	 * Note this does not parse the save file or check its validity.
	 *
	 * @param   name          The name of the save (should be the same each time to access old data).
	 *                        May not contain spaces or any of the following characters:
	 *                        `~ % & \ ; : " ' , < > ? #`
	 * @param   path          The full or partial path to the file that created the shared object.
	 *                        Mainly used to differentiate from other FlxSaves. If you do not specify
	 *                        this parameter, the company name specified in your Project.xml is used.
	 * @return  Whether a file exists at the location.
	 */
	public static function exists(name, ?path:String):Bool
	{
		return FlxSharedObject.exists(name, path);
	}
	
	/**
	 * Automatically creates or reconnects to locally saved data.
	 *
	 * @param   name          The name of the save (should be the same each time to access old data).
	 *                        May not contain spaces or any of the following characters:
	 *                        `~ % & \ ; : " ' , < > ? #`
	 * @param   path          The full or partial path to the file that created the shared object.
	 *                        Mainly used to differentiate from other FlxSaves. If you do not specify
	 *                        this parameter, the company name specified in your Project.xml is used.
	 * @param   backupParser  If there is an error parsing the raw save data, this will be called as
	 *                        a backup. if null is returned, the save will stay in an error state.
	 *                        **Note:** This arg is never used when targeting flash
	 * @return  Whether or not you successfully connected to the save data.
	 */
	public function bind(name:String, ?path:String, ?backupParser:(String, Exception) -> Null<Any>):Bool
	{
		destroy();
		
		name = validateAndWarn(name, "name");
		if (path != null)
			path = validateAndWarn(path, "path");
			
		try
		{
			switch FlxSharedObject.getLocal(name, path)
			{
				case SUCCESS(sharedObject):
					_sharedObject = sharedObject;
					data = _sharedObject.data;
					status = BOUND(name, path);
					return true;
				#if !flash
				case FAILURE(PARSING(rawData, exception), sharedObject) if (backupParser != null):
					// Use the provided backup parser
					final parsedData = backupParser(rawData, exception);
					if (parsedData == null)
					{
						status = LOAD_ERROR(PARSING(rawData, exception));
						return false;
					}
					
					_sharedObject = sharedObject;
					data = parsedData;
					@:privateAccess
					sharedObject.data = parsedData;
					status = BOUND(name, path);
					return true;
				#end
				case FAILURE(type, sharedObject):
					_sharedObject = sharedObject;
					status = LOAD_ERROR(type);
					return false;
			}
		}
		catch (e)
		{
			FlxG.log.error('Error:${e.message} name:"$name", path:"$path".');
			destroy();
			return false;
		}
	}
	
	/**
	 * Creates a new FlxSave and copies the data from old to new,
	 * flushes the new save (if changed) and then optionally erases the old save.
	 *
	 * @param   name         The name of the save.
	 * @param   path         The full or partial path to the file that created the save.
	 * @param   overwrite    Whether the data should overwrite, should the 2 saves share data fields. defaults to false.
	 * @param   eraseSave    Whether to erase the save after successfully migrating the data. defaults to true.
	 * @param   minFileSize  If you need X amount of space for your save, specify it here.
	 * @return  Whether or not you successfully found, merged and flushed data.
	 */
	public function mergeDataFrom(name:String, ?path:String, overwrite = false, eraseSave = true, minFileSize = 0):Bool
	{
		if (!checkStatus())
			return false;
			
		final oldSave = new FlxSave();
		// check old save location
		if (oldSave.bind(name, path))
		{
			final success = mergeData(oldSave.data, overwrite, minFileSize);
			
			if (eraseSave)
				oldSave.erase();
			oldSave.destroy();
			
			// save changes, if there are any
			return success;
		}
		
		oldSave.destroy();
		
		return false;
	}
	
	/**
	 * Copies the given data over to this save and flushes (if changed).
	 *
	 * @param   sourceData   The data to merge
	 * @param   overwrite    Whether the data should overwrite, should the 2 saves share data fields. defaults to false.
	 * @param   minFileSize  If you need X amount of space for your save, specify it here.
	 * @return  Whether or not you successfully saved the data.
	 */
	public function mergeData(sourceData:Dynamic, overwrite = false, minFileSize = 0)
	{
		var hasAnyField = false;
		for (field in Reflect.fields(sourceData))
		{
			hasAnyField = true;
			// Don't overwrite any existing data in the new save
			if (overwrite || !Reflect.hasField(data, field))
				Reflect.setField(data, field, Reflect.field(sourceData, field));
		}
		
		// save changes, if there are any
		if (hasAnyField)
			return flush(minFileSize);
			
		return true;
	}
	
	/**
	 * A way to safely call flush() and destroy() on your save file.
	 * Will correctly handle storage size popups and all that good stuff.
	 * If you don't want to save your changes first, just call destroy() instead.
	 *
	 * @param   minFileSize  If you need X amount of space for your save, specify it here.
	 * @return  The result of result of the flush() call (see below for more details).
	 */
	public function close(minFileSize:Int = 0):Bool
	{
		var success = flush(minFileSize);
		destroy();
		return success;
	}
	
	/**
	 * Writes the local shared object to disk immediately. Leaves the object open in memory.
	 *
	 * @param   minFileSize  If you need X amount of space for your save, specify it here.
	 * @return  Whether or not the data was written immediately. False could be an error OR a storage request popup.
	 */
	public function flush(minFileSize:Int = 0):Bool
	{
		if (!checkStatus())
			return false;
			
		try
		{
			final result = _sharedObject.flush(minFileSize);
			
			if (result != FLUSHED)
				status = SAVE_ERROR(STORAGE);
		}
		catch (e)
		{
			status = SAVE_ERROR(ENCODING(e));
		}
		
		final error = status;
		checkStatus();
		
		if (isBound)
		{
			dirty = false;
			onFlushed.dispatch(true);
		}
		else
		{
			onFlushed.dispatch(false);
			onFlushError.dispatch(error);
		}
		
		return isBound;
	}
	
	/**
	 * Erases everything stored in the local shared object.
	 * Data is immediately erased and the object is saved that way,
	 * so use with caution!
	 *
	 * @return	Returns false if the save object is not bound yet.
	 */
	public function erase():Bool
	{
		if (!checkStatus())
			return false;
			
		_sharedObject.clear();
		data = {};
		return true;
	}
	
	/**
	 * Handy utility function for checking and warning if the shared object is bound yet or not.
	 *
	 * @return	Whether the shared object was bound yet.
	 */
	function checkStatus():Bool
	{
		switch (status)
		{
			case BOUND(name, path):
				return true;
			case EMPTY:
				FlxG.log.warn("You must call save.bind() before you can read or write data.");
			case SAVE_ERROR(STORAGE):
				FlxG.log.error("FlxSave is requesting extra storage space");
			case SAVE_ERROR(ENCODING(e)):
				FlxG.log.error('There was an problem encoding the save data: ${e.message}');
			case LOAD_ERROR(IO(e)):
				FlxG.log.error('IO ERROR: ${e.message}');
			case LOAD_ERROR(INVALID_NAME(name, reason)):
				FlxG.log.error('Invalid name:"$name", ${reason == null ? "" : reason}.');
			case LOAD_ERROR(INVALID_PATH(path, reason)):
				FlxG.log.error('Invalid path:"$path", ${reason == null ? "" : reason}.');
			case LOAD_ERROR(PARSING(rawData, e)):
				FlxG.log.error('Error parsing "$rawData", ${e.message}.');
			case found:
				throw 'Unexpected status: $found';
		}
		return false;
	}
	
	function get_name()
	{
		return switch (status)
		{
			// can't use the pattern var `name` or it will break in 4.0.5
			case BOUND(n, _): n;
			default: null;
		}
	}
	
	function get_path()
	{
		return switch (status)
		{
			// can't use the pattern var `path` or it will break in 4.0.5
			case BOUND(_, p): p;
			default: null;
		}
	}
	
	inline function get_isBound()
	{
		return status.match(BOUND(_, _));
	}
	
	/**
	 * Scans the data for any properties.
	 * @since 5.0.0
	 */
	/**
	 * Reads a field from `data`, or `defaultValue` when it is missing or null.
	 * @since 6.1.2-fork
	 */
	public function get<T>(key:String, defaultValue:T):T
	{
		if (data == null || !Reflect.hasField(data, key))
			return defaultValue;
		var value:Dynamic = Reflect.field(data, key);
		return value != null ? value : defaultValue;
	}

	/**
	 * Writes a field to `data`, flushing right away when `flushNow` is true.
	 * @since 6.1.2-fork
	 */
	public function set<T>(key:String, value:T, flushNow = false):T
	{
		if (data != null)
		{
			Reflect.setField(data, key, value);
			if (flushNow)
				flush();
			else
				markDirty();
		}
		return value;
	}

	/**
	 * Whether `data` has the field.
	 * @since 6.1.2-fork
	 */
	public function has(key:String):Bool
	{
		return data != null && Reflect.hasField(data, key);
	}

	/**
	 * Removes a field from `data`.
	 * @since 6.1.2-fork
	 */
	public function remove(key:String, flushNow = false):Bool
	{
		if (data == null || !Reflect.hasField(data, key))
			return false;
		Reflect.deleteField(data, key);
		if (flushNow)
			flush();
		else
			markDirty();
		return true;
	}

	/**
	 * Dispatched after every `flush`, with `true` when it worked.
	 * @since 6.1.2-fork
	 */
	public final onFlushed = new FlxTypedSignal<Bool->Void>();

	/**
	 * Dispatched when a `flush` fails, with the error.
	 * @since 6.1.2-fork
	 */
	public final onFlushError = new FlxTypedSignal<FlxSaveStatus->Void>();

	/**
	 * Whether `data` changed through `set`, `remove`, `setPath` or `markDirty` since the last `flush`.
	 * @since 6.1.2-fork
	 */
	public var dirty(default, null):Bool = false;

	/**
	 * When on, a dirty save is flushed by itself `flushDelay` seconds after the last change,
	 * and right away when the game loses focus or switches state.
	 * @since 6.1.2-fork
	 */
	public var autoFlush(default, set):Bool = false;

	/**
	 * Seconds to wait after the last change before an automatic flush.
	 * @since 6.1.2-fork
	 */
	public var flushDelay:Float = 1;

	var _changedAt:Float = 0;

	static var _autoSaves:Array<FlxSave> = [];
	static var _autoHooked:Bool = false;

	/**
	 * Marks the save as changed, for edits made straight to `data`.
	 * @since 6.1.2-fork
	 */
	public function markDirty():Void
	{
		dirty = true;
		_changedAt = haxe.Timer.stamp();
	}

	/**
	 * Flushes only when something changed.
	 * @return Whether a flush happened and worked.
	 * @since 6.1.2-fork
	 */
	public function flushIfDirty(minFileSize:Int = 0):Bool
	{
		return dirty && flush(minFileSize);
	}

	function set_autoFlush(value:Bool):Bool
	{
		autoFlush = value;
		_autoSaves.remove(this);
		if (value)
		{
			_autoSaves.push(this);
			hookAutoFlush();
		}
		return value;
	}

	static function hookAutoFlush():Void
	{
		if (_autoHooked)
			return;
		_autoHooked = true;
		FlxG.signals.preUpdate.add(() -> autoFlushAll(false));
		FlxG.signals.focusLost.add(() -> autoFlushAll(true));
		FlxG.signals.preStateSwitch.add(() -> autoFlushAll(true));
	}

	static function autoFlushAll(now:Bool):Void
	{
		if (_autoSaves.length == 0)
			return;
		final time = haxe.Timer.stamp();
		for (save in _autoSaves.copy())
			if (save.dirty && (now || time - save._changedAt >= save.flushDelay))
				save.flush();
	}

	/**
	 * Reads a value through nested objects with a dotted path, like `"options.audio.volume"`.
	 * @since 6.1.2-fork
	 */
	public function getPath<T>(path:String, defaultValue:T):T
	{
		var node:Dynamic = data;
		for (part in path.split("."))
		{
			if (node == null || !Reflect.hasField(node, part))
				return defaultValue;
			node = Reflect.field(node, part);
		}
		return node != null ? node : defaultValue;
	}

	/**
	 * Writes a value through nested objects with a dotted path, making the objects that are missing.
	 * @since 6.1.2-fork
	 */
	public function setPath<T>(path:String, value:T, flushNow = false):T
	{
		if (data == null)
			return value;
		final parts = path.split(".");
		var node:Dynamic = data;
		for (i in 0...parts.length - 1)
		{
			var next:Dynamic = Reflect.field(node, parts[i]);
			if (next == null || !Reflect.isObject(next) || (next is String))
			{
				next = {};
				Reflect.setField(node, parts[i], next);
			}
			node = next;
		}
		Reflect.setField(node, parts[parts.length - 1], value);
		if (flushNow)
			flush();
		else
			markDirty();
		return value;
	}

	/**
	 * The data format version stored by `migrate`, `0` for saves that never ran it.
	 * @since 6.1.2-fork
	 */
	public var version(get, never):Int;

	function get_version():Int
	{
		final value:Dynamic = data != null ? Reflect.field(data, VERSION_FIELD) : null;
		return value is Int ? value : 0;
	}

	static inline final VERSION_FIELD:String = "__saveVersion";

	/**
	 * Updates old save data one version at a time. `steps[0]` turns version 0 into 1, `steps[1]` turns 1 into 2,
	 * and so on. Only the steps after the stored version run, and the new version is stored.
	 * If a step throws, the version stays at the last step that worked.
	 *
	 * @param   steps     Functions that change `data` in place
	 * @param   flushNow  Whether to flush after the steps ran
	 * @return  How many steps ran
	 * @since 6.1.2-fork
	 */
	public function migrate(steps:Array<Dynamic->Void>, flushNow = true):Int
	{
		if (data == null || steps == null)
			return 0;
		var current = version;
		var ran = 0;
		while (current < steps.length)
		{
			try
			{
				steps[current](data);
			}
			catch (e)
			{
				FlxG.log.error('FlxSave: migration from version $current failed: ${e.message}');
				break;
			}
			current++;
			ran++;
			Reflect.setField(data, VERSION_FIELD, current);
		}
		if (ran > 0)
		{
			if (flushNow)
				flush();
			else
				markDirty();
		}
		return ran;
	}

	public function isEmpty()
	{
		return data == null || Reflect.fields(data).length == 0;
	}

	/**
	 * The names of every field in `data`.
	 * @since 6.1.2-fork
	 */
	public function keys():Array<String>
	{
		return data == null ? [] : Reflect.fields(data);
	}

	/**
	 * Serializes `data` into the same format used on disk.
	 * @since 6.1.2-fork
	 */
	public function exportData():Null<String>
	{
		if (data == null)
			return null;
		final serializer = new haxe.Serializer();
		serializer.useCache = true;
		serializer.serialize(data);
		return serializer.toString();
	}

	/**
	 * Reads data made by `exportData` into this save.
	 * @since 6.1.2-fork
	 */
	public function importData(raw:String, overwrite = true, flushNow = true):Bool
	{
		if (data == null || raw == null || raw.length == 0)
			return false;
		final parsed:Dynamic = try haxe.Unserializer.run(raw) catch (_:Dynamic) null;
		if (parsed == null || Type.typeof(parsed) != TObject)
			return false;
		if (overwrite)
			for (field in Reflect.fields(data))
				if (!Reflect.hasField(parsed, field))
					Reflect.deleteField(data, field);
		for (field in Reflect.fields(parsed))
			if (overwrite || !Reflect.hasField(data, field))
				Reflect.setField(data, field, Reflect.field(parsed, field));
		return flushNow ? flush() : true;
	}

	/**
	 * Deep copies `data`, so it can be changed without touching the save.
	 * @since 6.1.2-fork
	 */
	public function snapshot():Dynamic
	{
		final raw = exportData();
		return raw == null ? {} : haxe.Unserializer.run(raw);
	}

	/**
	 * The size of the serialized data in bytes.
	 * @since 6.1.2-fork
	 */
	public function byteSize():Int
	{
		final raw = exportData();
		return raw == null ? 0 : haxe.io.Bytes.ofString(raw).length;
	}

	#if sys
	/**
	 * The file the save is written to, or null when unbound.
	 * @since 6.1.2-fork
	 */
	public var filePath(get, never):Null<String>;

	@:access(openfl.net.SharedObject)
	function get_filePath():Null<String>
	{
		if (_sharedObject == null)
			return null;
		#if (android || ios)
		return SharedObject.__getPath(_sharedObject.__localPath, _sharedObject.__name);
		#else
		return FlxSharedObject.getPath(_sharedObject.__localPath, _sharedObject.__name);
		#end
	}

	/**
	 * Writes the serialized data to `file`.
	 * @since 6.1.2-fork
	 */
	public function backup(file:String):Bool
	{
		final raw = exportData();
		if (raw == null)
			return false;
		try
		{
			final directory = haxe.io.Path.directory(file);
			if (directory.length > 0 && !sys.FileSystem.exists(directory))
				sys.FileSystem.createDirectory(directory);
			final temp = file + ".tmp";
			sys.io.File.saveContent(temp, raw);
			if (sys.FileSystem.exists(file))
				sys.FileSystem.deleteFile(file);
			sys.FileSystem.rename(temp, file);
			return true;
		}
		catch (_:Dynamic)
		{
			return false;
		}
	}

	/**
	 * Reads a file made by `backup` into this save.
	 * @since 6.1.2-fork
	 */
	public function restore(file:String, overwrite = true, flushNow = true):Bool
	{
		if (!sys.FileSystem.exists(file))
			return false;
		final raw = try sys.io.File.getContent(file) catch (_:Dynamic) null;
		return raw != null && importData(raw, overwrite, flushNow);
	}

	/**
	 * Keeps the newest `keep` backups of this save inside `directory`, named `<name>-<time>.sav`.
	 * @return The path of the new backup, or null when it failed.
	 * @since 6.1.2-fork
	 */
	public function rotateBackup(directory:String, keep = 5):Null<String>
	{
		final prefix = (name ?? "save") + "-";
		final file = haxe.io.Path.join([directory, prefix + DateTools.format(Date.now(), "%Y%m%d-%H%M%S") + ".sav"]);
		if (!backup(file))
			return null;
		final existing = listBackups(directory);
		while (existing.length > Math.max(1, keep))
		{
			try
			{
				sys.FileSystem.deleteFile(existing.shift());
			}
			catch (_:Dynamic) {}
		}
		return file;
	}

	/**
	 * Lists the backups of this save in `directory`, oldest first.
	 * @since 6.1.2-fork
	 */
	public function listBackups(directory:String):Array<String>
	{
		final prefix = (name ?? "save") + "-";
		if (!sys.FileSystem.exists(directory) || !sys.FileSystem.isDirectory(directory))
			return [];
		final result = [
			for (entry in sys.FileSystem.readDirectory(directory))
				if (StringTools.startsWith(entry, prefix) && StringTools.endsWith(entry, ".sav"))
					haxe.io.Path.join([directory, entry])
		];
		result.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
		return result;
	}
	#end
}

/**
 * Internal helper for overriding OpenFL save directories. Ignored on flash. If no data is found at
 * the desired path, it will check the legacy path, but `flush` calls will save to the new path.
 *
 * ## Paths
 * - Windows: ```"C:\Users\<username>\AppData\Roaming\<localPath>\<name>.sol"```
 * - Mac: ```"/Users/<username>/Library/Application Support/<localPath>/<name>.sol"```
 *
 * If localPath is null, the Project.xml's app company metadata is used. FlxG.save's default bind
 * args are `bind(app.company, app.file)`.
 *
 * ## Legacy Paths
 * Openfl's default save location are created using app metadata from the Project.xml
 * - Windows: ```"C:\Users\<username>\AppData\Roaming\<app company>\<app title>\<localPath>\<name>.sol"```
 * - Mac: ```"/Users/<username>/Library/Application Support/<app company>/<app title>/<localPath>/<name>.sol"```
 *
 * This prevents 2 different HaxeFlixel apps from using each other's save files, but cross-save
 * referencing is a really cool idea so let's allow it!
 */
@:access(openfl.net.SharedObject)
private class FlxSharedObject extends SharedObject
{
	#if (flash || android || ios)
	/** Use SharedObject as usual */
	public static function getLocal(name:String, ?localPath:String):LoadResult
	{
		try
		{
			final obj = SharedObject.getLocal(name, localPath);
			return SUCCESS(obj);
		}
		catch (e)
		{
			// We can't detect parsing or naming errors in flash, just use IO for everything
			return FAILURE(IO(e));
		}
	}
	
	public static function exists(name:String, ?path:String)
	{
		return sys.FileSystem.exists(SharedObject.__getPath(path, name));
	}
	#else
	static var all:Map<String, FlxSharedObject>;
	
	static function init()
	{
		if (all == null)
		{
			all = new Map();
			
			var app = lime.app.Application.current;
			if (app != null)
				app.onExit.add(onExit);
		}
	}
	
	static function onExit(_)
	{
		for (sharedObject in all)
			sharedObject.flush();
	}
	
	/**
	 * Returns the company name listed in the Project.xml
	 */
	static function getDefaultLocalPath()
	{
		var meta = openfl.Lib.current.stage.application.meta;
		var path = meta["company"];
		if (path == null || path == "")
			path = "HaxeFlixel";
		else
			path = FlxSave.validate(path);
			
		return path;
	}
	
	public static function getLocal(name:String, ?localPath:String):LoadResult
	{
		if (name == null || name == "")
			return FAILURE(INVALID_NAME(name));
			
		if (localPath == null)
			localPath = "";
			
		var id = localPath + "/" + name;
		
		init();
		
		if (!all.exists(id))
		{
			var encodedData = null;
			
			if (~/(?:^|\/)\.\.\//.match(localPath))
				return FAILURE(INVALID_PATH(localPath, "../ not allowed in localPath"));
				
			try
			{
				encodedData = getData(name, localPath);
			}
			catch (e)
			{
				return FAILURE(IO(e));
			}
			
			if (localPath == "")
				localPath = getDefaultLocalPath();
				
			final sharedObject = new FlxSharedObject();
			sharedObject.data = {};
			sharedObject.__localPath = localPath;
			sharedObject.__name = name;
			
			if (encodedData != null && encodedData != "")
			{
				try
				{
					sharedObject.data = new haxe.Unserializer(encodedData).unserialize();
				}
				catch (e)
				{
					all.set(id, sharedObject);
					return FAILURE(PARSING(encodedData, e), sharedObject);
				}
			}
			
			all.set(id, sharedObject);
		}
		
		return SUCCESS(all.get(id));
	}
	
	#if (js && html5)
	static function getData(name:String, ?localPath:String)
	{
		final storage = js.Browser.getLocalStorage();
		if (storage == null)
			return null;
			
		function get(path:String)
		{
			return storage.getItem(path + ":" + name);
		}
		
		// do not check for legacy saves when path is provided
		if (localPath != null && localPath != "")
			return get(localPath);
			
		var encodedData:String;
		// check default localPath
		encodedData = get(getDefaultLocalPath());
		if (encodedData != null)
			return encodedData;
			
		// check pre-5.0.0 default local path
		encodedData = get(js.Browser.window.location.pathname);
		if (encodedData != null)
			return encodedData;
			
		// check pre-4.6.0 default local path
		return get(js.Browser.window.location.href);
	}
	
	public static function exists(name:String, ?localPath:String)
	{
		final storage = js.Browser.getLocalStorage();
		
		if (storage == null)
			return false;
			
		inline function has(path:String)
		{
			return storage.getItem(path + ":" + name) != null;
		}
		
		if (localPath != null && localPath != "")
			return has(localPath);
			
		return has(getDefaultLocalPath()) || has(js.Browser.window.location.pathname) || has(js.Browser.window.location.href);
	}
	
	// should include every sys target
	#else
	static function getData(name:String, ?localPath:String)
	{
		var path = getPath(localPath, name);
		if (sys.FileSystem.exists(path))
			return sys.io.File.getContent(path);
			
		// No save found, check the legacy save path
		path = getLegacyPath(localPath, name);
		if (sys.FileSystem.exists(path))
			return sys.io.File.getContent(path);
			
		return null;
	}
	
	static function getPath(localPath:String, name:String):String
	{
		// Avoid ever putting .sol files directly in AppData
		if (localPath == "")
			localPath = getDefaultLocalPath();
			
		var directory = lime.system.System.applicationStorageDirectory;
		var path = haxe.io.Path.normalize('$directory/../../../$localPath') + "/";
		
		name = StringTools.replace(name, "//", "/");
		name = StringTools.replace(name, "//", "/");
		
		if (StringTools.startsWith(name, "/"))
		{
			name = name.substr(1);
		}
		
		if (StringTools.endsWith(name, "/"))
		{
			name = name.substring(0, name.length - 1);
		}
		
		if (name.indexOf("/") > -1)
		{
			var split = name.split("/");
			name = "";
			
			for (i in 0...(split.length - 1))
			{
				name += "#" + split[i] + "/";
			}
			
			name += split[split.length - 1];
		}
		
		return path + name + ".sol";
	}
	
	/**
	 * Whether the save exists, checks both the old and new path.
	 */
	public static inline function exists(name:String, ?localPath:String)
	{
		return newExists(name, localPath) || legacyExists(localPath, name);
	}
	
	/**
	 * Whether the save exists, checks the NEW location
	 */
	static inline function newExists(name:String, ?localPath:String)
	{
		return sys.FileSystem.exists(getPath(localPath, name));
	}
	
	static inline function getLegacyPath(localPath:String, name:String)
	{
		return SharedObject.__getPath(localPath, name);
	}
	
	/**
	 * Whether the save exists, checks the LEGACY location
	 */
	static inline function legacyExists(name:String, ?localPath:String)
	{
		return sys.FileSystem.exists(getLegacyPath(localPath, name));
	}
	
	override function flush(minDiskSpace:Int = 0)
	{
		if (Reflect.fields(data).length == 0)
		{
			return SharedObjectFlushStatus.FLUSHED;
		}
		
		var encodedData = haxe.Serializer.run(data);
		
		try
		{
			var path = getPath(__localPath, __name);
			var directory = haxe.io.Path.directory(path);
			
			if (!sys.FileSystem.exists(directory))
				SharedObject.__mkdir(directory);
				
			var output = sys.io.File.write(path, false);
			output.writeString(encodedData);
			output.close();
		}
		catch (e:Dynamic)
		{
			return SharedObjectFlushStatus.PENDING;
		}
		
		return SharedObjectFlushStatus.FLUSHED;
	}
	
	override function clear()
	{
		data = {};
		
		try
		{
			var path = getPath(__localPath, __name);
			
			if (sys.FileSystem.exists(path))
				sys.FileSystem.deleteFile(path);
		}
		catch (e:Dynamic) {}
	}
	#end
	#end
}

enum LoadResult
{
	SUCCESS(obj:SharedObject);
	FAILURE(type:LoadFailureType, ?obj:SharedObject);
}

enum LoadFailureType
{
	/** Malformed name string */
	INVALID_NAME(name:String, ?message:String);
	
	/** Malformed path string */
	INVALID_PATH(path:String, ?message:String);
	
	/** An error while retrieving the data */
	IO(exception:Exception);
	
	/** An error while parsing the data */
	PARSING(rawData:String, exception:Exception);
}

enum SaveFailureType
{
	/** FlxSave is requesting extra storage space **/
	STORAGE;
	
	/** There was an problem encoding the save data */
	ENCODING(e:Exception);
}

enum FlxSaveStatus
{
	/**
	 * The initial state, call bind() in order to use.
	 */
	EMPTY;
	
	/**
	 * The save is set up correctly.
	 */
	BOUND(name:String, ?path:String);
	
	/**
	 * There was an issue during `flush`. Previously known as `ERROR(msg:String)`
	 */
	SAVE_ERROR(type:SaveFailureType);
	
	/**
	 * There was an issue while loading
	 */
	LOAD_ERROR(type:LoadFailureType);
	
	@:noCompletion
	@:deprecated("FlxSaveStatus.ERROR is never used, it has been replaced by SAVE_ERROR")
	ERROR(msg:String);
}
