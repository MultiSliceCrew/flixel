package flixel.system;

import flixel.FlxG;
import flixel.util.FlxSignal.FlxTypedSignal;

enum abstract FlxOrientationMode(String) to String
{
	var ANY = "any";
	var LANDSCAPE = "landscape";
	var PORTRAIT = "portrait";
}

/**
 * The orientation of the screen, reached through `FlxG.orientation`: which way it is now, which way
 * the game wants it, a signal when it turns, and layouts that switch with it.
 * Flixel cannot turn the device by itself, so `lockHandler` is where the game asks the platform,
 * for example with `setRequestedOrientation` on Android.
 * @since 6.2.1-fork
 */
class FlxOrientation
{
	/**
	 * Called by `lock()` with the wanted orientation, to ask the platform to turn the screen.
	 */
	public var lockHandler:Null<FlxOrientationMode->Void> = null;

	/**
	 * The orientation the game wants. `ANY` when it accepts both.
	 */
	public var locked(default, null):FlxOrientationMode = ANY;

	/**
	 * The orientation the screen has now.
	 */
	public var current(get, never):FlxOrientationMode;

	public var isLandscape(get, never):Bool;
	public var isPortrait(get, never):Bool;

	/**
	 * Whether the screen is the way the game wants it.
	 */
	public var matches(get, never):Bool;

	/**
	 * Dispatched with the new orientation when the screen turns.
	 */
	public var changed(default, null):FlxTypedSignal<FlxOrientationMode->Void> = new FlxTypedSignal<FlxOrientationMode->Void>();

	/**
	 * Show a "rotate your device" screen while the orientation stays wrong for `promptDelay` seconds.
	 */
	public var showPrompt(default, set):Bool = false;

	public var promptDelay:Float = 1;
	public var promptText:String = "Rotate your device";

	var last:FlxOrientationMode = ANY;
	var layouts:Array<FlxOrientationLayout> = [];
	var prompt:Null<flixel.ui.FlxRotatePrompt> = null;
	var initialized:Bool = false;

	@:allow(flixel.FlxG)
	function new() {}

	@:allow(flixel.FlxG)
	function init():Void
	{
		if (initialized)
			return;
		initialized = true;
		last = current;
		FlxG.signals.gameResized.add(function(_, _) check());
	}

	/**
	 * Says which orientation the game wants and asks `lockHandler` to turn the screen.
	 */
	public function lock(mode:FlxOrientationMode):Void
	{
		locked = mode;
		if (lockHandler != null)
			lockHandler(mode);
		updatePrompt();
	}

	/**
	 * Runs `landscape` or `portrait` now and again every time the screen turns, to move things around.
	 * Call `remove()` on the result to stop.
	 */
	public function layout(landscape:Void->Void, portrait:Void->Void):FlxOrientationLayout
	{
		final entry = new FlxOrientationLayout(this, landscape, portrait);
		layouts.push(entry);
		entry.apply(current);
		return entry;
	}

	/**
	 * Checks the orientation again. It is called by itself when the game is resized.
	 */
	public function check():Void
	{
		final now:FlxOrientationMode = current;
		if (now != last)
		{
			last = now;
			for (entry in layouts.copy())
				entry.apply(now);
			changed.dispatch(now);
		}
		updatePrompt();
	}

	@:allow(flixel.system.FlxOrientationLayout)
	function removeLayout(entry:FlxOrientationLayout):Void
	{
		layouts.remove(entry);
	}

	function updatePrompt():Void
	{
		if (!showPrompt)
			return;
		if (prompt == null)
		{
			prompt = new flixel.ui.FlxRotatePrompt(this);
			FlxG.plugins.addPlugin(prompt);
		}
	}

	function set_showPrompt(value:Bool):Bool
	{
		showPrompt = value;
		if (value)
			updatePrompt();
		else if (prompt != null)
		{
			FlxG.plugins.remove(prompt);
			prompt.destroy();
			prompt = null;
		}
		return value;
	}

	function get_current():FlxOrientationMode
	{
		final width:Int = FlxG.stage != null ? FlxG.stage.stageWidth : FlxG.width;
		final height:Int = FlxG.stage != null ? FlxG.stage.stageHeight : FlxG.height;
		return height > width ? PORTRAIT : LANDSCAPE;
	}

	inline function get_isLandscape():Bool
		return current == LANDSCAPE;

	inline function get_isPortrait():Bool
		return current == PORTRAIT;

	function get_matches():Bool
		return locked == ANY || locked == current;
}

class FlxOrientationLayout
{
	var owner:FlxOrientation;
	var landscape:Void->Void;
	var portrait:Void->Void;

	@:allow(flixel.system.FlxOrientation)
	function new(owner:FlxOrientation, landscape:Void->Void, portrait:Void->Void)
	{
		this.owner = owner;
		this.landscape = landscape;
		this.portrait = portrait;
	}

	@:allow(flixel.system.FlxOrientation)
	function apply(mode:FlxOrientationMode):Void
	{
		final action = mode == PORTRAIT ? portrait : landscape;
		if (action != null)
			action();
	}

	public function remove():Void
	{
		if (owner != null)
			owner.removeLayout(this);
		owner = null;
		landscape = null;
		portrait = null;
	}
}
