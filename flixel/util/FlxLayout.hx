package flixel.util;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxRect;

/**
 * Places objects in rows, columns, grids and wrapping lines, so menus adapt to any screen size.
 * Every function works on the objects' hitboxes (`x`, `y`, `width`, `height`) and returns the
 * area the objects take up afterwards.
 * @since 6.2.1-fork
 */
class FlxLayout
{
	/**
	 * The objects of a group that exist, in order, for passing to the other functions.
	 */
	public static function objectsOf<T:FlxBasic>(group:FlxTypedGroup<T>):Array<FlxObject>
	{
		final result:Array<FlxObject> = [];
		for (member in group.members)
		{
			final object:Null<FlxObject> = Std.isOfType(member, FlxObject) ? cast member : null;
			if (object != null && object.exists)
				result.push(object);
		}
		return result;
	}

	/**
	 * The smallest rectangle around every object.
	 */
	public static function bounds(objects:Array<FlxObject>, ?result:FlxRect):FlxRect
	{
		if (result == null)
			result = FlxRect.get();
		if (objects.length == 0)
			return result.set(0, 0, 0, 0);
		var left:Float = Math.POSITIVE_INFINITY;
		var top:Float = Math.POSITIVE_INFINITY;
		var right:Float = Math.NEGATIVE_INFINITY;
		var bottom:Float = Math.NEGATIVE_INFINITY;
		for (object in objects)
		{
			left = Math.min(left, object.x);
			top = Math.min(top, object.y);
			right = Math.max(right, object.x + object.width);
			bottom = Math.max(bottom, object.y + object.height);
		}
		return result.set(left, top, right - left, bottom - top);
	}

	/**
	 * Lines objects up left to right from `x`, `spacing` apart, aligned to `y` by `align`
	 * (`TOP` puts their tops on `y`, `CENTER` their middles, `BOTTOM` their bottoms).
	 */
	public static function row(objects:Array<FlxObject>, x:Float, y:Float, spacing:Float = 0, align:FlxVerticalAlign = TOP, ?result:FlxRect):FlxRect
	{
		var cursor:Float = x;
		for (object in objects)
		{
			object.x = cursor;
			object.y = switch (align)
			{
				case TOP: y;
				case CENTER: y - object.height / 2;
				case BOTTOM: y - object.height;
			}
			cursor += object.width + spacing;
		}
		return bounds(objects, result);
	}

	/**
	 * Stacks objects top to bottom from `y`, `spacing` apart, aligned to `x` by `align`
	 * (`LEFT` puts their left sides on `x`, `CENTER` their middles, `RIGHT` their right sides).
	 */
	public static function column(objects:Array<FlxObject>, x:Float, y:Float, spacing:Float = 0, align:FlxHorizontalAlign = LEFT, ?result:FlxRect):FlxRect
	{
		var cursor:Float = y;
		for (object in objects)
		{
			object.y = cursor;
			object.x = switch (align)
			{
				case LEFT: x;
				case CENTER: x - object.width / 2;
				case RIGHT: x - object.width;
			}
			cursor += object.height + spacing;
		}
		return bounds(objects, result);
	}

	/**
	 * Puts objects in a grid of `columns` columns starting at `x`, `y`. Cells are as big as the
	 * biggest object unless `cellWidth` / `cellHeight` are given, and each object is centered in its cell.
	 */
	public static function grid(objects:Array<FlxObject>, x:Float, y:Float, columns:Int, spacingX:Float = 0, spacingY:Float = 0, cellWidth:Float = -1,
			cellHeight:Float = -1, ?result:FlxRect):FlxRect
	{
		if (columns < 1)
			columns = 1;
		var width:Float = cellWidth;
		var height:Float = cellHeight;
		if (width < 0 || height < 0)
			for (object in objects)
			{
				if (cellWidth < 0)
					width = Math.max(width, object.width);
				if (cellHeight < 0)
					height = Math.max(height, object.height);
			}
		width = Math.max(0, width);
		height = Math.max(0, height);
		for (i in 0...objects.length)
		{
			final object:FlxObject = objects[i];
			final column:Int = i % columns;
			final line:Int = Std.int(i / columns);
			object.x = x + column * (width + spacingX) + (width - object.width) / 2;
			object.y = y + line * (height + spacingY) + (height - object.height) / 2;
		}
		return bounds(objects, result);
	}

	/**
	 * Lines objects up inside `area` and starts a new line when the next one does not fit,
	 * like words in a paragraph. Each line is aligned by `align`.
	 */
	public static function wrap(objects:Array<FlxObject>, area:FlxRect, spacingX:Float = 0, spacingY:Float = 0, align:FlxHorizontalAlign = LEFT,
			?result:FlxRect):FlxRect
	{
		var line:Array<FlxObject> = [];
		var lineWidth:Float = 0;
		var lineHeight:Float = 0;
		var cursorY:Float = area.y;
		function flush():Void
		{
			if (line.length == 0)
				return;
			var cursorX:Float = switch (align)
			{
				case LEFT: area.x;
				case CENTER: area.x + (area.width - lineWidth) / 2;
				case RIGHT: area.right - lineWidth;
			}
			for (object in line)
			{
				object.x = cursorX;
				object.y = cursorY + (lineHeight - object.height) / 2;
				cursorX += object.width + spacingX;
			}
			cursorY += lineHeight + spacingY;
			line = [];
			lineWidth = 0;
			lineHeight = 0;
		}
		for (object in objects)
		{
			final extra:Float = line.length > 0 ? spacingX + object.width : object.width;
			if (line.length > 0 && lineWidth + extra > area.width)
				flush();
			lineWidth += line.length > 0 ? spacingX + object.width : object.width;
			lineHeight = Math.max(lineHeight, object.height);
			line.push(object);
		}
		flush();
		return bounds(objects, result);
	}

