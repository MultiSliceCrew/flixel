package flixel.util;

/**
 * Color math in perceptual spaces: OKLab and OKLCH, linear sRGB, contrast and color temperature.
 * Mixing and shifting colors here keeps brightness even, so blends do not turn muddy or gray in the middle.
 */
class FlxColorSpace
{
	/**
	 * Every CSS named color, lower case without spaces.
	 */
	public static final CSS_COLORS:Map<String, Int> = [
		"aliceblue" => 0xF0F8FF, "antiquewhite" => 0xFAEBD7, "aqua" => 0x00FFFF, "aquamarine" => 0x7FFFD4, "azure" => 0xF0FFFF,
		"beige" => 0xF5F5DC, "bisque" => 0xFFE4C4, "black" => 0x000000, "blanchedalmond" => 0xFFEBCD, "blue" => 0x0000FF,
		"blueviolet" => 0x8A2BE2, "brown" => 0xA52A2A, "burlywood" => 0xDEB887, "cadetblue" => 0x5F9EA0, "chartreuse" => 0x7FFF00,
		"chocolate" => 0xD2691E, "coral" => 0xFF7F50, "cornflowerblue" => 0x6495ED, "cornsilk" => 0xFFF8DC, "crimson" => 0xDC143C,
		"cyan" => 0x00FFFF, "darkblue" => 0x00008B, "darkcyan" => 0x008B8B, "darkgoldenrod" => 0xB8860B, "darkgray" => 0xA9A9A9,
		"darkgreen" => 0x006400, "darkgrey" => 0xA9A9A9, "darkkhaki" => 0xBDB76B, "darkmagenta" => 0x8B008B, "darkolivegreen" => 0x556B2F,
		"darkorange" => 0xFF8C00, "darkorchid" => 0x9932CC, "darkred" => 0x8B0000, "darksalmon" => 0xE9967A, "darkseagreen" => 0x8FBC8F,
		"darkslateblue" => 0x483D8B, "darkslategray" => 0x2F4F4F, "darkslategrey" => 0x2F4F4F, "darkturquoise" => 0x00CED1,
		"darkviolet" => 0x9400D3, "deeppink" => 0xFF1493, "deepskyblue" => 0x00BFFF, "dimgray" => 0x696969, "dimgrey" => 0x696969,
		"dodgerblue" => 0x1E90FF, "firebrick" => 0xB22222, "floralwhite" => 0xFFFAF0, "forestgreen" => 0x228B22, "fuchsia" => 0xFF00FF,
		"gainsboro" => 0xDCDCDC, "ghostwhite" => 0xF8F8FF, "gold" => 0xFFD700, "goldenrod" => 0xDAA520, "gray" => 0x808080,
		"green" => 0x008000, "greenyellow" => 0xADFF2F, "grey" => 0x808080, "honeydew" => 0xF0FFF0, "hotpink" => 0xFF69B4,
		"indianred" => 0xCD5C5C, "indigo" => 0x4B0082, "ivory" => 0xFFFFF0, "khaki" => 0xF0E68C, "lavender" => 0xE6E6FA,
		"lavenderblush" => 0xFFF0F5, "lawngreen" => 0x7CFC00, "lemonchiffon" => 0xFFFACD, "lightblue" => 0xADD8E6, "lightcoral" => 0xF08080,
		"lightcyan" => 0xE0FFFF, "lightgoldenrodyellow" => 0xFAFAD2, "lightgray" => 0xD3D3D3, "lightgreen" => 0x90EE90, "lightgrey" => 0xD3D3D3,
		"lightpink" => 0xFFB6C1, "lightsalmon" => 0xFFA07A, "lightseagreen" => 0x20B2AA, "lightskyblue" => 0x87CEFA, "lightslategray" => 0x778899,
		"lightslategrey" => 0x778899, "lightsteelblue" => 0xB0C4DE, "lightyellow" => 0xFFFFE0, "lime" => 0x00FF00, "limegreen" => 0x32CD32,
		"linen" => 0xFAF0E6, "magenta" => 0xFF00FF, "maroon" => 0x800000, "mediumaquamarine" => 0x66CDAA, "mediumblue" => 0x0000CD,
		"mediumorchid" => 0xBA55D3, "mediumpurple" => 0x9370DB, "mediumseagreen" => 0x3CB371, "mediumslateblue" => 0x7B68EE,
		"mediumspringgreen" => 0x00FA9A, "mediumturquoise" => 0x48D1CC, "mediumvioletred" => 0xC71585, "midnightblue" => 0x191970,
		"mintcream" => 0xF5FFFA, "mistyrose" => 0xFFE4E1, "moccasin" => 0xFFE4B5, "navajowhite" => 0xFFDEAD, "navy" => 0x000080,
		"oldlace" => 0xFDF5E6, "olive" => 0x808000, "olivedrab" => 0x6B8E23, "orange" => 0xFFA500, "orangered" => 0xFF4500,
		"orchid" => 0xDA70D6, "palegoldenrod" => 0xEEE8AA, "palegreen" => 0x98FB98, "paleturquoise" => 0xAFEEEE, "palevioletred" => 0xDB7093,
		"papayawhip" => 0xFFEFD5, "peachpuff" => 0xFFDAB9, "peru" => 0xCD853F, "pink" => 0xFFC0CB, "plum" => 0xDDA0DD,
		"powderblue" => 0xB0E0E6, "purple" => 0x800080, "rebeccapurple" => 0x663399, "red" => 0xFF0000, "rosybrown" => 0xBC8F8F,
		"royalblue" => 0x4169E1, "saddlebrown" => 0x8B4513, "salmon" => 0xFA8072, "sandybrown" => 0xF4A460, "seagreen" => 0x2E8B57,
		"seashell" => 0xFFF5EE, "sienna" => 0xA0522D, "silver" => 0xC0C0C0, "skyblue" => 0x87CEEB, "slateblue" => 0x6A5ACD,
		"slategray" => 0x708090, "slategrey" => 0x708090, "snow" => 0xFFFAFA, "springgreen" => 0x00FF7F, "steelblue" => 0x4682B4,
		"tan" => 0xD2B48C, "teal" => 0x008080, "thistle" => 0xD8BFD8, "tomato" => 0xFF6347, "turquoise" => 0x40E0D0,
		"violet" => 0xEE82EE, "wheat" => 0xF5DEB3, "white" => 0xFFFFFF, "whitesmoke" => 0xF5F5F5, "yellow" => 0xFFFF00,
		"yellowgreen" => 0x9ACD32
	];

