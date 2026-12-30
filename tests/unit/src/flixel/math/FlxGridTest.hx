package flixel.math;

import massive.munit.Assert;

class FlxGridTest
{
	@Test
	function testBasics()
	{
		final grid = new FlxGrid<Int>(4, 3, 0);
		grid.set(1, 2, 5);
		grid.set(9, 9, 5);
		Assert.areEqual(5, grid.get(1, 2));
		Assert.isNull(grid.get(-1, 0));
		Assert.areEqual(1, grid.count(value -> value == 5));
		grid.resize(2, 4, 7);
		Assert.areEqual(5, grid.get(1, 2));
		Assert.areEqual(7, grid.get(0, 3));
		Assert.areEqual(1, FlxGrid.fromArray(0, [1]).length);
		Assert.areEqual(6, FlxGrid.fromArray(3, [1, 2, 3, 4]).length);
	}

	@Test
	function testPathsAreTheShortest()
	{
		final random = new FlxRandom(11);
		for (_ in 0...40)
		{
			final grid = new FlxGrid<Bool>(12, 9, true);
			for (i in 0...grid.length)
				grid.setAt(i, !random.bool(30));
			grid.set(0, 0, true);
			grid.set(11, 8, true);
			final path = grid.findPath(0, 0, 11, 8, (_, _, free) -> free);
			final distance = walk(grid);
			if (distance < 0)
			{
				Assert.isNull(path);
				continue;
			}
			Assert.areEqual(distance + 1, path.length);
			for (i in 1...path.length)
				Assert.areEqual(1, Std.int(Math.abs(grid.xOf(path[i]) - grid.xOf(path[i - 1])) + Math.abs(grid.yOf(path[i]) - grid.yOf(path[i - 1]))));
		}
	}

	static function walk(grid:FlxGrid<Bool>):Int
	{
		final distances = [for (_ in 0...grid.length) -1];
		final queue = [0];
		distances[0] = 0;
		while (queue.length > 0)
		{
			final at = queue.shift();
			for (next in grid.neighbors(grid.xOf(at), grid.yOf(at)))
				if (distances[next] < 0 && grid.getAt(next))
				{
					distances[next] = distances[at] + 1;
					queue.push(next);
				}
		}
		return distances[grid.length - 1];
	}

	@Test
	function testFloodFillAndLine()
	{
		final grid = FlxGrid.fromArray(4, [0, 0, 1, 0, 0, 0, 1, 0, 1, 1, 1, 0]);
		Assert.areEqual(4, grid.floodFill(0, 0, (_, _, value) -> value == 0).length);
		Assert.areEqual(3, grid.floodFill(3, 0, (_, _, value) -> value == 0).length);
		FlxAssert.arraysEqual([0, 5, 10], grid.line(0, 0, 2, 2));
		Assert.isFalse(grid.hasLineOfSight(0, 0, 3, 0, (_, _, value) -> value == 1));
		Assert.isTrue(grid.hasLineOfSight(0, 0, 1, 1, (_, _, value) -> value == 1));
	}

	@Test
	function testShuffleBag()
	{
		final bag = new FlxShuffleBag<Int>([1, 2, 3], new FlxRandom(1));
		bag.add(1, 3);
		var last:Null<Int> = null;
		final counts = [0, 0, 0, 0];
		for (i in 0...600)
		{
			final fresh = bag.remaining == 0;
			final item = bag.next();
			if (fresh && last != null)
				Assert.areNotEqual(last, item);
			last = item;
			counts[item]++;
		}
		FlxAssert.arraysEqual([0, 400, 100, 100], counts);
		Assert.isNull(new FlxShuffleBag<Int>().next());
	}
}
