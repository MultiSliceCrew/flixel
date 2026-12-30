package flixel.util;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxMath;

/**
 * Smooth camera shake driven by trauma that adds up from hits and fades over time.
 * Moves and turns the camera with smooth noise, so it feels natural.
 *
 * ```haxe
 * var shaker = new FlxCameraShaker(FlxG.camera);
 * add(shaker);
 * shaker.addTrauma(0.4);
 * ```
 */
class FlxCameraShaker extends FlxBasic
{
	public var target(default, set):FlxCamera;

	/**
	 * From 0 to 1. Shake strength is trauma raised to `exponent`.
	 */
	public var trauma(default, set):Float = 0;

	/**
	 * Trauma lost per second.
	 */
	public var decay:Float = 1;

	public var exponent:Float = 2;

	/**
	 * Largest offset in pixels at full trauma.
	 */
	public var maxOffsetX:Float = 24;

	public var maxOffsetY:Float = 24;

	/**
	 * Largest turn in degrees at full trauma.
	 */
	public var maxAngle:Float = 4;

	/**
	 * Noise speed, higher shakes faster.
	 */
	public var frequency:Float = 18;

	/**
	 * Trauma that never decays, for steady rumbles.
	 */
	public var floor:Float = 0;

	/**
	 * Ignores `FlxG.timeScale` when true.
	 */
	public var realTime:Bool = false;

	public var strength(get, never):Float;

	var time:Float = 0;
	var appliedX:Float = 0;
	var appliedY:Float = 0;
	var appliedAngle:Float = 0;
	final seed:Float;

	public function new(?target:FlxCamera, decay:Float = 1)
	{
		super();
		this.target = target ?? FlxG.camera;
		this.decay = decay;
		seed = FlxG.random.float(0, 1000);
	}

	public function addTrauma(amount:Float):FlxCameraShaker
	{
		trauma += amount;
		return this;
	}

	/**
	 * Raises trauma to at least `amount` without stacking.
	 */
	public function atLeast(amount:Float):FlxCameraShaker
	{
		if (trauma < amount)
			trauma = amount;
		return this;
	}

	public function stop():FlxCameraShaker
	{
		trauma = 0;
		floor = 0;
		restore();
		return this;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (target == null)
			return;
		final dt = realTime && FlxG.timeScale > 0 ? elapsed / FlxG.timeScale : elapsed;
		restore();
		time += dt * frequency;
		if (trauma > floor)
			trauma = Math.max(floor, trauma - decay * dt);
		final s = strength;
		if (s <= 0)
			return;
		appliedX = maxOffsetX * s * noise(seed + time);
		appliedY = maxOffsetY * s * noise(seed + 100 + time);
		appliedAngle = maxAngle * s * noise(seed + 200 + time);
		target.scroll.x += appliedX;
		target.scroll.y += appliedY;
		target.angle += appliedAngle;
	}

	function set_target(value:FlxCamera):FlxCamera
	{
		restore();
		return target = value;
	}

	function restore():Void
	{
		if (target != null && target.scroll != null)
		{
			target.scroll.x -= appliedX;
			target.scroll.y -= appliedY;
			target.angle -= appliedAngle;
		}
		appliedX = appliedY = appliedAngle = 0;
	}

	static function noise(x:Float):Float
	{
		final i = Math.floor(x);
		final f = x - i;
		final u = f * f * (3 - 2 * f);
		return FlxMath.lerp(hash(i), hash(i + 1), u);
	}

	static inline function hash(i:Int):Float
	{
		var n = (i * 374761393) ^ 668265263;
		n = (n ^ (n >>> 13)) * 1274126177;
		n = n ^ (n >>> 16);
		return ((n & 0xFFFF) / 0xFFFF) * 2 - 1;
	}

	function set_trauma(v:Float):Float
	{
		return trauma = FlxMath.bound(v, 0, 1);
	}

	function get_strength():Float
	{
		return Math.pow(Math.max(trauma, FlxMath.bound(floor, 0, 1)), exponent);
	}

	override public function destroy():Void
	{
		restore();
		target = null;
		super.destroy();
	}
}