	public static inline function toLinear(channel:Float):Float
	{
		return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
	}

	public static inline function fromLinear(channel:Float):Float
	{
		return channel <= 0.0031308 ? channel * 12.92 : 1.055 * Math.pow(channel, 1 / 2.4) - 0.055;
	}

	/**
	 * OKLab of a color as [L, a, b], L from 0 to 1.
	 */
	public static function toOKLab(color:FlxColor):Array<Float>
	{
		final r:Float = toLinear(color.redFloat);
		final g:Float = toLinear(color.greenFloat);
		final b:Float = toLinear(color.blueFloat);
		final l:Float = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
		final m:Float = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
		final s:Float = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
		return [
			0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
			1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
			0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
		];
	}

	/**
	 * Linear sRGB from OKLab, channels can fall outside 0 to 1 for colors outside the screen gamut.
	 */
	public static function okLabToLinear(l:Float, a:Float, b:Float):Array<Float>
	{
		final l1:Float = l + 0.3963377774 * a + 0.2158037573 * b;
		final m1:Float = l - 0.1055613458 * a - 0.0638541728 * b;
		final s1:Float = l - 0.0894841775 * a - 1.2914855480 * b;
		final l3:Float = l1 * l1 * l1;
		final m3:Float = m1 * m1 * m1;
		final s3:Float = s1 * s1 * s1;
		return [
			4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3,
			-1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3,
			-0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3
		];
	}