	/**
	 * Spreads objects evenly over `area` along `axes` (`X` or `Y`), leaving the same gap between each.
	 * With `edges`, the same gap is also kept before the first and after the last.
	 */
	public static function distribute(objects:Array<FlxObject>, area:FlxRect, axes:FlxAxes = X, edges:Bool = false, ?result:FlxRect):FlxRect
	{
		if (objects.length == 0)
			return bounds(objects, result);
		final horizontal:Bool = axes != Y;
		var total:Float = 0;
		for (object in objects)
			total += horizontal ? object.width : object.height;
		final length:Float = horizontal ? area.width : area.height;
		final gaps:Int = edges ? objects.length + 1 : objects.length - 1;
		final gap:Float = gaps > 0 ? (length - total) / gaps : 0;
		var cursor:Float = (horizontal ? area.x : area.y) + (edges ? gap : 0);
		if (gaps == 0)
			cursor += (length - total) / 2;
		for (object in objects)
		{
			if (horizontal)
			{
				object.x = cursor;
				cursor += object.width + gap;
			}
			else
			{
				object.y = cursor;
				cursor += object.height + gap;
			}
		}
		return bounds(objects, result);
	}

	/**
	 * Moves all objects together so the area they take up is placed in `area` by the given alignment,
	 * keeping their positions relative to each other.
	 */
	public static function place(objects:Array<FlxObject>, area:FlxRect, horizontal:FlxHorizontalAlign = CENTER, vertical:FlxVerticalAlign = CENTER,
			?result:FlxRect):FlxRect
	{
		final current:FlxRect = bounds(objects);
		final targetX:Float = switch (horizontal)
		{
			case LEFT: area.x;
			case CENTER: area.x + (area.width - current.width) / 2;
			case RIGHT: area.right - current.width;
		}
		final targetY:Float = switch (vertical)
		{
			case TOP: area.y;
			case CENTER: area.y + (area.height - current.height) / 2;
			case BOTTOM: area.bottom - current.height;
		}
		final dx:Float = targetX - current.x;
		final dy:Float = targetY - current.y;
		current.put();
		for (object in objects)
		{
			object.x += dx;
			object.y += dy;
		}
		return bounds(objects, result);
	}

	/**
	 * Places `object` relative to `target`: inside it when `outside` is false, or next to it
	 * (to the side picked by the alignment) when `outside` is true.
	 */
	public static function alignTo(object:FlxObject, target:FlxObject, horizontal:FlxHorizontalAlign = CENTER, vertical:FlxVerticalAlign = CENTER,
			offsetX:Float = 0, offsetY:Float = 0, outside:Bool = false):FlxObject
	{
		object.x = switch (horizontal)
		{
			case LEFT: outside ? target.x - object.width : target.x;
			case CENTER: target.x + (target.width - object.width) / 2;
			case RIGHT: outside ? target.x + target.width : target.x + target.width - object.width;
		}
		object.y = switch (vertical)
		{
			case TOP: outside ? target.y - object.height : target.y;
			case CENTER: target.y + (target.height - object.height) / 2;
			case BOTTOM: outside ? target.y + target.height : target.y + target.height - object.height;
		}
		object.x += offsetX;
		object.y += offsetY;
		return object;
	}

	/**
	 * Scales sprites around the middle of the area they take up so all of them fit in `area`,
	 * never above `maxScale`. Returns the scale factor used.
	 */
	public static function fit(sprites:Array<FlxSprite>, area:FlxRect, maxScale:Float = 1):Float
	{
		final objects:Array<FlxObject> = [for (sprite in sprites) sprite];
		final current:FlxRect = bounds(objects);
		if (current.width <= 0 || current.height <= 0)
		{
			current.put();
			return 1;
		}
		final factor:Float = Math.min(maxScale, Math.min(area.width / current.width, area.height / current.height));
		final centerX:Float = current.x + current.width / 2;
		final centerY:Float = current.y + current.height / 2;
		current.put();
		for (sprite in sprites)
		{
			final middleX:Float = sprite.x + sprite.width / 2;
			final middleY:Float = sprite.y + sprite.height / 2;
			sprite.scale.scale(factor);
			sprite.updateHitbox();
			sprite.x = centerX + (middleX - centerX) * factor - sprite.width / 2;
			sprite.y = centerY + (middleY - centerY) * factor - sprite.height / 2;
		}
		place(objects, area, CENTER, CENTER).put();
		return factor;
	}

	/**
	 * The screen's safe area in game coordinates, shrunk by `margin` on every side.
	 * A starting point for the other functions on phones with notches.
	 */
	public static function safeArea(margin:Float = 0, ?camera:FlxCamera):FlxRect
	{
		final area:FlxRect = FlxG.screen.safeAreaFor(camera);
		return area.set(area.x + margin, area.y + margin, Math.max(0, area.width - margin * 2), Math.max(0, area.height - margin * 2));
	}
}
