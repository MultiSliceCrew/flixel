package flixel.tweens;

import flixel.FlxBasic;
import flixel.FlxG;

/**
 * A value that springs toward `target` and bounces a little before it settles.
 * Add it to a state, or call `update()` yourself, and read `value` or use `onUpdate`.
 *
 * ```haxe
 * var spring = FlxSpring.follow(button.scale, "x", 1);
 * spring.kick(0.3);
 * ```
 * @since 6.2.1-fork
 */
class FlxSpring extends FlxBasic
{
	public var value:Float;
	public var target:Float;
	public var velocity:Float = 0;

	/**
	 * How strongly it pulls toward `target`.
	 */
	public var stiffness:Float;

	/**
	 * How fast the bouncing stops. `1` stops without bouncing.
	 */
	public var damping:Float;

	public var onUpdate:Null<Float->Void> = null;

	/**
	 * Whether it has come to rest on `target`.
	 */
	public var settled(default, null):Bool = true;

	public function new(value:Float = 0, ?target:Float, stiffness:Float = 180, damping:Float = 0.45)
	{
		super();
		this.value = value;
		this.target = target == null ? value : target;
		this.stiffness = stiffness;
		this.damping = damping;
		settled = this.value == this.target;
	}

	/**
	 * Makes a spring that writes into `object.field` and adds it to the game's plugins,
	 * so it runs on its own until `destroy()`.
	 */
	public static function follow(object:Dynamic, field:String, ?target:Float, stiffness:Float = 180, damping:Float = 0.45):FlxSpring
	{
		final start:Float = Reflect.getProperty(object, field);
		final spring = new FlxSpring(start, target == null ? start : target, stiffness, damping);
		spring.onUpdate = function(value:Float) Reflect.setProperty(object, field, value);
		FlxG.plugins.addPlugin(spring);
		return spring;
	}

	/**
	 * Moves the target. It springs to it from where it is.
	 */
	public function to(target:Float):FlxSpring
	{
		this.target = target;
		settled = false;
		return this;
	}

	/**
	 * Pushes the value by `amount` to make it bounce back to the target.
	 */
	public function kick(amount:Float):FlxSpring
	{
		value += amount;
		settled = false;
		return this;
	}

	/**
	 * Gives it speed, for a bounce that starts moving.
	 */
	public function push(speed:Float):FlxSpring
	{
		velocity += speed;
		settled = false;
		return this;
	}

	/**
	 * Puts it on `value` at rest.
	 */
	public function snap(value:Float):FlxSpring
	{
		this.value = target = value;
		velocity = 0;
		settled = true;
		if (onUpdate != null)
			onUpdate(value);
		return this;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (settled)
			return;
		final ratio:Float = Math.max(0, damping);
		final critical:Float = 2 * Math.sqrt(stiffness);
		var remaining:Float = Math.min(elapsed, 0.1);
		while (remaining > 0)
		{
			final step:Float = Math.min(remaining, 1 / 120);
			velocity += (-stiffness * (value - target) - critical * ratio * velocity) * step;
			value += velocity * step;
			remaining -= step;
		}
		if (Math.abs(value - target) < 0.0005 && Math.abs(velocity) < 0.005)
		{
			value = target;
			velocity = 0;
			settled = true;
		}
		if (onUpdate != null)
			onUpdate(value);
	}

	override public function destroy():Void
	{
		FlxG.plugins.remove(this);
		onUpdate = null;
		super.destroy();
	}
}
