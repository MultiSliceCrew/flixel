package flixel.util;

class FlxCooldowns
{
	public var timeScale:Float = 1;

	public var paused:Bool = false;

	final remaining:Map<String, Float> = [];
	final durations:Map<String, Float> = [];
	final callbacks:Map<String, Void->Void> = [];

	public function new() {}

	public function update(elapsed:Float):Void
	{
		if (paused)
			return;
		final step = elapsed * timeScale;
		var done:Array<String> = null;
		for (key => value in remaining)
		{
			final next = value - step;
			if (next <= 0)
			{
				if (done == null)
					done = [];
				done.push(key);
			}
			else
				remaining.set(key, next);
		}
		if (done == null)
			return;
		for (key in done)
			remaining.remove(key);
		for (key in done)
			if (!remaining.exists(key))
				finished(key);
	}

	public function ready(key:String):Bool
	{
		return !remaining.exists(key);
	}

	public function trigger(key:String, duration:Float, ?onReady:Void->Void):Bool
	{
		if (remaining.exists(key))
			return false;
		start(key, duration, onReady);
		return true;
	}

	public function start(key:String, duration:Float, ?onReady:Void->Void):Void
	{
		if (duration <= 0)
		{
			cancel(key);
			if (onReady != null)
				onReady();
			return;
		}
		remaining.set(key, duration);
		durations.set(key, duration);
		if (onReady != null)
			callbacks.set(key, onReady);
		else
			callbacks.remove(key);
	}

	public function extend(key:String, amount:Float):Void
	{
		if (!remaining.exists(key))
			return;
		remaining.set(key, remaining.get(key) + amount);
		if (amount > 0)
			durations.set(key, durations.get(key) + amount);
	}

	public function cancel(key:String):Void
	{
		remaining.remove(key);
		durations.remove(key);
		callbacks.remove(key);
	}

	public function finish(key:String):Void
	{
		if (!remaining.exists(key))
			return;
		remaining.remove(key);
		finished(key);
	}

	function finished(key:String):Void
	{
		durations.remove(key);
		final callback = callbacks.get(key);
		callbacks.remove(key);
		if (callback != null)
			callback();
	}

	public function timeLeft(key:String):Float
	{
		return remaining.exists(key) ? remaining.get(key) : 0;
	}

	public function progress(key:String):Float
	{
		if (!remaining.exists(key))
			return 1;
		final duration = durations.get(key);
		return duration == null || duration <= 0 ? 1 : 1 - remaining.get(key) / duration;
	}

	public function active():Array<String>
	{
		return [for (key in remaining.keys()) key];
	}

	public function clear():Void
	{
		remaining.clear();
		durations.clear();
		callbacks.clear();
	}
}
