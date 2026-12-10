package flixel.math;

import flixel.FlxG;
import flixel.util.FlxColor;

class FlxDamp
{
	static inline final LN2:Float = 0.6931471805599453;

	public static inline function factor(halfLife:Float, elapsed:Float):Float
	{
		return halfLife <= 0 ? 1 : 1 - Math.exp(-LN2 * elapsed / halfLife);
	}

	public static inline function damp(current:Float, target:Float, halfLife:Float, ?elapsed:Float):Float
	{
		return current + (target - current) * factor(halfLife, elapsed ?? FlxG.elapsed);
	}

	public static function dampSnap(current:Float, target:Float, halfLife:Float, epsilon:Float = 0.001, ?elapsed:Float):Float
	{
		final value:Float = damp(current, target, halfLife, elapsed);
		return Math.abs(target - value) <= epsilon ? target : value;
	}

	public static function dampAngle(current:Float, target:Float, halfLife:Float, ?elapsed:Float):Float
	{
		var delta:Float = (target - current) % 360;
		if (delta > 180)
			delta -= 360;
		else if (delta < -180)
			delta += 360;
		return current + delta * factor(halfLife, elapsed ?? FlxG.elapsed);
	}

	public static function dampPoint(current:FlxPoint, target:FlxPoint, halfLife:Float, ?elapsed:Float):FlxPoint
	{
		final amount:Float = factor(halfLife, elapsed ?? FlxG.elapsed);
		current.set(current.x + (target.x - current.x) * amount, current.y + (target.y - current.y) * amount);
		target.putWeak();
		return current;
	}

	public static function dampColor(current:FlxColor, target:FlxColor, halfLife:Float, ?elapsed:Float):FlxColor
	{
		return FlxColor.interpolate(current, target, factor(halfLife, elapsed ?? FlxG.elapsed));
	}

	public static function smoothDamp(current:Float, target:Float, velocity:FlxDampVelocity, smoothTime:Float, ?maxSpeed:Float, ?elapsed:Float):Float
	{
		final dt:Float = elapsed ?? FlxG.elapsed;
		final time:Float = Math.max(0.0001, smoothTime);
		final omega:Float = 2 / time;
		final x:Float = omega * dt;
		final exp:Float = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
		var change:Float = current - target;
		final original:Float = target;
		if (maxSpeed != null)
		{
			final maxChange:Float = maxSpeed * time;
			change = Math.max(-maxChange, Math.min(maxChange, change));
		}
		final adjusted:Float = current - change;
		final temp:Float = (velocity.value + omega * change) * dt;
		velocity.value = (velocity.value - omega * temp) * exp;
		var output:Float = adjusted + (change + temp) * exp;
		if ((original - current > 0) == (output > original))
		{
			output = original;
			velocity.value = dt > 0 ? (output - original) / dt : 0;
		}
		return output;
	}

	public static function moveTowards(current:Float, target:Float, maxDelta:Float):Float
	{
		if (Math.abs(target - current) <= maxDelta)
			return target;
		return current + (target > current ? maxDelta : -maxDelta);
	}

	public static function moveTowardsAngle(current:Float, target:Float, maxDelta:Float):Float
	{
		var delta:Float = (target - current) % 360;
		if (delta > 180)
			delta -= 360;
		else if (delta < -180)
			delta += 360;
		if (Math.abs(delta) <= maxDelta)
			return current + delta;
		return current + (delta > 0 ? maxDelta : -maxDelta);
	}
}

class FlxDampVelocity
{
	public var value:Float;

	public function new(value:Float = 0)
	{
		this.value = value;
	}
}
