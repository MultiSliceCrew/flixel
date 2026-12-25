package flixel.input;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.input.FlxPointers.FlxPointerState;
import flixel.math.FlxRect;
import flixel.util.FlxAxes;
import flixel.util.FlxSignal.FlxTypedSignal;

/**
 * Touch and mouse scrolling for lists and menus, the way phones scroll: drag to move, let go to
 * glide with momentum, and stretch past the ends before springing back. Add it to a state, set
 * `min` and `max`, and read `scrollX` / `scrollY`, or give it a `camera` to move.
 *
 * Taps and drags are told apart, so list items can check `isTap` before reacting to a release.
 * @since 6.2.1-fork
 */
class FlxDragScroll extends FlxBasic
{
	/**
	 * Which way it scrolls: `Y` (default), `X` or `XY`.
	 */
	public var axes:FlxAxes;

	/**
	 * Area that starts a drag, in game coordinates. `null` means anywhere.
	 */
	public var area:Null<FlxRect>;

	/**
	 * Camera whose scroll is set to the scroll value every frame, or `null`.
	 */
	public var target:Null<FlxCamera>;

	public var scrollX(default, null):Float = 0;
	public var scrollY(default, null):Float = 0;

	public var minX:Float = 0;
	public var maxX:Float = 0;
	public var minY:Float = 0;
	public var maxY:Float = 0;

	public var velocityX(default, null):Float = 0;
	public var velocityY(default, null):Float = 0;

	/**
	 * How fast gliding slows down, as the fraction of speed kept after one second.
	 */
	public var friction:Float = 0.05;

	/**
	 * How far past the ends a drag can stretch, in pixels. `0` stops hard at the ends.
	 */
	public var overscroll:Float = 120;

	/**
	 * How quickly a stretch springs back, higher is faster.
	 */
	public var springBack:Float = 12;

	/**
	 * Pixels a finger must move before a press counts as a drag instead of a tap.
	 */
	public var dragThreshold:Float = 12;

	/**
	 * Pixels scrolled for one notch of the mouse wheel. `0` turns the wheel off.
	 */
	public var wheelStep:Float = 80;

	/**
	 * Snap to multiples of this when gliding stops (like pages or list rows). `0` turns it off.
	 */
	public var snap:Float = 0;

	/**
	 * Whether a finger or the mouse is dragging right now.
	 */
	public var isDragging(default, null):Bool = false;

	/**
	 * True on the frame a press ends without having become a drag.
	 */
	public var isTap(default, null):Bool = false;

	/**
	 * Whether it is still moving on its own.
	 */
	public var isMoving(get, never):Bool;

	/**
	 * Decides if a press inside the area may drag, to leave places like a scroll bar out.
	 */
	public var canDrag:Null<FlxPointerState->Bool> = null;

	/**
	 * Called with `scrollX` and `scrollY` whenever they change.
	 */
	public final onScroll:FlxTypedSignal<Float->Float->Void> = new FlxTypedSignal<Float->Float->Void>();

	var pointer:Null<FlxPointerState> = null;
	var lastX:Float = 0;
	var lastY:Float = 0;
	var dragged:Bool = false;
	var tweenFromX:Float = 0;
	var tweenFromY:Float = 0;
	var tweenToX:Float = 0;
	var tweenToY:Float = 0;
	var tweenTime:Float = -1;
	var tweenDuration:Float = 0;

	public function new(axes:FlxAxes = Y, ?area:FlxRect, ?target:FlxCamera)
	{
		super();
		this.axes = axes;
		this.area = area;
		this.target = target;
	}

	/**
	 * Sets the range for the axis being scrolled from the size of the content and of the view.
	 */
	public function setContentSize(contentWidth:Float, contentHeight:Float, viewWidth:Float, viewHeight:Float):FlxDragScroll
	{
		minX = 0;
		minY = 0;
		maxX = Math.max(0, contentWidth - viewWidth);
		maxY = Math.max(0, contentHeight - viewHeight);
		clampNow();
		return this;
	}

