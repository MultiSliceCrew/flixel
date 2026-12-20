package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;

/**
 * Draws the image with big square pixels.
 */
class FlxPixelateShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uSize;

		void main(void)
		{
			if (uSize <= 1.0)
			{
				gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
				return;
			}
			vec2 cell = uSize / openfl_TextureSize;
			vec2 coord = (floor(openfl_TextureCoordv / cell) + 0.5) * cell;
			gl_FragColor = flixel_texture2D(bitmap, coord);
		}
	")
	public function new(size:Float = 4)
	{
		super();
		this.size = size;
	}

	/**
	 * Size of each big pixel, in texture pixels. `1` or less turns it off.
	 */
	public var size(get, set):Float;

	inline function get_size():Float
		return FlxShaderUtil.getFloat(this, "uSize");

	function set_size(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uSize", value);
		return value;
	}
}
