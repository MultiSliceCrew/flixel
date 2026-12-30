package flixel.input;

import flixel.FlxObject;
import flixel.input.keyboard.FlxKey;
import flixel.ui.FlxFocusGroup;
import massive.munit.Assert;

class FlxInputToolsTest extends FlxTest
{
	static function map():FlxInputMap
	{
		return new FlxInputMap().bind("left", [A, LEFT]).bind("jump", [SPACE, W]).bind("up", [UP]);
	}

	@Test
	function testRebind()
	{
		final input = map();
		final changed:Array<String> = [];
		input.onRebind.add(action -> changed.push(action));
		input.rebindKey("left", 0, SPACE);
		FlxAssert.arraysEqual([SPACE, LEFT], input.keysOf("left"));
		FlxAssert.arraysEqual([W], input.keysOf("jump"));
		FlxAssert.arraysEqual(["jump", "left"], changed);
		input.rebindKey("left", 0, LEFT);
		FlxAssert.arraysEqual([LEFT, SPACE], input.keysOf("left"));
		input.rebindKey("left", 5, LEFT);
		FlxAssert.arraysEqual([LEFT, SPACE], input.keysOf("left"));
		Assert.areEqual(0, input.conflicts().length);
		input.rebindKey("up", 0, W, false);
		Assert.areEqual(1, input.conflicts().length);
		input.resetToDefaults();
		FlxAssert.arraysEqual([A, LEFT], input.keysOf("left"));
	}

	@Test
	function testSerialize()
	{
		final input = map();
		input.setKeys("jump", [Z]);
		final data = haxe.Json.parse(haxe.Json.stringify(input.serialize()));
		final other = map();
		other.deserialize(data);
		FlxAssert.arraysEqual([Z], other.keysOf("jump"));
		other.deserialize({jump: {keys: "broken", buttons: null}, left: {keys: ([1, "x", null] : Array<Dynamic>)}, up: 5});
		FlxAssert.arraysEqual([Z], other.keysOf("jump"));
		Assert.areEqual(1, other.keysOf("left").length);
		FlxAssert.arraysEqual([UP], other.keysOf("up"));
	}

	@:access(flixel.input.FlxKeyManager)
	function press(key:FlxKey):Void
	{
		FlxG.keys.getKey(key).press();
	}

	@:access(flixel.input.FlxKeyManager)
	function frame(combos:FlxComboDetector):Void
	{
		combos.update(0.02);
		for (key in [A, LEFT, SPACE, W, UP])
		{
			final input = FlxG.keys.getKey(key);
			if (input != null)
				input.reset();
		}
	}

	@Test
	function testCombos()
	{
		final combos = new FlxComboDetector(map());
		combos.useRealTime = false;
		final done:Array<String> = [];
		combos.onCombo.add(name -> done.push(name));
		combos.addCombo("double", ["left", "left"], 0.1);
		combos.addCombo("super", ["up", "left", "left", "jump"], 0.1);

		for (key in [UP, A, A, SPACE])
		{
			press(key);
			frame(combos);
		}
		FlxAssert.arraysEqual(["double", "super"], done);

		done.resize(0);
		for (_ in 0...3)
		{
			press(A);
			frame(combos);
		}
		FlxAssert.arraysEqual(["double"], done);

		done.resize(0);
		combos.reset();
		press(A);
		frame(combos);
		for (_ in 0...20)
			frame(combos);
		press(A);
		frame(combos);
		Assert.areEqual(0, done.length);
	}

	@Test
	function testBuffer()
	{
		final buffer = new FlxInputBuffer<String>(0.1);
		buffer.press("jump");
		buffer.update(0.05);
		Assert.isTrue(buffer.has("jump"));
		FlxAssert.areNear(0.05, buffer.age("jump"));
		Assert.isTrue(buffer.consume("jump"));
		Assert.isFalse(buffer.consume("jump"));
		buffer.press("dash");
		buffer.update(0.2);
		Assert.isFalse(buffer.has("dash"));
	}

	@Test
	function testFocusGroup()
	{
		final focus = new FlxFocusGroup<FlxObject>();
		final items = [for (i in 0...9) focus.add(new FlxObject((i % 3) * 100, Std.int(i / 3) * 100, 80, 80))];
		focus.focus(items[4]);
		for (check in [{to: flixel.util.FlxDirection.LEFT, item: 3}, {to: flixel.util.FlxDirection.UP, item: 0}, {to: flixel.util.FlxDirection.RIGHT, item: 1}, {to: flixel.util.FlxDirection.DOWN, item: 4}])
		{
			Assert.isTrue(focus.move(check.to));
			Assert.areEqual(check.item, focus.index);
		}
		focus.focus(items[2]);
		Assert.isFalse(focus.move(flixel.util.FlxDirection.RIGHT));
		focus.wrap = true;
		Assert.isTrue(focus.move(flixel.util.FlxDirection.RIGHT));
		Assert.areEqual(0, focus.index);
		focus.step(-1);
		Assert.areEqual(8, focus.index);
		items[8].visible = false;
		focus.step(-1);
		Assert.areEqual(7, focus.index);
		items[7].visible = false;
		focus.step(1);
		Assert.areEqual(0, focus.index);
		Assert.areEqual(items[5], focus.itemAt(210, 110));
	}
}
