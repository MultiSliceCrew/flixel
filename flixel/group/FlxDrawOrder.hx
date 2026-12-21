package flixel.group;

import flixel.FlxBasic;
import flixel.FlxObject;

/**
 * Ready-made orders for `FlxTypedGroup.autoSort`.
 *
 * ```haxe
 * stage.autoSort = FlxDrawOrder.byBottom;
 * props.autoSort = FlxDrawOrder.by(prop -> prop.zIndex);
 * ```
 */
class FlxDrawOrder
{
	/**
	 * Lower `y` draws first, so things further down the screen are on top.
	 */
	public static function byY(a:FlxBasic, b:FlxBasic):Int
	{
		return compare(objectY(a), objectY(b));
	}

	/**
	 * Lower bottom edge (`y + height`) draws first, the usual order for top-down games where feet decide depth.
	 */
	public static function byBottom(a:FlxBasic, b:FlxBasic):Int
	{
		return compare(objectBottom(a), objectBottom(b));
	}

	/**
	 * Lower `x` draws first.
	 */
	public static function byX(a:FlxBasic, b:FlxBasic):Int
	{
		return compare(a is FlxObject ? (cast a : FlxObject).x : 0, b is FlxObject ? (cast b : FlxObject).x : 0);
	}

	/**
	 * Orders by any number, lower first.
	 */
	public static function by<T>(value:T->Float):(T, T) -> Int
	{
		return (a, b) -> compare(value(a), value(b));
	}

	/**
	 * Orders by any number, higher first.
	 */
	public static function byDescending<T>(value:T->Float):(T, T) -> Int
	{
		return (a, b) -> compare(value(b), value(a));
	}

	/**
	 * Orders by a first number, and by a second one when the first is equal.
	 */
	public static function thenBy<T>(first:T->Float, second:T->Float):(T, T) -> Int
	{
		return (a, b) ->
		{
			final result = compare(first(a), first(b));
			return result != 0 ? result : compare(second(a), second(b));
		}
	}

	static inline function compare(a:Float, b:Float):Int
	{
		return a < b ? -1 : (a > b ? 1 : 0);
	}

	static inline function objectY(basic:FlxBasic):Float
	{
		return basic is FlxObject ? (cast basic : FlxObject).y : 0;
	}

	static inline function objectBottom(basic:FlxBasic):Float
	{
		if (!(basic is FlxObject))
			return 0;
		final object:FlxObject = cast basic;
		return object.y + object.height;
	}
}
