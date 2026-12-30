package flixel.math;

class FlxGrid<T>
{
	public var width(default, null):Int;
	public var height(default, null):Int;
	public var length(get, never):Int;

	var cells:Array<Null<T>>;

	public function new(width:Int, height:Int, ?fill:T)
	{
		this.width = width < 1 ? 1 : width;
		this.height = height < 1 ? 1 : height;
		cells = [for (_ in 0...this.width * this.height) fill];
	}

	public static function fromArray<T>(width:Int, values:Array<T>):FlxGrid<T>
	{
		if (width < 1)
			width = 1;
		final grid = new FlxGrid<T>(width, Math.ceil(values.length / width));
		for (i in 0...values.length)
			grid.cells[i] = values[i];
		return grid;
	}

	public inline function inBounds(x:Int, y:Int):Bool
	{
		return x >= 0 && y >= 0 && x < width && y < height;
	}

	public inline function indexOf(x:Int, y:Int):Int
	{
		return y * width + x;
	}

	public inline function xOf(index:Int):Int
	{
		return index % width;
	}

	public inline function yOf(index:Int):Int
	{
		return Std.int(index / width);
	}

	public function get(x:Int, y:Int):Null<T>
	{
		return inBounds(x, y) ? cells[indexOf(x, y)] : null;
	}

	public function set(x:Int, y:Int, value:T):Void
	{
		if (inBounds(x, y))
			cells[indexOf(x, y)] = value;
	}

	public function getAt(index:Int):Null<T>
	{
		return index >= 0 && index < cells.length ? cells[index] : null;
	}

	public function setAt(index:Int, value:T):Void
	{
		if (index >= 0 && index < cells.length)
			cells[index] = value;
	}

	public function fill(value:T):Void
	{
		for (i in 0...cells.length)
			cells[i] = value;
	}

	public function fillRect(x:Int, y:Int, w:Int, h:Int, value:T):Void
	{
		for (cy in y...y + h)
			for (cx in x...x + w)
				set(cx, cy, value);
	}

	public function forEach(callback:(x:Int, y:Int, value:Null<T>) -> Void):Void
	{
		for (i in 0...cells.length)
			callback(i % width, Std.int(i / width), cells[i]);
	}

	public function map<R>(transform:(x:Int, y:Int, value:Null<T>) -> R):FlxGrid<R>
	{
		final result = new FlxGrid<R>(width, height);
		for (i in 0...cells.length)
			result.cells[i] = transform(i % width, Std.int(i / width), cells[i]);
		return result;
	}

	public function count(predicate:Null<T>->Bool):Int
	{
		var total = 0;
		for (value in cells)
			if (predicate(value))
				total++;
		return total;
	}

	public function resize(newWidth:Int, newHeight:Int, ?fill:T):Void
	{
		newWidth = newWidth < 1 ? 1 : newWidth;
		newHeight = newHeight < 1 ? 1 : newHeight;
		final next:Array<Null<T>> = [for (_ in 0...newWidth * newHeight) fill];
		for (y in 0...Std.int(Math.min(height, newHeight)))
			for (x in 0...Std.int(Math.min(width, newWidth)))
				next[y * newWidth + x] = cells[y * width + x];
		width = newWidth;
		height = newHeight;
		cells = next;
	}

	public function copy():FlxGrid<T>
	{
		final result = new FlxGrid<T>(width, height);
		result.cells = cells.copy();
		return result;
	}

	public function neighbors(x:Int, y:Int, diagonal:Bool = false):Array<Int>
	{
		final result:Array<Int> = [];
		final dirs = diagonal ? DIRS_8 : DIRS_4;
		var i = 0;
		while (i < dirs.length)
		{
			final nx = x + dirs[i];
			final ny = y + dirs[i + 1];
			if (inBounds(nx, ny))
				result.push(indexOf(nx, ny));
			i += 2;
		}
		return result;
	}

	public function floodFill(x:Int, y:Int, matches:(x:Int, y:Int, value:Null<T>) -> Bool, diagonal:Bool = false):Array<Int>
	{
		final result:Array<Int> = [];
		if (!inBounds(x, y) || !matches(x, y, get(x, y)))
			return result;
		final visited = new haxe.ds.Vector<Bool>(cells.length);
		final stack = [indexOf(x, y)];
		visited[stack[0]] = true;
		while (stack.length > 0)
		{
			final index = stack.pop();
			result.push(index);
			for (n in neighbors(xOf(index), yOf(index), diagonal))
			{
				if (visited[n])
					continue;
				visited[n] = true;
				if (matches(xOf(n), yOf(n), cells[n]))
					stack.push(n);
			}
		}
		return result;
	}

