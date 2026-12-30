package flixel.util;

import flixel.FlxCamera;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxAtlasParser;
import flixel.graphics.frames.FlxFramesCollection;
import flixel.graphics.frames.FlxTileFrames;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxAxes;
import flixel.util.FlxColor;
import flixel.util.FlxHorizontalAlign;
import flixel.util.FlxVerticalAlign;
import openfl.display.BitmapData;

using StringTools;

enum FlxFitMode
{
	/**
	 * Scales the sprite so it fits inside the area and keeps its aspect ratio.
	 */
	CONTAIN;

	/**
	 * Scales the sprite so it covers the whole area and keeps its aspect ratio.
	 */
	COVER;

	/**
	 * Scales the sprite to the exact size of the area, ignoring the aspect ratio.
	 */
	STRETCH;

	/**
	 * Scales the sprite so its width matches the area.
	 */
	WIDTH;

	/**
	 * Scales the sprite so its height matches the area.
	 */
	HEIGHT;

	/**
	 * Keeps the current scale.
	 */
	NONE;
}

/**
 * Describes an animation for `FlxSpriteTools.addAnimations()`.
 * Use `prefix` for atlas animations, add `indices` to pick frames of a prefix,
 * or use `frames` for frame indices of a grid.
 */
typedef FlxAnimationDef =
{
	var name:String;
	@:optional var prefix:String;
	@:optional var indices:Array<Int>;
	@:optional var postfix:String;
	@:optional var frames:Array<Int>;
	@:optional var frameNames:Array<String>;
	@:optional var fps:Float;
	@:optional var loop:Bool;
	@:optional var flipX:Bool;
	@:optional var flipY:Bool;
}

/**
 * Helpers for laying out, loading and animating sprites.
 * Every function returns the sprite so calls can be chained,
 * and they can be used as static extensions with `using flixel.util.FlxSpriteTools;`.
 */
class FlxSpriteTools
{
	static var shapeCount:Int = 0;

	/**
	 * Scales a sprite to fit an area.
	 *
	 * @param sprite The sprite to scale.
	 * @param width The width of the area.
	 * @param height The height of the area.
	 * @param mode How the sprite should fit.
	 * @param updateHitbox Whether to update the hitbox after scaling.
	 */
	public static function fitTo<T:FlxSprite>(sprite:T, width:Float, height:Float, mode:FlxFitMode = CONTAIN, updateHitbox:Bool = true):T
	{
		if (sprite == null || sprite.frameWidth <= 0 || sprite.frameHeight <= 0)
			return sprite;
		final scaleX:Float = width / sprite.frameWidth;
		final scaleY:Float = height / sprite.frameHeight;
		switch (mode)
		{
			case CONTAIN:
				final scale:Float = Math.min(scaleX, scaleY);
				sprite.scale.set(scale, scale);
			case COVER:
				final scale:Float = Math.max(scaleX, scaleY);
				sprite.scale.set(scale, scale);
			case STRETCH:
				sprite.scale.set(scaleX, scaleY);
			case WIDTH:
				sprite.scale.set(scaleX, scaleX);
			case HEIGHT:
				sprite.scale.set(scaleY, scaleY);
			case NONE:
		}
		if (updateHitbox)
			sprite.updateHitbox();
		return sprite;
	}

	/**
	 * Scales a sprite to fit an area and centers it inside the area.
	 */
	public static function fitInto<T:FlxSprite>(sprite:T, x:Float, y:Float, width:Float, height:Float, mode:FlxFitMode = CONTAIN):T
	{
		fitTo(sprite, width, height, mode, true);
		return centerIn(sprite, x, y, width, height);
	}

	/**
	 * Sets the scale of a sprite.
	 *
	 * @param scaleY The vertical scale, or the same as `scaleX` when left out.
	 */
	public static function scaleTo<T:FlxSprite>(sprite:T, scaleX:Float, ?scaleY:Float, updateHitbox:Bool = true):T
	{
		sprite.scale.set(scaleX, scaleY ?? scaleX);
		if (updateHitbox)
			sprite.updateHitbox();
		return sprite;
	}

