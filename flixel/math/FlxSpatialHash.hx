package flixel.math;

class FlxSpatialHash<T:{}>
{
	public var cellSize(default, null):Float;

	public var count(default, null):Int = 0;

	final cells:Map<Int, Array<T>> = [];
	final bounds:haxe.ds.ObjectMap<T, Array<Int>> = new haxe.ds.ObjectMap();
	var stamp:Int = 0;
	final marks:haxe.ds.ObjectMap<T, Int> = new haxe.ds.ObjectMap();

	public function new(cellSize:Float = 64)
	{
		this.cellSize = cellSize <= 0 ? 64 : cellSize;
	}

	static inline function key(cx:Int, cy:Int):Int
	{
		return (cx * 73856093) ^ (cy * 19349663);
	}

	inline function cell(value:Float):Int
	{
		return Math.floor(value / cellSize);
	}

	public function insert(item:T, x:Float, y:Float, width:Float = 0, height:Float = 0):Void
	{
		if (bounds.exists(item))
			remove(item);
		final range = [cell(x), cell(y), cell(x + width), cell(y + height)];
		bounds.set(item, range);
		for (cy in range[1]...range[3] + 1)
			for (cx in range[0]...range[2] + 1)
			{
				final k = key(cx, cy);
				var list = cells.get(k);
				if (list == null)
				{
					list = [];
					cells.set(k, list);
				}
				list.push(item);
			}
		count++;
	}

	public function update(item:T, x:Float, y:Float, width:Float = 0, height:Float = 0):Void
	{
		final range = bounds.get(item);
		if (range != null && range[0] == cell(x) && range[1] == cell(y) && range[2] == cell(x + width) && range[3] == cell(y + height))
			return;
		insert(item, x, y, width, height);
	}

	public function remove(item:T):Bool
	{
		final range = bounds.get(item);
		if (range == null)
			return false;
		for (cy in range[1]...range[3] + 1)
			for (cx in range[0]...range[2] + 1)
			{
				final k = key(cx, cy);
				final list = cells.get(k);
				if (list == null)
					continue;
				list.remove(item);
				if (list.length == 0)
					cells.remove(k);
			}
		bounds.remove(item);
		marks.remove(item);
		count--;
		return true;
	}

	public function contains(item:T):Bool
	{
		return bounds.exists(item);
	}

	public function queryRect(x:Float, y:Float, width:Float, height:Float, ?result:Array<T>):Array<T>
	{
		final output = result == null ? [] : result;
		stamp++;
		for (cy in cell(y)...cell(y + height) + 1)
			for (cx in cell(x)...cell(x + width) + 1)
			{
				final list = cells.get(key(cx, cy));
				if (list == null)
					continue;
				for (item in list)
				{
					if (marks.get(item) == stamp)
						continue;
					marks.set(item, stamp);
					output.push(item);
				}
			}
		return output;
	}

	public function queryPoint(x:Float, y:Float, ?result:Array<T>):Array<T>
	{
		return queryRect(x, y, 0, 0, result);
	}

	public function queryRadius(x:Float, y:Float, radius:Float, ?result:Array<T>):Array<T>
	{
		return queryRect(x - radius, y - radius, radius * 2, radius * 2, result);
	}

	public function forEachPair(callback:(T, T) -> Void):Void
	{
		final seen:haxe.ds.ObjectMap<T, haxe.ds.ObjectMap<T, Bool>> = new haxe.ds.ObjectMap();
		for (list in cells)
		{
			for (i in 0...list.length)
				for (j in i + 1...list.length)
				{
					final a = list[i];
					final b = list[j];
					if (a == b)
						continue;
					var pairs = seen.get(a);
					if (pairs != null && pairs.exists(b))
						continue;
					if (pairs == null)
					{
						pairs = new haxe.ds.ObjectMap<T, Bool>();
						seen.set(a, pairs);
					}
					pairs.set(b, true);
					var reverse = seen.get(b);
					if (reverse == null)
					{
						reverse = new haxe.ds.ObjectMap<T, Bool>();
						seen.set(b, reverse);
					}
					reverse.set(a, true);
					callback(a, b);
				}
		}
	}

	public function clear():Void
	{
		cells.clear();
		bounds.clear();
		marks.clear();
		count = 0;
	}
}