	public static function fromOKLab(l:Float, a:Float, b:Float, alpha:Float = 1):FlxColor
	{
		final rgb = okLabToLinear(l, a, b);
		return FlxColor.fromRGBFloat(clamp01(fromLinear(clamp01(rgb[0]))), clamp01(fromLinear(clamp01(rgb[1]))), clamp01(fromLinear(clamp01(rgb[2]))), alpha);
	}

	/**
	 * OKLCH of a color as [L, C, H], H in degrees.
	 */
	public static function toOKLCH(color:FlxColor):Array<Float>
	{
		final lab = toOKLab(color);
		final chroma:Float = Math.sqrt(lab[1] * lab[1] + lab[2] * lab[2]);
		var hue:Float = Math.atan2(lab[2], lab[1]) * 180 / Math.PI;
		if (hue < 0)
			hue += 360;
		return [lab[0], chroma, chroma < 1e-5 ? 0 : hue];
	}

	/**
	 * A color from OKLCH. Colors the screen cannot show keep their lightness and hue and lose chroma until they fit.
	 */
	public static function fromOKLCH(l:Float, c:Float, h:Float, alpha:Float = 1):FlxColor
	{
		l = clamp01(l);
		c = Math.max(0, c);
		final radians:Float = h * Math.PI / 180;
		final cos:Float = Math.cos(radians);
		final sin:Float = Math.sin(radians);
		if (!inGamut(l, c * cos, c * sin))
		{
			var low:Float = 0;
			var high:Float = c;
			for (_ in 0...20)
			{
				final mid:Float = (low + high) / 2;
				if (inGamut(l, mid * cos, mid * sin))
					low = mid;
				else
					high = mid;
			}
			c = low;
		}
		return fromOKLab(l, c * cos, c * sin, alpha);
	}

	public static function maxChroma(l:Float, h:Float):Float
	{
		l = clamp01(l);
		final radians:Float = h * Math.PI / 180;
		final cos:Float = Math.cos(radians);
		final sin:Float = Math.sin(radians);
		var low:Float = 0;
		var high:Float = 0.5;
		for (_ in 0...18)
		{
			final mid:Float = (low + high) / 2;
			if (inGamut(l, mid * cos, mid * sin))
				low = mid;
			else
				high = mid;
		}
		return low;
	}

	static var cuspCache:Array<Array<Float>>;

	public static function cusp(h:Float):Array<Float>
	{
		if (cuspCache == null)
			cuspCache = [for (_ in 0...360) null];
		h = ((h % 360) + 360) % 360;
		final index:Int = Std.int(h) % 360;
		final next:Int = (index + 1) % 360;
		final a = cuspAt(index);
		final b = cuspAt(next);
		final t:Float = h - Math.floor(h);
		return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
	}

	static function cuspAt(degree:Int):Array<Float>
	{
		var cached = cuspCache[degree];
		if (cached != null)
			return cached;
		var low:Float = 0.05;
		var high:Float = 0.995;
		for (_ in 0...30)
		{
			final m1:Float = low + (high - low) / 3;
			final m2:Float = high - (high - low) / 3;
			if (maxChroma(m1, degree) < maxChroma(m2, degree))
				low = m1;
			else
				high = m2;
		}
		final l:Float = (low + high) / 2;
		cached = [l, maxChroma(l, degree)];
		cuspCache[degree] = cached;
		return cached;
	}

	public static function vivid(h:Float, ?lightness:Float, amount:Float = 0.95, alpha:Float = 1):FlxColor
	{
		final peak = cusp(h);
		final l:Float = lightness == null ? peak[0] : clamp01(lightness);
		return fromOKLCH(l, maxChroma(l, h) * Math.max(0, Math.min(1, amount)), h, alpha);
	}

