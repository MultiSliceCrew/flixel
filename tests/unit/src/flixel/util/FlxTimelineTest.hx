package flixel.util;

import massive.munit.Assert;

class FlxTimelineTest
{
	var log:Array<String>;
	var line:FlxTimeline;

	@Before
	function before()
	{
		log = [];
		line = new FlxTimeline();
	}

	function note(name:String):Void->Void
	{
		return () -> log.push(name);
	}

	@Test
	function testOrder()
	{
		line.at(1, note("b")).at(0, note("a")).at(2, note("c"));
		line.play();
		for (_ in 0...12)
			line.update(0.25);
		Assert.areEqual("a,b,c", log.join(","));
		Assert.isFalse(line.playing);
	}

	@Test
	function testSpan()
	{
		final values:Array<Float> = [];
		line.span(1, 1, value -> values.push(value), note("end"));
		line.play();
		for (_ in 0...5)
			line.update(0.5);
		FlxAssert.arraysEqual([0, 0.5, 1], values);
		Assert.areEqual("end", log.join(","));
	}

	@Test
	function testLoopKeepsTime()
	{
		line.at(0, note("x")).mark("end", 1);
		line.loop = true;
		line.play();
		for (_ in 0...33)
			line.update(0.3);
		FlxAssert.areNear(0.9, line.time);
		Assert.areEqual(10, log.length);
	}

	@Test
	function testPlayFromLabel()
	{
		line.at(1, note("a")).at(2, note("b"), "drop").at(3, note("c"));
		Assert.isTrue(line.playLabel("drop"));
		Assert.isFalse(line.playLabel("nothing"));
		for (_ in 0...10)
			line.update(0.2);
		Assert.areEqual("b,c", log.join(","));
	}

	@Test
	function testPlayAgain()
	{
		line.at(0, note("a")).at(1, note("b"));
		line.play();
		line.update(2);
		line.play();
		line.update(2);
		Assert.areEqual("a,b,a,b", log.join(","));
	}

	@Test
	function testClearInsideCallback()
	{
		line.at(0, () -> line.clear()).at(0, note("no")).at(1, note("no"));
		line.play();
		line.update(3);
		Assert.areEqual(0, log.length);
	}

	@Test
	function testStopInsideLoop()
	{
		line.at(0, note("a")).mark("end", 1);
		line.loop = true;
		line.onComplete = () -> line.stop();
		line.play();
		line.update(1.5);
		Assert.areEqual(1, log.length);
		Assert.areEqual(0, line.time);
	}

	@Test
	function testBackwards()
	{
		line.at(1, note("a")).mark("end", 2);
		line.play(2);
		line.speed = -1;
		line.update(1.5);
		FlxAssert.areNear(0.5, line.time);
		line.speed = 1;
		line.update(1);
		Assert.areEqual("a", log.join(","));
	}
}
