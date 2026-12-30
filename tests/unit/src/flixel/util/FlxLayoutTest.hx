package flixel.util;

import flixel.FlxObject;
import flixel.math.FlxRect;
import massive.munit.Assert;

class FlxLayoutTest
{
	static function objects(sizes:Array<Array<Float>>):Array<FlxObject>
	{
		return [for (size in sizes) new FlxObject(-50, -50, size[0], size[1])];
	}

	@Test
	function testRowAndColumn()
	{
		final list = objects([[10, 10], [20, 30], [5, 5]]);
		FlxAssert.rectsNearXYWH(100, 0, 45, 30, FlxLayout.row(list, 100, 0, 5));
		Assert.areEqual(115, list[1].x);
		FlxAssert.rectsNearXYWH(100, 35, 45, 30, FlxLayout.row(list, 100, 50, 5, CENTER));
		FlxAssert.rectsNearXYWH(80, 0, 20, 45, FlxLayout.column(list, 100, 0, 0, RIGHT));
	}

	@Test
	function testGrid()
	{
		final list = objects([[10, 10], [20, 30], [6, 6]]);
		FlxLayout.grid(list, 0, 0, 2, 4, 4);
		FlxAssert.areNear(5, list[0].x);
		FlxAssert.areNear(10, list[0].y);
		FlxAssert.areNear(24, list[1].x);
		FlxAssert.areNear(7, list[2].x);
		FlxAssert.areNear(46, list[2].y);
	}

	@Test
	function testWrap()
	{
		final list = objects([[40, 10], [40, 20], [40, 10], [200, 10]]);
		FlxLayout.wrap(list, FlxRect.get(0, 0, 100, 100), 10, 5);
		FlxAssert.areNear(50, list[1].x);
		FlxAssert.areNear(5, list[0].y);
		FlxAssert.areNear(0, list[2].x);
		FlxAssert.areNear(25, list[2].y);
		FlxAssert.areNear(40, list[3].y);
	}

	@Test
	function testFit()
	{
		final sprites = [new FlxSprite(0, 0), new FlxSprite(100, 100)];
		for (sprite in sprites)
			sprite.makeGraphic(100, 100);
		final factor = FlxLayout.fit(sprites, FlxRect.get(0, 0, 100, 200));
		FlxAssert.areNear(0.5, factor);
		final all:Array<FlxObject> = [for (sprite in sprites) sprite];
		FlxAssert.rectsNearXYWH(0, 50, 100, 100, FlxLayout.bounds(all));
	}
}
