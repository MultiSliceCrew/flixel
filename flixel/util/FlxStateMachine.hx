package flixel.util;

import flixel.FlxBasic;
import flixel.util.FlxSignal.FlxTypedSignal;

typedef FlxMachineState<T> =
{
	@:optional var enter:(from:Null<T>) -> Void;
	@:optional var update:(elapsed:Float) -> Void;
	@:optional var exit:(to:T) -> Void;

	/**
	 * Return false to refuse moving to a state.
	 */
	@:optional var canExitTo:(to:T) -> Bool;
}

/**
 * A small finite state machine for characters, menus and enemies.
 *
 * ```haxe
 * var fsm = new FlxStateMachine<String>();
 * fsm.state("idle", {update: e -> if (moving) fsm.go("run")});
 * fsm.state("run", {enter: _ -> sprite.animation.play("run")});
 * fsm.go("idle");
 * add(fsm);
 * ```
 */
class FlxStateMachine<T> extends FlxBasic
{
	public var current(default, null):Null<T>;
	public var previous(default, null):Null<T>;

	/**
	 * Seconds spent in the current state.
	 */
	public var stateTime(default, null):Float = 0;

	public var historyLimit:Int = 16;
	public var history(default, null):Array<T> = [];

	public final onChange:FlxTypedSignal<Null<T>->T->Void> = new FlxTypedSignal();

	final states:Map<String, FlxMachineState<T>> = [];
	final timed:Array<{after:Float, from:T, to:T}> = [];
	var changing:Bool = false;
	var queued:Null<T>;
	var hasQueued:Bool = false;

	var goingBack:Bool = false;

	public function new()
	{
		super();
	}

	public function state(id:T, ?handlers:FlxMachineState<T>):FlxStateMachine<T>
	{
		states.set(key(id), handlers ?? {});
		return this;
	}

	public inline function has(id:T):Bool
	{
		return states.exists(key(id));
	}

	public inline function is(id:T):Bool
	{
		return hasCurrent() && key(current) == key(id);
	}

	/**
	 * Moves to another state after `seconds` in `from`, if still there.
	 */
	public function after(from:T, seconds:Float, to:T):FlxStateMachine<T>
	{
		timed.push({after: seconds, from: from, to: to});
		return this;
	}

	/**
	 * Changes state, returns false if refused. Changes asked during enter or exit run right after.
	 */
	public function go(id:T, force:Bool = false):Bool
	{
		if (changing)
		{
			queued = id;
			hasQueued = true;
			return true;
		}
		if (!force && hasCurrent() && key(current) == key(id))
			return false;
		final from = hasCurrent() ? states.get(key(current)) : null;
		if (!force && from != null && from.canExitTo != null && !from.canExitTo(id))
			return false;

		changing = true;
		final old = current;
		final hadOld = hasCurrent();
		if (from != null && from.exit != null)
			from.exit(id);
		previous = old;
		current = id;
		stateTime = 0;
		final remember = hadOld && !goingBack;
		goingBack = false;
		if (remember)
		{
			history.push(old);
			while (history.length > historyLimit)
				history.shift();
		}
		final to = states.get(key(id));
		if (to != null && to.enter != null)
			to.enter(hadOld ? old : null);
		changing = false;
		onChange.dispatch(hadOld ? old : null, id);

		if (hasQueued)
		{
			hasQueued = false;
			final next = queued;
			queued = null;
			go(next);
		}
		return true;
	}

	/**
	 * Goes back to the state before the current one.
	 */
	public function back():Bool
	{
		if (history.length == 0)
			return false;
		final target = history.pop();
		goingBack = true;
		if (go(target))
			return true;
		goingBack = false;
		history.push(target);
		return false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (!hasCurrent())
			return;
		stateTime += elapsed;
		final s = states.get(key(current));
		if (s != null && s.update != null)
			s.update(elapsed);
		for (t in timed)
		{
			if (is(t.from) && stateTime >= t.after)
			{
				go(t.to);
				break;
			}
		}
	}

	public function clear():Void
	{
		states.clear();
		timed.resize(0);
		history.resize(0);
		current = null;
		previous = null;
		stateTime = 0;
	}

	inline function hasCurrent():Bool
	{
		return current != null;
	}

	static inline function key(id:Dynamic):String
	{
		return Std.string(id);
	}

	override public function destroy():Void
	{
		onChange.removeAll();
		clear();
		super.destroy();
	}
}
