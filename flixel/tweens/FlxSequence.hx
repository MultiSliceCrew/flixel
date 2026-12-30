package flixel.tweens;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.tweens.FlxEase.EaseFunction;
import flixel.tweens.FlxTween.TweenOptions;
import flixel.util.FlxSignal;
import flixel.util.FlxTimer;

private typedef SequenceStep =
{
	var run:(Void->Void)->Void;
	var stop:Void->Void;
}

/**
 * Chains tweens, waits and calls one after another.
 *
 * ```haxe
 * FlxSequence.create(this)
 * 	.tween(sprite, {x: 100}, 0.5, {ease: FlxEase.quadOut})
 * 	.wait(0.2)
 * 	.together([s -> s.tween(a, {alpha: 0}, 0.3), s -> s.tween(b, {alpha: 0}, 0.3)])
 * 	.call(() -> sprite.kill())
 * 	.start();
 * ```
 */
class FlxSequence
{
	public var owner(default, null):Null<FlxBasic>;
	public var running(default, null):Bool = false;
	public var paused(default, null):Bool = false;
	public var finished(default, null):Bool = false;
	public var index(default, null):Int = -1;

	/**
	 * Extra times to play the whole sequence, `-1` loops forever.
	 */
	public var repeats:Int = 0;

	public var timeScale:Float = 1;

	public final onComplete:FlxSignal = new FlxSignal();
	public final onStep:FlxTypedSignal<Int->Void> = new FlxTypedSignal();

	public var length(get, never):Int;

	final steps:Array<SequenceStep> = [];
	final liveTweens:Array<FlxTween> = [];
	final liveTimers:Array<FlxTimer> = [];
	final liveChildren:Array<FlxSequence> = [];
	var played:Int = 0;
	var token:Int = 0;

	var held:Bool = false;

	var waited:Bool = false;

	var roundPending:Bool = false;
	var roundHooked:Bool = false;

	public static inline function create(?owner:FlxBasic):FlxSequence
	{
		return new FlxSequence(owner);
	}

	public function new(?owner:FlxBasic)
	{
		this.owner = owner;
	}

	public function tween(object:Dynamic, values:Dynamic, duration:Float = 1, ?options:TweenOptions):FlxSequence
	{
		var live:FlxTween = null;
		steps.push({
			run: done ->
			{
				final opts:TweenOptions = options == null ? {} : Reflect.copy(options);
				final userComplete = opts.onComplete;
				opts.owner ??= owner;
				opts.onComplete = t ->
				{
					liveTweens.remove(t);
					if (userComplete != null)
						userComplete(t);
					done();
				};
				live = FlxTween.tween(object, values, duration / scale(), opts);
				liveTweens.push(live);
			},
			stop: () -> if (live != null) live.cancel()
		});
		return this;
	}

	public function num(from:Float, to:Float, duration:Float, update:Float->Void, ?ease:EaseFunction):FlxSequence
	{
		var live:FlxTween = null;
		steps.push({
			run: done ->
			{
				live = FlxTween.num(from, to, duration / scale(), {
					ease: ease,
					owner: owner,
					onComplete: t ->
					{
						liveTweens.remove(t);
						done();
					}
				}, update);
				liveTweens.push(live);
			},
			stop: () -> if (live != null) live.cancel()
		});
		return this;
	}

	public function wait(seconds:Float):FlxSequence
	{
		var live:FlxTimer = null;
		steps.push({
			run: done ->
			{
				if (seconds <= 0)
				{
					done();
					return;
				}
				live = new FlxTimer();
				live.owner = owner;
				liveTimers.push(live);
				live.start(seconds / scale(), t ->
				{
					liveTimers.remove(t);
					done();
				});
			},
			stop: () -> if (live != null) live.cancel()
		});
		return this;
	}

	public function call(callback:Void->Void):FlxSequence
	{
		steps.push({
			run: done ->
			{
				callback();
				done();
			},
			stop: () -> {}
		});
		return this;
	}

