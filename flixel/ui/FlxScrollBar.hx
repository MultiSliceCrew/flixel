package flixel.ui;

import flixel.FlxG;
import flixel.group.FlxSpriteGroup;
import flixel.input.FlxDragScroll;
import flixel.input.FlxPointers.FlxPointerState;
import flixel.input.FlxPointers;
import flixel.math.FlxMath;
import flixel.util.FlxColor;

/**
 * A thin bar that shows where a `FlxDragScroll` is and moves it when dragged.
 * It fades out when nothing moves and disappears when everything fits.
 */
class FlxScrollBar extends FlxSpriteGroup
{
	public var scroller:FlxDragScroll;
	public final track:FlxPanel;
	public final thumb:FlxPanel;

	/**
	 * Space around the bar that also responds, so it can be thin and still easy to grab.
	 */
	public var padding:Float = 8;

	public var minThumb:Float = 36;

	/**
	 * Seconds without moving before it fades. 0 keeps it always visible.
	 */
	public var fadeDelay:Float = 1.2;

	public var idleAlpha:Float = 0.25;

	public var dragging(default, null):Bool = false;

	final trackLength:Float;
	final viewSize:Float;
	final vertical:Bool;
	var still:Float = 0;
	var lastPosition:Float = 0;
	var pointer:Null<FlxPointerState> = null;
	var grabbed:Float = 0;

	/**
	 * @param viewSize How much of the content is visible at once.
	 */
	public function new(x:Float, y:Float, length:Float, viewSize:Float, scroller:FlxDragScroll, thickness:Float = 6, vertical:Bool = true,
			color:FlxColor = FlxColor.WHITE)
	{
		super(x, y);
		this.scroller = scroller;
		this.trackLength = length;
		this.viewSize = viewSize;
		this.vertical = vertical;
		track = new FlxPanel(0, 0, vertical ? thickness : length, vertical ? length : thickness, thickness / 2, 0x33FFFFFF);
		thumb = new FlxPanel(0, 0, track.width, track.height, thickness / 2, color);
		add(track);
		add(thumb);
		scrollFactor.set();
		directAlpha = true;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		final range:Float = vertical ? scroller.maxY - scroller.minY : scroller.maxX - scroller.minX;
		final position:Float = vertical ? scroller.scrollY - scroller.minY : scroller.scrollX - scroller.minX;
		visible = range > 1;
		if (!visible)
		{
			pointer = null;
			dragging = false;
			return;
		}
		final size:Float = FlxMath.bound(trackLength * viewSize / (viewSize + range), Math.min(minThumb, trackLength), trackLength);
		final free:Float = trackLength - size;
		final place:Float = free * FlxMath.bound(position / range, 0, 1);
		if (vertical)
		{
			thumb.resize(track.width, size);
			thumb.setPosition(track.x, track.y + place);
		}
		else
		{
			thumb.resize(size, track.height);
			thumb.setPosition(track.x + place, track.y);
		}
		handlePointer(range, free, size);

		still = position != lastPosition || dragging ? 0 : still + elapsed;
		lastPosition = position;
		final target:Float = fadeDelay <= 0 || still < fadeDelay ? 1 : idleAlpha;
		alpha = FlxMath.lerp(alpha, target, Math.min(1, elapsed * 8));
	}

	function handlePointer(range:Float, free:Float, size:Float):Void
	{
		if (pointer == null)
		{
			for (state in FlxPointers.list)
			{
				if (!state.justPressed || state.x < track.x - padding || state.x > track.x + track.width + padding || state.y < track.y - padding
					|| state.y > track.y + track.height + padding)
					continue;
				pointer = state;
				dragging = true;
				final at:Float = vertical ? state.y - thumb.y : state.x - thumb.x;
				grabbed = at >= 0 && at <= size ? at : size / 2;
				break;
			}
		}
		if (pointer == null)
			return;
		if (!pointer.pressed)
		{
			pointer = null;
			dragging = false;
			return;
		}
		final along:Float = (vertical ? pointer.y - track.y : pointer.x - track.x) - grabbed;
		final value:Float = free <= 0 ? 0 : FlxMath.bound(along / free, 0, 1) * range;
		if (vertical)
			scroller.scrollTo(scroller.scrollX, scroller.minY + value, 0);
		else
			scroller.scrollTo(scroller.minX + value, scroller.scrollY, 0);
	}
}
