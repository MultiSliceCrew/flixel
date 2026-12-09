package flixel.tweens;

import flixel.math.FlxMath;

/**
 * Static class with useful easer functions that can be used by tweens.
 *
 * Operation of in/out easers:
 *
 * - **in(t)**:
 *
 *       return t;
 *
 * - **out(t)**
 *
 *       return 1 - in(1 - t);
 *
 * - **inOut(t)**
 *
 *       return (t <= .5) ? in(t * 2) / 2 : out(t * 2 - 1) / 2 + .5;
 */
class FlxEase
{
	/** Easing constants */
	static var PI2:Float = Math.PI / 2;
	
	static var EL:Float = 2 * Math.PI / .45;
	static var B1:Float = 1 / 2.75;
	static var B2:Float = 2 / 2.75;
	static var B3:Float = 1.5 / 2.75;
	static var B4:Float = 2.5 / 2.75;
	static var B5:Float = 2.25 / 2.75;
	static var B6:Float = 2.625 / 2.75;
	static var ELASTIC_AMPLITUDE:Float = 1;
	static var ELASTIC_PERIOD:Float = 0.4;
	
	/** @since 4.3.0 */
	public static inline function linear(t:Float):Float
	{
		return t;
	}
	
	public static inline function quadIn(t:Float):Float
	{
		return t * t;
	}
	
	public static inline function quadOut(t:Float):Float
	{
		return -t * (t - 2);
	}
	
	public static inline function quadInOut(t:Float):Float
	{
		return t <= .5 ? t * t * 2 : 1 - (--t) * t * 2;
	}
	
	public static inline function cubeIn(t:Float):Float
	{
		return t * t * t;
	}
	
	public static inline function cubeOut(t:Float):Float
	{
		return 1 + (--t) * t * t;
	}
	
	public static inline function cubeInOut(t:Float):Float
	{
		return t <= .5 ? t * t * t * 4 : 1 + (--t) * t * t * 4;
	}
	
	public static inline function quartIn(t:Float):Float
	{
		return t * t * t * t;
	}
	
	public static inline function quartOut(t:Float):Float
	{
		return 1 - (t -= 1) * t * t * t;
	}
	
	public static inline function quartInOut(t:Float):Float
	{
		return t <= .5 ? t * t * t * t * 8 : (1 - (t = t * 2 - 2) * t * t * t) / 2 + .5;
	}
	
	public static inline function quintIn(t:Float):Float
	{
		return t * t * t * t * t;
	}
	
	public static inline function quintOut(t:Float):Float
	{
		return (t = t - 1) * t * t * t * t + 1;
	}
	
	public static inline function quintInOut(t:Float):Float
	{
		return ((t *= 2) < 1) ? (t * t * t * t * t) / 2 : ((t -= 2) * t * t * t * t + 2) / 2;
	}
	
	/** @since 4.3.0 */
	public static inline function smoothStepIn(t:Float):Float
	{
		return 2 * smoothStepInOut(t / 2);
	}
	
	/** @since 4.3.0 */
	public static inline function smoothStepOut(t:Float):Float
	{
		return 2 * smoothStepInOut(t / 2 + 0.5) - 1;
	}
	
	/** @since 4.3.0 */
	public static inline function smoothStepInOut(t:Float):Float
	{
		return t * t * (t * -2 + 3);
	}
	
	/** @since 4.3.0 */
	public static inline function smootherStepIn(t:Float):Float
	{
		return 2 * smootherStepInOut(t / 2);
	}
	
	/** @since 4.3.0 */
	public static inline function smootherStepOut(t:Float):Float
	{
		return 2 * smootherStepInOut(t / 2 + 0.5) - 1;
	}
	
	/** @since 4.3.0 */
	public static inline function smootherStepInOut(t:Float):Float
	{
		return t * t * t * (t * (t * 6 - 15) + 10);
	}
	
	public static inline function sineIn(t:Float):Float
	{
		return -Math.cos(PI2 * t) + 1;
	}
	
