package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;

/**
 * Splits the red and blue channels apart, like a cheap lens or a glitch.
 */
class FlxChromaticShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uAmount;
		uniform float uAngle;

		void main(void)
		{
			vec2 shift = vec2(cos(radians(uAngle)), sin(radians(uAngle))) * uAmount / openfl_TextureSize;
			vec4 red = flixel_texture2D(bitmap, openfl_TextureCoordv + shift);
			vec4 middle = flixel_texture2D(bitmap, openfl_TextureCoordv);
			vec4 blue = flixel_texture2D(bitmap, openfl_TextureCoordv - shift);
			gl_FragColor = vec4(red.r, middle.g, blue.b, max(max(red.a, middle.a), blue.a));
		}
	")
	public function new(amount:Float = 3, angle:Float = 0)
	{
		super();
		this.amount = amount;
		this.angle = angle;
	}

	/**
	 * How far the channels move apart, in texture pixels.
	 */
	public var amount(get, set):Float;

	inline function get_amount():Float
		return FlxShaderUtil.getFloat(this, "uAmount");

	function set_amount(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uAmount", value);
		return value;
	}

	/**
	 * Direction of the split in degrees.
	 */
	public var angle(get, set):Float;

	inline function get_angle():Float
		return FlxShaderUtil.getFloat(this, "uAngle");

	function set_angle(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uAngle", value);
		return value;
	}
}
