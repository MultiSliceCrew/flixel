package flixel.input;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;

/**
 * One finger or the mouse, as seen by `FlxPointers`.
 * @since 6.2.1-fork
 */
class FlxPointerState
{
	public static inline var MOUSE_ID:Int = -1;

	public var id(default, null):Int;
	public var isMouse(get, never):Bool;
	public var pointer(default, null):FlxPointer;

	/**
	 * Position in game coordinates.
	 */
	public var x(default, null):Float = 0;
	public var y(default, null):Float = 0;

	/**
	 * Where the press started, in game coordinates.
	 */
	public var startX(default, null):Float = 0;
	public var startY(default, null):Float = 0;

	/**
	 * Speed in game pixels per second, smoothed over a few frames.
	 */
	public var velocityX(default, null):Float = 0;
	public var velocityY(default, null):Float = 0;

	public var pressed(default, null):Bool = false;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;

	/**
	 * Seconds since the press started.
	 */
	public var holdTime(default, null):Float = 0;

	/**
	 * Farthest distance from the start of the press, in game pixels, useful to tell taps from drags.
	 */
	public var maxDistance(default, null):Float = 0;

	var lastFrame:Int = -1;

	@:allow(flixel.input.FlxPointers)
	function new(id:Int)
	{
		this.id = id;
	}

	/**
	 * The position in the world of a camera.
	 */
	public function getWorldPosition(?camera:FlxCamera, ?result:FlxPoint):FlxPoint
	{
		return pointer.getWorldPosition(camera, result);
	}

	public function overlaps(objectOrGroup:FlxBasic, ?camera:FlxCamera):Bool
	{
		return pointer.overlaps(objectOrGroup, camera);
	}

	inline function get_isMouse():Bool
		return id == MOUSE_ID;

	@:allow(flixel.input.FlxPointers)
	function lose():Void
	{
		pressed = false;
		justPressed = false;
		justReleased = false;
		velocityX = velocityY = 0;
	}

	@:allow(flixel.input.FlxPointers)
	function sample(pointer:FlxPointer, isPressed:Bool, isJustPressed:Bool, isJustReleased:Bool, elapsed:Float, frame:Int):Void
	{
		this.pointer = pointer;
		final position:FlxPoint = pointer.getGamePosition(FlxPoint.get());
		final newX:Float = position.x;
		final newY:Float = position.y;
		position.put();
		if (isJustPressed || (!pressed && isPressed))
		{
			startX = newX;
			startY = newY;
			holdTime = 0;
			maxDistance = 0;
			velocityX = velocityY = 0;
		}
		else if (elapsed > 0 && lastFrame >= 0)
		{
			final blend:Float = Math.min(1, elapsed * 20);
			velocityX += ((newX - x) / elapsed - velocityX) * blend;
			velocityY += ((newY - y) / elapsed - velocityY) * blend;
		}
		if (isPressed)
		{
			holdTime += elapsed;
			final dx:Float = newX - startX;
			final dy:Float = newY - startY;
			maxDistance = Math.max(maxDistance, Math.sqrt(dx * dx + dy * dy));
		}
		x = newX;
		y = newY;
		pressed = isPressed;
		justPressed = isJustPressed;
		justReleased = isJustReleased;
		lastFrame = frame;
	}
}

/**
 * The mouse and every finger behind one list, so menus and buttons can be written once for both.
 * It refreshes itself every frame after the input update.
 * @since 6.2.1-fork
 */
class FlxPointers
{
	/**
	 * Whether the mouse counts as a pointer. Turn it off on touch screens that also emulate a mouse.
	 */
	public static var includeMouse:Bool = #if mobile false #else true #end;

	/**
	 * Pointers that are pressed or were released this frame.
	 */
	public static var list(get, never):Array<FlxPointerState>;

	/**
	 * The pointer that has been pressed the longest, or `null`.
	 */
	public static var primary(get, never):Null<FlxPointerState>;

	public static var count(get, never):Int;
	public static var anyPressed(get, never):Bool;
	public static var anyJustPressed(get, never):Bool;
	public static var anyJustReleased(get, never):Bool;

	static final states:Map<Int, FlxPointerState> = [];
	static final active:Array<FlxPointerState> = [];
	static var frame:Int = 0;
	static var sampledFrame:Int = -1;
	static var listening:Bool = false;

	/**
	 * The state for a pointer id, `FlxPointerState.MOUSE_ID` for the mouse, if it is active this frame.
	 */
	public static function get(id:Int):Null<FlxPointerState>
	{
		refresh();
		for (state in active)
			if (state.id == id)
				return state;
		return null;
	}

