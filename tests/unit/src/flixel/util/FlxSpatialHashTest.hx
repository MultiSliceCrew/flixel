package flixel.util;

import flixel.FlxObject;
import flixel.group.FlxGroup;
import flixel.math.FlxRandom;
import massive.munit.Assert;

class FlxSpatialHashTest
{
	@Test
	function testSameAsBruteForce()
	{
		final random = new FlxRandom(7);
		final objects = [for (_ in 0...120) new FlxObject(random.float(-900, 900), random.float(-900, 900), random.float(1, 150), random.float(1, 150))];
		objects.push(new FlxObject(-5000, -100, 100000, 90000));
		final hash = new FlxSpatialHash(64);
		for (object in objects)
			hash.add(object);
		for (_ in 0...60)
		{
			final x = random.float(-1000, 1000);
			final y = random.float(-1000, 1000);
			final width = random.float(0, 300);
			final height = random.float(0, 300);
			final expected = objects.filter(o -> o.x <= x + width && o.x + o.width >= x && o.y <= y + height && o.y + o.height >= y);
			final found = hash.query(x, y, width, height);
			Assert.areEqual(expected.length, found.length);
			for (object in expected)
				Assert.isTrue(found.contains(object));
		}
		Assert.areEqual(objects.length, hash.query(-1e6, -1e6, 2e6, 2e6).length);
	}

	@Test
	function testOverlapPairs()
	{
		final group = new FlxTypedGroup<FlxObject>();
		for (i in 0...5)
			group.add(new FlxObject(i * 8, 0, 10, 10));
		var pairs = 0;
		Assert.isTrue(FlxSpatialHash.overlap(group, group, (_, _) -> pairs++));
		Assert.areEqual(4, pairs);
		group.members[2].kill();
		pairs = 0;
		FlxSpatialHash.overlap(group, group, (_, _) -> pairs++);
		Assert.areEqual(2, pairs);
	}

	@Test
	function testGenericHash()
	{
		final hash = new flixel.math.FlxSpatialHash<{id:Int}>(10);
		final a = {id: 1};
		final b = {id: 2};
		hash.insert(a, 0, 0, 25, 25);
		hash.insert(b, 20, 20, 5, 5);
		Assert.areEqual(1, hash.queryPoint(5, 5).length);
		Assert.areEqual(2, hash.queryRect(0, 0, 30, 30).length);
		var pairs = 0;
		hash.forEachPair((_, _) -> pairs++);
		Assert.areEqual(1, pairs);
		hash.update(b, 200, 200, 5, 5);
		Assert.areEqual(1, hash.queryRect(0, 0, 30, 30).length);
		Assert.isTrue(hash.remove(a));
		Assert.isFalse(hash.remove(a));
		Assert.areEqual(1, hash.count);
		Assert.areEqual(0, hash.queryRect(0, 0, 30, 30).length);
	}
}
