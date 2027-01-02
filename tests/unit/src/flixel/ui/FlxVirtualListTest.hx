package flixel.ui;

import flixel.FlxSprite;
import flixel.input.FlxPointers.FlxPointerState;
import flixel.math.FlxPoint;
import massive.munit.Assert;

@:access(flixel.ui.FlxVirtualList)
@:access(flixel.input.FlxPointerState)
class FlxVirtualListTest extends FlxTest
{
	var list:FlxVirtualList<ListRow>;
	var data:Array<String>;
	var made:Int;

	@Before
	function before():Void
	{
		made = 0;
		data = [for (i in 0...100) 'item$i'];
		list = new FlxVirtualList<ListRow>(10, 0, 200, 300, 50, () ->
		{
			made++;
			return new ListRow();
		}, (row, index) -> row.label = data[index], data.length);
		destroyable = list;
	}

	@Test
	function testOnlyVisibleRowsExist():Void
	{
		for (i in 0...60)
		{
			list.select(i);
			for (frame in 0...4)
				list.update(0.1);
		}
		Assert.isTrue(made < 14);
		Assert.areEqual("item59", list.spriteFor(59).label);
	}

	@Test
	function testPathMovesRows():Void
	{
		list.path = (distance, place) -> place.x = 100 + distance * 10;
		list.select(5, true);
		list.update(0.1);
		Assert.areEqual(100.0, list.spriteFor(5).x);
		Assert.areEqual(120.0, list.spriteFor(7).x);
		Assert.areEqual(90.0, list.spriteFor(4).x);
	}

	@Test
	function testSyncKeepsSelectedItem():Void
	{
		list.keyOf = index -> data[index];
		list.itemCount = data.length;
		list.select(10, true);
		list.update(0.1);
		final sprite:ListRow = list.spriteFor(10);
		final y:Float = sprite.y;
		data.unshift("new");
		data.remove("item3");
		data.unshift("newer");
		list.sync(data.length);
		list.update(0.1);
		Assert.areEqual(11, list.selected);
		Assert.areEqual("item10", list.spriteFor(11).label);
		Assert.areEqual(sprite, list.spriteFor(11));
		Assert.areEqual(y, sprite.y);
	}

	@Test
	function testSyncWhenSelectedItemIsGone():Void
	{
		list.keyOf = index -> data[index];
		list.itemCount = data.length;
		list.select(99, true);
		list.update(0.1);
		data = data.slice(0, 4);
		list.sync(data.length);
		list.update(0.1);
		Assert.areEqual(3, list.selected);
		Assert.areEqual("item3", list.spriteFor(3).label);
		data = [];
		list.sync(0);
		list.update(0.1);
		Assert.areEqual(0, list.countLiving());
		data = ["a", "b"];
		list.sync(2);
		list.update(0.1);
		Assert.areEqual(2, list.countLiving());
		Assert.areEqual(0, list.selected);
	}

	@Test
	function testEnterEndsAtTheRightPlace():Void
	{
		list.update(0.1);
		final x:Float = list.spriteFor(2).x;
		list.enter(500, 0, 0.3, 0.05);
		Assert.areEqual(x + 500, list.spriteFor(2).x);
		list.update(0.1);
		Assert.isTrue(list.spriteFor(2).x > x);
		for (i in 0...12)
			list.update(0.1);
		Assert.areEqual(x, list.spriteFor(2).x);
	}

	@Test
	function testTapSelectsThenConfirms():Void
	{
		var confirmed:Int = -1;
		list.onSelect.add(index -> confirmed = index);
		list.update(0.1);
		tap(20, list.spriteFor(2).y + 25);
		Assert.areEqual(2, list.selected);
		Assert.areEqual(-1, confirmed);
		for (i in 0...20)
			list.update(0.1);
		tap(20, list.spriteFor(2).y + 25);
		Assert.areEqual(2, confirmed);
	}

	@Test
	function testPressCanBeUsedByTheRow():Void
	{
		var confirmed:Int = -1;
		list.onSelect.add(index -> confirmed = index);
		list.hitTest = (row, point) -> point.x >= row.x && point.x < row.x + 200 && point.y >= row.y && point.y < row.y + 50;
		list.update(0.1);
		list.onPress = (row, index, point) -> point.x > 100;
		tap(150, list.spriteFor(1).y + 10);
		Assert.areEqual(0, list.selected);
		tap(5, list.spriteFor(1).y + 10);
		Assert.areEqual(0, list.selected);
		tap(50, list.spriteFor(1).y + 10);
		Assert.areEqual(1, list.selected);
		Assert.areEqual(-1, confirmed);
	}

	@Test
	function testDragCanSelect():Void
	{
		var changes:Int = 0;
		list.onChange.add(_ -> changes++);
		list.followDrag = true;
		list.update(0.1);
		final pointer:FlxPointerState = new FlxPointerState(0);
		pointer.y = 200;
		pointer.pressed = true;
		list.grab(pointer);
		Assert.isTrue(list.moving);
		list.drag(90, 0.1);
		Assert.areEqual(2, list.selected);
		Assert.areEqual(1, changes);
		list.interactive = false;
		list.update(0.1);
		Assert.isFalse(list.moving);
		Assert.areEqual(2, list.selected);
	}

	function tap(x:Float, y:Float):Void
	{
		final pointer:FlxPointerState = new FlxPointerState(0);
		pointer.x = x;
		pointer.y = y;
		list.grab(pointer);
		list.letGo(true);
	}
}

private class ListRow extends FlxSprite
{
	public var label:String = "";
}
