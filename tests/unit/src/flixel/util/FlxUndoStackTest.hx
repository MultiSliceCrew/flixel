package flixel.util;

import massive.munit.Assert;

class FlxUndoStackTest
{
	var value:Int;
	var stack:FlxUndoStack;

	@Before
	function before()
	{
		value = 0;
		stack = new FlxUndoStack(3);
	}

	function change(to:Int, ?key:String):Void
	{
		final from = value;
		stack.execute('to $to', () -> value = to, () -> value = from, key);
	}

	@Test
	function testUndoRedo()
	{
		change(1);
		change(2);
		Assert.areEqual("to 2", stack.undoName);
		Assert.isTrue(stack.undo());
		Assert.areEqual(1, value);
		Assert.isTrue(stack.redo());
		Assert.areEqual(2, value);
		stack.undo();
		change(5);
		Assert.isFalse(stack.canRedo);
		Assert.areEqual(2, stack.undoTo(10));
		Assert.areEqual(0, value);
	}

	@Test
	function testDirty()
	{
		Assert.isFalse(stack.dirty);
		change(1);
		Assert.isTrue(stack.dirty);
		stack.markSaved();
		Assert.isFalse(stack.dirty);
		stack.undo();
		Assert.isTrue(stack.dirty);
		stack.redo();
		Assert.isFalse(stack.dirty);
	}

	@Test
	function testDirtyAfterLimit()
	{
		for (i in 1...6)
			change(i);
		stack.undoTo(3);
		Assert.areEqual(2, value);
		Assert.isTrue(stack.dirty, "the beginning was dropped, so this isn't what was saved");
		stack.markSaved();
		Assert.isFalse(stack.dirty);
	}

	@Test
	function testSavedIsTheOldestLeft()
	{
		change(1);
		stack.markSaved();
		for (i in 2...5)
			change(i);
		stack.undoTo(3);
		Assert.areEqual(1, value);
		Assert.isFalse(stack.dirty);
	}

	@Test
	function testMerge()
	{
		change(1, "drag");
		stack.update(0.1);
		change(2, "drag");
		stack.update(1);
		change(3, "drag");
		Assert.areEqual(2, stack.undoCount);
		stack.undo();
		Assert.areEqual(2, value);
		stack.undo();
		Assert.areEqual(0, value);
	}

	@Test
	function testGroup()
	{
		stack.beginGroup("both");
		change(1);
		change(2);
		stack.endGroup();
		Assert.areEqual(1, stack.undoCount);
		stack.undo();
		Assert.areEqual(0, value);
		stack.redo();
		Assert.areEqual(2, value);
	}

	@Test
	function testErrorDoesNotStopRecording()
	{
		try
		{
			stack.execute("bad", () -> throw "no", () -> {});
		}
		catch (_:Dynamic) {}
		change(1);
		Assert.areEqual(1, stack.undoCount);
	}
}
