package flixel.input;

import flixel.FlxBasic;
import flixel.FlxG;

/**
 * Remembers presses for a short time so an action pressed slightly too early still happens,
 * like jumping just before landing. Also finds sequences like quarter circle or double tap.
 *
 * ```haxe
 * var buffer = new FlxInputBuffer(0.15);
 * add(buffer);
 * if (FlxG.keys.justPressed.SPACE) buffer.press("jump");
 * if (onGround && buffer.consume("jump")) jump();
 * ```
 */
class FlxInputBuffer extends FlxBasic
{
	/**
	 * Seconds a press stays usable.
	 */
	public var window:Float;

	/**
	 * Seconds of history kept for `matched` and `doubleTap`.
	 */
	public var historyLength:Float = 1;

	/**
	 * Uses real time instead of game time, so slow motion does not stretch the window.
	 */
	public var realTime:Bool = false;

	public var time(default, null):Float = 0;

	final pending:Map<String, Float> = [];
	final history:Array<{action:String, time:Float}> = [];

	public function new(window:Float = 0.12)
	{
		super();
		this.window = window;
	}

	/**
	 * Records a press of `action` now.
	 */
	public function press(action:String):Void
	{
		pending.set(action, time);
		history.push({action: action, time: time});
	}

	/**
	 * Whether `action` was pressed within the window, without using it up.
	 */
	public function check(action:String, ?window:Float):Bool
	{
		final at:Null<Float> = pending.get(action);
		return at != null && time - at <= (window ?? this.window);
	}

	/**
	 * Like `check`, but uses the press so it only triggers once.
	 */
	public function consume(action:String, ?window:Float):Bool
	{
		if (!check(action, window))
			return false;
		pending.remove(action);
		return true;
	}

	/**
	 * Seconds since `action` was pressed, or -1 when it is not buffered.
	 */
	public function age(action:String):Float
	{
		final at:Null<Float> = pending.get(action);
		return at == null ? -1 : time - at;
	}

	/**
	 * Whether the last presses match `sequence` in order, each within `gap` seconds of the one before.
	 * With `consume`, the history is cleared after a match.
	 */
	public function matched(sequence:Array<String>, gap:Float = 0.25, consume:Bool = true):Bool
	{
		if (sequence.length == 0 || history.length < sequence.length)
			return false;
		final start:Int = history.length - sequence.length;
		if (time - history[history.length - 1].time > gap)
			return false;
		for (i in 0...sequence.length)
		{
			final entry = history[start + i];
			if (entry.action != sequence[i])
				return false;
			if (i > 0 && entry.time - history[start + i - 1].time > gap)
				return false;
		}
		if (consume)
			clearHistory();
		return true;
	}

	/**
	 * Whether `action` was pressed twice within `gap` seconds.
	 */
	public function doubleTap(action:String, gap:Float = 0.3, consume:Bool = true):Bool
	{
		return matched([action, action], gap, consume);
	}

	public function clear(?action:String):Void
	{
		if (action == null)
			pending.clear();
		else
			pending.remove(action);
	}

	public function clearHistory():Void
	{
		history.resize(0);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		time += realTime && FlxG.timeScale > 0 ? elapsed / FlxG.timeScale : elapsed;
		while (history.length > 0 && time - history[0].time > historyLength)
			history.shift();
		final expired:Array<String> = [for (action => at in pending) if (time - at > Math.max(window, historyLength)) action];
		for (action in expired)
			pending.remove(action);
	}

	override public function destroy():Void
	{
		pending.clear();
		history.resize(0);
		super.destroy();
	}
}
