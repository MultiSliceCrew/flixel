package flixel.graphics.tile;

import flixel.FlxCamera;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFrame.FlxFrameType;
import flixel.graphics.tile.FlxDrawBaseItem.FlxDrawItemType;
import flixel.math.FlxMatrix;
import flixel.system.FlxAssets.FlxShader;
import openfl.Vector;
import openfl.display.ShaderParameter;
import openfl.geom.ColorTransform;

#if !flash
@:access(openfl.display.BitmapData)
@:access(openfl.display3D.textures.TextureBase)
#end
class FlxDrawQuadsItem extends FlxDrawBaseItem<FlxDrawQuadsItem>
{
	/**
	 * Whether the parts of an image that have nothing to show are left out, so there are fewer pixels to blend.
	 * It needs images that were loaded by `openfl.utils.Assets`, and it leaves sprites with a shader as they are.
	 */
	public static var skipTransparent:Bool = true;
	
	/**
	 * Whether sprites with different images can share a draw call. Each one costs the processor some time, a lot of it on
	 * phones. It needs a GPU that reads at least 16 images at once, which every one with OpenGL ES 3 does.
	 */
	public static var mergeTextures:Bool = true;
	
	/**
	 * How many images can share a draw call, up to 8. It is found out on its own when it is 0: renderers that draw with the
	 * processor get 1, because they prepare the shader again for each mix of images.
	 */
	public static var textureLimit:Int = 0;
	
	#if FLX_OPENGL_AVAILABLE
	static var sharedShader:FlxMultiTextureShader = null;
	#end
	
	static inline var VERTICES_PER_QUAD = 4;
	static inline var SMALLEST_SCALE = 0.0625;
	
	var rects:Vector<Float>;
	var transforms:Vector<Float>;
	var alphas:Array<Float>;
	var colorMultipliers:Array<Float>;
	var colorOffsets:Array<Float>;
	
	/**
	 * Whether everything in it has to be of the same image and drawn whole, for cameras that read the items back.
	 */
	public var plain:Bool = false;
	
	final slotGraphics:Array<FlxGraphic> = [];
	final quadSlots:Array<Int> = [];
	final slotData:Array<Float> = [];
	var slot:Int = 0;
	
	public function new()
	{
		super();
		type = FlxDrawItemType.TILES;
		rects = new Vector<Float>();
		transforms = new Vector<Float>();
		alphas = [];
	}
	
	override public function reset():Void
	{
		super.reset();
		rects.length = 0;
		transforms.length = 0;
		alphas.resize(0);
		slotGraphics.resize(0);
		quadSlots.resize(0);
		slot = 0;
		plain = false;
		if (colorMultipliers != null)
			colorMultipliers.resize(0);
		if (colorOffsets != null)
			colorOffsets.resize(0);
	}
	
	override public function dispose():Void
	{
		super.dispose();
		rects = null;
		transforms = null;
		alphas = null;
		colorMultipliers = null;
		colorOffsets = null;
	}
	
	/**
	 * Finds out whether a sprite can go in this item, and gets ready for its quads.
	 */
	public function accepts(graphic:FlxGraphic, isColored:Bool, colorOffsets:Bool, smooth:Bool):Bool
	{
		if (slotGraphics.length == 0)
			slotGraphics.push(graphics);
			
		var index = slotGraphics.indexOf(graphic);
		if (index >= 0)
		{
			if (smooth != antialiasing)
				return false;
		}
		else
		{
			#if FLX_OPENGL_AVAILABLE
			if (plain || !mergeTextures || shader != null || smooth != antialiasing || slotGraphics.length >= slotLimit() || graphic.isDestroyed || graphic.bitmap == null
				|| graphics.bitmap == null || needsAlpha(graphic.bitmap) != needsAlpha(graphics.bitmap) || hasOwnShader(graphic) || hasOwnShader(graphics))
				return false;
				
			index = slotGraphics.length;
			slotGraphics.push(graphic);
			#else
			return false;
			#end
		}
		if ((isColored && !colored) || (colorOffsets && !hasColorOffsets))
		{
			if (plain)
				return false;
			startColors();
			colored = colored || isColored;
			hasColorOffsets = hasColorOffsets || colorOffsets;
		}
		else if (plain && (isColored != colored || colorOffsets != hasColorOffsets))
			return false;
			
		slot = index;
		return true;
	}
	
	/**
	 * Gives the quads that were added without colors the normal ones.
	 */
	function startColors():Void
	{
		if (colored || hasColorOffsets)
			return;
		if (colorMultipliers == null)
			colorMultipliers = [];
		if (colorOffsets == null)
			colorOffsets = [];
		final values = alphas.length * 4;
		for (i in colorMultipliers.length...values)
			colorMultipliers.push(1);
		for (i in colorOffsets.length...values)
			colorOffsets.push(0);
	}
	
