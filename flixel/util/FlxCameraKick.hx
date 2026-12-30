package flixel.util;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;

/**
 * Pushes a camera in a direction and lets it spring back, for recoil, hits and impacts.
 * Unlike a shake it has a direction. Add it to a state or as a plugin so it updates.
 * @since 6.2.1-fork
 */
class FlxCameraKick extends FlxBasic
{
	public var target(default, set):FlxCamera;
	
	/**
	 * How hard the spring pulls the camera back. Higher returns faster.
	 */
	public var stiffness:Float = 180;
	
	/**
	 * How quickly the bounce dies out. 1 returns without overshooting, lower values wobble.
	 */
	public var dampingRatio:Float = 0.55;
	
	/**
	 * The largest offset in game pixels, so stacked kicks don't throw the camera away.
	 */
	public var maxOffset:Float = 80;
	
	/**
	 * The largest rotation in degrees.
	 */
	public var maxAngle:Float = 10;
	
	/**
	 * Ignore `FlxG.timeScale`.
	 */
	public var realTime:Bool = false;
	
	public var offsetX(default, null):Float = 0;
	public var offsetY(default, null):Float = 0;
	public var angleOffset(default, null):Float = 0;
	
	var velocityX:Float = 0;
	var velocityY:Float = 0;
	var angleVelocity:Float = 0;
	var appliedX:Float = 0;
	var appliedY:Float = 0;
	var appliedAngle:Float = 0;
	
	public function new(?target:FlxCamera, stiffness:Float = 180, dampingRatio:Float = 0.55)
	{
		super();
		this.target = target ?? FlxG.camera;
		this.stiffness = stiffness;
		this.dampingRatio = dampingRatio;
	}
	
	/**
	 * Moves the camera view by `x` and `y` game pixels right away, then springs it back.
	 */
	public function kick(x:Float, y:Float, angle:Float = 0):FlxCameraKick
	{
		offsetX = clamp(offsetX + x, maxOffset);
		offsetY = clamp(offsetY + y, maxOffset);
		angleOffset = clamp(angleOffset + angle, maxAngle);
		return this;
	}
	
	/**
	 * Kicks toward a direction in degrees, where 0 points right and 90 points down.
	 */
	public function kickToward(degrees:Float, distance:Float):FlxCameraKick
	{
		final radians:Float = degrees * Math.PI / 180;
		return kick(Math.cos(radians) * distance, Math.sin(radians) * distance);
	}
	
	/**
	 * Gives the camera a push that builds up and then springs back, softer than `kick`.
	 */
	public function impulse(x:Float, y:Float, angle:Float = 0):FlxCameraKick
	{
		velocityX += x;
		velocityY += y;
		angleVelocity += angle;
		return this;
	}
	
	public function stop():FlxCameraKick
	{
		restore();
		offsetX = offsetY = angleOffset = 0;
		velocityX = velocityY = angleVelocity = 0;
		return this;
	}
	
	public var isMoving(get, never):Bool;
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (target == null)
			return;
		var dt:Float = realTime && FlxG.timeScale > 0 ? elapsed / FlxG.timeScale : elapsed;
		restore();
		if (!isMoving)
			return;
		final steps:Int = Std.int(Math.max(1, Math.ceil(dt / (1 / 120))));
		final step:Float = dt / steps;
		final damping:Float = 2 * dampingRatio * Math.sqrt(Math.max(stiffness, 0));
		for (_ in 0...steps)
		{
			velocityX += (-stiffness * offsetX - damping * velocityX) * step;
			velocityY += (-stiffness * offsetY - damping * velocityY) * step;
			angleVelocity += (-stiffness * angleOffset - damping * angleVelocity) * step;
			offsetX += velocityX * step;
			offsetY += velocityY * step;
			angleOffset += angleVelocity * step;
		}
		offsetX = clamp(offsetX, maxOffset);
		offsetY = clamp(offsetY, maxOffset);
		angleOffset = clamp(angleOffset, maxAngle);
		if (!isMoving)
		{
			offsetX = offsetY = angleOffset = 0;
			velocityX = velocityY = angleVelocity = 0;
			return;
		}
		final zoom:Float = target.zoom > 0 ? target.zoom : 1;
		appliedX = offsetX / zoom;
		appliedY = offsetY / zoom;
		appliedAngle = angleOffset;
		target.scroll.x += appliedX;
		target.scroll.y += appliedY;
		target.angle += appliedAngle;
	}
	
	override public function destroy():Void
	{
		restore();
		target = null;
		super.destroy();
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
	
	function get_isMoving():Bool
	{
		return Math.abs(offsetX) > 0.01 || Math.abs(offsetY) > 0.01 || Math.abs(angleOffset) > 0.01 || Math.abs(velocityX) > 0.01
			|| Math.abs(velocityY) > 0.01 || Math.abs(angleVelocity) > 0.01;
	}
	
	static inline function clamp(value:Float, limit:Float):Float
	{
		return limit <= 0 ? value : Math.max(-limit, Math.min(limit, value));
	}
}
