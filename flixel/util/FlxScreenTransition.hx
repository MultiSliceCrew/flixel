package flixel.util;

import flixel.FlxG;
import flixel.FlxState;
import flixel.util.FlxColor;
import flixel.util.FlxDirection;
import openfl.display.Shape;

/**
 * Ready-made screen transitions between states, drawn above every camera so they survive the state switch.
 * They run on real time, so they keep moving even when `FlxG.timeScale` is changed.
 *
 * ```haxe
 * FlxScreenTransition.switchState(() -> new PlayState(), IRIS, 0.4);
 * FlxScreenTransition.switchWhenReady(() -> new PlayState(), done -> loadEverything(done), FADE);
 * ```
 */
class FlxScreenTransition
{
	/**
	 * Whether a transition is covering, waiting or uncovering right now.
	 */
	public static var active(default, null):Bool = false;

	/**
	 * Color of the cover.
	 */
	public static var color:FlxColor = FlxColor.BLACK;

	/**
	 * Easing for the movement, `null` for straight. Any `FlxEase` function works.
	 */
	public static var ease:Null<Float->Float> = null;

	/**
	 * The transition used when none is given.
	 */
	public static var defaultType:FlxScreenTransitionType = FADE;

	/**
	 * Dispatched when the screen is fully covered, right before the state switches.
	 */
	public static final onCovered = new FlxSignal();

	/**
	 * Dispatched when a transition finished uncovering the new state.
	 */
	public static final onFinished = new FlxSignal();

	static var shape:Null<Shape> = null;
	static var hooked:Bool = false;
	static var type:FlxScreenTransitionType = FADE;
	static var covering:Bool = true;
	static var progress:Float = 0;
	static var duration:Float = 0.35;
	static var lastStamp:Float = 0;
	static var callback:Null<Void->Void> = null;
	static var running:Bool = false;

	/**
	 * Covers the screen, switches to the new state and uncovers it.
	 */
	public static function switchState(factory:() -> FlxState, ?transition:FlxScreenTransitionType, duration:Float = 0.35):Void
	{
		final chosen = transition ?? defaultType;
		cover(chosen, duration, () ->
		{
			onCovered.dispatch();
			FlxG.switchState(factory);
			waitForState(() -> uncover(chosen, duration));
		});
	}

	/**
	 * Covers the screen, runs `prepare` (which calls `done` when it finished, even from a later frame),
	 * then switches and uncovers. The game keeps running while `prepare` works, so a loading animation can play.
	 */
	public static function switchWhenReady(factory:() -> FlxState, prepare:(done:() -> Void) -> Void, ?transition:FlxScreenTransitionType,
			duration:Float = 0.35):Void
	{
		final chosen = transition ?? defaultType;
		cover(chosen, duration, () ->
		{
			var finished = false;
			prepare(() ->
			{
				if (finished)
					return;
				finished = true;
				onCovered.dispatch();
				FlxG.switchState(factory);
				waitForState(() -> uncover(chosen, duration));
			});
		});
	}

	/**
	 * Covers the screen and calls `onDone` once it is covered. The cover stays until `uncover`.
	 */
	public static function cover(?transition:FlxScreenTransitionType, duration:Float = 0.35, ?onDone:Void->Void):Void
	{
		start(transition ?? defaultType, true, duration, onDone);
	}

	/**
	 * Uncovers the screen and calls `onDone` once it is clear.
	 */
	public static function uncover(?transition:FlxScreenTransitionType, duration:Float = 0.35, ?onDone:Void->Void):Void
	{
		start(transition ?? defaultType, false, duration, () ->
		{
			active = false;
			removeShape();
			onFinished.dispatch();
			if (onDone != null)
				onDone();
		});
		progress = 1;
	}

	/**
	 * Removes the cover right away.
	 */
	public static function cancel():Void
	{
		running = false;
		active = false;
		callback = null;
		removeShape();
	}

	static function start(transition:FlxScreenTransitionType, isCovering:Bool, time:Float, onDone:Null<Void->Void>):Void
	{
		hook();
		type = transition;
		covering = isCovering;
		duration = time > 0 ? time : 0.0001;
		progress = isCovering ? 0 : 1;
		callback = onDone;
		active = true;
		running = true;
		lastStamp = haxe.Timer.stamp();
		ensureShape();
		draw();
	}

	static function waitForState(next:Void->Void):Void
	{
		var listener:Void->Void = null;
		listener = () ->
		{
			FlxG.signals.postStateSwitch.remove(listener);
			next();
		};
		FlxG.signals.postStateSwitch.add(listener);
	}

	static function hook():Void
	{
		if (hooked)
			return;
		hooked = true;
		FlxG.signals.postUpdate.add(update);
		FlxG.signals.gameResized.add((_, _) -> if (shape != null) draw());
	}

