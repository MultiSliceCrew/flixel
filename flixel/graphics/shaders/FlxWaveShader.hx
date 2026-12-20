package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;

/**
 * Bends the image in a moving wave, for water, heat or dream effects.
 * The time runs by itself unless `autoTime` is `false`.
 */
class FlxWaveShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uTime;
		uniform float uAmplitude;
		uniform float uFrequency;
		uniform float uSpeed;
		uniform float uVertical;

		void main(void)
		{
			vec2 coord = openfl_TextureCoordv;
			if (uVertical > 0.5)
				coord.y += sin(coord.x * uFrequency + uTime * uSpeed) * uAmplitude / openfl_TextureSize.y;
			else
				coord.x += sin(coord.y * uFrequency + uTime * uSpeed) * uAmplitude / openfl_TextureSize.x;
			gl_FragColor = flixel_texture2D(bitmap, coord);
		}
	")
	public function new(amplitude:Float = 6, frequency:Float = 20, speed:Float = 3, vertical:Bool = false, autoTime:Bool = true)
	{
		super();
		this.amplitude = amplitude;
		this.frequency = frequency;
		this.speed = speed;
		this.vertical = vertical;
		if (autoTime)
			FlxShaderUtil.bindTime(this, "uTime");
	}

	/**
	 * How far the image moves, in texture pixels.
	 */
	public var amplitude(get, set):Float;

	inline function get_amplitude():Float
		return FlxShaderUtil.getFloat(this, "uAmplitude");

	function set_amplitude(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uAmplitude", value);
		return value;
	}

	/**
	 * How many waves fit in the image, times two pi.
	 */
	public var frequency(get, set):Float;

	inline function get_frequency():Float
		return FlxShaderUtil.getFloat(this, "uFrequency");

	function set_frequency(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uFrequency", value);
		return value;
	}

	/**
	 * How fast the wave moves.
	 */
	public var speed(get, set):Float;

	inline function get_speed():Float
		return FlxShaderUtil.getFloat(this, "uSpeed");

	function set_speed(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uSpeed", value);
		return value;
	}

	/**
	 * The wave's clock in seconds.
	 */
	public var time(get, set):Float;

	inline function get_time():Float
		return FlxShaderUtil.getFloat(this, "uTime");

	function set_time(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uTime", value);
		return value;
	}

	/**
	 * Moves the image up and down instead of left and right.
	 */
	public var vertical(get, set):Bool;

	inline function get_vertical():Bool
		return FlxShaderUtil.getFloat(this, "uVertical") > 0.5;

	function set_vertical(value:Bool):Bool
	{
		FlxShaderUtil.setFloat(this, "uVertical", value ? 1 : 0);
		return value;
	}
}
