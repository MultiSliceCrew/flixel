package flixel.util;

import openfl.display.BitmapData;

/**
 * Color palettes: harmonies, shades and tints, palettes extracted from images, nearest-color lookups and sorting.
 * Every step runs in OKLCH or OKLab, so generated colors keep an even brightness.
 */
class FlxColorPalette
{
	/**
	 * The colors of this palette, in order.
	 */
	public var colors(default, null):Array<FlxColor>;

	public var length(get, never):Int;

	public function new(?colors:Array<FlxColor>)
	{
		this.colors = colors != null ? colors.copy() : [];
	}

	inline function get_length():Int
	{
		return colors.length;
	}

	public inline function get(index:Int):FlxColor
	{
		return colors.length == 0 ? FlxColor.TRANSPARENT : colors[((index % colors.length) + colors.length) % colors.length];
	}

	public function add(color:FlxColor):FlxColorPalette
	{
		colors.push(color);
		return this;
	}

	public function copy():FlxColorPalette
	{
		return new FlxColorPalette(colors);
	}

	/**
	 * The palette color closest to `color`, measured in OKLab. An empty palette gives `color` back.
	 */
	public function nearest(color:FlxColor):FlxColor
	{
		return colors.length == 0 ? color : colors[nearestIndex(color)];
	}

	public function nearestIndex(color:FlxColor):Int
	{
		var best:Int = -1;
		var bestDistance:Float = Math.POSITIVE_INFINITY;
		for (i in 0...colors.length)
		{
			final d:Float = FlxColorSpace.distance(color, colors[i]);
			if (d < bestDistance)
			{
				bestDistance = d;
				best = i;
			}
		}
		return best;
	}

	/**
	 * Remaps every pixel of `bitmap` to the nearest palette color, keeping alpha. Changes the bitmap in place.
	 */
	public function quantize(bitmap:BitmapData, dither:Bool = false):BitmapData
	{
		if (colors.length == 0)
			return bitmap;
		final width:Int = bitmap.width;
		final height:Int = bitmap.height;
		final labs:Array<Array<Float>> = [for (c in colors) FlxColorSpace.toOKLab(c)];
		final cache:Map<Int, Int> = new Map();
		final errors:Array<Float> = dither ? [for (_ in 0...(width + 2) * 3 * 2) 0.0] : null;
		bitmap.lock();
		for (y in 0...height)
		{
			final row:Int = (y % 2) * (width + 2) * 3;
			final next:Int = ((y + 1) % 2) * (width + 2) * 3;
			if (dither)
				for (i in 0...(width + 2) * 3)
					errors[next + i] = 0;
			for (x in 0...width)
			{
				final pixel:Int = bitmap.getPixel32(x, y);
				final alpha:Int = (pixel >>> 24) & 0xFF;
				if (alpha == 0)
					continue;
				var rgb:Int = pixel & 0xFFFFFF;
				if (dither)
				{
					final e:Int = row + (x + 1) * 3;
					final r:Int = clampByte(((rgb >> 16) & 0xFF) + Math.round(errors[e]));
					final g:Int = clampByte(((rgb >> 8) & 0xFF) + Math.round(errors[e + 1]));
					final b:Int = clampByte((rgb & 0xFF) + Math.round(errors[e + 2]));
					rgb = (r << 16) | (g << 8) | b;
				}
				var index:Null<Int> = cache.get(rgb);
				if (index == null)
				{
					index = nearestLab(FlxColorSpace.toOKLab(FlxColor.fromInt(0xFF000000 | rgb)), labs);
					cache.set(rgb, index);
				}
				final chosen:Int = colors[index] & 0xFFFFFF;
				if (dither)
				{
					final er:Float = ((rgb >> 16) & 0xFF) - ((chosen >> 16) & 0xFF);
					final eg:Float = ((rgb >> 8) & 0xFF) - ((chosen >> 8) & 0xFF);
					final eb:Float = (rgb & 0xFF) - (chosen & 0xFF);
					spread(errors, row + (x + 2) * 3, er, eg, eb, 7 / 16);
					spread(errors, next + x * 3, er, eg, eb, 3 / 16);
					spread(errors, next + (x + 1) * 3, er, eg, eb, 5 / 16);
					spread(errors, next + (x + 2) * 3, er, eg, eb, 1 / 16);
				}
				bitmap.setPixel32(x, y, (alpha << 24) | chosen);
			}
		}
		bitmap.unlock();
		return bitmap;
	}