	static function update():Void
	{
		final now = haxe.Timer.stamp();
		var delta = now - lastStamp;
		lastStamp = now;
		if (!running)
		{
			if (shape != null)
				keepOnTop();
			return;
		}
		if (delta > 0.1)
			delta = 0.1;
		progress += (covering ? 1 : -1) * delta / duration;
		var done = false;
		if (covering && progress >= 1)
		{
			progress = 1;
			done = true;
		}
		else if (!covering && progress <= 0)
		{
			progress = 0;
			done = true;
		}
		draw();
		if (done)
		{
			running = false;
			final next = callback;
			callback = null;
			if (next != null)
				next();
		}
	}

	static function ensureShape():Void
	{
		if (shape == null)
		{
			final created = new Shape();
			shape = created;
		}
		keepOnTop();
	}

	static function keepOnTop():Void
	{
		if (shape == null || FlxG.game == null)
			return;
		if (shape.parent != FlxG.game)
			FlxG.game.addChild(shape);
		else if (FlxG.game.getChildIndex(shape) != FlxG.game.numChildren - 1)
			FlxG.game.setChildIndex(shape, FlxG.game.numChildren - 1);
	}

	static function removeShape():Void
	{
		if (shape != null && shape.parent != null)
			shape.parent.removeChild(shape);
	}

	static function draw():Void
	{
		if (shape == null)
			return;
		keepOnTop();
		final gfx = shape.graphics;
		gfx.clear();
		final eased = ease != null ? ease(progress) : progress;
		if (eased <= 0)
			return;
		final left = -FlxG.game.x;
		final top = -FlxG.game.y;
		final width = FlxG.stage.stageWidth;
		final height = FlxG.stage.stageHeight;
		final rgb = color.rgb;
		final alpha = color.alphaFloat;

		switch (type)
		{
			case FADE:
				gfx.beginFill(rgb, alpha * eased);
				gfx.drawRect(left, top, width, height);
				gfx.endFill();

			case WIPE(direction):
				gfx.beginFill(rgb, alpha);
				final from = covering ? direction : opposite(direction);
				switch (from)
				{
					case LEFT:
						gfx.drawRect(left, top, width * eased, height);
					case RIGHT:
						gfx.drawRect(left + width * (1 - eased), top, width * eased, height);
					case UP:
						gfx.drawRect(left, top, width, height * eased);
					case DOWN:
						gfx.drawRect(left, top + height * (1 - eased), width, height * eased);
				}
				gfx.endFill();

			case IRIS:
				final radius = Math.sqrt(width * width + height * height) / 2 * (1 - eased);
				gfx.beginFill(rgb, alpha);
				gfx.drawRect(left, top, width, height);
				if (radius > 0.5)
					gfx.drawCircle(left + width / 2, top + height / 2, radius);
				gfx.endFill();

			case BLINDS(count):
				final stripes = count < 1 ? 1 : count;
				final stripe = height / stripes;
				gfx.beginFill(rgb, alpha);
				for (i in 0...stripes)
					gfx.drawRect(left, top + i * stripe, width, stripe * eased + 0.5);
				gfx.endFill();

			case DIAMONDS(size):
				final cell = size < 8 ? 8 : size;
				final columns = Math.ceil(width / cell) + 1;
				final rows = Math.ceil(height / cell) + 1;
				gfx.beginFill(rgb, alpha);
				for (row in 0...rows)
				{
					for (column in 0...columns)
					{
						final delay = (column / columns) * 0.5;
						var local = (eased - delay) / 0.5;
						if (local <= 0)
							continue;
						if (local > 1)
							local = 1;
						final half = cell * local;
						final cx = left + column * cell;
						final cy = top + row * cell;
						gfx.moveTo(cx, cy - half);
						gfx.lineTo(cx + half, cy);
						gfx.lineTo(cx, cy + half);
						gfx.lineTo(cx - half, cy);
						gfx.lineTo(cx, cy - half);
					}
				}
				gfx.endFill();
		}
	}

	static function opposite(direction:FlxDirection):FlxDirection
	{
		return switch (direction)
		{
			case LEFT: RIGHT;
			case RIGHT: LEFT;
			case UP: DOWN;
			case DOWN: UP;
		}
	}
}

enum FlxScreenTransitionType
{
	/**
	 * The screen fades to the color.
	 */
	FADE;

	/**
	 * The color slides in from a side, and slides out the other way.
	 */
	WIPE(from:FlxDirection);

	/**
	 * A circle closes on the middle of the screen.
	 */
	IRIS;

	/**
	 * Horizontal stripes grow until they meet.
	 */
	BLINDS(count:Int);

	/**
	 * Diamonds grow from left to right.
	 */
	DIAMONDS(size:Float);
}
