package flixel.util;

import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteTools;

/**
 * Builds sprites with chained calls.
 *
 * ```haxe
 * var bf = FlxSpriteBuilder.at(100, 200)
 * 	.atlas('assets/images/BOYFRIEND')
 * 	.prefix('idle', 'BF idle dance', 24, true)
 * 	.prefix('hey', 'BF HEY!!')
 * 	.play('idle')
 * 	.scale(0.9)
 * 	.build();
 * ```
 *
 * The same steps can be applied to an existing sprite (or a subclass of `FlxSprite`) with `apply()`.
 */
class FlxSpriteBuilder
{
	var steps:Array<FlxSprite->Void> = [];

	var startX:Float = 0;

	var startY:Float = 0;

	public function new(x:Float = 0, y:Float = 0)
	{
		startX = x;
		startY = y;
	}

	/**
	 * Starts building a sprite at a position.
	 */
	public static inline function at(x:Float = 0, y:Float = 0):FlxSpriteBuilder
	{
		return new FlxSpriteBuilder(x, y);
	}

	/**
	 * Adds a custom step.
	 */
	public function step(callback:FlxSprite->Void):FlxSpriteBuilder
	{
		if (callback != null)
			steps.push(callback);
		return this;
	}

	public function image(asset:FlxGraphicAsset, animated:Bool = false, frameWidth:Int = 0, frameHeight:Int = 0):FlxSpriteBuilder
	{
		return step(sprite -> sprite.loadGraphic(asset, animated, frameWidth, frameHeight));
	}