	public function findPath(startX:Int, startY:Int, endX:Int, endY:Int, walkable:(x:Int, y:Int, value:Null<T>) -> Bool, diagonal:Bool = false,
			?cost:(x:Int, y:Int, value:Null<T>) -> Float):Null<Array<Int>>
	{
		if (!inBounds(startX, startY) || !inBounds(endX, endY))
			return null;
		if (!walkable(endX, endY, get(endX, endY)))
			return null;

		final start = indexOf(startX, startY);
		final goal = indexOf(endX, endY);
		final total = cells.length;
		final gScore = new haxe.ds.Vector<Float>(total);
		final cameFrom = new haxe.ds.Vector<Int>(total);
		final closed = new haxe.ds.Vector<Bool>(total);
		for (i in 0...total)
		{
			gScore[i] = Math.POSITIVE_INFINITY;
			cameFrom[i] = -1;
			closed[i] = false;
		}
		gScore[start] = 0;

		final heap = new PathHeap();
		heap.push(start, heuristic(startX, startY, endX, endY, diagonal));

		while (heap.size > 0)
		{
			final current = heap.pop();
			if (current == goal)
				return rebuild(cameFrom, goal);
			if (closed[current])
				continue;
			closed[current] = true;

			final cx = xOf(current);
			final cy = yOf(current);
			for (n in neighbors(cx, cy, diagonal))
			{
				if (closed[n])
					continue;
				final nx = xOf(n);
				final ny = yOf(n);
				if (!walkable(nx, ny, cells[n]))
					continue;
				final isDiagonal = nx != cx && ny != cy;
				if (isDiagonal && (!walkable(nx, cy, get(nx, cy)) || !walkable(cx, ny, get(cx, ny))))
					continue;
				final step = (isDiagonal ? 1.4142135623730951 : 1.0) * (cost != null ? cost(nx, ny, cells[n]) : 1.0);
				final tentative = gScore[current] + step;
				if (tentative < gScore[n])
				{
					gScore[n] = tentative;
					cameFrom[n] = current;
					heap.push(n, tentative + heuristic(nx, ny, endX, endY, diagonal));
				}
			}
		}
		return null;
	}

	public function pathToPoints(path:Array<Int>, cellWidth:Float = 1, cellHeight:Float = 1, centered:Bool = true):Array<FlxPoint>
	{
		final ox = centered ? cellWidth / 2 : 0;
		final oy = centered ? cellHeight / 2 : 0;
		return [for (index in path) FlxPoint.get(xOf(index) * cellWidth + ox, yOf(index) * cellHeight + oy)];
	}

	public function line(x0:Int, y0:Int, x1:Int, y1:Int):Array<Int>
	{
		final result:Array<Int> = [];
		var dx = Std.int(Math.abs(x1 - x0));
		var dy = -Std.int(Math.abs(y1 - y0));
		final sx = x0 < x1 ? 1 : -1;
		final sy = y0 < y1 ? 1 : -1;
		var err = dx + dy;
		var x = x0;
		var y = y0;
		while (true)
		{
			if (inBounds(x, y))
				result.push(indexOf(x, y));
			if (x == x1 && y == y1)
				break;
			final e2 = 2 * err;
			if (e2 >= dy)
			{
				err += dy;
				x += sx;
			}
			if (e2 <= dx)
			{
				err += dx;
				y += sy;
			}
		}
		return result;
	}

	public function hasLineOfSight(x0:Int, y0:Int, x1:Int, y1:Int, blocks:(x:Int, y:Int, value:Null<T>) -> Bool):Bool
	{
		for (index in line(x0, y0, x1, y1))
		{
			final x = xOf(index);
			final y = yOf(index);
			if ((x != x0 || y != y0) && (x != x1 || y != y1) && blocks(x, y, cells[index]))
				return false;
		}
		return true;
	}

	public function toArray():Array<Null<T>>
	{
		return cells.copy();
	}

	static function heuristic(x0:Int, y0:Int, x1:Int, y1:Int, diagonal:Bool):Float
	{
		final dx = Math.abs(x1 - x0);
		final dy = Math.abs(y1 - y0);
		return diagonal ? (dx + dy) + (1.4142135623730951 - 2) * Math.min(dx, dy) : dx + dy;
	}

	static function rebuild(cameFrom:haxe.ds.Vector<Int>, goal:Int):Array<Int>
	{
		final path = [goal];
		var current = goal;
		while (cameFrom[current] != -1)
		{
			current = cameFrom[current];
			path.push(current);
		}
		path.reverse();
		return path;
	}

	inline function get_length():Int
	{
		return cells.length;
	}

	static final DIRS_4:Array<Int> = [1, 0, -1, 0, 0, 1, 0, -1];
	static final DIRS_8:Array<Int> = [1, 0, -1, 0, 0, 1, 0, -1, 1, 1, -1, 1, 1, -1, -1, -1];
}

private class PathHeap
{
	public var size(default, null):Int = 0;

	var nodes:Array<Int> = [];
	var scores:Array<Float> = [];

	public function new() {}

	public function push(node:Int, score:Float):Void
	{
		var i = size++;
		nodes[i] = node;
		scores[i] = score;
		while (i > 0)
		{
			final parent = (i - 1) >> 1;
			if (scores[parent] <= scores[i])
				break;
			swap(i, parent);
			i = parent;
		}
	}

	public function pop():Int
	{
		final top = nodes[0];
		size--;
		if (size > 0)
		{
			nodes[0] = nodes[size];
			scores[0] = scores[size];
			var i = 0;
			while (true)
			{
				final l = i * 2 + 1;
				final r = l + 1;
				var m = i;
				if (l < size && scores[l] < scores[m])
					m = l;
				if (r < size && scores[r] < scores[m])
					m = r;
				if (m == i)
					break;
				swap(i, m);
				i = m;
			}
		}
		return top;
	}

	inline function swap(a:Int, b:Int):Void
	{
		final n = nodes[a];
		nodes[a] = nodes[b];
		nodes[b] = n;
		final s = scores[a];
		scores[a] = scores[b];
		scores[b] = s;
	}
}
