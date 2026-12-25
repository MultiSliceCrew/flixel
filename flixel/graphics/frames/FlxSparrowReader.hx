package flixel.graphics.frames;

import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;

using StringTools;

/**
 * Reads the text of a Sparrow atlas without creating an `Xml` object for each frame, which makes
 * the big atlases of characters several times faster to load.
 *
 * It only understands what atlas exporters write. For anything else, such as entities in a name or
 * a broken file, `read` returns `false` and changes nothing, so the `Xml` parser can take over.
 */
@:access(flixel.graphics.frames.FlxAtlasParser)
class FlxSparrowReader
{
	static inline var FIELDS:Int = 13;
	
	static inline var X:Int = 0;
	static inline var Y:Int = 1;
	static inline var WIDTH:Int = 2;
	static inline var HEIGHT:Int = 3;
	static inline var FRAME_X:Int = 4;
	static inline var FRAME_Y:Int = 5;
	static inline var FRAME_WIDTH:Int = 6;
	static inline var FRAME_HEIGHT:Int = 7;
	static inline var W:Int = 8;
	static inline var H:Int = 9;
	static inline var ROTATED:Int = 10;
	static inline var FLIP_X:Int = 11;
	static inline var FLIP_Y:Int = 12;
	static inline var NAME:Int = 13;
	static inline var OTHER:Int = -1;
	
	/**
	 * Adds the frames described in the text to the collection.
	 *
	 * @param   frames  The collection to fill
	 * @param   text    The contents of the `.xml` file
	 * @return  Whether the text could be read. If not, the collection was not changed
	 */
	public static function read(frames:FlxAtlasFrames, text:Null<String>):Bool
	{
		if (text == null)
			return false;
			
		final reader = new FlxSparrowReader(text);
		if (!reader.scan())
			return false;
			
		reader.fill(frames);
		return true;
	}
	
	final text:String;
	final length:Int;
	final names:Array<Null<String>> = [];
	final values:Array<Float> = [];
	
	/**
	 * Which of the values were written in the file, one bit for each
	 */
	final written:Array<Int> = [];
	
	var position:Int = 0;
	
	function new(text:String)
	{
		this.text = text;
		length = text.length;
	}
	
	function scan():Bool
	{
		var depth:Int = 0;
		var closed:Bool = false;
		
		while (true)
		{
			final open = text.indexOf("<", position);
			if (open == -1)
				return closed;
			if (open + 2 >= length)
				return false;
				
			position = open + 1;
			switch (text.fastCodeAt(position))
			{
				case "?".code:
					if (!skipPast("?>"))
						return false;
						
				case "!".code:
					if (text.fastCodeAt(position + 1) != "-".code || !skipPast("-->"))
						return false;
						
				case "/".code:
					depth--;
					if (depth < 0 || !skipPast(">"))
						return false;
					closed = depth == 0;
					
				default:
					if (closed)
						return false;
						
					final start = position;
					while (position < length && !isEndOfName(text.fastCodeAt(position)))
						position++;
						
					final isFrame = depth == 1 && matches(start, position, "SubTexture");
					switch (readAttributes(isFrame))
					{
						case OPENED:
							depth++;
						case CLOSED:
							closed = depth == 0;
						default:
							return false;
					}
			}
		}
	}
	
	function readAttributes(isFrame:Bool):FlxSparrowTag
	{
		final base = values.length;
		var present:Int = 0;
		var name:Null<String> = null;
		if (isFrame)
		{
			for (i in 0...FIELDS)
				values.push(0);
		}
		
		while (true)
		{
			position = skipSpaces(position);
			if (position >= length)
				return BROKEN;
				
			final code = text.fastCodeAt(position);
			if (code == ">".code || code == "/".code)
			{
				final closes = code == "/".code;
				if (closes && text.fastCodeAt(++position) != ">".code)
					return BROKEN;
				position++;
				
				if (isFrame)
				{
					names.push(name);
					written.push(present);
				}
				return closes ? CLOSED : OPENED;
			}
			
			final start = position;
			while (position < length && !isEndOfName(text.fastCodeAt(position)) && text.fastCodeAt(position) != "=".code)
				position++;
			final end = position;
			
			position = skipSpaces(position);
			if (end == start || position >= length || text.fastCodeAt(position) != "=".code)
				return BROKEN;
				
			position = skipSpaces(position + 1);
			if (position >= length)
				return BROKEN;
				
			final quote = text.fastCodeAt(position);
			if (quote != '"'.code && quote != "'".code)
				return BROKEN;
				
			final from = position + 1;
			position = from;
			while (position < length)
			{
				final code = text.fastCodeAt(position);
				if (code == quote)
					break;
				if (code == "&".code || code == "<".code)
					return BROKEN;
				position++;
			}
			if (position >= length)
				return BROKEN;
				
			final to = position;
			position++;
			
			if (!isFrame)
				continue;
				
			final field = fieldAt(start, end);
			if (field == OTHER)
				continue;
				
			if (field == NAME)
				name = text.substring(from, to);
			else if (field >= ROTATED)
				values[base + field] = isTrue(from, to) ? 1 : 0;
			else
			{
				values[base + field] = numberAt(from, to);
				present |= 1 << field;
			}
		}
	}
	