	/**
	 * Scrolls to a position, gliding over `duration` seconds or jumping when it is `0`.
	 */
	public function scrollTo(x:Float, y:Float, duration:Float = 0.3):Void
	{
		velocityX = velocityY = 0;
		final toX:Float = clampValue(x, minX, maxX);
		final toY:Float = clampValue(y, minY, maxY);
		if (duration <= 0)
		{
			tweenTime = -1;
			setScroll(toX, toY);
			return;
		}
		tweenFromX = scrollX;
		tweenFromY = scrollY;
		tweenToX = toX;
		tweenToY = toY;
		tweenDuration = duration;
		tweenTime = 0;
	}

	/**
	 * Scrolls just enough so the span from `start` to `end` along the scroll axis is in view.
	 */
	public function reveal(start:Float, end:Float, viewSize:Float, duration:Float = 0.2):Void
	{
		final horizontal:Bool = axes == X;
		final current:Float = horizontal ? scrollX : scrollY;
		var wanted:Float = current;
		if (start < current)
			wanted = start;
		else if (end > current + viewSize)
			wanted = end - viewSize;
		if (wanted != current)
		{
			if (horizontal)
				scrollTo(wanted, scrollY, duration);
			else
				scrollTo(scrollX, wanted, duration);
		}
	}

	/**
	 * Stops any drag, glide or spring.
	 */
	public function stop():Void
	{
		velocityX = velocityY = 0;
		tweenTime = -1;
		pointer = null;
		isDragging = false;
		clampNow();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		isTap = false;
		if (elapsed <= 0)
			return;

		if (pointer == null)
		{
			for (state in FlxPointers.list)
				if (state.justPressed && (area == null || area.containsXY(state.x, state.y)) && (canDrag == null || canDrag(state)))
				{
					pointer = state;
					lastX = state.x;
					lastY = state.y;
					dragged = false;
					tweenTime = -1;
					velocityX = velocityY = 0;
					break;
				}
		}

		if (pointer != null)
		{
			final state:FlxPointerState = pointer;
			if (!state.pressed)
			{
				if (!dragged)
					isTap = true;
				pointer = null;
				isDragging = false;
				if (snap > 0)
					startSnap();
			}
			else
			{
				final dx:Float = state.x - lastX;
				final dy:Float = state.y - lastY;
				if (!dragged && Math.sqrt(Math.pow(state.x - state.startX, 2) + Math.pow(state.y - state.startY, 2)) >= dragThreshold)
				{
					dragged = true;
					isDragging = true;
				}
				if (dragged)
				{
					final moveX:Float = axes.x ? -dx * resistance(scrollX, minX, maxX) : 0;
					final moveY:Float = axes.y ? -dy * resistance(scrollY, minY, maxY) : 0;
					setScroll(scrollX + moveX, scrollY + moveY, true);
					final blend:Float = Math.min(1, elapsed * 20);
					velocityX += ((axes.x ? -dx / elapsed : 0) - velocityX) * blend;
					velocityY += ((axes.y ? -dy / elapsed : 0) - velocityY) * blend;
				}
				lastX = state.x;
				lastY = state.y;
				applyTarget();
				return;
			}
		}

		#if FLX_MOUSE
		if (wheelStep > 0 && FlxG.mouse.wheel != 0 && (area == null || area.containsXY(FlxG.mouse.viewX, FlxG.mouse.viewY)))
		{
			final step:Float = -FlxG.mouse.wheel * wheelStep;
			final base:Float = tweenTime >= 0 ? (axes == X ? tweenToX : tweenToY) : (axes == X ? scrollX : scrollY);
			if (axes == X)
				scrollTo(base + step, scrollY, 0.15);
			else
				scrollTo(scrollX, base + step, 0.15);
		}
		#end

		if (tweenTime >= 0)
		{
			tweenTime += elapsed;
			final t:Float = Math.min(1, tweenTime / tweenDuration);
			final eased:Float = 1 - Math.pow(1 - t, 3);
			setScroll(tweenFromX + (tweenToX - tweenFromX) * eased, tweenFromY + (tweenToY - tweenFromY) * eased);
			if (t >= 1)
				tweenTime = -1;
			applyTarget();
			return;
		}

		final keep:Float = Math.pow(clampValue(friction, 0.0001, 1), elapsed);
		var nextX:Float = scrollX + velocityX * elapsed;
		var nextY:Float = scrollY + velocityY * elapsed;
		velocityX *= keep;
		velocityY *= keep;
		nextX = spring(nextX, minX, maxX, elapsed, true);
		nextY = spring(nextY, minY, maxY, elapsed, false);
		if (Math.abs(velocityX) < 5)
			velocityX = 0;
		if (Math.abs(velocityY) < 5)
			velocityY = 0;
		final wasMoving:Bool = scrollX != nextX || scrollY != nextY;
		setScroll(nextX, nextY, true);
		if (snap > 0 && wasMoving && !isMoving)
			startSnap();
		applyTarget();
	}

