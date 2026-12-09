package flixel.math;

import flixel.FlxG;

class FlxNoise
{
	static inline var F2:Float = 0.36602540378443865;
	static inline var G2:Float = 0.21132486540518713;

	static final GRAD2:Array<Float> = [1, 1, -1, 1, 1, -1, -1, -1, 1, 0, -1, 0, 0, 1, 0, -1];

	public var seed(default, null):Int;
	public var octaves:Int = 4;
	public var lacunarity:Float = 2;
	public var persistence:Float = 0.5;
	public var frequency:Float = 1;

	var perm:Array<Int>;

	public function new(?seed:Int)
	{
		reseed(seed != null ? seed : FlxG.random.int(0, 0x7FFFFFFF));
	}

	public function reseed(seed:Int):Void
	{
		this.seed = seed;
		final source:Array<Int> = [for (i in 0...256) i];
		var state:Int = seed == 0 ? 0x9E3779B9 : seed;
		var i = 255;
		while (i > 0)
		{
			state ^= state << 13;
			state ^= state >>> 17;
			state ^= state << 5;
			final j:Int = Std.int(Math.abs(state % (i + 1)));
			final tmp = source[i];
			source[i] = source[j];
			source[j] = tmp;
			i--;
		}
		perm = [for (k in 0...512) source[k & 255]];
	}

	public function value1D(x:Float):Float
	{
		final i0:Int = Math.floor(x);
		final t:Float = x - i0;
		final a:Float = hash(i0) / 127.5 - 1;
		final b:Float = hash(i0 + 1) / 127.5 - 1;
		return a + (b - a) * fade(t);
	}

	public function perlin1D(x:Float):Float
	{
		final i0:Int = Math.floor(x);
		final t:Float = x - i0;
		final g0:Float = (hash(i0) & 1) == 0 ? t : -t;
		final g1:Float = (hash(i0 + 1) & 1) == 0 ? t - 1 : 1 - t;
		return (g0 + (g1 - g0) * fade(t)) * 2;
	}

	public function simplex2D(x:Float, y:Float):Float
	{
		final s:Float = (x + y) * F2;
		final i:Int = Math.floor(x + s);
		final j:Int = Math.floor(y + s);
		final t:Float = (i + j) * G2;
		final x0:Float = x - (i - t);
		final y0:Float = y - (j - t);
		final i1:Int = x0 > y0 ? 1 : 0;
		final j1:Int = x0 > y0 ? 0 : 1;
		final x1:Float = x0 - i1 + G2;
		final y1:Float = y0 - j1 + G2;
		final x2:Float = x0 - 1 + 2 * G2;
		final y2:Float = y0 - 1 + 2 * G2;
		final ii:Int = i & 255;
		final jj:Int = j & 255;
		final n0 = corner(perm[ii + perm[jj]], x0, y0);
		final n1 = corner(perm[ii + i1 + perm[jj + j1]], x1, y1);
		final n2 = corner(perm[ii + 1 + perm[jj + 1]], x2, y2);
		return 70 * (n0 + n1 + n2);
	}

	public function fractal1D(x:Float):Float
	{
		var total:Float = 0;
		var amplitude:Float = 1;
		var freq:Float = frequency;
		var max:Float = 0;
		for (_ in 0...octaves)
		{
			total += perlin1D(x * freq) * amplitude;
			max += amplitude;
			amplitude *= persistence;
			freq *= lacunarity;
		}
		return max > 0 ? total / max : 0;
	}

	public function fractal2D(x:Float, y:Float):Float
	{
		var total:Float = 0;
		var amplitude:Float = 1;
		var freq:Float = frequency;
		var max:Float = 0;
		for (_ in 0...octaves)
		{
			total += simplex2D(x * freq, y * freq) * amplitude;
			max += amplitude;
			amplitude *= persistence;
			freq *= lacunarity;
		}
		return max > 0 ? total / max : 0;
	}

	public function ridged2D(x:Float, y:Float):Float
	{
		var total:Float = 0;
		var amplitude:Float = 1;
		var freq:Float = frequency;
		var max:Float = 0;
		for (_ in 0...octaves)
		{
			final n:Float = 1 - Math.abs(simplex2D(x * freq, y * freq));
			total += n * n * amplitude;
			max += amplitude;
			amplitude *= persistence;
			freq *= lacunarity;
		}
		return max > 0 ? total / max * 2 - 1 : 0;
	}

	public function shake(time:Float, ?result:FlxPoint, speed:Float = 8):FlxPoint
	{
		if (result == null)
			result = FlxPoint.get();
		return result.set(fractal1D(time * speed), fractal1D(time * speed + 97.31));
	}

	public static inline function to01(value:Float):Float
	{
		return value * 0.5 + 0.5;
	}

	inline function hash(i:Int):Int
	{
		return perm[i & 255];
	}

	static inline function fade(t:Float):Float
	{
		return t * t * t * (t * (t * 6 - 15) + 10);
	}

	static inline function corner(gradient:Int, x:Float, y:Float):Float
	{
		var t:Float = 0.5 - x * x - y * y;
		if (t < 0)
			return 0;
		final g:Int = (gradient & 7) << 1;
		t *= t;
		return t * t * (GRAD2[g] * x + GRAD2[g + 1] * y);
	}
}