	#if FLX_OPENGL_AVAILABLE
	static inline function needsAlpha(bitmap:openfl.display.BitmapData):Bool
	{
		return !bitmap.readable && bitmap.__texture != null && bitmap.__texture.__premultiplyAlpha;
	}
	
	static inline function hasOwnShader(graphic:FlxGraphic):Bool
	{
		@:privateAccess
		return @:bypassAccessor graphic.shader != null && Type.getClass(@:bypassAccessor graphic.shader) != FlxShader;
	}
	
	static function slotLimit():Int
	{
		if (textureLimit > 0)
			return textureLimit < FlxMultiTextureShader.SLOTS ? textureLimit : FlxMultiTextureShader.SLOTS;
		final context = FlxG.stage == null ? null : FlxG.stage.context3D;
		if (context == null || !context.isOpenGL || context.gl == null)
			return 1;
		final units:Int = context.gl.getParameter(context.gl.MAX_TEXTURE_IMAGE_UNITS);
		final renderer:String = Std.string(context.gl.getParameter(context.gl.RENDERER)).toLowerCase();
		final byProcessor = ~/llvmpipe|softpipe|swiftshader|software/.match(renderer);
		return textureLimit = units >= 16 && !byProcessor ? FlxMultiTextureShader.SLOTS : 1;
	}
	#end
	
	override public function addQuad(frame:FlxFrame, matrix:FlxMatrix, ?transform:ColorTransform):Void
	{
		final graphic = slotGraphics.length == 0 ? graphics : slotGraphics[slot];
		if (FlxGraphic.trackDrawnScale && graphic != null)
			graphic.noteDrawn((matrix.a * matrix.a + matrix.b * matrix.b) * screenScaleX, (matrix.c * matrix.c + matrix.d * matrix.d) * screenScaleY,
				antialiasing);
				
		final rect = frame.frame;
		#if FLX_OPENGL_AVAILABLE
		if (skipTransparent && !plain && shader == null && addVisibleParts(graphic, frame, rect.width, rect.height, matrix, transform))
			return;
		#end
		pushQuad(rect.x, rect.y, rect.width, rect.height, matrix, matrix.tx, matrix.ty, transform);
	}
	
	#if FLX_OPENGL_AVAILABLE
	/**
	 * Adds only the parts of a whole image that have something to draw.
	 *
	 * @return  Whether the image was added.
	 */
	function addVisibleParts(graphic:FlxGraphic, frame:FlxFrame, width:Float, height:Float, matrix:FlxMatrix, transform:ColorTransform):Bool
	{
		if (graphic == null || graphic.bitmap == null || width != graphic.width || height != graphic.height)
			return false;
			
		final area = graphic.bitmap.opaqueArea;
		if (area == null || frame.type == FlxFrameType.EMPTY || (transform != null && transform.alphaOffset != 0))
			return false;
			
		if ((matrix.a * matrix.a + matrix.b * matrix.b) * screenScaleX < SMALLEST_SCALE
			|| (matrix.c * matrix.c + matrix.d * matrix.d) * screenScaleY < SMALLEST_SCALE
			|| graphic.textureScaleX < 0.25
			|| graphic.textureScaleY < 0.25)
			return false;
			
		final parts = area.parts;
		if (matrix.b != 0 || matrix.c != 0)
		{
			if (parts.length != 4)
				return false;
		}
		var index = 0;
		while (index < parts.length)
		{
			final x = parts[index] * width;
			final y = parts[index + 1] * height;
			pushQuad(x, y, parts[index + 2] * width, parts[index + 3] * height, matrix, matrix.tx + x * matrix.a + y * matrix.c,
				matrix.ty + x * matrix.b + y * matrix.d, transform);
			index += 4;
		}
		return true;
	}
	#end
	
	function pushQuad(x:Float, y:Float, width:Float, height:Float, matrix:FlxMatrix, tx:Float, ty:Float, transform:ColorTransform):Void
	{
		var scaleX:Float = 1;
		var scaleY:Float = 1;
		if (slot > 0)
		{
			final graphic = slotGraphics[slot];
			scaleX = graphics.bitmap.width / graphic.width;
			scaleY = graphics.bitmap.height / graphic.height;
		}
		else if (graphics != null)
		{
			scaleX = graphics.textureScaleX;
			scaleY = graphics.textureScaleY;
		}
		quadSlots.push(slot);
		rects.push(x * scaleX);
		rects.push(y * scaleY);
		rects.push(width * scaleX);
		rects.push(height * scaleY);
		
		transforms.push(matrix.a / scaleX);
		transforms.push(matrix.b / scaleX);
		transforms.push(matrix.c / scaleY);
		transforms.push(matrix.d / scaleY);
		transforms.push(tx);
		transforms.push(ty);
		
		var alphaMultiplier = transform != null ? transform.alphaMultiplier : 1.0;
		for (i in 0...VERTICES_PER_QUAD)
			alphas.push(alphaMultiplier);
			
		if (colored || hasColorOffsets)
		{
			if (colorMultipliers == null)
				colorMultipliers = [];
				
			if (colorOffsets == null)
				colorOffsets = [];
				
			for (i in 0...VERTICES_PER_QUAD)
			{
				if (transform != null)
				{
					colorMultipliers.push(transform.redMultiplier);
					colorMultipliers.push(transform.greenMultiplier);
					colorMultipliers.push(transform.blueMultiplier);
					
					colorOffsets.push(transform.redOffset);
					colorOffsets.push(transform.greenOffset);
					colorOffsets.push(transform.blueOffset);
					colorOffsets.push(transform.alphaOffset);
				}
				else
				{
					colorMultipliers.push(1);
					colorMultipliers.push(1);
					colorMultipliers.push(1);
					
					colorOffsets.push(0);
					colorOffsets.push(0);
					colorOffsets.push(0);
					colorOffsets.push(0);
				}
				
				colorMultipliers.push(1);
			}
		}
	}
	
