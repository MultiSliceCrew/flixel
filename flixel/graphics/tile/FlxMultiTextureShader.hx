package flixel.graphics.tile;

import openfl.display.BitmapData;
import openfl.display.ShaderInput;

/**
 * Draws sprites of up to `SLOTS` images at once. `FlxDrawQuadsItem` uses it when sprites that follow each other don't share
 * their image, so the processor has far fewer draw calls to prepare.
 */
class FlxMultiTextureShader extends FlxGraphicsShader
{
	public static inline var SLOTS:Int = 8;
	
	/**
	 * The samplers of the images, in the order of their slots.
	 */
	public var slots(default, null):Array<ShaderInput<BitmapData>>;
	
	@:glVertexHeader("
		attribute vec3 textureSlot;
		varying vec3 textureSlotv;
	", true)
	@:glVertexBody("
		textureSlotv = textureSlot;
	", true)
	@:glFragmentSource("
		#pragma header

		varying vec3 textureSlotv;

		uniform sampler2D bitmap1;
		uniform sampler2D bitmap2;
		uniform sampler2D bitmap3;
		uniform sampler2D bitmap4;
		uniform sampler2D bitmap5;
		uniform sampler2D bitmap6;
		uniform sampler2D bitmap7;

		vec4 flixel_sampleSlot(vec2 coord)
		{
			float slot = textureSlotv.x;
			vec2 size = textureSlotv.yz;

			if (slot < 3.5)
			{
				if (slot < 1.5)
				{
					if (slot < 0.5) return openfl_sampleSized(bitmap, coord, size);
					return openfl_sampleSized(bitmap1, coord, size);
				}
				if (slot < 2.5) return openfl_sampleSized(bitmap2, coord, size);
				return openfl_sampleSized(bitmap3, coord, size);
			}
			if (slot < 5.5)
			{
				if (slot < 4.5) return openfl_sampleSized(bitmap4, coord, size);
				return openfl_sampleSized(bitmap5, coord, size);
			}
			if (slot < 6.5) return openfl_sampleSized(bitmap6, coord, size);
			return openfl_sampleSized(bitmap7, coord, size);
		}

		void main(void)
		{
			gl_FragColor = openfl_applyBlend(flixel_colorize(flixel_sampleSlot(openfl_TextureCoordv)));
		}
	", true)
	public function new()
	{
		super();
		slots = [bitmap, bitmap1, bitmap2, bitmap3, bitmap4, bitmap5, bitmap6, bitmap7];
	}
}