	public static function inGamut(l:Float, a:Float, b:Float):Bool
	{
		final rgb = okLabToLinear(l, a, b);
		final e:Float = 1e-4;
		return rgb[0] >= -e && rgb[0] <= 1 + e && rgb[1] >= -e && rgb[1] <= 1 + e && rgb[2] >= -e && rgb[2] <= 1 + e;
	}

	/**
	 * Mixes two colors in OKLab, which keeps the middle as bright and colorful as the ends.
	 */
	public static function mix(from:FlxColor, to:FlxColor, factor:Float):FlxColor
	{
		final a = toOKLab(from);
		final b = toOKLab(to);
		final t:Float = clamp01(factor);
		final alpha:Float = from.alphaFloat + (to.alphaFloat - from.alphaFloat) * t;
		return fromOKLab(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, alpha);
	}

	/**
	 * Mixes two colors in OKLCH along the shorter way around the hue circle, for vivid rainbow like blends.
	 */
	public static function mixHue(from:FlxColor, to:FlxColor, factor:Float):FlxColor
	{
		final a = toOKLCH(from);
		final b = toOKLCH(to);
		final t:Float = clamp01(factor);
		var ha:Float = a[2];
		var hb:Float = b[2];
		if (a[1] < 0.02)
			ha = hb;
		if (b[1] < 0.02)
			hb = ha;
		var delta:Float = hb - ha;
		if (delta > 180)
			delta -= 360;
		else if (delta < -180)
			delta += 360;
		final alpha:Float = from.alphaFloat + (to.alphaFloat - from.alphaFloat) * t;
		return fromOKLCH(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, (ha + delta * t + 360) % 360, alpha);
	}

	public static function gradient(from:FlxColor, to:FlxColor, steps:Int):Array<FlxColor>
	{
		if (steps <= 1)
			return [from];
		return [for (i in 0...steps) mix(from, to, i / (steps - 1))];
	}

	/**
	 * Turns the hue in OKLCH, which keeps the lightness the eye sees.
	 */
	public static function rotateHue(color:FlxColor, degrees:Float):FlxColor
	{
		final lch = toOKLCH(color);
		return fromOKLCH(lch[0], lch[1], (lch[2] + degrees % 360 + 360) % 360, color.alphaFloat);
	}

	/**
	 * Changes lightness in OKLCH by an amount from -1 to 1, keeping hue and chroma where possible.
	 */
	public static function adjustLightness(color:FlxColor, amount:Float):FlxColor
	{
		final lch = toOKLCH(color);
		return fromOKLCH(lch[0] + amount, lch[1], lch[2], color.alphaFloat);
	}

	public static function adjustChroma(color:FlxColor, factor:Float):FlxColor
	{
		final lch = toOKLCH(color);
		return fromOKLCH(lch[0], lch[1] * factor, lch[2], color.alphaFloat);
	}

	/**
	 * Relative luminance from 0 to 1, as used by contrast checks.
	 */
	public static function luminance(color:FlxColor):Float
	{
		return 0.2126 * toLinear(color.redFloat) + 0.7152 * toLinear(color.greenFloat) + 0.0722 * toLinear(color.blueFloat);
	}

	/**
	 * Contrast ratio between two colors, from 1 to 21. Text wants 4.5 or more.
	 */
	public static function contrast(a:FlxColor, b:FlxColor):Float
	{
		final la:Float = luminance(a);
		final lb:Float = luminance(b);
		return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
	}

	/**
	 * Black or white, whichever reads better on this background.
	 */
	public static function readableOn(background:FlxColor, ?light:FlxColor, ?dark:FlxColor):FlxColor
	{
		final lightColor:FlxColor = light ?? FlxColor.WHITE;
		final darkColor:FlxColor = dark ?? FlxColor.BLACK;
		return contrast(background, lightColor) >= contrast(background, darkColor) ? lightColor : darkColor;
	}