	#if !flash
	override public function render(camera:FlxCamera):Void
	{
		if (rects.length == 0)
			return;
			
		// TODO: catch this error when the dev actually messes up, not in the draw phase
		if (shader == null && graphics.isDestroyed)
			throw 'Attempted to render an invalid FlxDrawItem, did you destroy a cached sprite?';
			
		#if FLX_OPENGL_AVAILABLE
		if (slotGraphics.length > 1)
		{
			renderSlots(camera);
			return;
		}
		#end
		
		final shader = shader != null ? shader : graphics.shader;
		shader.bitmap.input = graphics.bitmap;
		shader.bitmap.filter = (camera.antialiasing || antialiasing) ? LINEAR : NEAREST;
		shader.bitmap.mipFilter = openfl.display.RenderQuality.mipFilterFor(graphics.bitmap, camera.antialiasing || antialiasing);
		shader.bitmap.blendTarget = blendTarget;
		drawWith(shader, needsPremultiply(graphics.bitmap), camera);
	}
	
	#if FLX_OPENGL_AVAILABLE
	function renderSlots(camera:FlxCamera):Void
	{
		if (sharedShader == null)
			sharedShader = new FlxMultiTextureShader();
			
		final shader = sharedShader;
		final smooth = camera.antialiasing || antialiasing;
		for (index => input in shader.slots)
		{
			final bitmap = index < slotGraphics.length ? slotGraphics[index].bitmap : graphics.bitmap;
			input.input = bitmap;
			input.filter = smooth ? LINEAR : NEAREST;
			input.mipFilter = openfl.display.RenderQuality.mipFilterFor(bitmap, smooth);
			input.wrap = CLAMP;
			input.blendTarget = blendTarget;
		}
		
		slotData.resize(quadSlots.length * VERTICES_PER_QUAD * 3);
		var at = 0;
		for (index in quadSlots)
		{
			final bitmap = slotGraphics[index].bitmap;
			final width:Float = bitmap.sourceWidth > 0 ? bitmap.sourceWidth : bitmap.width;
			final height:Float = bitmap.sourceHeight > 0 ? bitmap.sourceHeight : bitmap.height;
			for (i in 0...VERTICES_PER_QUAD)
			{
				slotData[at] = index;
				slotData[at + 1] = width;
				slotData[at + 2] = height;
				at += 3;
			}
		}
		shader.textureSlot.value = slotData;
		drawWith(shader, needsAlpha(graphics.bitmap), camera);
	}
	#end
	
	inline function needsPremultiply(bitmap:openfl.display.BitmapData):Bool
	{
		return !bitmap.readable && bitmap.__texture != null && bitmap.__texture.__premultiplyAlpha;
	}
	
	function drawWith(shader:FlxShader, premultiply:Bool, camera:FlxCamera):Void
	{
		shader.alpha.value = alphas;
		
		if (colored || hasColorOffsets)
		{
			shader.colorMultiplier.value = colorMultipliers;
			shader.colorOffset.value = colorOffsets;
		}
		else
		{
			shader.colorMultiplier.value = null;
			shader.colorOffset.value = null;
		}
		
		setParameterValue(shader.hasTransform, true);
		setParameterValue(shader.hasColorTransform, colored || hasColorOffsets);
		setParameterValue(shader.premultiplyAlpha, premultiply);
		
		camera.canvas.graphics.overrideBlendMode(blend);
		camera.canvas.graphics.beginShaderFill(shader);
		camera.canvas.graphics.drawQuads(rects, null, transforms);
		camera.canvas.graphics.endFill();
		super.render(camera);
	}
	
	inline function setParameterValue(parameter:ShaderParameter<Bool>, value:Bool):Void
	{
		if (parameter.value == null)
			parameter.value = [];
		parameter.value[0] = value;
	}
	#end
}
