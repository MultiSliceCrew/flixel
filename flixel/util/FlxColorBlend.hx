package flixel.util;

/**
 * Photoshop-style blend modes on single colors, for tinting, UI and precomputing colors without a shader.
 * `opacity` mixes the blended result over the base color.
 */
class FlxColorBlend
{
	public static function blend(base:FlxColor, top:FlxColor, mode:FlxColorBlendMode, opacity:Float = 1):FlxColor
	{
		final strength:Float = Math.max(0, Math.min(1, opacity * top.alphaFloat));
		final r:Float = channel(base.redFloat, top.redFloat, mode);
		final g:Float = channel(base.greenFloat, top.greenFloat, mode);
		final b:Float = channel(base.blueFloat, top.blueFloat, mode);
		var result:FlxColor = FlxColor.fromRGBFloat(mix(base.redFloat, r, strength), mix(base.greenFloat, g, strength), mix(base.blueFloat, b, strength),
			base.alphaFloat);
		if (mode == HUE || mode == SATURATION || mode == COLOR || mode == LUMINOSITY)
			result = FlxColorSpace.mix(base, component(base, top, mode), strength);
		return result;
	}

	public static inline function multiply(base:FlxColor, top:FlxColor, opacity:Float = 1):FlxColor
	{
		return blend(base, top, MULTIPLY, opacity);
	}

	public static inline function screen(base:FlxColor, top:FlxColor, opacity:Float = 1):FlxColor
	{
		return blend(base, top, SCREEN, opacity);
	}

	public static inline function overlay(base:FlxColor, top:FlxColor, opacity:Float = 1):FlxColor
	{
		return blend(base, top, OVERLAY, opacity);
	}

	public static inline function softLight(base:FlxColor, top:FlxColor, opacity:Float = 1):FlxColor
	{
		return blend(base, top, SOFT_LIGHT, opacity);
	}

	/**
	 * Draws `top` over `base` with straight alpha.
	 */
	public static function over(base:FlxColor, top:FlxColor):FlxColor
	{
		final ta:Float = top.alphaFloat;
		final ba:Float = base.alphaFloat;
		final a:Float = ta + ba * (1 - ta);
		if (a <= 0)
			return FlxColor.TRANSPARENT;
		return FlxColor.fromRGBFloat((top.redFloat * ta + base.redFloat * ba * (1 - ta)) / a, (top.greenFloat * ta + base.greenFloat * ba * (1 - ta)) / a,
			(top.blueFloat * ta + base.blueFloat * ba * (1 - ta)) / a, a);
	}

	static function channel(b:Float, t:Float, mode:FlxColorBlendMode):Float
	{
		return switch (mode)
		{
			case NORMAL: t;
			case MULTIPLY: b * t;
			case SCREEN: 1 - (1 - b) * (1 - t);
			case OVERLAY: b < 0.5 ? 2 * b * t : 1 - 2 * (1 - b) * (1 - t);
			case HARD_LIGHT: t < 0.5 ? 2 * b * t : 1 - 2 * (1 - b) * (1 - t);
			case SOFT_LIGHT:
				if (t <= 0.5) b - (1 - 2 * t) * b * (1 - b); else
				{
					final d:Float = b <= 0.25 ? ((16 * b - 12) * b + 4) * b : Math.sqrt(b);
					b + (2 * t - 1) * (d - b);
				}
			case DARKEN: Math.min(b, t);
			case LIGHTEN: Math.max(b, t);
			case DIFFERENCE: Math.abs(b - t);
			case EXCLUSION: b + t - 2 * b * t;
			case ADD: Math.min(1, b + t);
			case SUBTRACT: Math.max(0, b - t);
			case COLOR_DODGE: t >= 1 ? 1 : Math.min(1, b / (1 - t));
			case COLOR_BURN: t <= 0 ? 0 : 1 - Math.min(1, (1 - b) / t);
			case LINEAR_LIGHT: Math.max(0, Math.min(1, b + 2 * t - 1));
			case VIVID_LIGHT: t < 0.5 ? (t <= 0 ? 0 : 1 - Math.min(1, (1 - b) / (2 * t))) : (t >= 1 ? 1 : Math.min(1, b / (2 * (1 - t))));
			case PIN_LIGHT: t < 0.5 ? Math.min(b, 2 * t) : Math.max(b, 2 * t - 1);
			case HARD_MIX: b + t >= 1 ? 1 : 0;
			case DIVIDE: t <= 0 ? 1 : Math.min(1, b / t);
			case HUE, SATURATION, COLOR, LUMINOSITY: b;
		}
	}

	static function component(base:FlxColor, top:FlxColor, mode:FlxColorBlendMode):FlxColor
	{
		final b = FlxColorSpace.toOKLCH(base);
		final t = FlxColorSpace.toOKLCH(top);
		if ((mode == HUE && t[1] < 0.001) || (mode == SATURATION && b[1] < 0.001))
			return FlxColorSpace.fromOKLCH(b[0], 0, 0, base.alphaFloat);
		return switch (mode)
		{
			case HUE: FlxColorSpace.fromOKLCH(b[0], b[1], t[2], base.alphaFloat);
			case SATURATION: FlxColorSpace.fromOKLCH(b[0], t[1], b[2], base.alphaFloat);
			case COLOR: FlxColorSpace.fromOKLCH(b[0], t[1], t[2], base.alphaFloat);
			case LUMINOSITY: FlxColorSpace.fromOKLCH(t[0], b[1], b[2], base.alphaFloat);
			default: base;
		}
	}

	static inline function mix(a:Float, b:Float, t:Float):Float
	{
		return a + (b - a) * t;
	}
}

enum abstract FlxColorBlendMode(String) to String
{
	var NORMAL = "normal";
	var MULTIPLY = "multiply";
	var SCREEN = "screen";
	var OVERLAY = "overlay";
	var HARD_LIGHT = "hardLight";
	var SOFT_LIGHT = "softLight";
	var DARKEN = "darken";
	var LIGHTEN = "lighten";
	var DIFFERENCE = "difference";
	var EXCLUSION = "exclusion";
	var ADD = "add";
	var SUBTRACT = "subtract";
	var COLOR_DODGE = "colorDodge";
	var COLOR_BURN = "colorBurn";
	var LINEAR_LIGHT = "linearLight";
	var VIVID_LIGHT = "vividLight";
	var PIN_LIGHT = "pinLight";
	var HARD_MIX = "hardMix";
	var DIVIDE = "divide";
	var HUE = "hue";
	var SATURATION = "saturation";
	var COLOR = "color";
	var LUMINOSITY = "luminosity";
}
