package flixel.input.gamepad;

import flixel.util.FlxDestroyUtil.IFlxDestroyable;

/**
 * One step of a rumble pattern: the strength of both motors for a number of seconds.
 */
typedef FlxRumbleStep =
{
	/** Low frequency (left, heavy) motor, from `0` to `1`. */
	var low:Float;

	/** High frequency (right, light) motor, from `0` to `1`. */
	var high:Float;

	/** Seconds this step lasts. */
	var duration:Float;
}

/**
 * A rumble effect made of steps, played by `FlxGamepadRumble`.
 * Build one with the presets or with `step()` and `pause()`.
 */
class FlxRumblePattern
{
	public var steps:Array<FlxRumbleStep> = [];

	/** Times the pattern plays, `0` loops until stopped. */
	public var loops:Int = 1;

	public function new(?steps:Array<FlxRumbleStep>)
	{
		if (steps != null)
			this.steps = steps;
	}

	public function step(low:Float, high:Float, duration:Float):FlxRumblePattern
	{
		steps.push({low: low, high: high, duration: duration});
		return this;
	}

	public inline function pause(duration:Float):FlxRumblePattern
	{
		return step(0, 0, duration);
	}

	/**
	 * Adds a smooth change from one strength to another, split in `parts` steps.
	 */
	public function ramp(from:Float, to:Float, duration:Float, parts:Int = 6):FlxRumblePattern
	{
		for (i in 0...parts)
		{
			var value = from + (to - from) * (i + 0.5) / parts;
			step(value, value, duration / parts);
		}
		return this;
	}

	public function repeat(times:Int):FlxRumblePattern
	{
		loops = times;
		return this;
	}

	/** Total length of one play in seconds. */
	public var length(get, never):Float;

	function get_length():Float
	{
		var total = 0.0;
		for (s in steps)
			total += s.duration;
		return total;
	}

	/** A short light tick, for menu moves. */
	public static function tick():FlxRumblePattern
		return new FlxRumblePattern().step(0, 0.35, 0.04);

	/** A crisp tap, for confirms and note hits. */
	public static function tap():FlxRumblePattern
		return new FlxRumblePattern().step(0.25, 0.6, 0.06);

	/** A solid hit, for misses and damage. */
	public static function hit():FlxRumblePattern
		return new FlxRumblePattern().step(0.8, 0.5, 0.1).step(0.3, 0.1, 0.08);

	/** A long heavy shake that fades, for explosions and big events. */
	public static function heavy():FlxRumblePattern
		return new FlxRumblePattern().step(1, 0.8, 0.15).ramp(0.8, 0, 0.45);

	/** Two quick taps. */
	public static function double():FlxRumblePattern
		return new FlxRumblePattern().step(0.4, 0.7, 0.05).pause(0.07).step(0.4, 0.7, 0.05);

	/** A heartbeat, lub-dub. */
	public static function heartbeat():FlxRumblePattern
		return new FlxRumblePattern().step(0.7, 0.2, 0.08).pause(0.1).step(0.45, 0.1, 0.07).pause(0.45);

	/** Strength rising over `duration` seconds. */
	public static function rise(duration:Float = 0.6):FlxRumblePattern
		return new FlxRumblePattern().ramp(0.05, 1, duration);

	/** One beat per `bpm`, `count` times. */
	public static function beats(bpm:Float, count:Int = 4, strength:Float = 0.6):FlxRumblePattern
	{
		var beat = 60 / Math.max(1, bpm);
		var on = Math.min(0.08, beat * 0.4);
		return new FlxRumblePattern().step(strength, strength * 0.6, on).pause(beat - on).repeat(count);
	}

	/** A preset by name: tick, tap, hit, heavy, double, heartbeat or rise. */
	public static function preset(name:String):Null<FlxRumblePattern>
	{
		return switch (name.toLowerCase())
		{
			case "tick": tick();
			case "tap": tap();
			case "hit": hit();
			case "heavy" | "explosion": heavy();
			case "double": double();
			case "heartbeat": heartbeat();
			case "rise": rise();
			default: null;
		}
	}
}

/**
 * Plays rumble patterns on one gamepad, step by step, sending the motor strengths only when they change.
 * A pattern with a higher priority replaces the one playing, a lower one waits for it to end.
 * `enabled` and `scale` apply to every gamepad, for an options menu.
 */
class FlxGamepadRumble implements IFlxDestroyable
{
	/** Turns every rumble off when false. */
	public static var enabled:Bool = true;

	/** Strength multiplier for every rumble, from `0` to `1`. */
	public static var scale:Float = 1;

	/** True while a pattern plays. */
	public var playing(get, never):Bool;

	var gamepad:FlxGamepad;
	var pattern:Null<FlxRumblePattern> = null;
	var strength:Float = 1;
	var priority:Int = 0;
	var stepIndex:Int = 0;
	var stepTime:Float = 0;
	var loop:Int = 0;
	var lastLow:Float = -1;
	var lastHigh:Float = -1;

	public function new(gamepad:FlxGamepad)
	{
		this.gamepad = gamepad;
	}

	/**
	 * Starts `pattern` at `strength`. Returns false when the gamepad can not rumble, rumble is off,
	 * or a pattern with a higher priority is playing.
	 */
	public function play(pattern:FlxRumblePattern, strength:Float = 1, priority:Int = 0):Bool
	{
		if (!enabled || pattern == null || pattern.steps.length == 0 || !gamepad.hasRumble())
			return false;
		if (playing && priority < this.priority)
			return false;
		this.pattern = pattern;
		this.strength = strength;
		this.priority = priority;
		stepIndex = 0;
		stepTime = 0;
		loop = 0;
		lastLow = lastHigh = -1;
		apply();
		return true;
	}

	public function stop():Void
	{
		if (pattern == null)
			return;
		pattern = null;
		priority = 0;
		gamepad.rumble(0, 0, 0);
		lastLow = lastHigh = -1;
	}

	public function update(elapsed:Float):Void
	{
		if (pattern == null)
			return;
		if (!enabled)
		{
			stop();
			return;
		}
		stepTime += elapsed;
		var changed = false;
		while (pattern != null && stepTime >= pattern.steps[stepIndex].duration)
		{
			stepTime -= pattern.steps[stepIndex].duration;
			stepIndex++;
			changed = true;
			if (stepIndex >= pattern.steps.length)
			{
				stepIndex = 0;
				loop++;
				if (pattern.loops > 0 && loop >= pattern.loops)
				{
					stop();
					return;
				}
			}
		}
		if (changed)
			apply();
	}

	function apply():Void
	{
		var step = pattern.steps[stepIndex];
		var factor = Math.max(0, Math.min(1, strength * scale));
		var low = Math.min(1, step.low * factor);
		var high = Math.min(1, step.high * factor);
		var remaining = step.duration - stepTime;
		// Ask for a little longer than the step so the motors do not stop between two steps.
		var ms = Std.int(Math.max(16, remaining * 1000 + 60));
		if (low == lastLow && high == lastHigh && low == 0)
			return;
		lastLow = low;
		lastHigh = high;
		gamepad.rumble(low, high, ms);
	}

	function get_playing():Bool
	{
		return pattern != null;
	}

	public function destroy():Void
	{
		pattern = null;
		gamepad = null;
	}
}
