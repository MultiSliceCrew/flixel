package flixel.input;

class FlxInputBuffer<T>
{
	public var window:Float;
	public var count(get, never):Int;

	var entries:Array<{input:T, time:Float}> = [];
	var clock:Float = 0;

	public function new(window:Float = 0.15)
	{
		this.window = window;
	}

	public function press(input:T):Void
	{
		entries.push({input: input, time: clock});
	}

	public function update(elapsed:Float):Void
	{
		clock += elapsed;
		while (entries.length > 0 && clock - entries[0].time > window)
			entries.shift();
	}

	public function has(input:T):Bool
	{
		for (entry in entries)
			if (entry.input == input)
				return true;
		return false;
	}

	public function consume(input:T):Bool
	{
		for (entry in entries)
			if (entry.input == input)
			{
				entries.remove(entry);
				return true;
			}
		return false;
	}

	public function consumeAny(inputs:Array<T>):Null<T>
	{
		for (entry in entries)
			if (inputs.indexOf(entry.input) >= 0)
			{
				entries.remove(entry);
				return entry.input;
			}
		return null;
	}

	public function age(input:T):Float
	{
		for (entry in entries)
			if (entry.input == input)
				return clock - entry.time;
		return -1;
	}

	public function clear():Void
	{
		entries.resize(0);
	}

	function get_count():Int
	{
		return entries.length;
	}
}