	public static inline function sineOut(t:Float):Float
	{
		return Math.sin(PI2 * t);
	}
	
	public static inline function sineInOut(t:Float):Float
	{
		return -Math.cos(Math.PI * t) / 2 + .5;
	}
	
	public static function bounceIn(t:Float):Float
	{
		return 1 - bounceOut(1 - t);
	}
	
	public static function bounceOut(t:Float):Float
	{
		if (t < B1)
			return 7.5625 * t * t;
		if (t < B2)
			return 7.5625 * (t - B3) * (t - B3) + .75;
		if (t < B4)
			return 7.5625 * (t - B5) * (t - B5) + .9375;
		return 7.5625 * (t - B6) * (t - B6) + .984375;
	}
	
	public static function bounceInOut(t:Float):Float
	{
		return t < 0.5 ? (1 - bounceOut(1 - 2 * t)) / 2 : (1 + bounceOut(2 * t - 1)) / 2;
	}
	
	public static inline function circIn(t:Float):Float
	{
		return -(Math.sqrt(1 - t * t) - 1);
	}
	
	public static inline function circOut(t:Float):Float
	{
		return Math.sqrt(1 - (t - 1) * (t - 1));
	}
	
	public static function circInOut(t:Float):Float
	{
		return t <= .5 ? (Math.sqrt(1 - t * t * 4) - 1) / -2 : (Math.sqrt(1 - (t * 2 - 2) * (t * 2 - 2)) + 1) / 2;
	}
	
	public static inline function expoIn(t:Float):Float
	{
		return Math.pow(2, 10 * (t - 1));
	}
	
	public static inline function expoOut(t:Float):Float
	{
		return -Math.pow(2, -10 * t) + 1;
	}
	
	public static function expoInOut(t:Float):Float
	{
		return t < .5 ? Math.pow(2, 10 * (t * 2 - 1)) / 2 : (-Math.pow(2, -10 * (t * 2 - 1)) + 2) / 2;
	}
	
	public static inline function backIn(t:Float):Float
	{
		return t * t * (2.70158 * t - 1.70158);
	}
	
	public static inline function backOut(t:Float):Float
	{
		return 1 - (--t) * (t) * (-2.70158 * t - 1.70158);
	}
	
	public static function backInOut(t:Float):Float
	{
		t *= 2;
		if (t < 1)
			return t * t * (2.70158 * t - 1.70158) / 2;
		t--;
		return (1 - (--t) * (t) * (-2.70158 * t - 1.70158)) / 2 + .5;
	}
	
	public static inline function elasticIn(t:Float):Float
	{
		return -(ELASTIC_AMPLITUDE * Math.pow(2,
			10 * (t -= 1)) * Math.sin((t - (ELASTIC_PERIOD / (2 * Math.PI) * Math.asin(1 / ELASTIC_AMPLITUDE))) * (2 * Math.PI) / ELASTIC_PERIOD));
	}
	
	public static inline function elasticOut(t:Float):Float
	{
		return (ELASTIC_AMPLITUDE * Math.pow(2,
			-10 * t) * Math.sin((t - (ELASTIC_PERIOD / (2 * Math.PI) * Math.asin(1 / ELASTIC_AMPLITUDE))) * (2 * Math.PI) / ELASTIC_PERIOD)
			+ 1);
	}
	
	public static function elasticInOut(t:Float):Float
	{
		if (t < 0.5)
		{
			return -0.5 * (Math.pow(2, 10 * (t -= 0.5)) * Math.sin((t - (ELASTIC_PERIOD / 4)) * (2 * Math.PI) / ELASTIC_PERIOD));
		}
		return Math.pow(2, -10 * (t -= 0.5)) * Math.sin((t - (ELASTIC_PERIOD / 4)) * (2 * Math.PI) / ELASTIC_PERIOD) * 0.5 + 1;
	}

