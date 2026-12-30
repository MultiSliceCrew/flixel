package flixel.graphics.frames;

import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import haxe.io.Path;

using StringTools;

class FlxAtlasParser
{
	public static function clean(text:Null<String>):Null<String>
	{
		if (text == null)
			return null;
		return text.length > 0 && text.fastCodeAt(0) == 0xFEFF ? text.substr(1) : text;
	}
	
	public static function detect(text:Null<String>):FlxAtlasTextFormat
	{
		text = clean(text);
		if (text == null)
			return UNKNOWN;
		text = text.ltrim();
		if (text.length == 0)
			return UNKNOWN;
		if (text.fastCodeAt(0) == "<".code)
		{
			if (text.indexOf("<SubTexture") != -1)
				return SPARROW;
			if (text.indexOf("<plist") != -1)
				return COCOS2D;
			if (text.indexOf("<sprite ") != -1)
				return TEXTURE_PACKER_XML;
			return UNKNOWN;
		}
		if (text.fastCodeAt(0) == "{".code)
		{
			if (text.indexOf('"frames"') == -1)
				return UNKNOWN;
			return text.indexOf("aseprite") != -1 ? ASEPRITE : TEXTURE_PACKER_JSON;
		}
		if (~/^\s*(xy|bounds)\s*:/m.match(text))
			return LIBGDX;
		if (~/^[^\r\n=]+=\s*-?\d+\s+-?\d+\s+\d+\s+\d+/m.match(text))
			return SPRITE_SHEET_PACKER;
		return UNKNOWN;
	}
	
	/**
	 * Reads the description of an atlas without loading its picture.
	 * 
	 * @param   text    The contents of the XML, JSON, TXT, ATLAS or PLIST file.
	 * @param   width   Width of the picture, to find frames that are outside of it.
	 * @param   height  Height of the picture, to find frames that are outside of it.
	 */
	public static function inspect(text:Null<String>, width:Int = 0, height:Int = 0):FlxAtlasInfo
	{
		text = clean(text);
		final info:FlxAtlasInfo = {format: detect(text), names: [], outside: [], repeated: []};
		final seen:Map<String, Bool> = [];
		function found(name:Null<String>, right:Float, bottom:Float):Void
		{
			if (name == null)
				return;
			if (seen.exists(name))
			{
				if (!info.repeated.contains(name))
					info.repeated.push(name);
				return;
			}
			seen.set(name, true);
			info.names.push(name);
			if (width > 0 && height > 0 && (right > width || bottom > height))
				info.outside.push(name);
		}
		
		switch (info.format)
		{
			case SPARROW:
				for (node in Xml.parse(text).firstElement().elements())
					if (node.nodeName == "SubTexture")
						found(node.get("name"), number(node, "x", 0) + number(node, node.exists("width") ? "width" : "w", 0),
							number(node, "y", 0) + number(node, node.exists("height") ? "height" : "h", 0));
			case TEXTURE_PACKER_XML:
				for (node in Xml.parse(text).firstElement().elements())
					found(node.get("n"), number(node, "x", 0) + number(node, "w", 0), number(node, "y", 0) + number(node, "h", 0));
			case TEXTURE_PACKER_JSON | ASEPRITE:
				final data:Dynamic = haxe.Json.parse(text);
				final list:Dynamic = data.frames ?? (data.textures == null ? null : data.textures[0].frames);
				if (list == null)
					return info;
				final keys:Array<String> = (list is Array) ? null : orderedKeys(list, text);
				final entries:Array<Dynamic> = keys == null ? list : [for (key in keys) Reflect.field(list, key)];
				for (i in 0...entries.length)
				{
					final entry:Dynamic = entries[i];
					if (entry == null || entry.frame == null)
						continue;
					final sideways:Bool = entry.rotated == true;
					found(keys == null ? entry.filename ?? Std.string(i) : keys[i], float(entry.frame.x, 0) + float(sideways ? entry.frame.h : entry.frame.w, 0),
						float(entry.frame.y, 0) + float(sideways ? entry.frame.w : entry.frame.h, 0));
				}
			case SPRITE_SHEET_PACKER:
				for (line in lines(text))
				{
					final split = line.lastIndexOf("=");
					final values = split == -1 ? [] : numbers(line.substr(split + 1));
					if (values.length >= 4)
						found(line.substr(0, split).trim(), values[0] + values[2], values[1] + values[3]);
				}
			case LIBGDX:
				for (page in readLibGdx(text))
					for (region in page.regions)
						found(region.name, 0, 0);
			case COCOS2D:
				final data:Map<String, Dynamic> = plistValue(Xml.parse(text).firstElement().firstElement());
				final order:Null<Array<String>> = data.get("frames\norder");
				if (order != null)
					for (name in order)
						found(name, 0, 0);
			default:
		}
		return info;
	}
	
