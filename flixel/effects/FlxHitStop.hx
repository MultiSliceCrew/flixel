package flixel.effects;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.util.FlxColor;

/**
 * Freezes or slows the game for a moment to make hits feel heavy.
 * The pause is measured in real time, so it ends even while `FlxG.timeScale` is `0`.
 *
 * ```haxe
 * FlxHitStop.hit(0.06);
 * FlxHitStop.impact(1.5);
 * ```
 */
class FlxHitStop
{
	/**
	 * Whether a hit stop is running right now.
	 */
	public static var active(default, null):Bool = false;

	/**
	 * Turn off to ignore every `hit` call, for players who don't like the effect.
	 */
	public static var enabled:Bool = true;

	static var restoreScale:Float = 1;
	static var appliedScale:Float = 1;
	static var until:Float = 0;
	static var listening:Bool = false;

	/**
	 * Slows the game to `timeScale` for `duration` real seconds. Calling it again while it runs
	 * keeps the longest end time and the lowest time scale.
	 */
	public static function hit(duration:Float = 0.06, timeScale:Float = 0):Void
	{
		if (!enabled || duration <= 0)
			return;
		final now = stamp();
		if (!active)
		{
			restoreScale = FlxG.timeScale;
			active = true;
			FlxG.timeScale = appliedScale = timeScale;
		}
		else if (timeScale < FlxG.timeScale)
			FlxG.timeScale = appliedScale = timeScale;
		if (now + duration > until)
			until = now + duration;
		listen();
	}

	/**
	 * A hit stop with a camera shake and a white flash, scaled by `strength` (`1` is a normal hit).
	 */
	public static function impact(strength:Float = 1, ?camera:FlxCamera, flashColor:FlxColor = FlxColor.WHITE):Void
	{
		if (strength <= 0)
			return;
		camera ??= FlxG.camera;
		if (camera != null)
		{
			camera.shake(0.006 * strength, 0.12 + 0.05 * strength);
			var color = flashColor;
			color.alphaFloat = Math.min(1, 0.35 * strength);
			camera.flash(color, 0.12 + 0.04 * strength, null, true);
		}
		hit(0.04 * strength);
	}

	/**
	 * Ends the hit stop now and puts the old time scale back.
	 */
	public static function cancel():Void
	{
		if (!active)
			return;
		if (FlxG.timeScale == appliedScale)
			FlxG.timeScale = restoreScale;
		active = false;
		until = 0;
	}

	static function listen():Void
	{
		if (listening)
			return;
		listening = true;
		FlxG.signals.preUpdate.add(check);
		FlxG.signals.preStateSwitch.add(cancel);
	}

	static function check():Void
	{
		if (active && stamp() >= until)
			cancel();
	}

	static inline function stamp():Float
	{
		return haxe.Timer.stamp();
	}
}
