package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;

/**
 * Changes brightness, contrast, saturation and hue. Set `saturation` to `0` for grayscale.
 * Works on sprites and as a camera shader.
 */
class FlxColorAdjustShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uBrightness;
		uniform float uContrast;
		uniform float uSaturation;
		uniform float uHue;

		vec3 shiftHue(vec3 color, float angle)
		{
			const vec3 axis = vec3(0.57735);
			float c = cos(angle);
			return color * c + cross(axis, color) * sin(angle) + axis * dot(axis, color) * (1.0 - c);
		}

		void main(void)
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			if (color.a <= 0.0)
			{
				gl_FragColor = color;
				return;
			}
			vec3 rgb = color.rgb / color.a;
			rgb = shiftHue(rgb, radians(uHue));
			float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
			rgb = mix(vec3(luma), rgb, uSaturation);
			rgb = (rgb - 0.5) * uContrast + 0.5 + uBrightness;
			gl_FragColor = vec4(clamp(rgb, 0.0, 1.0) * color.a, color.a);
		}
	")
	public function new(brightness:Float = 0, contrast:Float = 1, saturation:Float = 1, hue:Float = 0)
	{
		super();
		this.brightness = brightness;
		this.contrast = contrast;
		this.saturation = saturation;
		this.hue = hue;
	}

	/**
	 * Added to every channel, from `-1` to `1`. `0` keeps it.
	 */
	public var brightness(get, set):Float;

	inline function get_brightness():Float
		return FlxShaderUtil.getFloat(this, "uBrightness");

	function set_brightness(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uBrightness", value);
		return value;
	}

	/**
	 * `1` keeps it, `0` is flat gray, above `1` is stronger.
	 */
	public var contrast(get, set):Float;

	inline function get_contrast():Float
		return FlxShaderUtil.getFloat(this, "uContrast");

	function set_contrast(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uContrast", value);
		return value;
	}

	/**
	 * `1` keeps it, `0` is grayscale, above `1` is more colorful.
	 */
	public var saturation(get, set):Float;

	inline function get_saturation():Float
		return FlxShaderUtil.getFloat(this, "uSaturation");

	function set_saturation(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uSaturation", value);
		return value;
	}

	/**
	 * Hue rotation in degrees.
	 */
	public var hue(get, set):Float;

	inline function get_hue():Float
		return FlxShaderUtil.getFloat(this, "uHue");

	function set_hue(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uHue", value);
		return value;
	}

	/**
	 * Puts every value back to normal.
	 */
	public function reset():Void
	{
		brightness = 0;
		contrast = 1;
		saturation = 1;
		hue = 0;
	}
}