	public static function sparrow(frames:FlxAtlasFrames, xml:Xml):Void
	{
		final root = xml.nodeType == Document ? xml.firstElement() : xml;
		if (root == null)
			throw "The XML has no root element";
			
		var skipped:Int = 0;
		for (node in root.elements())
		{
			if (node.nodeName != "SubTexture")
				continue;
				
			final name = node.get("name");
			final x = number(node, "x");
			final y = number(node, "y");
			final width = number(node, node.exists("width") ? "width" : "w");
			final height = number(node, node.exists("height") ? "height" : "h");
			if (name == null || Math.isNaN(x + y + width + height))
			{
				skipped++;
				continue;
			}
			
			final trimmed = node.exists("frameX") || node.exists("frameY") || node.exists("frameWidth") || node.exists("frameHeight");
			final rotated = flag(node, "rotated");
			final angle:FlxFrameAngle = rotated ? ANGLE_NEG_90 : ANGLE_0;
			final offset = FlxPoint.get(-number(node, "frameX", 0), -number(node, "frameY", 0));
			
			final realWidth = rotated ? height : width;
			final realHeight = rotated ? width : height;
			final sourceSize = FlxPoint.get(realWidth, realHeight);
			if (trimmed)
				sourceSize.set(number(node, "frameWidth", offset.x + realWidth), number(node, "frameHeight", offset.y + realHeight));
				
			add(frames, name, FlxRect.get(x, y, width, height), sourceSize, offset, angle, flag(node, "flipX"), flag(node, "flipY"));
		}
		
		report(frames, skipped);
	}
	
	public static function texturePackerXml(frames:FlxAtlasFrames, xml:Xml):Void
	{
		final root = xml.nodeType == Document ? xml.firstElement() : xml;
		if (root == null)
			throw "The XML has no root element";
			
		var skipped:Int = 0;
		for (sprite in root.elements())
		{
			final name = sprite.get("n");
			final rect = FlxRect.get(number(sprite, "x"), number(sprite, "y"), number(sprite, "w"), number(sprite, "h"));
			if (name == null || Math.isNaN(rect.x + rect.y + rect.width + rect.height))
			{
				rect.put();
				skipped++;
				continue;
			}
			
			final angle:FlxFrameAngle = sprite.get("r") == "y" ? ANGLE_NEG_90 : ANGLE_0;
			final offset = FlxPoint.get(number(sprite, "oX", 0), number(sprite, "oY", 0));
			final sourceSize = FlxPoint.get(number(sprite, "oW", rect.width), number(sprite, "oH", rect.height));
			add(frames, name, rect, sourceSize, offset, angle);
		}
		
		report(frames, skipped);
	}
	
	public static function texturePackerJson(frames:FlxAtlasFrames, data:Dynamic, ?text:String, useFrameDuration = false, ?page:String):Void
	{
		var list:Dynamic = data.frames;
		if (list == null && data.textures != null)
			list = findPage(data.textures, page ?? graphicName(frames), (texture:Dynamic) -> texture.image).frames;
		if (list == null)
			throw 'The JSON has no "frames"';
			
		var skipped:Int = 0;
		if ((list is Array))
		{
			final array:Array<Dynamic> = list;
			for (i in 0...array.length)
				if (!texturePackerFrame(frames, array[i] != null && array[i].filename != null ? array[i].filename : Std.string(i), array[i], useFrameDuration))
					skipped++;
		}
		else
		{
			for (name in orderedKeys(list, text))
				if (!texturePackerFrame(frames, name, Reflect.field(list, name), useFrameDuration))
					skipped++;
		}
		
		report(frames, skipped);
	}
	