	/**
	 * The color of light at a temperature in Kelvin, from 1000 (candle) to 40000 (blue sky).
	 */
	public static function fromKelvin(kelvin:Float):FlxColor
	{
		final t:Float = Math.max(1000, Math.min(40000, kelvin)) / 100;
		var r:Float;
		var g:Float;
		var b:Float;
		if (t <= 66)
		{
			r = 255;
			g = 99.4708025861 * Math.log(t) - 161.1195681661;
			b = t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
		}
		else
		{
			r = 329.698727446 * Math.pow(t - 60, -0.1332047592);
			g = 288.1221695283 * Math.pow(t - 60, -0.0755148492);
			b = 255;
		}
		return FlxColor.fromRGB(Math.round(clampByte(r)), Math.round(clampByte(g)), Math.round(clampByte(b)));
	}

	/**
	 * Perceptual distance in OKLab, about 0.02 is a just visible difference.
	 */
	public static function distance(a:FlxColor, b:FlxColor):Float
	{
		final x = toOKLab(a);
		final y = toOKLab(b);
		final dl:Float = x[0] - y[0];
		final da:Float = x[1] - y[1];
		final db:Float = x[2] - y[2];
		return Math.sqrt(dl * dl + da * da + db * db);
	}

	/**
	 * Parses CSS style color text: names, `#RGB`, `#RGBA`, `#RRGGBB`, `#RRGGBBAA`, `rgb()`, `rgba()`, `hsl()`, `hsla()`,
	 * `hsv()`, `hwb()`, `oklab()` and `oklch()`, with commas or spaces, percentages and `/ alpha`.
	 */
	public static function parseCSS(text:String):Null<FlxColor>
	{
		if (text == null)
			return null;
		final value:String = StringTools.trim(text).toLowerCase();
		if (value.length == 0)
			return null;
		if (value == "transparent")
			return FlxColor.TRANSPARENT;
		final name:String = ~/[\s_-]/g.replace(value, "");
		if (CSS_COLORS.exists(name))
			return FlxColor.fromInt(0xFF000000 | CSS_COLORS.get(name));
		if (value.charAt(0) == "#")
			return parseHex(value.substr(1));
		final call = ~/^([a-z]+)\s*\((.*)\)$/;
		if (!call.match(value))
			return null;
		final fn:String = call.matched(1);
		var body:String = call.matched(2);
		var alpha:Float = 1;
		final slash:Int = body.indexOf("/");
		final parts:Array<String> = [];
		if (slash >= 0)
		{
			alpha = number(body.substr(slash + 1), 1);
			body = body.substr(0, slash);
		}
		for (part in ~/[\s,]+/g.split(StringTools.trim(body)))
			if (part.length > 0)
				parts.push(part);
		if (parts.length == 4 && slash < 0)
			alpha = number(parts.pop(), 1);
		if (parts.length != 3 || Math.isNaN(alpha))
			return null;
		for (part in parts)
			if (part != "none" && !isNumber.match(part))
				return null;
		alpha = clamp01(alpha);
		return switch (fn)
		{
			case "rgb", "rgba":
				FlxColor.fromRGBFloat(number(parts[0], 255), number(parts[1], 255), number(parts[2], 255), alpha);
			case "hsl", "hsla":
				FlxColor.fromHSL(hueOf(parts[0]), number(parts[1], 100), number(parts[2], 100), alpha);
			case "hsv", "hsb", "hsva", "hsba":
				FlxColor.fromHSB(hueOf(parts[0]), number(parts[1], 100), number(parts[2], 100), alpha);
			case "hwb":
				final whiteness:Float = number(parts[1], 100);
				final blackness:Float = number(parts[2], 100);
				if (whiteness + blackness >= 1)
				{
					final gray:Float = whiteness / (whiteness + blackness);
					FlxColor.fromRGBFloat(gray, gray, gray, alpha);
				}
				else
				{
					final pure:FlxColor = FlxColor.fromHSB(hueOf(parts[0]), 1, 1);
					final scale:Float = 1 - whiteness - blackness;
					FlxColor.fromRGBFloat(pure.redFloat * scale + whiteness, pure.greenFloat * scale + whiteness, pure.blueFloat * scale + whiteness, alpha);
				}
			case "oklab":
				fromOKLab(okNumber(parts[0], 1), okNumber(parts[1], 0.4), okNumber(parts[2], 0.4), alpha);
			case "oklch":
				fromOKLCH(okNumber(parts[0], 1), okNumber(parts[1], 0.4), hueOf(parts[2]), alpha);
			default: null;
		}
	}