	/**
	 * Loads an atlas, finding the `.xml`, `.json` or `.txt` file next to the image.
	 */
	public function atlas(image:String):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.loadAtlas(sprite, image));
	}

	/**
	 * Loads several atlases into one sprite.
	 */
	public function atlases(images:Array<String>):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.loadAtlases(sprite, images));
	}

	public function grid(image:FlxGraphicAsset, frameWidth:Int, frameHeight:Int, spacingX:Int = 0, spacingY:Int = 0):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.loadGrid(sprite, image, frameWidth, frameHeight, spacingX, spacingY));
	}

	public function rect(width:Int, height:Int, color:FlxColor = FlxColor.WHITE):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.makeRect(sprite, width, height, color));
	}

	public function roundRect(width:Int, height:Int, radius:Float, color:FlxColor = FlxColor.WHITE, ?outlineColor:FlxColor,
			outlineThickness:Float = 0):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.makeRoundRect(sprite, width, height, radius, color, outlineColor, outlineThickness));
	}

	public function circle(radius:Int, color:FlxColor = FlxColor.WHITE, ?outlineColor:FlxColor, outlineThickness:Float = 0):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.makeCircle(sprite, radius, color, outlineColor, outlineThickness));
	}

	public function gradient(width:Int, height:Int, colors:Array<FlxColor>, rotation:Int = 90):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.makeGradient(sprite, width, height, colors, rotation));
	}

	/**
	 * Adds an animation from an atlas prefix.
	 */
	public function prefix(name:String, prefix:String, fps:Float = 24, loop:Bool = false, flipX:Bool = false, flipY:Bool = false):FlxSpriteBuilder
	{
		return step(sprite -> sprite.animation.addByPrefix(name, prefix, fps, loop, flipX, flipY));
	}

	/**
	 * Adds an animation from some frames of an atlas prefix.
	 */
	public function indices(name:String, prefix:String, indices:Array<Int>, fps:Float = 24, loop:Bool = false, postfix:String = ''):FlxSpriteBuilder
	{
		return step(sprite -> sprite.animation.addByIndices(name, prefix, indices, postfix, fps, loop));
	}

	/**
	 * Adds an animation from frame numbers of a grid.
	 */
	public function frames(name:String, frames:Array<Int>, fps:Float = 24, loop:Bool = false):FlxSpriteBuilder
	{
		return step(sprite -> sprite.animation.add(name, frames, fps, loop));
	}

	public function animations(list:Array<FlxAnimationDef>):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.addAnimations(sprite, list));
	}

	/**
	 * Adds an animation for every frame prefix of the atlas.
	 */
	public function allAnimations(fps:Float = 24, loop:Bool = false):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.addAllAnimations(sprite, fps, loop));
	}

	public function play(name:String, force:Bool = false):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.playIfExists(sprite, name, force));
	}

	public function position(x:Float, y:Float):FlxSpriteBuilder
	{
		return step(sprite -> sprite.setPosition(x, y));
	}

	public function scale(x:Float, ?y:Float, updateHitbox:Bool = true):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.scaleTo(sprite, x, y, updateHitbox));
	}

	public function size(width:Float, height:Float = 0):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.sizeTo(sprite, width, height));
	}

	public function fit(width:Float, height:Float, mode:FlxFitMode = CONTAIN):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.fitTo(sprite, width, height, mode));
	}

	public function center(axes:FlxAxes = XY):FlxSpriteBuilder
	{
		return step(sprite -> sprite.screenCenter(axes));
	}

	public function anchor(x:Float, y:Float, anchorX:Float = 0.5, anchorY:Float = 0.5):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.anchorAt(sprite, x, y, anchorX, anchorY));
	}

	public function align(?horizontal:FlxHorizontalAlign, ?vertical:FlxVerticalAlign, padding:Float = 0):FlxSpriteBuilder
	{
		return step(sprite -> FlxSpriteTools.alignToScreen(sprite, horizontal, vertical, padding));
	}

	public function scroll(x:Float, ?y:Float):FlxSpriteBuilder
	{
		return step(sprite -> sprite.scrollFactor.set(x, y ?? x));
	}

	public function fixed():FlxSpriteBuilder
	{
		return scroll(0, 0);
	}

	public function color(value:FlxColor):FlxSpriteBuilder
	{
		return step(sprite -> sprite.color = value);
	}

	public function alpha(value:Float):FlxSpriteBuilder
	{
		return step(sprite -> sprite.alpha = value);
	}

	public function angle(value:Float):FlxSpriteBuilder
	{
		return step(sprite -> sprite.angle = value);
	}

	public function flip(x:Bool = true, y:Bool = false):FlxSpriteBuilder
	{
		return step(sprite ->
		{
			sprite.flipX = x;
			sprite.flipY = y;
		});
	}

	public function antialiasing(value:Bool = true):FlxSpriteBuilder
	{
		return step(sprite -> sprite.antialiasing = value);
	}

	public function visible(value:Bool):FlxSpriteBuilder
	{
		return step(sprite -> sprite.visible = value);
	}

	public function origin(x:Float, y:Float):FlxSpriteBuilder
	{
		return step(sprite -> sprite.origin.set(x, y));
	}

	public function offset(x:Float, y:Float):FlxSpriteBuilder
	{
		return step(sprite -> sprite.offset.set(x, y));
	}

	public function blend(value:openfl.display.BlendMode):FlxSpriteBuilder
	{
		return step(sprite -> sprite.blend = value);
	}

	public function updateHitbox():FlxSpriteBuilder
	{
		return step(sprite -> sprite.updateHitbox());
	}

	/**
	 * Runs every step on a sprite.
	 */
	public function apply<T:FlxSprite>(sprite:T):T
	{
		for (callback in steps)
			callback(sprite);
		return sprite;
	}

	/**
	 * Creates a new `FlxSprite` and runs every step on it.
	 */
	public function build():FlxSprite
	{
		return apply(new FlxSprite(startX, startY));
	}

	/**
	 * Builds the sprite and adds it to a group or state.
	 */
	public function buildInto(group:FlxTypedGroup<Dynamic>):FlxSprite
	{
		final sprite:FlxSprite = build();
		group.add(sprite);
		return sprite;
	}

	/**
	 * Copies the builder so it can be used for similar sprites.
	 */
	public function copy():FlxSpriteBuilder
	{
		final result:FlxSpriteBuilder = new FlxSpriteBuilder(startX, startY);
		result.steps = steps.copy();
		return result;
	}
}