	static function texturePackerFrame(frames:FlxAtlasFrames, name:String, data:Dynamic, useFrameDuration:Bool):Bool
	{
		if (data == null || data.frame == null)
			return false;
			
		final rect:Dynamic = data.frame;
		final x:Float = float(rect.x);
		final y:Float = float(rect.y);
		final width:Float = float(rect.w);
		final height:Float = float(rect.h);
		if (Math.isNaN(x + y + width + height))
			return false;
			
		final rotated:Bool = data.rotated == true;
		final frameRect = rotated ? FlxRect.get(x, y, height, width) : FlxRect.get(x, y, width, height);
		
		final sourceSize = FlxPoint.get(width, height);
		if (data.sourceSize != null)
			sourceSize.set(float(data.sourceSize.w, width), float(data.sourceSize.h, height));
			
		final offset = FlxPoint.get();
		if (data.spriteSourceSize != null)
			offset.set(float(data.spriteSourceSize.x, 0), float(data.spriteSourceSize.y, 0));
			
		final duration:Float = useFrameDuration && data.duration != null ? float(data.duration, 0) / 1000 : 0;
		add(frames, name, frameRect, sourceSize, offset, rotated ? ANGLE_NEG_90 : ANGLE_0, false, false, duration);
		return true;
	}
	
	public static function libGdxPages(text:String):Array<String>
	{
		return [for (page in readLibGdx(text)) page.name];
	}
	
	public static function libGdx(frames:FlxAtlasFrames, text:String, ?page:String):Void
	{
		final pages = readLibGdx(text);
		if (pages.length == 0)
			throw "The atlas has no pages";
			
		final found = findPage(pages, page ?? graphicName(frames), (entry) -> entry.name);
		var skipped:Int = 0;
		for (region in found.regions)
		{
			final fields = region.fields;
			final position = numbers(fields.get("bounds") ?? fields.get("xy"));
			final size = fields.exists("bounds") ? position.slice(2) : numbers(fields.get("size"));
			if (position.length < 2 || size.length < 2)
			{
				skipped++;
				continue;
			}
			
			final width = size[0];
			final height = size[1];
			final offsets = numbers(fields.get("offsets"));
			final offset = offsets.length >= 2 ? offsets : numbers(fields.get("offset"));
			final original = offsets.length >= 4 ? offsets.slice(2) : numbers(fields.get("orig"));
			final sourceSize = original.length >= 2 ? FlxPoint.get(original[0], original[1]) : FlxPoint.get(width, height);
			final offsetX = offset.length >= 2 ? offset[0] : 0;
			final offsetY = offset.length >= 2 ? sourceSize.y - offset[1] - height : 0;
			
			final degrees:Int = switch (fields.get("rotate"))
			{
				case null | "false": 0;
				case "true": 90;
				case value: Std.parseInt(value) ?? 0;
			}
			final sideways = degrees == 90 || degrees == 270;
			final angle:FlxFrameAngle = degrees == 90 ? ANGLE_90 : (degrees == 270 ? ANGLE_NEG_90 : ANGLE_0);
			final rect = FlxRect.get(position[0], position[1], sideways ? height : width, sideways ? width : height);
			
			final index:Null<Int> = fields.exists("index") ? Std.parseInt(fields.get("index")) : null;
			final name = index != null && index != -1 ? '${region.name}_$index' : region.name;
			final turned = degrees == 180;
			final frameOffset = turned ? FlxPoint.get(sourceSize.x - offsetX - width, sourceSize.y - offsetY - height) : FlxPoint.get(offsetX, offsetY);
			add(frames, name, rect, sourceSize, frameOffset, angle, turned, turned);
		}
		
		report(frames, skipped);
	}
	