	static final isNumber = ~/^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)(e[+-]?[0-9]+)?(%|deg|grad|rad|turn)?$/;

	static function parseHex(hex:String):Null<FlxColor>
	{
		if (!~/^[0-9a-f]+$/.match(hex))
			return null;
		var expanded:String = hex;
		if (hex.length == 3 || hex.length == 4)
			expanded = [for (i in 0...hex.length) hex.charAt(i) + hex.charAt(i)].join("");
		if (expanded.length == 6)
			return FlxColor.fromInt(0xFF000000 | Std.parseInt("0x" + expanded));
		if (expanded.length == 8)
		{
			final rgb:Int = Std.parseInt("0x" + expanded.substr(0, 6));
			final alpha:Int = Std.parseInt("0x" + expanded.substr(6, 2));
			return FlxColor.fromInt((alpha << 24) | rgb);
		}
		return null;
	}

	/**
	 * A number from CSS text, where a percentage is a fraction and plain numbers are divided by `scale`.
	 */
	static function number(text:String, scale:Float):Float
	{
		final value:String = StringTools.trim(text);
		if (value == "none")
			return 0;
		if (StringTools.endsWith(value, "%"))
			return Std.parseFloat(value.substr(0, value.length - 1)) / 100;
		final parsed:Float = Std.parseFloat(value);
		if (scale == 1)
			return parsed;
		return parsed > 1 || scale == 255 ? parsed / scale : parsed;
	}

	static function okNumber(text:String, percentScale:Float):Float
	{
		final value:String = StringTools.trim(text);
		if (value == "none")
			return 0;
		if (StringTools.endsWith(value, "%"))
			return Std.parseFloat(value.substr(0, value.length - 1)) / 100 * percentScale;
		return Std.parseFloat(value);
	}

	static function hueOf(text:String):Float
	{
		final value:String = StringTools.trim(text);
		if (value == "none")
			return 0;
		var hue:Float;
		if (StringTools.endsWith(value, "grad"))
			hue = Std.parseFloat(value.substr(0, value.length - 4)) * 0.9;
		else if (StringTools.endsWith(value, "turn"))
			hue = Std.parseFloat(value.substr(0, value.length - 4)) * 360;
		else if (StringTools.endsWith(value, "rad"))
			hue = Std.parseFloat(value.substr(0, value.length - 3)) * 180 / Math.PI;
		else if (StringTools.endsWith(value, "deg"))
			hue = Std.parseFloat(value.substr(0, value.length - 3));
		else
			hue = Std.parseFloat(value);
		return ((hue % 360) + 360) % 360;
	}

	static inline function cbrt(value:Float):Float
	{
		return value < 0 ? -Math.pow(-value, 1 / 3) : Math.pow(value, 1 / 3);
	}

	static inline function clamp01(value:Float):Float
	{
		return value < 0 ? 0 : (value > 1 ? 1 : value);
	}

	static inline function clampByte(value:Float):Float
	{
		return value < 0 ? 0 : (value > 255 ? 255 : value);
	}
}
