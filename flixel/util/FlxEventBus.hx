package flixel.util;

import flixel.FlxBasic;
import flixel.FlxG;

private typedef BusListener =
{
	var callback:Dynamic->Void;
	var once:Bool;
	var owner:Null<FlxBasic>;
	var priority:Int;
	var removed:Bool;
}

/**
 * A simple message board: parts of the game send named events and others listen,
 * without knowing about each other. Listeners tied to an owner go away when the owner is destroyed.
 *
 * ```haxe
 * FlxEventBus.global.on("coin", data -> score += data.value, this);
 * FlxEventBus.global.emit("coin", {value: 10});
 * ```
 */
class FlxEventBus
{
	/**
	 * A shared bus. Its listeners are cleared when the state switches unless `keepOnStateSwitch` is set.
	 */
	public static var global(get, null):FlxEventBus;

	public var keepOnStateSwitch:Bool = false;

	/**
	 * Called for every event before its listeners, handy for logging.
	 */
	public var onAny:Null<(name:String, data:Dynamic) -> Void>;

	final listeners:Map<String, Array<BusListener>> = [];
	final sticky:Map<String, Dynamic> = [];

	public function new() {}

	/**
	 * Listens to `name`. Higher `priority` runs first. Returns the callback, for `off`.
	 */
	public function on(name:String, callback:Dynamic->Void, ?owner:FlxBasic, priority:Int = 0):Dynamic->Void
	{
		add(name, callback, false, owner, priority);
		return callback;
	}

	/**
	 * Listens to `name` for one event only.
	 */
	public function once(name:String, callback:Dynamic->Void, ?owner:FlxBasic, priority:Int = 0):Dynamic->Void
	{
		add(name, callback, true, owner, priority);
		return callback;
	}

	/**
	 * Listens to `name` and, if a sticky value was sent before, gets it right away.
	 */
	public function onSticky(name:String, callback:Dynamic->Void, ?owner:FlxBasic):Dynamic->Void
	{
		add(name, callback, false, owner, 0);
		if (sticky.exists(name))
			callback(sticky.get(name));
		return callback;
	}

	public function off(name:String, ?callback:Dynamic->Void):Void
	{
		final list = listeners.get(name);
		if (list == null)
			return;
		if (callback == null)
		{
			discard(list);
			listeners.remove(name);
			return;
		}
		for (listener in list.copy())
			if (Reflect.compareMethods(listener.callback, callback))
				drop(list, listener);
	}

	/**
	 * Removes every listener added with `owner`.
	 */
	public function offOwner(owner:FlxBasic):Void
	{
		for (list in listeners)
			for (listener in list.copy())
				if (listener.owner == owner)
					drop(list, listener);
	}

	/**
	 * Sends an event to its listeners. Returns how many got it.
	 */
	public function emit(name:String, ?data:Dynamic):Int
	{
		if (onAny != null)
			onAny(name, data);
		final list = listeners.get(name);
		if (list == null || list.length == 0)
			return 0;
		var count:Int = 0;
		for (listener in list.copy())
		{
			if (listener.removed)
				continue;
			if (listener.owner != null && listener.owner.destroyed)
			{
				drop(list, listener);
				continue;
			}
			if (listener.once)
				drop(list, listener);
			listener.callback(data);
			count++;
		}
		return count;
	}

	/**
	 * Sends an event and remembers it, so listeners added later with `onSticky` still get it.
	 */
	public function emitSticky(name:String, ?data:Dynamic):Int
	{
		sticky.set(name, data);
		return emit(name, data);
	}

	public function clearSticky(?name:String):Void
	{
		if (name == null)
			sticky.clear();
		else
			sticky.remove(name);
	}

	public function has(name:String):Bool
	{
		final list = listeners.get(name);
		return list != null && list.length > 0;
	}

	public function count(name:String):Int
	{
		final list = listeners.get(name);
		return list == null ? 0 : list.length;
	}

	public function clear():Void
	{
		clearListeners();
		sticky.clear();
	}

	function clearListeners():Void
	{
		for (list in listeners)
			discard(list);
		listeners.clear();
	}

	static function drop(list:Array<BusListener>, listener:BusListener):Void
	{
		listener.removed = true;
		list.remove(listener);
	}

	static function discard(list:Array<BusListener>):Void
	{
		for (listener in list)
			listener.removed = true;
		list.resize(0);
	}

	function add(name:String, callback:Dynamic->Void, once:Bool, owner:Null<FlxBasic>, priority:Int):Void
	{
		var list = listeners.get(name);
		if (list == null)
		{
			list = [];
			listeners.set(name, list);
		}
		final listener:BusListener = {
			callback: callback,
			once: once,
			owner: owner,
			priority: priority,
			removed: false
		};
		var index:Int = list.length;
		while (index > 0 && list[index - 1].priority < priority)
			index--;
		list.insert(index, listener);
	}

	static function get_global():FlxEventBus
	{
		if (global == null)
		{
			global = new FlxEventBus();
			FlxG.signals.preStateSwitch.add(() -> if (!global.keepOnStateSwitch)
			{
				global.clearListeners();
				global.clearSticky();
			});
		}
		return global;
	}
}