	static function readLibGdx(text:String):Array<LibGdxPage>
	{
		final pages:Array<LibGdxPage> = [];
		final field = ~/^\s*([A-Za-z_]+)\s*:(.*)$/;
		var page:Null<LibGdxPage> = null;
		var region:Null<LibGdxRegion> = null;
		
		for (line in lines(text))
		{
			if (line.trim().length == 0)
			{
				page = null;
				region = null;
				continue;
			}
			
			if (page != null && field.match(line))
			{
				if (region != null)
					region.fields.set(field.matched(1), field.matched(2).trim());
				continue;
			}
			
			if (page == null)
			{
				page = {name: line.trim(), regions: []};
				pages.push(page);
			}
			else
			{
				region = {name: line.trim(), fields: []};
				page.regions.push(region);
			}
		}
		
		return pages;
	}
	
	public static function spriteSheetPacker(frames:FlxAtlasFrames, text:String):Void
	{
		var skipped:Int = 0;
		for (line in lines(text))
		{
			if (line.trim().length == 0)
				continue;
				
			final split = line.lastIndexOf("=");
			final values = split == -1 ? [] : numbers(line.substr(split + 1));
			if (values.length < 4)
			{
				skipped++;
				continue;
			}
			
			final rect = FlxRect.get(values[0], values[1], values[2], values[3]);
			add(frames, line.substr(0, split).trim(), rect, FlxPoint.get(rect.width, rect.height), FlxPoint.get());
		}
		
		report(frames, skipped);
	}
	
	public static function cocos2d(frames:FlxAtlasFrames, xml:Xml):Void
	{
		final root = xml.nodeType == Document ? xml.firstElement() : xml;
		final data:Map<String, Dynamic> = root == null || root.firstElement() == null ? null : plistValue(root.firstElement());
		final list:Map<String, Dynamic> = data == null ? null : data.get("frames");
		if (list == null)
			throw 'The plist has no "frames"';
			
		var skipped:Int = 0;
		final order:Array<String> = data.get("frames\norder");
		for (name in order)
		{
			final entry:Map<String, Dynamic> = list.get(name);
			var rect = numbers(entry.get("textureRect") ?? entry.get("frame"));
			if (rect.length < 4)
				rect = [plistNumber(entry, "x"), plistNumber(entry, "y"), plistNumber(entry, "width"), plistNumber(entry, "height")];
			if (Math.isNaN(rect[0] + rect[1] + rect[2] + rect[3]))
			{
				skipped++;
				continue;
			}
			
			final width = rect[2];
			final height = rect[3];
			var size = numbers(entry.get("spriteSourceSize") ?? entry.get("sourceSize"));
			if (size.length < 2)
				size = [plistNumber(entry, "originalWidth", width), plistNumber(entry, "originalHeight", height)];
			var offset = numbers(entry.get("spriteOffset") ?? entry.get("offset"));
			if (offset.length < 2)
				offset = [plistNumber(entry, "offsetX", 0), plistNumber(entry, "offsetY", 0)];
				
			final rotated = entry.get("textureRotated") == true || entry.get("rotated") == true;
			final frameRect = FlxRect.get(rect[0], rect[1], rotated ? height : width, rotated ? width : height);
			final corner = FlxPoint.get((size[0] - width) / 2 + offset[0], (size[1] - height) / 2 - offset[1]);
			add(frames, name, frameRect, FlxPoint.get(size[0], size[1]), corner, rotated ? ANGLE_NEG_90 : ANGLE_0);
		}
		
		report(frames, skipped);
	}
	
	static function plistNumber(entry:Map<String, Dynamic>, key:String, ?missing:Float):Float
	{
		return float(entry.get(key), missing);
	}
	
