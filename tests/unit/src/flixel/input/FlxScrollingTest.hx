package flixel.input;

import flixel.math.FlxRect;
import flixel.ui.FlxVirtualList;
import massive.munit.Assert;

@:access(flixel.input.mouse.FlxMouse)
class FlxScrollingTest extends FlxTest
{
	@After
	function letGo()
	{
		FlxG.mouse.testX = FlxG.mouse.testY = 0;
		FlxG.mouse._leftButton.reset();
	}

	function moveTo(x:Float, y:Float):Void
	{
		FlxG.mouse.testX = x * FlxG.scaleMode.scale.x;
		FlxG.mouse.testY = y * FlxG.scaleMode.scale.y;
	}

	function press(x:Float, y:Float):Void
	{
		moveTo(x, y);
		FlxG.mouse._leftButton.press();
		step();
	}

	function dragTo(x:Float, y:Float, frames:Int = 5):Void
	{
		final fromX = FlxG.mouse.testX / FlxG.scaleMode.scale.x;
		final fromY = FlxG.mouse.testY / FlxG.scaleMode.scale.y;
		for (i in 1...frames + 1)
		{
			moveTo(fromX + (x - fromX) * i / frames, fromY + (y - fromY) * i / frames);
			step();
		}
	}

	function release():Void
	{
		FlxG.mouse._leftButton.release();
		step();
	}

	@Test
	function testDragScroll()
	{
		final scroll = new FlxDragScroll(Y, FlxRect.get(0, 0, 300, 300));
		FlxG.state.add(scroll);
		scroll.setContentSize(300, 1000, 300, 300);
		Assert.areEqual(700, scroll.maxY);

		press(400, 100);
		dragTo(400, 20);
		release();
		Assert.areEqual(0, scroll.scrollY);

		press(100, 200);
		dragTo(100, 100);
		Assert.isTrue(scroll.isDragging);
		FlxAssert.areNear(100, scroll.scrollY, 25);
		dragTo(100, 100, 10);
		release();
		Assert.isFalse(scroll.isTap);
		step(60);
		Assert.isFalse(scroll.isMoving);

		scroll.scrollTo(0, 5000, 0);
		Assert.areEqual(700, scroll.scrollY);
		press(100, 200);
		dragTo(100, 60);
		Assert.isTrue(scroll.scrollY > 700, "it stretches");
		release();
		step(120);
		FlxAssert.areNear(700, scroll.scrollY);
	}

	@Test
	function testTap()
	{
		final scroll = new FlxDragScroll(Y, FlxRect.get(0, 0, 300, 300));
		FlxG.state.add(scroll);
		scroll.setContentSize(300, 1000, 300, 300);
		press(100, 100);
		dragTo(103, 102);
		release();
		Assert.isTrue(scroll.isTap);
		step();
		Assert.isFalse(scroll.isTap);
	}

	@Test
	function testLostPointer()
	{
		final scroll = new FlxDragScroll(Y, FlxRect.get(0, 0, 300, 300));
		FlxG.state.add(scroll);
		scroll.setContentSize(300, 1000, 300, 300);
		press(100, 200);
		dragTo(100, 100);
		Assert.isTrue(scroll.isDragging);
		FlxG.mouse._leftButton.reset();
		step(2);
		Assert.isFalse(scroll.isDragging, "it doesn't wait for a release that never comes");
	}

	function list(count:Int):FlxVirtualList<FlxSprite>
	{
		final list = new FlxVirtualList<FlxSprite>(0, 0, 200, 200, 40, () -> new FlxSprite().makeGraphic(10, 10), (sprite, index) -> sprite.ID = index, count);
		FlxG.state.add(list);
		step();
		return list;
	}

	@Test
	function testVirtualList()
	{
		final list = list(1000);
		Assert.isTrue(list.countLiving() < 12);
		list.select(500, true);
		step();
		Assert.isTrue(list.countLiving() < 12);
		FlxAssert.areNear(80, list.spriteFor(500).y);
		Assert.areEqual(499, list.spriteFor(499).ID);
		Assert.isNull(list.spriteFor(0));

		list.wrap = true;
		list.select(-1);
		Assert.areEqual(999, list.selected);
	}

	@Test
	function testVirtualListTap()
	{
		final list = list(20);
		var confirmed = -1;
		list.onSelect.add(index -> confirmed = index);
		list.select(5, true);
		step();
		press(50, 150);
		release();
		Assert.areEqual(6, list.selected, "a tap chooses the row under it");
		step(60);
		Assert.areEqual(6, list.selected);
		press(50, 100);
		release();
		Assert.areEqual(6, confirmed);
	}

	@Test
	function testVirtualListDrag()
	{
		final list = list(20);
		list.select(5, true);
		step();
		press(50, 180);
		dragTo(50, 60, 4);
		dragTo(50, 60, 20);
		release();
		step(60);
		Assert.areEqual(8, list.selected);
	}
}
