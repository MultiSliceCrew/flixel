package flixel.util;

import flixel.FlxG;

class FlxDebounce
{
	public var delay:Float;
	public var pending(get, never):Bool;
	public var useRealTime:Bool;

	var callback:Void->Void;
	var remaining:Float = -1;
	var hooked:Bool = false;
	var stamp:Float = 0;

	public function new(delay:Float, callback:Void->Void, useRealTime:Bool = false)
	{
		this.delay = delay;
		this.callback = callback;
		this.useRealTime = useRealTime;
	}

	public function call():Void
	{
		remaining = Math.max(0, delay);
		stamp = haxe.Timer.stamp();
		hook();
	}

	public function flush():Void
	{
		if (remaining < 0)
			return;
		remaining = -1;
		unhook();
		if (callback != null)
			callback();
	}

	public function cancel():Void
	{
		remaining = -1;
		unhook();
	}

	public function destroy():Void
	{
		cancel();
		callback = null;
	}

	function hook():Void
	{
		if (hooked)
			return;
		hooked = true;
		FlxG.signals.postUpdate.add(tick);
	}

	function unhook():Void
	{
		if (!hooked)
			return;
		hooked = false;
		FlxG.signals.postUpdate.remove(tick);
	}

	function tick():Void
	{
		if (useRealTime)
		{
			final now:Float = haxe.Timer.stamp();
			remaining -= now - stamp;
			stamp = now;
		}
		else
			remaining -= FlxG.elapsed;
		if (remaining <= 0)
		{
			remaining = 0;
			flush();
		}
	}

	inline function get_pending():Bool
	{
		return remaining >= 0;
	}
}

class FlxThrottle
{
	public var interval:Float;
	public var trailing:Bool;

	var callback:Void->Void;
	var lastCall:Float = Math.NEGATIVE_INFINITY;
	var queued:Bool = false;
	var hooked:Bool = false;

	public function new(interval:Float, callback:Void->Void, trailing:Bool = true)
	{
		this.interval = interval;
		this.callback = callback;
		this.trailing = trailing;
	}

	public function call():Bool
	{
		if (callback == null)
			return false;
		final now = FlxG.game.ticks / 1000;
		if (now - lastCall >= interval)
		{
			lastCall = now;
			queued = false;
			callback();
			return true;
		}
		if (trailing && !queued)
		{
			queued = true;
			if (!hooked)
			{
				hooked = true;
				FlxG.signals.postUpdate.add(tick);
			}
		}
		return false;
	}

	public function cancel():Void
	{
		queued = false;
		if (hooked)
		{
			hooked = false;
			FlxG.signals.postUpdate.remove(tick);
		}
	}

	public function destroy():Void
	{
		cancel();
		callback = null;
	}

	function tick():Void
	{
		if (!queued)
		{
			cancel();
			return;
		}
		final now = FlxG.game.ticks / 1000;
		if (now - lastCall >= interval)
		{
			lastCall = now;
			cancel();
			callback();
		}
	}
}