	static function plistValue(node:Xml):Dynamic
	{
		switch (node.nodeName)
		{
			case "dict":
				final result:Map<String, Dynamic> = [];
				var key:Null<String> = null;
				for (child in node.elements())
				{
					if (child.nodeName == "key")
					{
						key = textOf(child);
						continue;
					}
					if (key == null)
						continue;
					result.set(key, plistValue(child));
					if (key == "frames" && child.nodeName == "dict")
						result.set("frames\norder", [for (name in child.elementsNamed("key")) textOf(name)]);
					key = null;
				}
				return result;
			case "array":
				return [for (child in node.elements()) plistValue(child)];
			case "true":
				return true;
			case "false":
				return false;
			case "integer" | "real":
				return Std.parseFloat(textOf(node));
			default:
				return textOf(node);
		}
	}
	
	static function textOf(node:Xml):String
	{
		final result = new StringBuf();
		for (child in node)
			if (child.nodeType == PCData || child.nodeType == CData)
				result.add(child.nodeValue);
		return result.toString().trim().htmlUnescape();
	}
	
	static function add(frames:FlxAtlasFrames, name:String, rect:FlxRect, sourceSize:FlxPoint, offset:FlxPoint, angle:FlxFrameAngle = 0, flipX = false,
			flipY = false, duration = 0.0):Void
	{
		if (frames.exists(name))
		{
			rect.put();
			sourceSize.put();
			offset.put();
			return;
		}
		
		final graphic = frames.parent;
		final empty = rect.width <= 0 || rect.height <= 0 || rect.x >= graphic.width || rect.y >= graphic.height || rect.right <= 0 || rect.bottom <= 0;
		if (empty)
		{
			if (sourceSize.x <= 0 || sourceSize.y <= 0)
				sourceSize.set(1, 1);
			final size = FlxRect.get(0, 0, sourceSize.x, sourceSize.y);
			final frame = frames.addEmptyFrame(size, name);
			frame.offset.copyFrom(offset);
			frame.duration = duration;
			size.put();
			rect.put();
			sourceSize.put();
			offset.put();
			return;
		}
		
		final left = Math.max(0, -rect.x);
		final top = Math.max(0, -rect.y);
		final right = Math.max(0, rect.right - graphic.width);
		final bottom = Math.max(0, rect.bottom - graphic.height);
		if (left + top + right + bottom > 0)
		{
			switch (angle)
			{
				case ANGLE_NEG_90:
					offset.add(top, right);
				case ANGLE_90:
					offset.add(bottom, left);
				default:
					offset.add(flipX ? right : left, flipY ? bottom : top);
			}
		}
		
		frames.addAtlasFrame(rect, sourceSize, offset, name, angle, flipX, flipY, duration);
	}
	
	static function report(frames:FlxAtlasFrames, skipped:Int):Void
	{
		if (skipped > 0)
			FlxG.log.warn('Atlas "${graphicName(frames)}": skipped $skipped entries that could not be read');
	}
	
	static function graphicName(frames:FlxAtlasFrames):String
	{
		return frames.parent == null ? "" : (frames.parent.assetsKey ?? frames.parent.key ?? "");
	}
	
	static function findPage<T>(pages:Array<T>, name:Null<String>, nameOf:T->Null<String>):T
	{
		if (pages.length > 1 && name != null)
		{
			final wanted = baseName(name);
			for (page in pages)
				if (nameOf(page) != null && baseName(nameOf(page)) == wanted)
					return page;
			FlxG.log.warn('The atlas has ${pages.length} pages and none is called "$wanted", using the first');
		}
		return pages[0];
	}
	
	static function baseName(path:String):String
	{
		return Path.withoutExtension(Path.withoutDirectory(path)).toLowerCase();
	}
	
	static function orderedKeys(object:Dynamic, text:Null<String>):Array<String>
	{
		final fields = Reflect.fields(object);
		final found = text == null ? null : keysInText(text, "frames");
		if (found == null || found.length < fields.length)
		{
			#if (js || flash)
			return fields;
			#else
			fields.sort(naturalOrder);
			return fields;
			#end
		}
		return found.filter((name) -> Reflect.hasField(object, name));
	}
	