	/**
	 * Resizes a sprite to an exact size in pixels.
	 * Pass `0` for one side to keep the aspect ratio.
	 */
	public static function sizeTo<T:FlxSprite>(sprite:T, width:Float, height:Float = 0, updateHitbox:Bool = true):T
	{
		sprite.setGraphicSize(width, height);
		if (updateHitbox)
			sprite.updateHitbox();
		return sprite;
	}

	/**
	 * Centers an object inside an area.
	 */
	public static function centerIn<T:FlxObject>(object:T, x:Float, y:Float, width:Float, height:Float, axes:FlxAxes = XY):T
	{
		if (axes.x)
			object.x = x + (width - object.width) / 2;
		if (axes.y)
			object.y = y + (height - object.height) / 2;
		return object;
	}

	/**
	 * Centers an object on another object.
	 */
	public static function centerOn<T:FlxObject>(object:T, target:FlxObject, axes:FlxAxes = XY):T
	{
		return centerIn(object, target.x, target.y, target.width, target.height, axes);
	}

	/**
	 * Places an object so that a point of it lands on a position.
	 *
	 * @param anchorX The horizontal point of the object, from `0` (left) to `1` (right).
	 * @param anchorY The vertical point of the object, from `0` (top) to `1` (bottom).
	 */
	public static function anchorAt<T:FlxObject>(object:T, x:Float, y:Float, anchorX:Float = 0.5, anchorY:Float = 0.5):T
	{
		object.x = x - object.width * anchorX;
		object.y = y - object.height * anchorY;
		return object;
	}

	/**
	 * Aligns an object to another object.
	 *
	 * @param horizontal The horizontal alignment, or `null` to keep the x position.
	 * @param vertical The vertical alignment, or `null` to keep the y position.
	 * @param outside Whether to place the object next to the target instead of inside it.
	 * @param padding The space between the edges.
	 */
	public static function alignTo<T:FlxObject>(object:T, target:FlxObject, ?horizontal:FlxHorizontalAlign, ?vertical:FlxVerticalAlign, outside:Bool = false,
			padding:Float = 0):T
	{
		if (horizontal != null)
		{
			object.x = switch (horizontal)
			{
				case LEFT: outside ? target.x - object.width - padding : target.x + padding;
				case CENTER: target.x + (target.width - object.width) / 2;
				case RIGHT: outside ? target.x + target.width + padding : target.x + target.width - object.width - padding;
			}
		}
		if (vertical != null)
		{
			object.y = switch (vertical)
			{
				case TOP: outside ? target.y - object.height - padding : target.y + padding;
				case CENTER: target.y + (target.height - object.height) / 2;
				case BOTTOM: outside ? target.y + target.height + padding : target.y + target.height - object.height - padding;
			}
		}
		return object;
	}

	/**
	 * Aligns an object inside the game screen.
	 */
	public static function alignToScreen<T:FlxObject>(object:T, ?horizontal:FlxHorizontalAlign, ?vertical:FlxVerticalAlign, padding:Float = 0):T
	{
		final screen:FlxObject = new FlxObject(0, 0, FlxG.width, FlxG.height);
		alignTo(object, screen, horizontal, vertical, false, padding);
		screen.destroy();
		return object;
	}

	/**
	 * Lays out objects in a row or a column.
	 *
	 * @param objects The objects to place.
	 * @param x The position of the first object.
	 * @param y The position of the first object.
	 * @param spacing The space between objects.
	 * @param vertical Whether to stack them in a column.
	 */
	public static function stack<T:FlxObject>(objects:Array<T>, x:Float, y:Float, spacing:Float = 0, vertical:Bool = false):Array<T>
	{
		var position:Float = vertical ? y : x;
		for (object in objects)
		{
			if (object == null)
				continue;
			if (vertical)
			{
				object.setPosition(x, position);
				position += object.height + spacing;
			}
			else
			{
				object.setPosition(position, y);
				position += object.width + spacing;
			}
		}
		return objects;
	}