	/**
	 * Sorts by hue, then lightness. Grays go first.
	 */
	public function sortByHue():FlxColorPalette
	{
		colors.sort((a, b) ->
		{
			final la = FlxColorSpace.toOKLCH(a);
			final lb = FlxColorSpace.toOKLCH(b);
			final grayA:Bool = la[1] < 0.02;
			final grayB:Bool = lb[1] < 0.02;
			if (grayA != grayB)
				return grayA ? -1 : 1;
			final hueA:Int = grayA ? 0 : Math.round(la[2]);
			final hueB:Int = grayB ? 0 : Math.round(lb[2]);
			return hueA == hueB ? compare(la[0], lb[0]) : hueA - hueB;
		});
		return this;
	}

	public function sortByLightness():FlxColorPalette
	{
		colors.sort((a, b) -> compare(FlxColorSpace.toOKLCH(a)[0], FlxColorSpace.toOKLCH(b)[0]));
		return this;
	}

	public function sortByChroma():FlxColorPalette
	{
		colors.sort((a, b) -> compare(FlxColorSpace.toOKLCH(b)[1], FlxColorSpace.toOKLCH(a)[1]));
		return this;
	}

	/**
	 * Removes colors closer than `threshold` (OKLab distance) to an earlier color.
	 */
	public function dedupe(threshold:Float = 0.02):FlxColorPalette
	{
		final kept:Array<FlxColor> = [];
		for (color in colors)
		{
			var close:Bool = false;
			for (other in kept)
				if (FlxColorSpace.distance(color, other) < threshold)
				{
					close = true;
					break;
				}
			if (!close)
				kept.push(color);
		}
		colors = kept;
		return this;
	}

	/**
	 * A smooth color along the palette, `t` from 0 to 1, mixed in OKLab.
	 */
	public function sample(t:Float):FlxColor
	{
		if (colors.length == 0)
			return FlxColor.TRANSPARENT;
		if (colors.length == 1)
			return colors[0];
		final position:Float = Math.max(0, Math.min(1, t)) * (colors.length - 1);
		final index:Int = Std.int(Math.min(colors.length - 2, Math.floor(position)));
		return FlxColorSpace.mix(colors[index], colors[index + 1], position - index);
	}

	/**
	 * The palette resampled to `steps` evenly spaced colors.
	 */
	public function resample(steps:Int):FlxColorPalette
	{
		if (steps <= 1)
			return new FlxColorPalette(colors.length > 0 ? [colors[0]] : []);
		return new FlxColorPalette([for (i in 0...steps) sample(i / (steps - 1))]);
	}

	public function toHexStrings(alpha:Bool = false):Array<String>
	{
		return [for (c in colors) c.toHexString(alpha, true)];
	}

	public function toString():String
	{
		return "FlxColorPalette(" + toHexStrings().join(", ") + ")";
	}

