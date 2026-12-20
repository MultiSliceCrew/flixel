package flixel.effects;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxFrame;
import flixel.math.FlxMath;
import flixel.util.FlxColor;

/**
 * Draws fading copies of a sprite where it was a moment ago, like a motion trail or a dash effect.
 * Add it before the target so the copies show behind it. It copies the frame, position, angle,
 * scale, flip, offset and origin of the target, so it works with animated sprites.
 * Texture atlas sprites draw their own way and are not supported.
 *
 * ```haxe
 * var trail = new FlxAfterimage(player, 6, 0.03);
 * add(trail);
 * add(player);
 * ```
 */
class FlxAfterimage extends FlxSprite
{
	/**
	 * The sprite being copied. Set to `null` to stop adding new copies.
	 */
	public var target:Null<FlxSprite>;

	/**
	 * How many copies are kept.
	 */
	public var count(default, set):Int;

	/**
	 * Seconds between two copies.
	 */
	public var interval:Float;

	/**
	 * Alpha of the newest copy, multiplied by the target's alpha.
	 */
	public var alphaStart:Float = 0.6;

	/**
	 * Alpha of the oldest copy, multiplied by the target's alpha.
	 */
	public var alphaEnd:Float = 0;

	/**
	 * Scale change of the oldest copy, `1` keeps the size. Use values above `1` for a growing echo.
	 */
	public var scaleEnd:Float = 1;

	/**
	 * Tint used on every copy. `WHITE` keeps the target's colors.
	 */
	public var tint:FlxColor = FlxColor.WHITE;

	/**
	 * Only add copies while the target moves or changes frame.
	 */
	public var onlyWhenMoving:Bool = false;

	/**
	 * Stops adding copies, while the ones already shown fade away.
	 */
	public var paused:Bool = false;

	var _ghosts:Array<GhostState> = [];
	var _timer:Float = 0;

	public function new(target:FlxSprite, count:Int = 5, interval:Float = 0.04)
	{
		super();
		this.target = target;
		this.count = count;
		this.interval = interval;
		moves = false;
		if (target != null)
		{
			scrollFactor.copyFrom(target.scrollFactor);
			cameras = target.cameras;
		}
	}

	/**
	 * Removes every copy right away.
	 */
	public function clear():Void
	{
		_ghosts.resize(0);
		_timer = 0;
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (target == null || !target.exists)
		{
			trimOldest();
			return;
		}

		_timer += elapsed;
		if (_timer < interval)
			return;
		_timer = interval <= 0 ? 0 : _timer % interval;

		if (paused || !target.visible || target.frame == null)
		{
			trimOldest();
			return;
		}

		if (onlyWhenMoving && _ghosts.length > 0)
		{
			final last = _ghosts[_ghosts.length - 1];
			if (last.x == target.x && last.y == target.y && last.frame == target.frame && last.angle == target.angle)
			{
				trimOldest();
				return;
			}
		}

		final ghost = _ghosts.length >= count && _ghosts.length > 0 ? _ghosts.shift() : new GhostState();
		ghost.capture(target);
		_ghosts.push(ghost);
	}

	function trimOldest():Void
	{
		if (_ghosts.length > 0)
			_ghosts.shift();
	}

	override function draw():Void
	{
		if (target == null || _ghosts.length == 0)
			return;

		if (frames != target.frames && target.frames != null)
			frames = target.frames;

		final total = _ghosts.length;
		final baseAlpha = target.alpha;
		final oldColor = color;
		color = tint;
		blend = target.blend;
		shader = target.shader;
		antialiasing = target.antialiasing;
		for (i in 0...total)
		{
			final ghost = _ghosts[i];
			if (ghost.frame == null || ghost.frame.parent == null)
				continue;
			final age = total <= 1 ? 0.0 : 1 - i / (total - 1);
			frame = ghost.frame;
			x = ghost.x;
			y = ghost.y;
			angle = ghost.angle;
			final grow = FlxMath.lerp(1, scaleEnd, age);
			scale.set(ghost.scaleX * grow, ghost.scaleY * grow);
			flipX = ghost.flipX;
			flipY = ghost.flipY;
			offset.set(ghost.offsetX, ghost.offsetY);
			origin.set(ghost.originX, ghost.originY);
			alpha = FlxMath.lerp(alphaStart, alphaEnd, age) * baseAlpha;
			if (alpha > 0)
				super.draw();
		}
		color = oldColor;
	}

	override function destroy():Void
	{
		_ghosts = null;
		target = null;
		super.destroy();
	}

	function set_count(value:Int):Int
	{
		count = value < 0 ? 0 : value;
		if (_ghosts != null)
			while (_ghosts.length > count)
				_ghosts.shift();
		return count;
	}
}

private class GhostState
{
	public var frame:FlxFrame;
	public var x:Float = 0;
	public var y:Float = 0;
	public var angle:Float = 0;
	public var scaleX:Float = 1;
	public var scaleY:Float = 1;
	public var flipX:Bool = false;
	public var flipY:Bool = false;
	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var originX:Float = 0;
	public var originY:Float = 0;

	public function new() {}

	public function capture(sprite:FlxSprite):Void
	{
		frame = sprite.frame;
		x = sprite.x;
		y = sprite.y;
		angle = sprite.angle;
		scaleX = sprite.scale.x;
		scaleY = sprite.scale.y;
		flipX = sprite.flipX;
		flipY = sprite.flipY;
		offsetX = sprite.offset.x;
		offsetY = sprite.offset.y;
		originX = sprite.origin.x;
		originY = sprite.origin.y;
	}
}
