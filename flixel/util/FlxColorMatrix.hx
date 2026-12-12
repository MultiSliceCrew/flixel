package flixel.util;

import openfl.display.BitmapData;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.Point;

/**
 * A 4x5 color matrix (20 values, row-major like `ColorMatrixFilter`) with chainable adjustments:
 * brightness, contrast, saturation, hue, exposure, temperature, sepia, grayscale, invert, tint and color-blindness simulation.
 * Each call multiplies onto the current matrix, so `new FlxColorMatrix().saturate(1.2).contrast(1.1)` applies both.
 */
class FlxColorMatrix
{
	static final LUMA_R:Float = 0.2126;
	static final LUMA_G:Float = 0.7152;
	static final LUMA_B:Float = 0.0722;

	public var values(default, null):Array<Float>;

	public function new(?values:Array<Float>)
	{
		this.values = values != null && values.length == 20 ? values.copy() : identityValues();
	}

	public static inline function identityValues():Array<Float>
	{
		return [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
	}

	public function reset():FlxColorMatrix
	{
		values = identityValues();
		return this;
	}

	public function copy():FlxColorMatrix
	{
		return new FlxColorMatrix(values);
	}

	/**
	 * Applies `other` after this matrix.
	 */
	public function concat(other:Array<Float>):FlxColorMatrix
	{
		final a:Array<Float> = other;
		final b:Array<Float> = values;
		final result:Array<Float> = [for (_ in 0...20) 0.0];
		for (row in 0...4)
		{
			for (column in 0...5)
			{
				var sum:Float = column == 4 ? a[row * 5 + 4] : 0;
				for (k in 0...4)
					sum += a[row * 5 + k] * b[k * 5 + column];
				result[row * 5 + column] = sum;
			}
		}
		values = result;
		return this;
	}

	public function multiply(other:FlxColorMatrix):FlxColorMatrix
	{
		return concat(other.values);
	}

	/**
	 * Adds `amount` (-1 to 1) to every channel.
	 */
	public function brightness(amount:Float):FlxColorMatrix
	{
		final o:Float = amount * 255;
		return concat([1, 0, 0, 0, o, 0, 1, 0, 0, o, 0, 0, 1, 0, o, 0, 0, 0, 1, 0]);
	}

	/**
	 * Multiplies light like a camera exposure, in stops.
	 */
	public function exposure(stops:Float):FlxColorMatrix
	{
		return scale(Math.pow(2, stops), Math.pow(2, stops), Math.pow(2, stops));
	}

	/**
	 * 1 keeps the image, 0 makes it flat gray, above 1 adds contrast.
	 */
	public function contrast(amount:Float):FlxColorMatrix
	{
		final o:Float = 128 * (1 - amount);
		return concat([amount, 0, 0, 0, o, 0, amount, 0, 0, o, 0, 0, amount, 0, o, 0, 0, 0, 1, 0]);
	}

	/**
	 * 1 keeps the image, 0 is grayscale, above 1 is more saturated.
	 */
	public function saturate(amount:Float):FlxColorMatrix
	{
		final i:Float = 1 - amount;
		final r:Float = LUMA_R * i;
		final g:Float = LUMA_G * i;
		final b:Float = LUMA_B * i;
		return concat([r + amount, g, b, 0, 0, r, g + amount, b, 0, 0, r, g, b + amount, 0, 0, 0, 0, 0, 1, 0]);
	}

	public function grayscale(amount:Float = 1):FlxColorMatrix
	{
		return saturate(1 - Math.max(0, Math.min(1, amount)));
	}

	/**
	 * Rotates hue by `degrees`, keeping luminance.
	 */
	public function hue(degrees:Float):FlxColorMatrix
	{
		final angle:Float = degrees * Math.PI / 180;
		final c:Float = Math.cos(angle);
		final s:Float = Math.sin(angle);
		return concat([
			LUMA_R + c * (1 - LUMA_R) + s * -LUMA_R, LUMA_G + c * -LUMA_G + s * -LUMA_G, LUMA_B + c * -LUMA_B + s * (1 - LUMA_B), 0, 0,
			LUMA_R + c * -LUMA_R + s * 0.143, LUMA_G + c * (1 - LUMA_G) + s * 0.140, LUMA_B + c * -LUMA_B + s * -0.283, 0, 0,
			LUMA_R + c * -LUMA_R + s * -(1 - LUMA_R), LUMA_G + c * -LUMA_G + s * LUMA_G, LUMA_B + c * (1 - LUMA_B) + s * LUMA_B, 0, 0,
			0, 0, 0, 1, 0
		]);
	}

	public function scale(r:Float, g:Float, b:Float, a:Float = 1):FlxColorMatrix
	{
		return concat([r, 0, 0, 0, 0, 0, g, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, a, 0]);
	}

	public function offset(r:Float, g:Float, b:Float, a:Float = 0):FlxColorMatrix
	{
		return concat([1, 0, 0, 0, r, 0, 1, 0, 0, g, 0, 0, 1, 0, b, 0, 0, 0, 1, a]);
	}

	public function alpha(multiplier:Float):FlxColorMatrix
	{
		return scale(1, 1, 1, multiplier);
	}

	public function invert(amount:Float = 1):FlxColorMatrix
	{
		final m:Float = 1 - 2 * amount;
		final o:Float = 255 * amount;
		return concat([m, 0, 0, 0, o, 0, m, 0, 0, o, 0, 0, m, 0, o, 0, 0, 0, 1, 0]);
	}

	public function sepia(amount:Float = 1):FlxColorMatrix
	{
		amount = Math.max(0, Math.min(1, amount));
		final k:Float = 1 - amount;
		return concat([
			0.393 + 0.607 * k, 0.769 - 0.769 * k, 0.189 - 0.189 * k, 0, 0,
			0.349 - 0.349 * k, 0.686 + 0.314 * k, 0.168 - 0.168 * k, 0, 0,
			0.272 - 0.272 * k, 0.534 - 0.534 * k, 0.131 + 0.869 * k, 0, 0,
			0, 0, 0, 1, 0
		]);
	}

	/**
	 * Warms (positive) or cools (negative) the image. `amount` from -1 to 1.
	 */
	public function temperature(amount:Float):FlxColorMatrix
	{
		return scale(1 + amount * 0.2, 1 + amount * 0.04, 1 - amount * 0.2);
	}

	/**
	 * Shifts green (positive) or magenta (negative). `amount` from -1 to 1.
	 */
	public function tintShift(amount:Float):FlxColorMatrix
	{
		return scale(1 - amount * 0.08, 1 + amount * 0.15, 1 - amount * 0.08);
	}

	/**
	 * Recolors toward `color` by `amount`, keeping the luminance of each pixel.
	 */
	public function colorize(color:FlxColor, amount:Float = 1):FlxColorMatrix
	{
		final r:Float = color.redFloat;
		final g:Float = color.greenFloat;
		final b:Float = color.blueFloat;
		final k:Float = 1 - amount;
		return concat([
			k + amount * r * LUMA_R, amount * r * LUMA_G, amount * r * LUMA_B, 0, 0,
			amount * g * LUMA_R, k + amount * g * LUMA_G, amount * g * LUMA_B, 0, 0,
			amount * b * LUMA_R, amount * b * LUMA_G, k + amount * b * LUMA_B, 0, 0,
			0, 0, 0, 1, 0
		]);
	}

	/**
	 * Multiplies by `color`, like `FlxSprite.color`.
	 */
	public function tint(color:FlxColor):FlxColorMatrix
	{
		return scale(color.redFloat, color.greenFloat, color.blueFloat);
	}

	/**
	 * Maps dark pixels to `dark` and light pixels to `light`.
	 */
	public function duotone(dark:FlxColor, light:FlxColor):FlxColorMatrix
	{
		grayscale();
		final dr:Float = light.red - dark.red;
		final dg:Float = light.green - dark.green;
		final db:Float = light.blue - dark.blue;
		return concat([dr / 255, 0, 0, 0, dark.red, 0, dg / 255, 0, 0, dark.green, 0, 0, db / 255, 0, dark.blue, 0, 0, 0, 1, 0]);
	}

	/**
	 * Hard black and white at `cutoff` (0 to 1).
	 */
	public function threshold(cutoff:Float = 0.5):FlxColorMatrix
	{
		final k:Float = 256;
		final o:Float = -k * 255 * cutoff;
		return concat([
			LUMA_R * k, LUMA_G * k, LUMA_B * k, 0, o,
			LUMA_R * k, LUMA_G * k, LUMA_B * k, 0, o,
			LUMA_R * k, LUMA_G * k, LUMA_B * k, 0, o,
			0, 0, 0, 1, 0
		]);
	}

	/**
	 * Simulates a color vision deficiency, so artists can check that notes and UI stay readable.
	 */
	public function colorBlind(type:FlxColorBlindness, amount:Float = 1):FlxColorMatrix
	{
		final m:Array<Float> = switch (type)
		{
			case PROTANOPIA: [0.567, 0.433, 0, 0.558, 0.442, 0, 0, 0.242, 0.758];
			case PROTANOMALY: [0.817, 0.183, 0, 0.333, 0.667, 0, 0, 0.125, 0.875];
			case DEUTERANOPIA: [0.625, 0.375, 0, 0.7, 0.3, 0, 0, 0.3, 0.7];
			case DEUTERANOMALY: [0.8, 0.2, 0, 0.258, 0.742, 0, 0, 0.142, 0.858];
			case TRITANOPIA: [0.95, 0.05, 0, 0, 0.433, 0.567, 0, 0.475, 0.525];
			case TRITANOMALY: [0.967, 0.033, 0, 0, 0.733, 0.267, 0, 0.183, 0.817];
			case ACHROMATOPSIA: [0.299, 0.587, 0.114, 0.299, 0.587, 0.114, 0.299, 0.587, 0.114];
		}
		final k:Float = 1 - amount;
		return concat([
			k + amount * m[0], amount * m[1], amount * m[2], 0, 0,
			amount * m[3], k + amount * m[4], amount * m[5], 0, 0,
			amount * m[6], amount * m[7], k + amount * m[8], 0, 0,
			0, 0, 0, 1, 0
		]);
	}

	/**
	 * Mixes between the identity (0) and this matrix (1).
	 */
	public function lerp(amount:Float):FlxColorMatrix
	{
		final identity:Array<Float> = identityValues();
		values = [for (i in 0...20) identity[i] + (values[i] - identity[i]) * amount];
		return this;
	}

	public function transform(color:FlxColor):FlxColor
	{
		final r:Float = color.red;
		final g:Float = color.green;
		final b:Float = color.blue;
		final a:Float = color.alpha;
		final v:Array<Float> = values;
		return FlxColor.fromRGB(channel(v[0] * r + v[1] * g + v[2] * b + v[3] * a + v[4]), channel(v[5] * r + v[6] * g + v[7] * b + v[8] * a + v[9]),
			channel(v[10] * r + v[11] * g + v[12] * b + v[13] * a + v[14]), channel(v[15] * r + v[16] * g + v[17] * b + v[18] * a + v[19]));
	}

	public function toFilter():ColorMatrixFilter
	{
		return new ColorMatrixFilter(values.copy());
	}

	/**
	 * Applies the matrix to `bitmap` in place.
	 */
	public function applyTo(bitmap:BitmapData):BitmapData
	{
		bitmap.applyFilter(bitmap, bitmap.rect, new Point(), toFilter());
		return bitmap;
	}

	/**
	 * The matrix as a GLSL `mat4` and `vec4` offset (0 to 1 range), for shaders: `color = matrix * color + offset`.
	 */
	public function toShaderUniforms():{matrix:Array<Float>, offset:Array<Float>}
	{
		final v:Array<Float> = values;
		return {
			matrix: [
				v[0], v[5], v[10], v[15],
				v[1], v[6], v[11], v[16],
				v[2], v[7], v[12], v[17],
				v[3], v[8], v[13], v[18]
			],
			offset: [v[4] / 255, v[9] / 255, v[14] / 255, v[19] / 255]
		};
	}

	public function toString():String
	{
		return "FlxColorMatrix(" + values.join(", ") + ")";
	}

	static inline function channel(value:Float):Int
	{
		return value < 0 ? 0 : (value > 255 ? 255 : Math.round(value));
	}
}

enum abstract FlxColorBlindness(String) to String
{
	var PROTANOPIA = "protanopia";
	var PROTANOMALY = "protanomaly";
	var DEUTERANOPIA = "deuteranopia";
	var DEUTERANOMALY = "deuteranomaly";
	var TRITANOPIA = "tritanopia";
	var TRITANOMALY = "tritanomaly";
	var ACHROMATOPSIA = "achromatopsia";
}