	public static final names:Array<String> = ['linear', 'quadIn', 'quadOut', 'quadInOut', 'cubeIn', 'cubeOut', 'cubeInOut', 'quartIn', 'quartOut', 'quartInOut', 'quintIn', 'quintOut', 'quintInOut', 'smoothStepIn', 'smoothStepOut', 'smoothStepInOut', 'smootherStepIn', 'smootherStepOut', 'smootherStepInOut', 'sineIn', 'sineOut', 'sineInOut', 'bounceIn', 'bounceOut', 'bounceInOut', 'circIn', 'circOut', 'circInOut', 'expoIn', 'expoOut', 'expoInOut', 'backIn', 'backOut', 'backInOut', 'elasticIn', 'elasticOut', 'elasticInOut'];

	public static function cubicBezier(x1:Float, y1:Float, x2:Float, y2:Float):EaseFunction
	{
		x1 = FlxMath.bound(x1, 0, 1);
		x2 = FlxMath.bound(x2, 0, 1);
		final cx:Float = 3 * x1;
		final bx:Float = 3 * (x2 - x1) - cx;
		final ax:Float = 1 - cx - bx;
		final cy:Float = 3 * y1;
		final by:Float = 3 * (y2 - y1) - cy;
		final ay:Float = 1 - cy - by;
		function sampleX(t:Float):Float
			return ((ax * t + bx) * t + cx) * t;
		function sampleDX(t:Float):Float
			return (3 * ax * t + 2 * bx) * t + cx;
		function solve(x:Float):Float
		{
			var t:Float = x;
			for (_ in 0...8)
			{
				final error:Float = sampleX(t) - x;
				if (Math.abs(error) < 1e-6)
					return t;
				final derivative:Float = sampleDX(t);
				if (Math.abs(derivative) < 1e-6)
					break;
				t -= error / derivative;
			}
			var low:Float = 0;
			var high:Float = 1;
			t = x;
			for (_ in 0...30)
			{
				final value:Float = sampleX(t);
				if (Math.abs(value - x) < 1e-6)
					break;
				if (x > value)
					low = t;
				else
					high = t;
				t = (low + high) * 0.5;
			}
			return t;
		}
		return function(t:Float):Float
		{
			if (t <= 0)
				return 0;
			if (t >= 1)
				return 1;
			final u:Float = solve(t);
			return ((ay * u + by) * u + cy) * u;
		};
	}

	public static function steps(count:Int, jumpStart:Bool = false):EaseFunction
	{
		final total:Int = count < 1 ? 1 : count;
		return function(t:Float):Float
		{
			if (t >= 1)
				return 1;
			if (t <= 0)
				return jumpStart ? 1 / total : 0;
			final step:Float = Math.floor(t * total) + (jumpStart ? 1 : 0);
			return Math.min(step / total, 1);
		};
	}

	public static function reverse(ease:EaseFunction):EaseFunction
	{
		return function(t:Float):Float return 1 - ease(1 - t);
	}

	public static function inOut(ease:EaseFunction):EaseFunction
	{
		return function(t:Float):Float return t < 0.5 ? ease(t * 2) * 0.5 : 1 - ease((1 - t) * 2) * 0.5;
	}

	public static function chain(first:EaseFunction, second:EaseFunction, split:Float = 0.5):EaseFunction
	{
		final middle:Float = FlxMath.bound(split, 0.0001, 0.9999);
		return function(t:Float):Float
		{
			return t < middle ? first(t / middle) * 0.5 : 0.5 + second((t - middle) / (1 - middle)) * 0.5;
		};
	}

	public static function blend(a:EaseFunction, b:EaseFunction, amount:Float):EaseFunction
	{
		return function(t:Float):Float return a(t) + (b(t) - a(t)) * amount;
	}

	public static function clamp(ease:EaseFunction):EaseFunction
	{
		return function(t:Float):Float return FlxMath.bound(ease(FlxMath.bound(t, 0, 1)), 0, 1);
	}