	static function keysInText(text:String, objectName:String):Null<Array<String>>
	{
		final keys:Array<String> = [];
		var depth:Int = 0;
		var target:Int = -1;
		var lastString:Null<String> = null;
		var i:Int = 0;
		final length = text.length;
		while (i < length)
		{
			switch (text.fastCodeAt(i))
			{
				case '"'.code:
					final start = i++;
					var escaped = false;
					while (i < length && text.fastCodeAt(i) != '"'.code)
					{
						if (text.fastCodeAt(i) == "\\".code)
						{
							escaped = true;
							i++;
						}
						i++;
					}
					lastString = escaped ? haxe.Json.parse(text.substring(start, i + 1)) : text.substring(start + 1, i);
				case ":".code:
					if (target != -1 && depth == target)
						keys.push(lastString);
				case "{".code | "[".code:
					depth++;
					if (target == -1 && depth == 2 && lastString == objectName)
						target = depth;
				case "}".code | "]".code:
					if (depth == target)
						return keys;
					depth--;
				default:
			}
			i++;
		}
		return null;
	}
	
	public static function naturalOrder(a:String, b:String):Int
	{
		var i:Int = 0;
		var j:Int = 0;
		while (i < a.length && j < b.length)
		{
			final startA = i;
			final startB = j;
			while (i < a.length && isDigit(a.fastCodeAt(i)))
				i++;
			while (j < b.length && isDigit(b.fastCodeAt(j)))
				j++;
			if (i > startA && j > startB)
			{
				final difference = Std.parseFloat(a.substring(startA, i)) - Std.parseFloat(b.substring(startB, j));
				if (difference != 0)
					return difference < 0 ? -1 : 1;
				continue;
			}
			i = startA;
			j = startB;
			final difference = a.fastCodeAt(i++) - b.fastCodeAt(j++);
			if (difference != 0)
				return difference;
		}
		return (a.length - i) - (b.length - j);
	}
	
	static inline function isDigit(code:Int):Bool
	{
		return code >= "0".code && code <= "9".code;
	}
	
	static function lines(text:String):Array<String>
	{
		return clean(text).replace("\r\n", "\n").replace("\r", "\n").split("\n");
	}
	
	static function numbers(text:Null<String>):Array<Float>
	{
		final result:Array<Float> = [];
		if (text == null)
			return result;
		final pattern = ~/-?\d+(\.\d+)?/;
		var rest:String = text;
		while (pattern.match(rest))
		{
			result.push(Std.parseFloat(pattern.matched(0)));
			rest = pattern.matchedRight();
		}
		return result;
	}
	
	static function number(node:Xml, name:String, ?missing:Float):Float
	{
		return float(node.get(name), missing);
	}
	
	static function float(value:Dynamic, ?missing:Float):Float
	{
		final other:Float = missing == null ? Math.NaN : missing;
		if (value == null)
			return other;
		final result:Float = (value is String) ? Std.parseFloat(value) : value;
		return Math.isNaN(result) ? other : result;
	}
	
	static function flag(node:Xml, name:String):Bool
	{
		final value = node.get(name);
		return value != null && (value == "1" || value.toLowerCase() == "true");
	}
}

enum abstract FlxAtlasTextFormat(String) to String
{
	var SPARROW = "sparrow";
	var TEXTURE_PACKER_XML = "texturepacker-xml";
	var TEXTURE_PACKER_JSON = "texturepacker-json";
	var ASEPRITE = "aseprite";
	var LIBGDX = "libgdx";
	var SPRITE_SHEET_PACKER = "spritesheetpacker";
	var COCOS2D = "cocos2d";
	var UNKNOWN = "unknown";
}

private typedef LibGdxPage =
{
	var name:String;
	var regions:Array<LibGdxRegion>;
}

private typedef LibGdxRegion =
{
	var name:String;
	var fields:Map<String, String>;
}

typedef FlxAtlasInfo =
{
	var format:FlxAtlasTextFormat;
	var names:Array<String>;
	var outside:Array<String>;
	var repeated:Array<String>;
}