	function fieldAt(start:Int, end:Int):Int
	{
		return switch (end - start)
		{
			case 1:
				switch (text.fastCodeAt(start))
				{
					case "x".code: X;
					case "y".code: Y;
					case "w".code: W;
					case "h".code: H;
					default: OTHER;
				}
			case 4: matches(start, end, "name") ? NAME : OTHER;
			case 5: matches(start, end, "width") ? WIDTH : matches(start, end, "flipX") ? FLIP_X : matches(start, end, "flipY") ? FLIP_Y : OTHER;
			case 6: matches(start, end, "height") ? HEIGHT : matches(start, end, "frameX") ? FRAME_X : matches(start, end, "frameY") ? FRAME_Y : OTHER;
			case 7: matches(start, end, "rotated") ? ROTATED : OTHER;
			case 10: matches(start, end, "frameWidth") ? FRAME_WIDTH : OTHER;
			case 11: matches(start, end, "frameHeight") ? FRAME_HEIGHT : OTHER;
			default: OTHER;
		}
	}
	
	function fill(frames:FlxAtlasFrames):Void
	{
		var skipped:Int = 0;
		for (i in 0...names.length)
		{
			final base = i * FIELDS;
			final present = written[i];
			
			inline function has(field:Int):Bool
				return present & (1 << field) != 0;
				
			inline function get(field:Int, missing:Float):Float
				return has(field) && !Math.isNaN(values[base + field]) ? values[base + field] : missing;
				
			final name = names[i];
			final x = get(X, Math.NaN);
			final y = get(Y, Math.NaN);
			final width = has(WIDTH) ? get(WIDTH, Math.NaN) : get(W, Math.NaN);
			final height = has(HEIGHT) ? get(HEIGHT, Math.NaN) : get(H, Math.NaN);
			if (name == null || Math.isNaN(x + y + width + height))
			{
				skipped++;
				continue;
			}
			
			final trimmed = has(FRAME_X) || has(FRAME_Y) || has(FRAME_WIDTH) || has(FRAME_HEIGHT);
			final rotated = values[base + ROTATED] != 0;
			final angle:FlxFrameAngle = rotated ? ANGLE_NEG_90 : ANGLE_0;
			final offset = FlxPoint.get(-get(FRAME_X, 0), -get(FRAME_Y, 0));
			
			final realWidth = rotated ? height : width;
			final realHeight = rotated ? width : height;
			final sourceSize = FlxPoint.get(realWidth, realHeight);
			if (trimmed)
				sourceSize.set(get(FRAME_WIDTH, offset.x + realWidth), get(FRAME_HEIGHT, offset.y + realHeight));
				
			FlxAtlasParser.add(frames, name, FlxRect.get(x, y, width, height), sourceSize, offset, angle, values[base + FLIP_X] != 0,
				values[base + FLIP_Y] != 0);
		}
		
		FlxAtlasParser.report(frames, skipped);
	}
	
	function numberAt(from:Int, to:Int):Float
	{
		var index = from;
		final negative = index < to && text.fastCodeAt(index) == "-".code;
		if (negative)
			index++;
			
		// Whole numbers, which are almost all of them
		if (to > index && to - index <= 9)
		{
			var result:Int = 0;
			while (index < to)
			{
				final digit = text.fastCodeAt(index) - "0".code;
				if (digit < 0 || digit > 9)
					break;
				result = result * 10 + digit;
				index++;
			}
			if (index == to)
				return negative ? -result : result;
		}
		
		return Std.parseFloat(text.substring(from, to));
	}
	
	function isTrue(from:Int, to:Int):Bool
	{
		final value = text.substring(from, to);
		return value == "1" || value.toLowerCase() == "true";
	}
	
	function matches(start:Int, end:Int, word:String):Bool
	{
		if (end - start != word.length)
			return false;
		for (i in 0...word.length)
			if (text.fastCodeAt(start + i) != word.fastCodeAt(i))
				return false;
		return true;
	}
	
	function skipPast(word:String):Bool
	{
		final found = text.indexOf(word, position);
		if (found == -1)
			return false;
		position = found + word.length;
		return true;
	}
	
	function skipSpaces(index:Int):Int
	{
		while (index < length && isSpace(text.fastCodeAt(index)))
			index++;
		return index;
	}
	
	static inline function isSpace(code:Int):Bool
	{
		return code == " ".code || code == "\n".code || code == "\r".code || code == "\t".code;
	}
	
	static inline function isEndOfName(code:Int):Bool
	{
		return isSpace(code) || code == ">".code || code == "/".code;
	}
}

private enum abstract FlxSparrowTag(Int)
{
	var OPENED;
	var CLOSED;
	var BROKEN;
}
