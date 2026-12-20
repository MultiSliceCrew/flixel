package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;
import flixel.util.FlxColor;

/**
 * Draws a solid outline around the visible pixels of a sprite.
 * Give the sprite some empty space around it so the outline has room.
 */
class FlxOutlineShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uThickness;
		uniform vec4 uColor;

		void main(void)
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			vec2 offsetStep = uThickness / openfl_TextureSize;
			float around = 0.0;
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(offsetStep.x, 0.0)).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(offsetStep.x, 0.0)).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(0.0, offsetStep.y)).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(0.0, offsetStep.y)).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv + offsetStep * 0.7071).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv - offsetStep * 0.7071).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(offsetStep.x, -offsetStep.y) * 0.7071).a);
			around = max(around, flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(-offsetStep.x, offsetStep.y) * 0.7071).a);
			float edge = around * uColor.a * (1.0 - color.a);
			gl_FragColor = color + vec4(uColor.rgb * edge, edge);
		}
	")
	public function new(color:FlxColor = FlxColor.BLACK, thickness:Float = 2)
	{
		super();
		this.color = color;
		this.thickness = thickness;
	}

	/**
	 * Width of the outline in texture pixels.
	 */
	public var thickness(get, set):Float;

	inline function get_thickness():Float
		return FlxShaderUtil.getFloat(this, "uThickness");

	function set_thickness(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uThickness", value);
		return value;
	}

	/**
	 * Color of the outline, alpha included.
	 */
	public var color(default, set):FlxColor;

	function set_color(value:FlxColor):FlxColor
	{
		FlxShaderUtil.setColor(this, "uColor", value, true);
		return color = value;
	}
}
