package flixel.math;

/**
 * A value that follows a target like a spring, for UI that eases, overshoots and settles naturally.
 * Works with any frame rate since it is solved in closed form.
 *
 * ```haxe
 * var scale = new FlxSpring(1, 300, 0.5);
 * scale.target = 1.3;
 * // every frame
 * sprite.scale.set(scale.update(elapsed), scale.value);
 * ```
 */
class FlxSpring
{
	public var value:Float;

	public var target:Float;

	public var velocity:Float = 0;

	/**
	 * How strongly the value is pulled toward the target. Higher is faster.
	 */
	public var stiffness:Float;

	/**
	 * 1 settles without overshooting, lower bounces, higher is sluggish.
	 */
	public var dampingRatio:Float;

	/**
	 * Distance and speed under which the spring snaps to rest.
	 */
	public var restThreshold:Float = 0.0005;

	public var resting(get, never):Bool;

	public function new(value:Float = 0, stiffness:Float = 170, dampingRatio:Float = 0.6)
	{
		this.value = value;
		this.target = value;
		this.stiffness = stiffness;
		this.dampingRatio = dampingRatio;
	}

	/**
	 * Moves toward the target and returns the new value.
	 */
	public function update(elapsed:Float):Float
	{
		if (elapsed <= 0)
			return value;
		if (resting)
		{
			value = target;
			velocity = 0;
			return value;
		}
		final omega:Float = Math.sqrt(Math.max(0.0001, stiffness));
		final zeta:Float = Math.max(0, dampingRatio);
		final offset:Float = value - target;
		var nextOffset:Float;
		var nextVelocity:Float;
		if (zeta < 1)
		{
			final damped:Float = omega * Math.sqrt(1 - zeta * zeta);
			final decay:Float = Math.exp(-zeta * omega * elapsed);
			final cos:Float = Math.cos(damped * elapsed);
			final sin:Float = Math.sin(damped * elapsed);
			final b:Float = (velocity + zeta * omega * offset) / damped;
			nextOffset = decay * (offset * cos + b * sin);
			nextVelocity = decay * ((b * damped - zeta * omega * offset) * cos - (offset * damped + zeta * omega * b) * sin);
		}
		else if (zeta == 1)
		{
			final decay:Float = Math.exp(-omega * elapsed);
			final b:Float = velocity + omega * offset;
			nextOffset = decay * (offset + b * elapsed);
			nextVelocity = decay * (b - omega * (offset + b * elapsed));
		}
		else
		{
			final root:Float = omega * Math.sqrt(zeta * zeta - 1);
			final r1:Float = -zeta * omega + root;
			final r2:Float = -zeta * omega - root;
			final c2:Float = (velocity - r1 * offset) / (r2 - r1);
			final c1:Float = offset - c2;
			final e1:Float = Math.exp(r1 * elapsed);
			final e2:Float = Math.exp(r2 * elapsed);
			nextOffset = c1 * e1 + c2 * e2;
			nextVelocity = c1 * r1 * e1 + c2 * r2 * e2;
		}
		value = target + nextOffset;
		velocity = nextVelocity;
		return value;
	}

	/**
	 * Jumps straight to a value with no motion.
	 */
	public function snap(to:Float):FlxSpring
	{
		value = to;
		target = to;
		velocity = 0;
		return this;
	}

	/**
	 * Gives the spring a push, like a hit or a click.
	 */
	public function kick(impulse:Float):FlxSpring
	{
		velocity += impulse;
		return this;
	}

	function get_resting():Bool
	{
		return Math.abs(value - target) < restThreshold && Math.abs(velocity) < restThreshold;
	}

	/**
	 * Moves `current` toward `target` smoothly over about `smoothTime` seconds, like Unity's SmoothDamp.
	 * `state.velocity` carries the speed between calls. A negative `maxSpeed` means no limit.
	 */
	public static function smoothDamp(current:Float, target:Float, state:{velocity:Float}, smoothTime:Float, elapsed:Float, maxSpeed:Float = -1):Float
	{
		smoothTime = Math.max(0.0001, smoothTime);
		final omega:Float = 2 / smoothTime;
		final x:Float = omega * elapsed;
		final exp:Float = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
		var change:Float = current - target;
		final maxChange:Float = maxSpeed < 0 ? Math.POSITIVE_INFINITY : maxSpeed * smoothTime;
		change = Math.min(maxChange, Math.max(-maxChange, change));
		final goal:Float = current - change;
		final temp:Float = (state.velocity + omega * change) * elapsed;
		state.velocity = (state.velocity - omega * temp) * exp;
		var output:Float = goal + (change + temp) * exp;
		if ((target - current > 0) == (output > target))
		{
			output = target;
			state.velocity = (output - target) / Math.max(elapsed, 0.0001);
		}
		return output;
	}
}