	static function parseParametric(name:String):Null<EaseFunction>
	{
		final text:String = StringTools.replace(StringTools.trim(name).toLowerCase(), ' ', '');
		final open:Int = text.indexOf('(');
		if (open < 0 || !StringTools.endsWith(text, ')'))
			return null;
		final kind:String = StringTools.replace(StringTools.replace(text.substr(0, open), '-', ''), '_', '');
		final args:Array<String> = text.substring(open + 1, text.length - 1).split(',');
		final numbers:Array<Float> = [for (arg in args) Std.parseFloat(arg)];
		switch (kind)
		{
			case 'cubicbezier' | 'bezier':
				if (numbers.length != 4)
					return null;
				for (number in numbers)
					if (Math.isNaN(number))
						return null;
				return cubicBezier(numbers[0], numbers[1], numbers[2], numbers[3]);
			case 'steps':
				if (numbers.length < 1 || Math.isNaN(numbers[0]))
					return null;
				final start:Bool = args.length > 1 && (args[1] == 'start' || args[1] == 'jumpstart' || args[1] == 'jump-start');
				return steps(Std.int(numbers[0]), start);
			default:
				return null;
		}
	}

	public static function fromString(name:Null<String>, ?fallback:EaseFunction):EaseFunction
	{
		final result:Null<EaseFunction> = find(name);
		return result != null ? result : (fallback != null ? fallback : linear);
	}

	public static function find(name:Null<String>):Null<EaseFunction>
	{
		if (name == null)
			return null;
		final parametric:Null<EaseFunction> = parseParametric(name);
		if (parametric != null)
			return parametric;
		var key:String = StringTools.trim(name).toLowerCase();
		key = StringTools.replace(StringTools.replace(StringTools.replace(key, '_', ''), '-', ''), ' ', '');
		if (StringTools.startsWith(key, 'flxease.'))
			key = key.substr(8);
		if (StringTools.startsWith(key, 'ease'))
			key = key.substr(4);
		key = StringTools.replace(key, 'quadratic', 'quad');
		key = StringTools.replace(key, 'cubic', 'cube');
		key = StringTools.replace(key, 'quartic', 'quart');
		key = StringTools.replace(key, 'quintic', 'quint');
		key = StringTools.replace(key, 'sinusoidal', 'sine');
		key = StringTools.replace(key, 'exponential', 'expo');
		key = StringTools.replace(key, 'circular', 'circ');
		return switch (key)
		{
			case 'linear': linear;
			case 'quadin': quadIn;
			case 'quadout': quadOut;
			case 'quadinout': quadInOut;
			case 'cubein': cubeIn;
			case 'cubeout': cubeOut;
			case 'cubeinout': cubeInOut;
			case 'quartin': quartIn;
			case 'quartout': quartOut;
			case 'quartinout': quartInOut;
			case 'quintin': quintIn;
			case 'quintout': quintOut;
			case 'quintinout': quintInOut;
			case 'smoothstepin': smoothStepIn;
			case 'smoothstepout': smoothStepOut;
			case 'smoothstepinout': smoothStepInOut;
			case 'smootherstepin': smootherStepIn;
			case 'smootherstepout': smootherStepOut;
			case 'smootherstepinout': smootherStepInOut;
			case 'sinein': sineIn;
			case 'sineout': sineOut;
			case 'sineinout': sineInOut;
			case 'bouncein': bounceIn;
			case 'bounceout': bounceOut;
			case 'bounceinout': bounceInOut;
			case 'circin': circIn;
			case 'circout': circOut;
			case 'circinout': circInOut;
			case 'expoin': expoIn;
			case 'expoout': expoOut;
			case 'expoinout': expoInOut;
			case 'backin': backIn;
			case 'backout': backOut;
			case 'backinout': backInOut;
			case 'elasticin': elasticIn;
			case 'elasticout': elasticOut;
			case 'elasticinout': elasticInOut;
			case 'none' | '': linear;
			default: null;
		}
	}
}

typedef EaseFunction = Float->Float;