	/**
	 * A palette from CSS colors, hex codes or names, split by commas, spaces or new lines.
	 */
	public static function parse(text:String):FlxColorPalette
	{
		final palette = new FlxColorPalette();
		final pattern = ~/((?:rgba?|hs[lvb]a?|hwb|oklch|oklab)\([^)]*\)|[#\w]+)/g;
		var rest:String = text;
		while (pattern.match(rest))
		{
			final token:String = pattern.matched(1);
			final color:Null<FlxColor> = FlxColorSpace.parseCSS(token);
			if (color != null)
				palette.add(color);
			rest = pattern.matchedRight();
		}
		return palette;
	}

	public static function complementary(base:FlxColor):FlxColorPalette
	{
		return rotations(base, [0, 180]);
	}

	public static function splitComplementary(base:FlxColor, spread:Float = 30):FlxColorPalette
	{
		return rotations(base, [0, 180 - spread, 180 + spread]);
	}

	public static function triadic(base:FlxColor):FlxColorPalette
	{
		return rotations(base, [0, 120, 240]);
	}

	public static function tetradic(base:FlxColor):FlxColorPalette
	{
		return rotations(base, [0, 90, 180, 270]);
	}

	public static function analogous(base:FlxColor, count:Int = 5, spread:Float = 30):FlxColorPalette
	{
		final half:Float = (count - 1) / 2;
		return rotations(base, [for (i in 0...count) (i - half) * spread]);
	}

	/**
	 * `count` colors around the hue wheel, starting at `base`.
	 */
	public static function wheel(base:FlxColor, count:Int = 6):FlxColorPalette
	{
		return rotations(base, [for (i in 0...count) i * 360 / Math.max(1, count)]);
	}

	/**
	 * The same hue and chroma at evenly spaced lightness, dark to light.
	 */
	public static function monochrome(base:FlxColor, count:Int = 5, minLightness:Float = 0.25, maxLightness:Float = 0.9):FlxColorPalette
	{
		final lch = FlxColorSpace.toOKLCH(base);
		final alpha:Float = base.alphaFloat;
		return new FlxColorPalette([
			for (i in 0...count)
				FlxColorSpace.fromOKLCH(minLightness + (maxLightness - minLightness) * (count <= 1 ? 0.5 : i / (count - 1)), lch[1], lch[2], alpha)
		]);
	}

	/**
	 * Darker versions of `base`, mixed toward black in OKLab. The first color is `base`.
	 */
	public static function shades(base:FlxColor, count:Int = 5, amount:Float = 0.8):FlxColorPalette
	{
		return new FlxColorPalette([for (i in 0...count) FlxColorSpace.mix(base, FlxColor.BLACK, count <= 1 ? 0 : amount * i / (count - 1))]);
	}

	/**
	 * Lighter versions of `base`, mixed toward white in OKLab. The first color is `base`.
	 */
	public static function tints(base:FlxColor, count:Int = 5, amount:Float = 0.8):FlxColorPalette
	{
		return new FlxColorPalette([for (i in 0...count) FlxColorSpace.mix(base, FlxColor.WHITE, count <= 1 ? 0 : amount * i / (count - 1))]);
	}

	/**
	 * Less saturated versions of `base`, mixed toward the gray of the same lightness.
	 */
	public static function tones(base:FlxColor, count:Int = 5, amount:Float = 1):FlxColorPalette
	{
		return new FlxColorPalette([
			for (i in 0...count)
				FlxColorSpace.adjustChroma(base, 1 - (count <= 1 ? 0 : amount * i / (count - 1)))
		]);
	}

	/**
	 * A UI scale from 50 to 950 in eleven steps, like design system palettes, built around the hue of `base`.
	 */
	public static function scale(base:FlxColor):FlxColorPalette
	{
		final lch = FlxColorSpace.toOKLCH(base);
		final lightness:Array<Float> = [0.97, 0.93, 0.87, 0.79, 0.71, 0.63, 0.55, 0.47, 0.39, 0.31, 0.23];
		return new FlxColorPalette([
			for (l in lightness)
				FlxColorSpace.fromOKLCH(l, Math.min(lch[1], FlxColorSpace.maxChroma(l, lch[2])) * (l > 0.9 ? 0.35 : 1), lch[2])
		]);
	}

	/**
	 * The main colors of an image, found with k-means in OKLab. Transparent pixels are skipped.
	 * Sorted from the most common color to the least.
	 */
	public static function fromBitmap(bitmap:BitmapData, count:Int = 5, maxSamples:Int = 4096, iterations:Int = 8):FlxColorPalette
	{
		final samples:Array<Array<Float>> = [];
		final total:Int = bitmap.width * bitmap.height;
		final step:Int = Std.int(Math.max(1, Math.sqrt(total / Math.max(1, maxSamples))));
		var y:Int = 0;
		while (y < bitmap.height)
		{
			var x:Int = 0;
			while (x < bitmap.width)
			{
				final pixel:Int = bitmap.getPixel32(x, y);
				if (((pixel >>> 24) & 0xFF) >= 128)
					samples.push(FlxColorSpace.toOKLab(FlxColor.fromInt(0xFF000000 | (pixel & 0xFFFFFF))));
				x += step;
			}
			y += step;
		}
		return fromLabSamples(samples, count, iterations);
	}

	/**
	 * The main colors of a list, found with k-means in OKLab.
	 */
	public static function fromColors(source:Array<FlxColor>, count:Int = 5, iterations:Int = 8):FlxColorPalette
	{
		return fromLabSamples([for (c in source) FlxColorSpace.toOKLab(c)], count, iterations);
	}

	static function fromLabSamples(samples:Array<Array<Float>>, count:Int, iterations:Int):FlxColorPalette
	{
		if (samples.length == 0 || count <= 0)
			return new FlxColorPalette();
		count = Std.int(Math.min(count, samples.length));
		final centers:Array<Array<Float>> = [samples[0].copy()];
		while (centers.length < count)
		{
			var farthest:Int = 0;
			var farthestDistance:Float = -1;
			for (i in 0...samples.length)
			{
				final d:Float = labDistance(samples[i], centers[nearestLab(samples[i], centers)]);
				if (d > farthestDistance)
				{
					farthestDistance = d;
					farthest = i;
				}
			}
			if (farthestDistance <= 1e-6)
				break;
			centers.push(samples[farthest].copy());
		}
		final sizes:Array<Int> = [for (_ in centers) 0];
		for (_ in 0...iterations)
		{
			final sums:Array<Array<Float>> = [for (_ in centers) [0.0, 0.0, 0.0]];
			for (i in 0...sizes.length)
				sizes[i] = 0;
			for (sample in samples)
			{
				final index:Int = nearestLab(sample, centers);
				sums[index][0] += sample[0];
				sums[index][1] += sample[1];
				sums[index][2] += sample[2];
				sizes[index]++;
			}
			var moved:Bool = false;
			for (i in 0...centers.length)
			{
				if (sizes[i] == 0)
					continue;
				final next:Array<Float> = [sums[i][0] / sizes[i], sums[i][1] / sizes[i], sums[i][2] / sizes[i]];
				if (labDistance(next, centers[i]) > 1e-4)
					moved = true;
				centers[i] = next;
			}
			if (!moved)
				break;
		}
		final order:Array<Int> = [for (i in 0...centers.length) if (sizes[i] > 0) i];
		order.sort((a, b) -> sizes[b] - sizes[a]);
		return new FlxColorPalette([for (i in order) FlxColorSpace.fromOKLab(centers[i][0], centers[i][1], centers[i][2])]);
	}

	static function rotations(base:FlxColor, angles:Array<Float>):FlxColorPalette
	{
		return new FlxColorPalette([for (angle in angles) angle == 0 ? base : FlxColorSpace.rotateHue(base, angle)]);
	}

	static function nearestLab(lab:Array<Float>, list:Array<Array<Float>>):Int
	{
		var best:Int = 0;
		var bestDistance:Float = Math.POSITIVE_INFINITY;
		for (i in 0...list.length)
		{
			final d:Float = labDistance(lab, list[i]);
			if (d < bestDistance)
			{
				bestDistance = d;
				best = i;
			}
		}
		return best;
	}

	static inline function labDistance(a:Array<Float>, b:Array<Float>):Float
	{
		final dl:Float = a[0] - b[0];
		final da:Float = a[1] - b[1];
		final db:Float = a[2] - b[2];
		return dl * dl + da * da + db * db;
	}

	static inline function spread(errors:Array<Float>, index:Int, r:Float, g:Float, b:Float, weight:Float):Void
	{
		if (index < 0 || index + 2 >= errors.length)
			return;
		errors[index] += r * weight;
		errors[index + 1] += g * weight;
		errors[index + 2] += b * weight;
	}

	static inline function clampByte(value:Int):Int
	{
		return value < 0 ? 0 : (value > 255 ? 255 : value);
	}

	static inline function compare(a:Float, b:Float):Int
	{
		return a < b ? -1 : (a > b ? 1 : 0);
	}
}
