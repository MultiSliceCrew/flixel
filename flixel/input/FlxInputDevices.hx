package flixel.input;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.util.FlxSignal.FlxTypedSignal;

enum FlxInputDeviceType
{
	NONE;
	KEYBOARD;
	MOUSE;
	TOUCH;
	GAMEPAD;
}

/**
 * Tracks which kind of device the player used last, so the game can show the right button prompts
 * or hide on-screen controls when a keyboard or a controller is in use.
 *
 * ```haxe
 * FlxInputDevices.init();
 * FlxInputDevices.onChange.add(device -> touchControls.visible = device == TOUCH);
 * ```
 */
class FlxInputDevices
{
	/**
	 * The device that was used last.
	 */
	public static var last(default, null):FlxInputDeviceType = NONE;

	/**
	 * The controller that was used last, or `null`.
	 */
	public static var lastGamepad(default, null):Null<FlxGamepad> = null;

	/**
	 * Sent when the player switches to another kind of device.
	 */
	public static final onChange:FlxTypedSignal<FlxInputDeviceType->Void> = new FlxTypedSignal<FlxInputDeviceType->Void>();

	/**
	 * How far the mouse must move, in pixels, to count as mouse input.
	 */
	public static var mouseMoveThreshold:Float = 6;

	/**
	 * How far an analog stick must move to count as controller input.
	 */
	public static var stickThreshold:Float = 0.5;

	/**
	 * Whether mouse input counts as touch input, which is what mobile browsers and some devices send for touches.
	 */
	public static var mouseIsTouch:Bool = #if mobile true #else false #end;

	public static var initialized(default, null):Bool = false;

	public static var usingGamepad(get, never):Bool;
	public static var usingKeyboard(get, never):Bool;
	public static var usingPointer(get, never):Bool;
	public static var usingTouch(get, never):Bool;

	static var mouseX:Float = 0;
	static var mouseY:Float = 0;
	static var mouseKnown:Bool = false;

	/**
	 * Starts tracking. Safe to call more than once.
	 */
	public static function init():Void
	{
		if (initialized)
			return;
		initialized = true;
		FlxG.signals.preUpdate.add(update);
		#if !flash
		if (FlxG.stage != null)
		{
			FlxG.stage.addEventListener(openfl.events.KeyboardEvent.KEY_DOWN, onKey);
			FlxG.stage.addEventListener(openfl.events.TouchEvent.TOUCH_BEGIN, onTouch);
			FlxG.stage.addEventListener(openfl.events.MouseEvent.MOUSE_DOWN, onMouseDown);
		}
		#end
	}

	public static function destroy():Void
	{
		if (!initialized)
			return;
		initialized = false;
		FlxG.signals.preUpdate.remove(update);
		#if !flash
		if (FlxG.stage != null)
		{
			FlxG.stage.removeEventListener(openfl.events.KeyboardEvent.KEY_DOWN, onKey);
			FlxG.stage.removeEventListener(openfl.events.TouchEvent.TOUCH_BEGIN, onTouch);
			FlxG.stage.removeEventListener(openfl.events.MouseEvent.MOUSE_DOWN, onMouseDown);
		}
		#end
	}

	/**
	 * Marks a device as used, for input that does not come through Flixel.
	 */
	public static function use(device:FlxInputDeviceType, ?gamepad:FlxGamepad):Void
	{
		if (gamepad != null)
			lastGamepad = gamepad;
		if (device == last)
			return;
		last = device;
		onChange.dispatch(device);
	}

	static function update():Void
	{
		#if FLX_GAMEPAD
		for (gamepad in @:privateAccess FlxG.gamepads._gamepads)
		{
			if (gamepad == null)
				continue;
			if (gamepad.anyButton(JUST_PRESSED) || stickMoved(gamepad))
			{
				use(GAMEPAD, gamepad);
				break;
			}
		}
		if (lastGamepad != null && !lastGamepad.connected)
			lastGamepad = null;
		#end

		#if FLX_MOUSE
		final x:Float = FlxG.mouse.viewX;
		final y:Float = FlxG.mouse.viewY;
		if (mouseKnown && (Math.abs(x - mouseX) > mouseMoveThreshold || Math.abs(y - mouseY) > mouseMoveThreshold))
		{
			mouseX = x;
			mouseY = y;
			use(mouseIsTouch ? TOUCH : MOUSE);
		}
		else if (!mouseKnown)
		{
			mouseX = x;
			mouseY = y;
			mouseKnown = true;
		}
		if (FlxG.mouse.wheel != 0)
			use(mouseIsTouch ? TOUCH : MOUSE);
		#end
	}

	#if FLX_GAMEPAD
	static final STICKS:Array<FlxGamepadInputID> = [FlxGamepadInputID.LEFT_ANALOG_STICK, FlxGamepadInputID.RIGHT_ANALOG_STICK];

	static function stickMoved(gamepad:FlxGamepad):Bool
	{
		for (stick in STICKS)
		{
			if (Math.abs(gamepad.getXAxis(stick)) >= stickThreshold || Math.abs(gamepad.getYAxis(stick)) >= stickThreshold)
				return true;
		}
		return false;
	}
	#end

	#if !flash
	static function onKey(_:openfl.events.KeyboardEvent):Void
		use(KEYBOARD);

	static function onTouch(_:openfl.events.TouchEvent):Void
		use(TOUCH);

	static function onMouseDown(_:openfl.events.MouseEvent):Void
		use(mouseIsTouch ? TOUCH : MOUSE);
	#end

	static function get_usingGamepad():Bool
		return last == GAMEPAD;

	static function get_usingKeyboard():Bool
		return last == KEYBOARD;

	static function get_usingPointer():Bool
		return last == MOUSE || last == TOUCH;

	static function get_usingTouch():Bool
		return last == TOUCH;
}
