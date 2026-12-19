package flixel.input;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.input.FlxPointers.FlxPointerState;
import flixel.math.FlxRect;

/**
 * An invisible area of the screen that reacts to fingers and the mouse, in game coordinates.
 * Several fingers can hold it at once. Add it to a state so it updates.
 * @since 6.2.1-fork
 */
class FlxTouchZone extends FlxBasic
{
	/**
	 * The area, in game coordinates. When `radius` is above 0 the zone is a circle around its center instead.
	 */
	public var rect(default, null):FlxRect;
	
	public var radius:Float = 0;
	
	/**
	 * Extra game pixels around the area that still count, to forgive fingers that land a bit outside.
	 */
	public var tolerance:Float = 0;
	
	/**
	 * Whether a finger that slides into the zone while pressed starts holding it.
	 */
	public var acceptSlideIn:Bool = true;
	
	/**
	 * Whether a finger that slides out of the zone stops holding it.
	 */
	public var releaseOnSlideOut:Bool = true;
	
	public var onPress:Null<FlxPointerState->Void> = null;
	public var onRelease:Null<FlxPointerState->Void> = null;
	
	/**
	 * Called every frame while held, with the seconds since it was first pressed.
	 */
	public var onHold:Null<Float->Void> = null;
	
	public var pressed(get, never):Bool;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;
	public var pointerCount(get, never):Int;
	public var holdTime(default, null):Float = 0;
	
	final holders:Array<Int> = [];
	
	public function new(x:Float = 0, y:Float = 0, width:Float = 0, height:Float = 0)
	{
		super();
		rect = FlxRect.get(x, y, width, height);
	}
	
	public function setArea(x:Float, y:Float, width:Float, height:Float):FlxTouchZone
	{
		rect.set(x, y, width, height);
		return this;
	}
	
	/**
	 * Whether a point in game coordinates is inside the zone.
	 */
	public function containsPoint(x:Float, y:Float):Bool
	{
		if (radius > 0)
		{
			final dx:Float = x - (rect.x + rect.width / 2);
			final dy:Float = y - (rect.y + rect.height / 2);
			final r:Float = radius + tolerance;
			return dx * dx + dy * dy <= r * r;
		}
		return x >= rect.left - tolerance && x <= rect.right + tolerance && y >= rect.top - tolerance && y <= rect.bottom + tolerance;
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		final wasPressed:Bool = pressed;
		justPressed = false;
		justReleased = false;
		final pointers = FlxPointers.list;
		
		var i:Int = holders.length - 1;
		while (i >= 0)
		{
			final id:Int = holders[i];
			var state:Null<FlxPointerState> = null;
			for (candidate in pointers)
				if (candidate.id == id)
					state = candidate;
			final lifted:Bool = state == null || !state.pressed;
			final slidOut:Bool = !lifted && releaseOnSlideOut && !containsPoint(state.x, state.y);
			if (lifted || slidOut)
			{
				holders.splice(i, 1);
				if (onRelease != null && state != null)
					onRelease(state);
			}
			i--;
		}
		
		for (state in pointers)
		{
			if (!state.pressed || holders.contains(state.id))
				continue;
			if (!state.justPressed && !acceptSlideIn)
				continue;
			if (!containsPoint(state.x, state.y))
				continue;
			holders.push(state.id);
			if (onPress != null)
				onPress(state);
		}
		
		if (pressed && !wasPressed)
		{
			justPressed = true;
			holdTime = 0;
		}
		else if (!pressed && wasPressed)
		{
			justReleased = true;
		}
		
		if (pressed)
		{
			holdTime += elapsed;
			if (onHold != null)
				onHold(holdTime);
		}
	}
	
	/**
	 * Lets go of every finger without calling `onRelease`.
	 */
	public function reset():Void
	{
		holders.resize(0);
		holdTime = 0;
		justPressed = justReleased = false;
	}
	
	override public function destroy():Void
	{
		rect = flixel.util.FlxDestroyUtil.put(rect);
		onPress = null;
		onRelease = null;
		onHold = null;
		holders.resize(0);
		super.destroy();
	}
	
	inline function get_pressed():Bool
		return holders.length > 0;
		
	inline function get_pointerCount():Int
		return holders.length;
}
