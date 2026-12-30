package flixel.tweens;

import massive.munit.Assert;

class FlxSequenceTest extends FlxTest
{
	var log:Array<String>;

	@Before
	function before()
	{
		log = [];
	}

	function note(name:String):Void->Void
	{
		return () -> log.push(name);
	}

	@Test
	function testOrder()
	{
		final object = {x: 0.0};
		final sequence = FlxSequence.create()
			.call(note("start"))
			.tween(object, {x: 10}, 0.1)
			.call(() -> log.push('at ${object.x}'))
			.wait(0.1)
			.num(0, 1, 0.1, _ -> {})
			.call(note("end"));
		sequence.onComplete.add(note("complete"));
		sequence.start();
		step(60);
		Assert.areEqual("start,at 10,end,complete", log.join(","));
		Assert.isTrue(sequence.finished);
	}

	@Test
	function testTogether()
	{
		FlxSequence.create().together([
			branch -> branch.wait(0.05).call(note("short")),
			branch -> branch.wait(0.2).call(note("long")),
			_ -> {}
		]).call(note("after")).start();
		step(60);
		Assert.areEqual("short,long,after", log.join(","));
	}

	@Test
	function testPauseBranches()
	{
		final sequence = FlxSequence.create().then(branch -> branch.wait(0.1).call(note("inner"))).call(note("outer"));
		sequence.start();
		step(2);
		sequence.pause();
		step(60);
		Assert.areEqual(0, log.length);
		sequence.resume();
		step(60);
		Assert.areEqual("inner,outer", log.join(","));
	}

	@Test
	function testPauseFromAStep()
	{
		final sequence = FlxSequence.create();
		sequence.call(() -> sequence.pause()).call(note("next"));
		sequence.start();
		step(5);
		Assert.areEqual(0, log.length);
		sequence.resume();
		Assert.areEqual("next", log.join(","));
		Assert.isTrue(sequence.finished);
	}

	@Test
	function testRepeats()
	{
		final sequence = FlxSequence.create().wait(0.01).call(note("x"));
		sequence.repeats = 2;
		sequence.start();
		step(60);
		Assert.areEqual(3, log.length);
	}

	@Test
	function testEndlessWithoutWaiting()
	{
		final sequence = FlxSequence.create().call(note("x"));
		sequence.repeats = -1;
		sequence.start();
		Assert.areEqual(1, log.length);
		step(5);
		Assert.areEqual(6, log.length);
		sequence.cancel();
		step(5);
		Assert.areEqual(6, log.length);
		final empty = FlxSequence.create();
		empty.repeats = -1;
		empty.start();
		step(3);
		empty.cancel();
	}

	@Test
	function testWaitUntil()
	{
		var ready = false;
		FlxSequence.create().waitUntil(() -> ready).call(note("ready")).start();
		FlxSequence.create().waitUntil(() -> false, 0.3).call(note("timeout")).start();
		step(3);
		ready = true;
		step(2);
		Assert.areEqual("ready", log.join(","));
		step(20);
		Assert.areEqual("ready,timeout", log.join(","));
	}
}
