package flixel.util;

import flixel.util.FlxSignal.FlxTypedSignal;

typedef FlxUndoAction =
{
	var name:String;
	var undo:Void->Void;
	var redo:Void->Void;
	@:optional var mergeKey:String;
	@:optional var time:Float;
}

class FlxUndoStack
{
	public var limit:Int;

	public var mergeWindow:Float = 0.5;

	public var canUndo(get, never):Bool;
	public var canRedo(get, never):Bool;
	public var undoName(get, never):Null<String>;
	public var redoName(get, never):Null<String>;
	public var undoCount(get, never):Int;
	public var redoCount(get, never):Int;
	public var dirty(get, never):Bool;

	public final onChange = new FlxTypedSignal<FlxUndoStack->Void>();

	final undoList:Array<FlxUndoAction> = [];
	final redoList:Array<FlxUndoAction> = [];
	var group:Null<Array<FlxUndoAction>> = null;
	var groupName:String = "";
	var groupDepth:Int = 0;
	var savedAction:Null<FlxUndoAction> = null;

	var savedLost:Bool = false;
	var running:Bool = false;
	var clock:Float = 0;

	public function new(limit:Int = 200)
	{
		this.limit = limit;
	}

	public function update(elapsed:Float):Void
	{
		clock += elapsed;
	}

	public function push(name:String, undo:Void->Void, redo:Void->Void, ?mergeKey:String):Void
	{
		add({name: name, undo: undo, redo: redo, mergeKey: mergeKey, time: clock});
	}

	public function execute(name:String, redo:Void->Void, undo:Void->Void, ?mergeKey:String):Void
	{
		run(redo);
		push(name, undo, redo, mergeKey);
	}

	public function add(action:FlxUndoAction):Void
	{
		if (running || action == null)
			return;
		if (action.time == null)
			action.time = clock;
		if (group != null)
		{
			group.push(action);
			return;
		}
		redoList.resize(0);
		final last = undoList.length > 0 ? undoList[undoList.length - 1] : null;
		if (last != null && action.mergeKey != null && last.mergeKey == action.mergeKey && action.time - last.time <= mergeWindow && last != savedAction)
		{
			final firstUndo = last.undo;
			undoList[undoList.length - 1] = {
				name: action.name,
				undo: firstUndo,
				redo: action.redo,
				mergeKey: action.mergeKey,
				time: action.time
			};
		}
		else
		{
			undoList.push(action);
			while (limit > 0 && undoList.length > limit)
			{
				final dropped = undoList.shift();
				if (dropped == savedAction)
					savedAction = null;
				else if (savedAction == null)
					savedLost = true;
			}
		}
		onChange.dispatch(this);
	}

	public function beginGroup(name:String):Void
	{
		if (groupDepth == 0)
		{
			group = [];
			groupName = name;
		}
		groupDepth++;
	}

	public function endGroup():Void
	{
		if (groupDepth == 0)
			return;
		groupDepth--;
		if (groupDepth > 0)
			return;
		final actions = group;
		group = null;
		if (actions == null || actions.length == 0)
			return;
		if (actions.length == 1)
		{
			add(actions[0]);
			return;
		}
		add({
			name: groupName,
			undo: () ->
			{
				var i = actions.length - 1;
				while (i >= 0)
				{
					actions[i].undo();
					i--;
				}
			},
			redo: () ->
			{
				for (action in actions)
					action.redo();
			}
		});
	}

	public function cancelGroup():Void
	{
		group = null;
		groupDepth = 0;
	}

	public function undo():Bool
	{
		if (undoList.length == 0)
			return false;
		final action = undoList.pop();
		run(action.undo);
		redoList.push(action);
		onChange.dispatch(this);
		return true;
	}

	public function redo():Bool
	{
		if (redoList.length == 0)
			return false;
		final action = redoList.pop();
		run(action.redo);
		undoList.push(action);
		onChange.dispatch(this);
		return true;
	}

	public function undoTo(count:Int):Int
	{
		var done = 0;
		while (done < count && undo())
			done++;
		return done;
	}

	public function clear():Void
	{
		undoList.resize(0);
		redoList.resize(0);
		group = null;
		groupDepth = 0;
		savedAction = null;
		savedLost = false;
		onChange.dispatch(this);
	}

	public function markSaved():Void
	{
		savedAction = undoList.length > 0 ? undoList[undoList.length - 1] : null;
		savedLost = false;
		onChange.dispatch(this);
	}

	public function history():Array<String>
	{
		return [for (action in undoList) action.name];
	}

	public function destroy():Void
	{
		clear();
		onChange.removeAll();
	}

	inline function get_canUndo():Bool
		return undoList.length > 0;

	inline function get_canRedo():Bool
		return redoList.length > 0;

	function get_undoName():Null<String>
		return undoList.length > 0 ? undoList[undoList.length - 1].name : null;

	function get_redoName():Null<String>
		return redoList.length > 0 ? redoList[redoList.length - 1].name : null;

	inline function get_undoCount():Int
		return undoList.length;

	inline function get_redoCount():Int
		return redoList.length;

	function get_dirty():Bool
		return savedLost || (undoList.length > 0 ? undoList[undoList.length - 1] : null) != savedAction;

	function run(action:Void->Void):Void
	{
		final before:Bool = running;
		running = true;
		try
		{
			action();
		}
		catch (e:haxe.Exception)
		{
			running = before;
			throw e;
		}
		running = before;
	}
}