	/**
	 * Lays out objects in a grid.
	 *
	 * @param columns How many objects go in each row.
	 * @param cellWidth The width of each cell, or `0` to use the widest object.
	 * @param cellHeight The height of each cell, or `0` to use the tallest object.
	 * @param center Whether to center each object inside its cell.
	 */
	public static function grid<T:FlxObject>(objects:Array<T>, x:Float, y:Float, columns:Int, cellWidth:Float = 0, cellHeight:Float = 0, spacingX:Float = 0,
			spacingY:Float = 0, center:Bool = true):Array<T>
	{
		if (columns < 1)
			columns = 1;
		var width:Float = cellWidth;
		var height:Float = cellHeight;
		for (object in objects)
		{
			if (object == null)
				continue;
			if (cellWidth <= 0)
				width = Math.max(width, object.width);
			if (cellHeight <= 0)
				height = Math.max(height, object.height);
		}
		for (index in 0...objects.length)
		{
			final object:Null<T> = objects[index];
			if (object == null)
				continue;
			final cellX:Float = x + (index % columns) * (width + spacingX);
			final cellY:Float = y + Std.int(index / columns) * (height + spacingY);
			if (center)
				centerIn(object, cellX, cellY, width, height);
			else
				object.setPosition(cellX, cellY);
		}
		return objects;
	}

	/**
	 * Rounds the position of a sprite to whole pixels.
	 */
	public static function snapToPixels<T:FlxObject>(object:T):T
	{
		object.x = Math.round(object.x);
		object.y = Math.round(object.y);
		return object;
	}

	/**
	 * Sets the color and alpha of a sprite.
	 */
	public static function tint<T:FlxSprite>(sprite:T, color:FlxColor, ?alpha:Float):T
	{
		sprite.color = color;
		if (alpha != null)
			sprite.alpha = alpha;
		return sprite;
	}

	/**
	 * Makes a sprite stay on the screen when the camera moves.
	 */
	public static function fixed<T:FlxSprite>(sprite:T):T
	{
		sprite.scrollFactor.set(0, 0);
		return sprite;
	}

	/**
	 * Gives a sprite a new unique rectangle graphic.
	 */
	public static function makeRect<T:FlxSprite>(sprite:T, width:Int, height:Int, color:FlxColor = FlxColor.WHITE):T
	{
		sprite.makeGraphic(Std.int(Math.max(1, width)), Std.int(Math.max(1, height)), color, true, nextKey('rect'));
		return sprite;
	}

	/**
	 * Gives a sprite a rectangle graphic with rounded corners.
	 */
	public static function makeRoundRect<T:FlxSprite>(sprite:T, width:Int, height:Int, radius:Float, color:FlxColor = FlxColor.WHITE, ?outlineColor:FlxColor,
			outlineThickness:Float = 0):T
	{
		width = Std.int(Math.max(1, width));
		height = Std.int(Math.max(1, height));
		sprite.makeGraphic(width, height, FlxColor.TRANSPARENT, true, nextKey('roundrect'));
		final inset:Float = outlineColor != null ? outlineThickness / 2 : 0;
		final style:Null<FlxSpriteUtil.LineStyle> = outlineColor != null && outlineThickness > 0 ? {color: outlineColor, thickness: outlineThickness} : null;
		FlxSpriteUtil.drawRoundRect(sprite, inset, inset, width - inset * 2, height - inset * 2, radius * 2, radius * 2, color, style);
		return sprite;
	}

	/**
	 * Gives a sprite a circle graphic.
	 */
	public static function makeCircle<T:FlxSprite>(sprite:T, radius:Int, color:FlxColor = FlxColor.WHITE, ?outlineColor:FlxColor, outlineThickness:Float = 0):T
	{
		final size:Int = Std.int(Math.max(1, radius * 2));
		sprite.makeGraphic(size, size, FlxColor.TRANSPARENT, true, nextKey('circle'));
		final style:Null<FlxSpriteUtil.LineStyle> = outlineColor != null && outlineThickness > 0 ? {color: outlineColor, thickness: outlineThickness} : null;
		FlxSpriteUtil.drawCircle(sprite, size / 2, size / 2, radius - (style != null ? outlineThickness / 2 : 0), color, style);
		return sprite;
	}

	/**
	 * Gives a sprite a gradient graphic.
	 *
	 * @param rotation The direction of the gradient in degrees, `90` goes from top to bottom.
	 */
	public static function makeGradient<T:FlxSprite>(sprite:T, width:Int, height:Int, colors:Array<FlxColor>, rotation:Int = 90, chunkSize:Int = 1):T
	{
		final bitmap:BitmapData = FlxGradient.createGradientBitmapData(Std.int(Math.max(1, width)), Std.int(Math.max(1, height)), colors, chunkSize, rotation);
		sprite.loadGraphic(FlxGraphic.fromBitmapData(bitmap, false, nextKey('gradient')));
		return sprite;
	}

