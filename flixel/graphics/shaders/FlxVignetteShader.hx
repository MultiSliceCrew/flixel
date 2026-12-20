package flixel.graphics.shaders;

import flixel.graphics.FlxShaderUtil;
import flixel.system.FlxAssets.FlxShader;
import flixel.util.FlxColor;

/**
 * Darkens the edges. Best used as a camera shader.
 */
class FlxVignetteShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform float uStrength;
		uniform float uRadius;
		uniform float uSoftness;
		uniform vec3 uColor;

		void main(void)
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			float distanceToMiddle = distance(openfl_TextureCoordv, vec2(0.5));
			float inside = smoothstep(uRadius, uRadius - max(uSoftness, 0.001), distanceToMiddle);
			float amount = (1.0 - inside) * uStrength;
			gl_FragColor = vec4(mix(color.rgb, uColor * color.a, amount), color.a);
		}
	")
	public function new(strength:Float = 0.6, radius:Float = 0.75, softness:Float = 0.45, color:FlxColor = FlxColor.BLACK)
	{
		super();
		this.strength = strength;
		this.radius = radius;
		this.softness = softness;
		this.color = color;
	}

	/**
	 * How dark the edges get, from `0` to `1`.
	 */
	public var strength(get, set):Float;

	inline function get_strength():Float
		return FlxShaderUtil.getFloat(this, "uStrength");

	function set_strength(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uStrength", value);
		return value;
	}

	/**
	 * Distance from the middle where the darkening ends, `0.5` reaches the sides.
	 */
	public var radius(get, set):Float;

	inline function get_radius():Float
		return FlxShaderUtil.getFloat(this, "uRadius");

	function set_radius(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uRadius", value);
		return value;
	}

	/**
	 * Width of the fade between the clear middle and the dark edges.
	 */
	public var softness(get, set):Float;

	inline function get_softness():Float
		return FlxShaderUtil.getFloat(this, "uSoftness");

	function set_softness(value:Float):Float
	{
		FlxShaderUtil.setFloat(this, "uSoftness", value);
		return value;
	}

	/**
	 * Color of the edges.
	 */
	public var color(default, set):FlxColor;

	function set_color(value:FlxColor):FlxColor
	{
		FlxShaderUtil.setColor(this, "uColor", value, false);
		return color = value;
	}
}
