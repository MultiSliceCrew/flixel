package flixel.util;

class FlxRollingStats
{
	public var capacity(default, null):Int;
	public var count(default, null):Int = 0;
	public var average(get, never):Float;
	public var min(get, never):Float;
	public var max(get, never):Float;
	public var last(default, null):Float = 0;
	public var deviation(get, never):Float;

	var values:Array<Float>;
	var index:Int = 0;
	var sum:Float = 0;
	var sumSquares:Float = 0;

	public function new(capacity:Int = 60)
	{
		this.capacity = capacity < 1 ? 1 : capacity;
		values = [for (_ in 0...this.capacity) 0.0];
	}

	public function add(value:Float):FlxRollingStats
	{
		if (count == capacity)
		{
			final old:Float = values[index];
			sum -= old;
			sumSquares -= old * old;
		}
		else
			count++;
		values[index] = value;
		sum += value;
		sumSquares += value * value;
		index = (index + 1) % capacity;
		if (index == 0 || !Math.isFinite(sum) || !Math.isFinite(sumSquares))
			recount();
		last = value;
		return this;
	}

	function recount():Void
	{
		sum = 0;
		sumSquares = 0;
		for (i in 0...count)
		{
			sum += values[i];
			sumSquares += values[i] * values[i];
		}
	}

	public function clear():Void
	{
		count = 0;
		index = 0;
		sum = 0;
		sumSquares = 0;
		last = 0;
	}

	public function percentile(fraction:Float):Float
	{
		if (count == 0)
			return 0;
		final sorted:Array<Float> = toArray();
		sorted.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
		final position:Float = Math.max(0, Math.min(1, fraction)) * (sorted.length - 1);
		final low:Int = Math.floor(position);
		final high:Int = Math.ceil(position);
		return sorted[low] + (sorted[high] - sorted[low]) * (position - low);
	}

	public function toArray():Array<Float>
	{
		final start:Int = count == capacity ? index : 0;
		return [for (i in 0...count) values[(start + i) % capacity]];
	}

	function get_average():Float
	{
		return count == 0 ? 0 : sum / count;
	}

	function get_min():Float
	{
		if (count == 0)
			return 0;
		var result:Float = Math.POSITIVE_INFINITY;
		for (value in toArray())
			if (value < result)
				result = value;
		return result;
	}

	function get_max():Float
	{
		if (count == 0)
			return 0;
		var result:Float = Math.NEGATIVE_INFINITY;
		for (value in toArray())
			if (value > result)
				result = value;
		return result;
	}

	function get_deviation():Float
	{
		if (count < 2)
			return 0;
		final mean:Float = sum / count;
		return Math.sqrt(Math.max(0, sumSquares / count - mean * mean));
	}
}