	static function nextKey(kind:String):String
	{
		shapeCount++;
		return 'FlxSpriteTools_${kind}_$shapeCount';
	}

	/**
	 * Loads an atlas into a sprite, finding the description file next to the image.
	 * Supports Sparrow and TexturePacker (`.xml`), TexturePacker and Aseprite (`.json`), Sprite Sheet Packer (`.txt`),
	 * LibGDX and Spine (`.atlas`) and Cocos2d (`.plist`) atlases. The format is recognized by the contents.
	 * When no description is found, the image is loaded as a single frame.
	 *
	 * @param image The path of the image, with or without the `.png` extension.
	 */
	public static function loadAtlas<T:FlxSprite>(sprite:T, image:String):T
	{
		final frames:Null<FlxFramesCollection> = atlasFrames(image);
		if (frames != null)
			sprite.frames = frames;
		else
			sprite.loadGraphic(withExtension(image, 'png'));
		return sprite;
	}

	/**
	 * Loads several atlases into one sprite, so its animations can use frames from all of them.
	 */
	public static function loadAtlases<T:FlxSprite>(sprite:T, images:Array<String>):T
	{
		var combined:Null<FlxAtlasFrames> = null;
		for (image in images)
		{
			final frames:Null<FlxFramesCollection> = atlasFrames(image);
			if (frames == null || !(frames is FlxAtlasFrames))
				continue;
			if (combined == null)
				combined = cast frames;
			else
				combined = combined.concat(cast frames, false);
		}
		if (combined != null)
			sprite.frames = combined;
		return sprite;
	}

	/**
	 * Splits an image into frames of the same size.
	 */
	public static function loadGrid<T:FlxSprite>(sprite:T, image:FlxGraphicAsset, frameWidth:Int, frameHeight:Int, spacingX:Int = 0, spacingY:Int = 0):T
	{
		final graphic:Null<FlxGraphic> = FlxG.bitmap.add(image);
		if (graphic == null)
			return sprite;
		final spacing:Null<FlxPoint> = spacingX != 0 || spacingY != 0 ? FlxPoint.get(spacingX, spacingY) : null;
		sprite.frames = FlxTileFrames.fromGraphic(graphic, FlxPoint.get(frameWidth, frameHeight), null, spacing);
		return sprite;
	}

	/**
	 * Loads the frames of an atlas, finding the description file next to the image.
	 */
	public static function atlasFrames(image:String):Null<FlxFramesCollection>
	{
		if (image == null || image.length == 0)
			return null;
		final base:String = withoutExtension(image);
		final png:String = '$base.png';
		if (!assetExists(png))
			return null;
		for (extension in ['xml', 'json', 'txt', 'atlas', 'plist'])
		{
			if (!assetExists('$base.$extension'))
				continue;
			final frames = FlxAtlasFrames.fromText(png, '$base.$extension');
			if (frames != null)
				return frames;
		}
		return null;
	}

	static function assetExists(path:String):Bool
	{
		return FlxG.assets.exists(path);
	}

	static function withoutExtension(path:String):String
	{
		for (extension in ['.png', '.xml', '.json', '.txt', '.atlas', '.plist'])
		{
			if (path.endsWith(extension))
				return path.substr(0, path.length - extension.length);
		}
		return path;
	}

	static function withExtension(path:String, extension:String):String
	{
		return path.endsWith('.$extension') ? path : '${withoutExtension(path)}.$extension';
	}

	/**
	 * Adds many animations at once.
	 */
	public static function addAnimations<T:FlxSprite>(sprite:T, animations:Array<FlxAnimationDef>):T
	{
		for (animation in animations)
			addAnimation(sprite, animation);
		return sprite;
	}

