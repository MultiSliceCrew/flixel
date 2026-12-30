package flixel.util;

import flixel.FlxBasic;
import flixel.util.FlxDebounce;
import massive.munit.Assert;

class FlxUtilitiesTest extends FlxTest
{
	@Test
	function testCooldowns()
	{
		final log:Array<String> = [];
		final cooldowns = new FlxCooldowns();
		Assert.isTrue(cooldowns.trigger("dash", 1, () -> log.push("dash")));
		Assert.isFalse(cooldowns.trigger("dash", 1));
		cooldowns.update(0.5);
		FlxAssert.areNear(0.5, cooldowns.progress("dash"));
		cooldowns.extend("dash", 1);
		Assert.isTrue(cooldowns.progress("dash") >= 0);
		cooldowns.paused = true;
		cooldowns.finish("dash");
		Assert.isTrue(cooldowns.ready("dash"));
		Assert.areEqual("dash", log.join(","));
	}

	@Test
	function testCooldownStartsAnother()
	{
		final cooldowns = new FlxCooldowns();
		var again = 0;
		var other = 0;
		cooldowns.start("a", 1, () -> cooldowns.start("b", 5, () -> again++));
		cooldowns.start("b", 1, () -> cooldowns.start("a", 5, () -> other++));
		cooldowns.update(1);
		Assert.areEqual(1, cooldowns.active().length);
		Assert.areEqual(0, again + other);
		cooldowns.update(5);
		Assert.areEqual(1, again + other);
	}

	@Test
	function testDebounce()
	{
		var calls = 0;
		final debounce = new FlxDebounce(0.1, () -> calls++);
		for (_ in 0...5)
		{
			debounce.call();
			step(2);
		}
		Assert.areEqual(0, calls);
		step(10);
		Assert.areEqual(1, calls);
		Assert.isFalse(debounce.pending);
		debounce.call();
		debounce.flush();
		debounce.flush();
		Assert.areEqual(2, calls);
		debounce.call();
		debounce.destroy();
		step(20);
		Assert.areEqual(2, calls);
	}

	@Test
	function testRingBuffer()
	{
		final buffer = new FlxRingBuffer<Int>(3);
		for (i in 1...6)
			Assert.areEqual(i > 3 ? i - 3 : null, buffer.push(i));
		FlxAssert.arraysEqual([3, 4, 5], buffer.toArray());
		FlxAssert.arraysEqual([3, 4, 5], [for (item in buffer) item]);
		Assert.areEqual(5, buffer.get(-1));
		Assert.areEqual(3, buffer.shift());
		Assert.areEqual(5, buffer.pop());
		buffer.push(9);
		buffer.resize(5);
		buffer.push(10);
		FlxAssert.arraysEqual([4, 9, 10], buffer.toArray());
		buffer.resize(2);
		FlxAssert.arraysEqual([9, 10], buffer.toArray());
		Assert.isTrue(buffer.isFull);
	}

	@Test
	function testRollingStats()
	{
		final stats = new FlxRollingStats(4);
		for (value in [100.0, 1, 2, 3, 4])
			stats.add(value);
		FlxAssert.areNear(2.5, stats.average);
		FlxAssert.areNear(1, stats.min);
		FlxAssert.areNear(4, stats.max);
		FlxAssert.areNear(2.5, stats.percentile(0.5));
		FlxAssert.areNear(Math.sqrt(1.25), stats.deviation);
		stats.add(Math.POSITIVE_INFINITY);
		for (value in [1.0, 2, 3, 4])
			stats.add(value);
		FlxAssert.areNear(2.5, stats.average);
		FlxAssert.areNear(Math.sqrt(1.25), stats.deviation);
	}

	@Test
	function testEventBus()
	{
		final bus = new FlxEventBus();
		final log:Array<String> = [];
		final owner = new FlxBasic();
		function removed(_:Dynamic)
			log.push("removed");
		bus.on("hit", _ -> log.push("low"), -1);
		bus.on("hit", _ ->
		{
			log.push("high");
			bus.off("hit", removed);
		}, 5);
		bus.on("hit", removed);
		bus.once("hit", data -> log.push('once $data'));
		bus.on("hit", _ -> log.push("owned"), owner);
		Assert.areEqual(4, bus.emit("hit", 3));
		Assert.areEqual("high,once 3,owned,low", log.join(","));
		owner.destroy();
		Assert.areEqual(2, bus.emit("hit"));
		bus.emitSticky("ready", 1);
		var got:Null<Int> = null;
		bus.onSticky("ready", data -> got = data);
		Assert.areEqual(1, got);
		bus.on("stop", _ -> bus.clear());
		bus.on("stop", _ -> log.push("no"));
		bus.emit("stop");
		Assert.isFalse(log.contains("no"));
	}

	@Test
	function testStateMachine()
	{
		final machine = new FlxStateMachine<String>();
		final log:Array<String> = [];
		var locked = false;
		machine.state("idle", {enter: _ -> log.push("idle")});
		machine.state("run", {enter: _ -> log.push("run"), exit: to -> log.push('to $to'), canExitTo: _ -> !locked});
		machine.state("jump", {enter: _ -> machine.go("fall")}).state("fall");
		machine.after("fall", 0.5, "idle");
		Assert.isTrue(machine.go("idle"));
		Assert.isFalse(machine.go("idle"));
		machine.go("run");
		locked = true;
		Assert.isFalse(machine.back(), "it may not leave");
		locked = false;
		Assert.isTrue(machine.back(), "a refused step back is not lost");
		Assert.isTrue(machine.is("idle"));
		Assert.isFalse(machine.back());
		machine.go("jump");
		Assert.isTrue(machine.is("fall"));
		Assert.areEqual("jump", machine.previous);
		machine.update(0.3);
		Assert.isTrue(machine.is("fall"));
		machine.update(0.3);
		Assert.isTrue(machine.is("idle"));
		Assert.areEqual("idle,run,to idle,idle,idle", log.join(","));
	}

	@Test
	function testWorkQueue()
	{
		final log:Array<String> = [];
		var failed:Null<String> = null;
		final bad = FlxWorkQueue.add("bad", () -> throw "broken", 2);
		bad.onError = error -> failed = error.message;
		FlxWorkQueue.each("items", [1, 2, 3], item -> log.push('$item'), 0, () -> log.push("done"));
		FlxWorkQueue.later("first", () -> log.push("first"), 1);
		final cancelled = FlxWorkQueue.later("never", () -> log.push("never"));
		cancelled.cancel();
		FlxWorkQueue.flush();
		Assert.areEqual("first,1,2,3,done", log.join(","));
		Assert.areEqual("broken", failed);
		Assert.isNotNull(bad.error);
		Assert.isFalse(bad.done);
		Assert.isFalse(FlxWorkQueue.busy);
	}

	@Test
	function testValue()
	{
		final value = new FlxValue<Int>(1);
		final doubled = value.map(v -> v * 2);
		var seen = "";
		final stop = value.bind(v -> seen += v);
		value.value = 2;
		value.value = 2;
		Assert.areEqual(4, doubled.value);
		stop();
		value.value = 3;
		Assert.areEqual("12", seen);
		Assert.areEqual(2, value.previous);
	}
}
