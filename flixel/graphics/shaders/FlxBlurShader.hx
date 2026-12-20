package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;

/**
 * A cheap soft blur in one pass. Good for backgrounds behind menus.
 */
class FlxBlurShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uRadius;

		void main(void)
		{
			if (uRadius <= 0.0)
			{
				gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
				return;
			}
			vec2 offsetStep = uRadius / openfl_TextureSize;
			vec4 sum = flixel_texture2D(bitmap, openfl_TextureCoordv) * 0.2;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(offsetStep.x, 0.0)) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(offsetStep.x, 0.0)) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(0.0, offsetStep.y)) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(0.0, offsetStep.y)) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv + offsetStep * 0.7) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv - offsetStep * 0.7) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(offsetStep.x, -offsetStep.y) * 0.7) * 0.1;
			sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(-offsetStep.x, offsetStep.y) * 0.7) * 0.1;
			gl_FragColor = sum;
		}
	")
	public function new(radius:Float = 4)
	{
		super();
		this.radius = radius;
	}

	/**
	 * How far the blur reaches, in texture pixels. `0` turns it off.
	 */
	public var radius(get, set):Float;

	inline function get_radius():Float
		return FlxShaderUtil.getFloat(this, "uRadius");

	function set_radius(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uRadius", value);
		return value;
	}
}
