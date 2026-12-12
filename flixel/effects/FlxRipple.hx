package flixel.effects;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxEase.EaseFunction;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.display.Shape;

class FlxRipple extends FlxTypedGroup<FlxSprite>
{
	static inline final SIZE:Int = 128;

	public var followScroll:Bool = false;

	public var ease:EaseFunction = FlxEase.cubeOut;

	final lifetimes:haxe.ds.ObjectMap<FlxSprite, RippleState> = new haxe.ds.ObjectMap();

	public function new(maxSize:Int = 24)
	{
		super(maxSize);
	}

	public static function ringGraphic(thickness:Int = 4, filled:Bool = false):FlxGraphic
	{
		final line:Int = Std.int(Math.max(1, Math.min(SIZE / 2, thickness)));
		final key:String = 'flx_ripple_${line}_${filled ? 'fill' : 'ring'}';
		var graphic:Null<FlxGraphic> = FlxG.bitmap.get(key);
		if (graphic != null)
			return graphic;

		final shape:Shape = new Shape();
		final radius:Float = SIZE / 2 - line / 2 - 1;
		if (filled)
		{
			shape.graphics.beginFill(0xFFFFFF, 0.35);
			shape.graphics.drawCircle(SIZE / 2, SIZE / 2, radius);
			shape.graphics.endFill();
		}
		shape.graphics.lineStyle(line, 0xFFFFFF, 1);
		shape.graphics.drawCircle(SIZE / 2, SIZE / 2, radius);
		final bitmap:BitmapData = new BitmapData(SIZE, SIZE, true, FlxColor.TRANSPARENT);
		bitmap.draw(shape, null, null, null, null, true);
		graphic = FlxG.bitmap.add(bitmap, false, key);
		graphic.persist = true;
		graphic.destroyOnNoUse = false;
		return graphic;
	}

	public function ripple(x:Float, y:Float, color:FlxColor = FlxColor.WHITE, radius:Float = 40, thickness:Int = 4, duration:Float = 0.45,
			startScale:Float = 0.2, filled:Bool = false):FlxSprite
	{
		final ring:FlxSprite = recycle(FlxSprite, makeRing);
		ring.loadGraphic(ringGraphic(thickness, filled));
		ring.color = color;
		ring.alpha = 1;
		ring.angle = 0;
		ring.antialiasing = true;
		if (!followScroll)
			ring.scrollFactor.set();
		else
			ring.scrollFactor.set(1, 1);
		final target:Float = radius * 2 / SIZE;
		ring.scale.set(target * startScale, target * startScale);
		ring.updateHitbox();
		ring.setPosition(x - ring.width / 2, y - ring.height / 2);
		lifetimes.set(ring, {
			x: x,
			y: y,
			time: 0,
			duration: Math.max(0.01, duration),
			from: target * startScale,
			to: target
		});
		return ring;
	}

	function makeRing():FlxSprite
	{
		return new FlxSprite();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		for (ring in members)
		{
			if (ring == null || !ring.exists)
				continue;
			final state:Null<RippleState> = lifetimes.get(ring);
			if (state == null)
			{
				ring.kill();
				continue;
			}
			state.time += elapsed;
			final progress:Float = Math.min(1, state.time / state.duration);
			final eased:Float = ease != null ? ease(progress) : progress;
			final size:Float = state.from + (state.to - state.from) * eased;
			ring.scale.set(size, size);
			ring.updateHitbox();
			ring.setPosition(state.x - ring.width / 2, state.y - ring.height / 2);
			ring.alpha = 1 - progress;
			if (progress >= 1)
			{
				lifetimes.remove(ring);
				ring.kill();
			}
		}
	}

	override public function destroy():Void
	{
		lifetimes.clear();
		super.destroy();
	}
}

private typedef RippleState =
{
	var x:Float;
	var y:Float;
	var time:Float;
	var duration:Float;
	var from:Float;
	var to:Float;
}