	/**
	 * Waits until `condition` returns true, checking every frame.
	 */
	public function waitUntil(condition:Void->Bool, timeout:Float = 0):FlxSequence
	{
		var check:Void->Void = null;
		steps.push({
			run: done ->
			{
				if (condition())
				{
					done();
					return;
				}
				var elapsed = 0.0;
				check = () ->
				{
					if (paused)
						return;
					elapsed += FlxG.elapsed;
					if (condition() || (timeout > 0 && elapsed >= timeout))
					{
						FlxG.signals.preUpdate.remove(check);
						check = null;
						done();
					}
				};
				FlxG.signals.preUpdate.add(check);
			},
			stop: () -> if (check != null)
			{
				FlxG.signals.preUpdate.remove(check);
				check = null;
			}
		});
		return this;
	}

	/**
	 * Runs several branches at the same time and continues when all of them end.
	 */
	public function together(branches:Array<FlxSequence->Void>):FlxSequence
	{
		final children:Array<FlxSequence> = [];
		steps.push({
			run: done ->
			{
				children.resize(0);
				if (branches.length == 0)
				{
					done();
					return;
				}
				var left = branches.length;
				for (build in branches)
				{
					final child = new FlxSequence(owner);
					child.timeScale = timeScale;
					build(child);
					children.push(child);
					liveChildren.push(child);
					child.onComplete.addOnce(() ->
					{
						liveChildren.remove(child);
						if (--left == 0)
							done();
					});
				}
				for (child in children.copy())
				{
					child.start();
					if (paused)
						child.pause();
				}
			},
			stop: () -> for (child in children) child.cancel()
		});
		return this;
	}

	/**
	 * Adds another sequence's steps as one step.
	 */
	public function then(build:FlxSequence->Void):FlxSequence
	{
		return together([build]);
	}

	public function start():FlxSequence
	{
		cancelLive();
		token++;
		running = true;
		paused = false;
		finished = false;
		played = 0;
		index = -1;
		held = false;
		waited = false;
		next(token);
		return this;
	}

	public function pause():FlxSequence
	{
		if (!running || paused)
			return this;
		paused = true;
		for (t in liveTweens)
			t.active = false;
		for (t in liveTimers)
			t.active = false;
		for (child in liveChildren)
			child.pause();
		return this;
	}

	public function resume():FlxSequence
	{
		if (!paused)
			return this;
		paused = false;
		for (t in liveTweens)
			t.active = true;
		for (t in liveTimers)
			t.active = true;
		for (child in liveChildren.copy())
			child.resume();
		if (held)
		{
			held = false;
			next(token);
		}
		return this;
	}

	public function cancel():Void
	{
		token++;
		cancelLive();
		running = false;
		paused = false;
	}

	/**
	 * Cancels and removes every step so the sequence can be built again.
	 */
	public function clear():FlxSequence
	{
		cancel();
		steps.resize(0);
		return this;
	}

	public function destroy():Void
	{
		clear();
		onComplete.removeAll();
		onStep.removeAll();
		owner = null;
	}

	function next(current:Int):Void
	{
		if (current != token)
			return;
		if (owner != null && owner.destroyed)
		{
			cancel();
			return;
		}
		if (paused)
		{
			held = true;
			return;
		}
		index++;
		if (index >= steps.length)
		{
			played++;
			if (repeats < 0 || played <= repeats)
			{
				index = -1;
				if (waited)
				{
					waited = false;
					next(current);
				}
				else
				{
					roundPending = true;
					if (!roundHooked)
					{
						roundHooked = true;
						FlxG.signals.preUpdate.add(startRound);
					}
				}
				return;
			}
			running = false;
			finished = true;
			onComplete.dispatch();
			return;
		}
		onStep.dispatch(index);
		var called = false;
		steps[index].run(() ->
		{
			if (called)
				return;
			called = true;
			next(current);
		});
		if (!called)
			waited = true;
	}

	function startRound():Void
	{
		if (roundPending)
		{
			roundPending = false;
			next(token);
		}
		if (!roundPending && roundHooked)
		{
			roundHooked = false;
			FlxG.signals.preUpdate.remove(startRound);
		}
	}

	function cancelLive():Void
	{
		roundPending = false;
		held = false;
		if (index >= 0 && index < steps.length)
			steps[index].stop();
		for (t in liveTweens.copy())
			t.cancel();
		for (t in liveTimers.copy())
			t.cancel();
		liveTweens.resize(0);
		liveTimers.resize(0);
		liveChildren.resize(0);
	}

	inline function scale():Float
	{
		return timeScale <= 0 ? 1 : timeScale;
	}

	function get_length():Int
	{
		return steps.length;
	}
}