	/**
	 * Whether any pointer is pressed on the object or group.
	 */
	public static function pressedOn(objectOrGroup:FlxBasic, ?camera:FlxCamera):Bool
	{
		return find(objectOrGroup, camera, 0) != null;
	}

	/**
	 * Whether any pointer was pressed down on the object or group this frame.
	 */
	public static function justPressedOn(objectOrGroup:FlxBasic, ?camera:FlxCamera):Bool
	{
		return find(objectOrGroup, camera, 1) != null;
	}

	/**
	 * Whether any pointer was lifted over the object or group this frame.
	 */
	public static function justReleasedOn(objectOrGroup:FlxBasic, ?camera:FlxCamera):Bool
	{
		return find(objectOrGroup, camera, 2) != null;
	}

	/**
	 * Whether any pointer tapped the object this frame: it was lifted over it without moving far or holding long.
	 */
	public static function tappedOn(objectOrGroup:FlxBasic, ?camera:FlxCamera, maxDistance:Float = 24, maxTime:Float = 0.35):Bool
	{
		refresh();
		for (state in active)
			if (state.justReleased && state.maxDistance <= maxDistance && state.holdTime <= maxTime && state.overlaps(objectOrGroup, camera))
				return true;
		return false;
	}

	/**
	 * The first pointer pressed on the object or group, or `null`.
	 */
	public static function pointerOn(objectOrGroup:FlxBasic, ?camera:FlxCamera):Null<FlxPointerState>
	{
		return find(objectOrGroup, camera, 0);
	}

	static function find(objectOrGroup:FlxBasic, camera:Null<FlxCamera>, mode:Int):Null<FlxPointerState>
	{
		refresh();
		for (state in active)
		{
			final matches:Bool = switch (mode)
			{
				case 0: state.pressed;
				case 1: state.justPressed;
				default: state.justReleased;
			}
			if (matches && state.overlaps(objectOrGroup, camera))
				return state;
		}
		return null;
	}

	static function refresh():Void
	{
		listen();
		if (sampledFrame == frame)
			return;
		sampledFrame = frame;
		final elapsed:Float = FlxG.elapsed;
		active.resize(0);

		#if FLX_MOUSE
		if (includeMouse && FlxG.mouse != null && FlxG.mouse.enabled)
		{
			final mouse = FlxG.mouse;
			if (mouse.pressed || mouse.justReleased)
				active.push(sampleState(FlxPointerState.MOUSE_ID, mouse, mouse.pressed, mouse.justPressed, mouse.justReleased, elapsed));
			else
				forget(FlxPointerState.MOUSE_ID);
		}
		else
			forget(FlxPointerState.MOUSE_ID);
		#end

		#if FLX_TOUCH
		if (FlxG.touches != null)
		{
			final seen:Array<Int> = [];
			for (touch in FlxG.touches.list)
			{
				if (touch == null)
					continue;
				final id:Int = touch.touchPointID;
				seen.push(id);
				active.push(sampleState(id, touch, touch.pressed, touch.justPressed, touch.justReleased, elapsed));
			}
			for (id in [for (key in states.keys()) key])
				if (id != FlxPointerState.MOUSE_ID && !seen.contains(id))
					forget(id);
		}
		#end

		active.sort(function(a, b) return a.holdTime > b.holdTime ? -1 : (a.holdTime < b.holdTime ? 1 : 0));
	}

	static function forget(id:Int):Void
	{
		final state = states.get(id);
		if (state == null)
			return;
		state.lose();
		states.remove(id);
	}

	static function sampleState(id:Int, pointer:FlxPointer, pressed:Bool, justPressed:Bool, justReleased:Bool, elapsed:Float):FlxPointerState
	{
		var state = states.get(id);
		if (state == null)
		{
			state = new FlxPointerState(id);
			states.set(id, state);
		}
		state.sample(pointer, pressed, justPressed, justReleased, elapsed, frame);
		return state;
	}

	static function listen():Void
	{
		if (listening)
			return;
		listening = true;
		FlxG.signals.preUpdate.add(function()
		{
			frame++;
			refresh();
		});
	}

	static function get_list():Array<FlxPointerState>
	{
		refresh();
		return active.copy();
	}

	static function get_primary():Null<FlxPointerState>
	{
		refresh();
		for (state in active)
			if (state.pressed)
				return state;
		return null;
	}

	static function get_count():Int
	{
		refresh();
		var total:Int = 0;
		for (state in active)
			if (state.pressed)
				total++;
		return total;
	}

	static function get_anyPressed():Bool
		return count > 0;

	static function get_anyJustPressed():Bool
	{
		refresh();
		for (state in active)
			if (state.justPressed)
				return true;
		return false;
	}

	static function get_anyJustReleased():Bool
	{
		refresh();
		for (state in active)
			if (state.justReleased)
				return true;
		return false;
	}
}