	function startSnap():Void
	{
		if (Math.abs(velocityX) > 200 || Math.abs(velocityY) > 200)
			return;
		final x:Float = axes.x ? Math.round(scrollX / snap) * snap : scrollX;
		final y:Float = axes.y ? Math.round(scrollY / snap) * snap : scrollY;
		if (x != scrollX || y != scrollY)
			scrollTo(x, y, 0.2);
	}

	function spring(value:Float, min:Float, max:Float, elapsed:Float, horizontal:Bool):Float
	{
		final edge:Float = value < min ? min : (value > max ? max : value);
		if (edge == value)
			return value;
		if (overscroll <= 0)
		{
			if (horizontal)
				velocityX = 0;
			else
				velocityY = 0;
			return edge;
		}
		if (horizontal)
			velocityX *= 0.5;
		else
			velocityY *= 0.5;
		final pulled:Float = edge + (value - edge) * Math.exp(-springBack * elapsed);
		return Math.abs(pulled - edge) < 0.5 ? edge : pulled;
	}

	function resistance(value:Float, min:Float, max:Float):Float
	{
		if (value >= min && value <= max)
			return 1;
		if (overscroll <= 0)
			return 0;
		final past:Float = value < min ? min - value : value - max;
		return Math.max(0, 1 - past / overscroll);
	}

	function setScroll(x:Float, y:Float, allowStretch:Bool = false):Void
	{
		if (!allowStretch || overscroll <= 0)
		{
			x = clampValue(x, minX, maxX);
			y = clampValue(y, minY, maxY);
		}
		else
		{
			x = clampValue(x, minX - overscroll, maxX + overscroll);
			y = clampValue(y, minY - overscroll, maxY + overscroll);
		}
		if (!axes.x)
			x = scrollX;
		if (!axes.y)
			y = scrollY;
		if (x == scrollX && y == scrollY)
			return;
		scrollX = x;
		scrollY = y;
		onScroll.dispatch(scrollX, scrollY);
	}

	function clampNow():Void
	{
		setScroll(scrollX, scrollY);
		applyTarget();
	}

	function applyTarget():Void
	{
		if (target == null)
			return;
		if (axes.x)
			target.scroll.x = scrollX;
		if (axes.y)
			target.scroll.y = scrollY;
	}

	static inline function clampValue(value:Float, min:Float, max:Float):Float
	{
		return value < min ? min : (value > max ? max : value);
	}

	function get_isMoving():Bool
	{
		return isDragging || tweenTime >= 0 || velocityX != 0 || velocityY != 0 || scrollX < minX || scrollX > maxX || scrollY < minY
			|| scrollY > maxY;
	}

	override public function destroy():Void
	{
		onScroll.removeAll();
		pointer = null;
		target = null;
		area = null;
		super.destroy();
	}
}