	/**
	 * Adds an animation from a description.
	 */
	public static function addAnimation<T:FlxSprite>(sprite:T, animation:FlxAnimationDef):T
	{
		if (animation == null || animation.name == null)
			return sprite;
		final fps:Float = animation.fps ?? 24;
		final loop:Bool = animation.loop ?? false;
		final flipX:Bool = animation.flipX ?? false;
		final flipY:Bool = animation.flipY ?? false;
		if (animation.frames != null)
			sprite.animation.add(animation.name, animation.frames, fps, loop, flipX, flipY);
		else if (animation.frameNames != null)
			sprite.animation.addByNames(animation.name, animation.frameNames, fps, loop, flipX, flipY);
		else if (animation.prefix != null && animation.indices != null && animation.indices.length > 0)
			sprite.animation.addByIndices(animation.name, animation.prefix, animation.indices, animation.postfix ?? '', fps, loop, flipX, flipY);
		else if (animation.prefix != null)
			sprite.animation.addByPrefix(animation.name, animation.prefix, fps, loop, flipX, flipY);
		return sprite;
	}

	/**
	 * Adds an animation for every frame prefix of the sprite's atlas.
	 * For example, frames named `idle0000` to `idle0010` become the animation `idle`.
	 *
	 * @param play The animation to play afterwards, or the first one when left out.
	 */
	public static function addAllAnimations<T:FlxSprite>(sprite:T, fps:Float = 24, loop:Bool = false, ?play:String):T
	{
		final prefixes:Array<String> = framePrefixes(sprite.frames);
		final names:Map<String, Array<String>> = [];
		if (sprite.frames != null)
			for (frame in sprite.frames.frames)
				if (frame != null && frame.name != null)
				{
					final prefix:String = prefixOf(frame.name);
					if (!names.exists(prefix))
						names.set(prefix, []);
					names.get(prefix).push(frame.name);
				}
		for (prefix in prefixes)
		{
			if (sprite.animation.exists(prefix))
				continue;
			final own:Array<String> = names.get(prefix);
			own.sort(FlxAtlasParser.naturalOrder);
			sprite.animation.addByNames(prefix, own, fps, loop);
		}
		final first:Null<String> = play ?? prefixes[0];
		if (first != null && sprite.animation.exists(first))
			sprite.animation.play(first);
		return sprite;
	}

	/**
	 * Lists the frame prefixes of a frame collection, without the frame numbers at the end.
	 */
	public static function framePrefixes(frames:Null<FlxFramesCollection>):Array<String>
	{
		final result:Array<String> = [];
		if (frames == null)
			return result;
		for (frame in frames.frames)
		{
			if (frame == null || frame.name == null)
				continue;
			final prefix:String = prefixOf(frame.name);
			if (prefix.length > 0 && !result.contains(prefix))
				result.push(prefix);
		}
		return result;
	}

	static final digits:EReg = ~/[\s_-]*\d+$/;

	static function prefixOf(name:String):String
	{
		return digits.replace(withoutExtension(name), '');
	}

	/**
	 * Plays an animation only when it exists.
	 *
	 * @return Whether the animation exists.
	 */
	public static function playIfExists(sprite:FlxSprite, name:String, force:Bool = false, reversed:Bool = false, frame:Int = 0):Bool
	{
		if (sprite == null || sprite.animation == null || !sprite.animation.exists(name))
			return false;
		sprite.animation.play(name, force, reversed, frame);
		return true;
	}

	/**
	 * Plays the first animation of a list that exists.
	 *
	 * @return The name of the animation that played, or `null`.
	 */
	public static function playFirst(sprite:FlxSprite, names:Array<String>, force:Bool = false):Null<String>
	{
		for (name in names)
		{
			if (playIfExists(sprite, name, force))
				return name;
		}
		return null;
	}

	/**
	 * Gets the name of the animation that is playing, or `null`.
	 */
	public static function currentAnimation(sprite:FlxSprite):Null<String>
	{
		return sprite?.animation?.curAnim?.name;
	}

	/**
	 * Whether the current animation has finished.
	 */
	public static function animationFinished(sprite:FlxSprite):Bool
	{
		return sprite?.animation?.curAnim == null || sprite.animation.curAnim.finished;
	}

	/**
	 * Gets the area a sprite covers on the screen of a camera.
	 */
	public static function screenBounds(sprite:FlxSprite, ?camera:FlxCamera, ?result:FlxRect):FlxRect
	{
		return sprite.getScreenBounds(result, camera);
	}
}
