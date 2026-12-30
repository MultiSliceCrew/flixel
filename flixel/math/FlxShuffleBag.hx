package flixel.math;

class FlxShuffleBag<T>
{
	public var items(default, null):Array<T> = [];

	public var remaining(get, never):Int;

	public var avoidRepeat:Bool = true;

	public var random:FlxRandom;

	var queue:Array<T> = [];

	var last:Null<T> = null;

	public function new(?items:Array<T>, ?random:FlxRandom)
	{
		this.random = random == null ? FlxG.random : random;
		if (items != null)
			for (item in items)
				this.items.push(item);
	}

	inline function get_remaining():Int
		return queue.length;

	public function add(item:T, copies:Int = 1):FlxShuffleBag<T>
	{
		for (_ in 0...(copies < 1 ? 1 : copies))
			items.push(item);
		queue.resize(0);
		return this;
	}

	public function remove(item:T):FlxShuffleBag<T>
	{
		while (items.remove(item)) {}
		while (queue.remove(item)) {}
		return this;
	}

	public function next():Null<T>
	{
		if (items.length == 0)
			return null;
		if (queue.length == 0)
			refill();
		final item:T = queue.pop();
		last = item;
		return item;
	}

	public function peek():Null<T>
	{
		if (items.length == 0)
			return null;
		if (queue.length == 0)
			refill();
		return queue[queue.length - 1];
	}

	public function reset():Void
	{
		queue.resize(0);
		last = null;
	}

	function refill():Void
	{
		queue = items.copy();
		random.shuffle(queue);
		if (avoidRepeat && queue.length > 1 && last != null && queue[queue.length - 1] == last)
		{
			final others:Array<Int> = [for (i in 0...queue.length - 1) if (queue[i] != last) i];
			if (others.length == 0)
				return;
			final swap:Int = others[random.int(0, others.length - 1)];
			final temp:T = queue[swap];
			queue[swap] = queue[queue.length - 1];
			queue[queue.length - 1] = temp;
		}
	}
}
