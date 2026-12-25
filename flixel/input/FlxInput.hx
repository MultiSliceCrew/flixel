package flixel.input;

class FlxInput<T> implements IFlxInput
{
	public var ID:T;
	
	public var justReleased(get, never):Bool;
	public var released(get, never):Bool;
	public var pressed(get, never):Bool;
	public var justPressed(get, never):Bool;
	
	public var current:FlxInputState = RELEASED;
	public var last:FlxInputState = RELEASED;
	
	/**
	 * When a press and its release both arrive before the game updates, keep the input pressed for one frame
	 * and release it on the next one, so quick taps and key presses are never lost.
	 */
	public static var keepQuickPresses:Bool = true;
	
	/**
	 * Whether `keepQuickPresses` works on this input. Turn it off for inputs that are read when each event arrives
	 * instead of once per frame, because the release has to be seen right away and nothing may be calling `update`.
	 */
	public var holdsQuickPresses:Bool = true;
	
	/**
	 * Whether a release is waiting for the next update because the press has not been seen yet.
	 */
	public var releasePending(default, null):Bool = false;
	
	public function new(ID:T)
	{
		this.ID = ID;
	}
	
	public function press():Void
	{
		releasePending = false;
		last = current;
		current = pressed ? PRESSED : JUST_PRESSED;
	}
	
	public function release():Void
	{
		if (keepQuickPresses && holdsQuickPresses && current == JUST_PRESSED && last != JUST_PRESSED)
		{
			releasePending = true;
			return;
		}
		releasePending = false;
		last = current;
		current = pressed ? JUST_RELEASED : RELEASED;
	}
	
	public function update():Void
	{
		if (last == JUST_RELEASED && current == JUST_RELEASED)
		{
			current = RELEASED;
		}
		else if (last == JUST_PRESSED && current == JUST_PRESSED)
		{
			current = PRESSED;
		}
		
		if (releasePending && current == PRESSED)
		{
			releasePending = false;
			current = JUST_RELEASED;
		}
		
		last = current;
	}
	
	public function reset():Void
	{
		releasePending = false;
		current = RELEASED;
		last = RELEASED;
	}
	
	public function hasState(state:FlxInputState):Bool
	{
		return switch (state)
		{
			case JUST_RELEASED: justReleased;
			case RELEASED: released;
			case PRESSED: pressed;
			case JUST_PRESSED: justPressed;
		}
	}
	
	inline function get_justReleased():Bool
	{
		return current == JUST_RELEASED;
	}
	
	inline function get_released():Bool
	{
		return current == RELEASED || justReleased;
	}
	
	inline function get_pressed():Bool
	{
		return current == PRESSED || justPressed;
	}
	
	inline function get_justPressed():Bool
	{
		return current == JUST_PRESSED;
	}
}

enum abstract FlxInputState(Int) from Int
{
	var JUST_RELEASED = -1;
	var RELEASED = 0;
	var PRESSED = 1;
	var JUST_PRESSED = 2;
}
