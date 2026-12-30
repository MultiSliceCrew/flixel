package flixel.util;

/**
 * JSON helpers: tolerant parsing, reading and writing by path, deep merging and stable output.
 * @since 6.1.2-fork
 */
class FlxJson
{
	/**
	 * Parses JSON written by hand. Comments, trailing commas, a BOM, single quoted strings, keys without quotes,
	 * numbers like `.5`, `5.`, `+5` or `0xFF`, and NaN or Infinity are accepted.
	 */
	public static function parse(text:String):Dynamic
	{
		if (text == null)
			return null;
		try
		{
			return haxe.Json.parse(text);
		}
		catch (_:Dynamic)
		{
			return haxe.Json.parse(clean(text));
		}
	}

	public static function tryParse(text:String, ?fallback:Dynamic):Dynamic
	{
		try
		{
			final result = parse(text);
			return result == null ? fallback : result;
		}
		catch (_:Dynamic)
		{
			return fallback;
		}
	}

	/**
	 * Returns the error message when `text` can not be parsed, or null when it is valid.
	 */
	public static function validate(text:String):Null<String>
	{
		try
		{
			parse(text);
			return null;
		}
		catch (e:Dynamic)
		{
			return Std.string(e);
		}
	}

	public static function clean(text:String):String
	{
		if (text == null)
			return "";
		var input = text;
		if (input.length > 0 && input.charCodeAt(0) == 0xFEFF)
			input = input.substr(1);

		final out = new StringBuf();
		final length = input.length;
		var i = 0;
		var pendingComma = false;

		while (i < length)
		{
			final c = input.charCodeAt(i);

			if (c == '"'.code || c == "'".code)
			{
				if (pendingComma)
				{
					out.addChar(",".code);
					pendingComma = false;
				}
				final quote = c;
				out.addChar('"'.code);
				i++;
				while (i < length)
				{
					final s = input.charCodeAt(i);
					if (s == "\\".code && i + 1 < length)
					{
						final next = input.charCodeAt(i + 1);
						if (next == "'".code)
							out.addChar("'".code);
						else
						{
							out.addChar(s);
							out.addChar(next);
						}
						i += 2;
						continue;
					}
					if (s == quote)
					{
						i++;
						break;
					}
					if (s == '"'.code)
						out.add('\\"');
					else if (s == "\n".code)
						out.add("\\n");
					else if (s == "\r".code)
						out.add("\\r");
					else if (s == "\t".code)
						out.add("\\t");
					else
						out.addChar(s);
					i++;
				}
				out.addChar('"'.code);
				continue;
			}

			if (c == "/".code && i + 1 < length)
			{
				final next = input.charCodeAt(i + 1);
				if (next == "/".code)
				{
					i += 2;
					while (i < length && input.charCodeAt(i) != "\n".code)
						i++;
					continue;
				}
				if (next == "*".code)
				{
					i += 2;
					while (i + 1 < length && !(input.charCodeAt(i) == "*".code && input.charCodeAt(i + 1) == "/".code))
						i++;
					i += 2;
					continue;
				}
			}

			if (c == ",".code)
			{
				if (pendingComma)
					out.addChar(",".code);
				pendingComma = true;
				i++;
				continue;
			}

			if (c == " ".code || c == "\n".code || c == "\r".code || c == "\t".code)
			{
				if (!pendingComma)
					out.addChar(c);
				i++;
				continue;
			}

			if (pendingComma)
			{
				if (c != "}".code && c != "]".code)
					out.addChar(",".code);
				pendingComma = false;
			}

			if (startsWord(input, i, "NaN"))
			{
				out.add("null");
				i += 3;
				continue;
			}
			if (startsWord(input, i, "-Infinity"))
			{
				out.add("-1e308");
				i += 9;
				continue;
			}
			if (startsWord(input, i, "Infinity"))
			{
				out.add("1e308");
				i += 8;
				continue;
			}

			if (isWordStart(c))
			{
				final word = readWhile(input, i, code -> isWordChar(code) || code == "$".code);
				i += word.length;
				if (nextChar(input, i) == ":".code)
					out.add('"' + word + '"');
				else
					out.add(word);
				continue;
			}

			if ((c >= "0".code && c <= "9".code) || c == "-".code || c == "+".code || c == ".".code)
			{
				final number = readWhile(input, i, code -> isWordChar(code) || code == ".".code || code == "-".code || code == "+".code);
				i += number.length;
				if (nextChar(input, i) == ":".code)
					out.add('"' + number + '"');
				else
					out.add(cleanNumber(number));
				continue;
			}

			out.addChar(c);
			i++;
		}

		return out.toString();
	}

	static function readWhile(text:String, start:Int, accepts:Int->Bool):String
	{
		var end = start;
		while (end < text.length && accepts(text.charCodeAt(end)))
			end++;
		return text.substring(start, end);
	}

	static function nextChar(text:String, index:Int):Int
	{
		while (index < text.length)
		{
			final c:Int = text.charCodeAt(index);
			if (c != " ".code && c != "\n".code && c != "\r".code && c != "\t".code)
				return c;
			index++;
		}
		return -1;
	}

	static function cleanNumber(text:String):String
	{
		var sign = "";
		if (text.charAt(0) == "-" || text.charAt(0) == "+")
		{
			if (text.charAt(0) == "-")
				sign = "-";
			text = text.substr(1);
		}
		if (text.length > 2 && text.charAt(0) == "0" && (text.charAt(1) == "x" || text.charAt(1) == "X"))
		{
			var value = 0.0;
			for (i in 2...text.length)
			{
				final digit = "0123456789abcdef".indexOf(text.charAt(i).toLowerCase());
				if (digit < 0)
					return sign + text;
				value = value * 16 + digit;
			}
			return sign + Std.string(value);
		}
		if (text.charAt(0) == ".")
			text = "0" + text;
		final point = text.indexOf(".");
		if (point >= 0 && (point == text.length - 1 || !(text.charCodeAt(point + 1) >= "0".code && text.charCodeAt(point + 1) <= "9".code)))
			text = text.substr(0, point) + ".0" + text.substr(point + 1);
		return sign + text;
	}

	/**
	 * Splits a path like `a.b[2].c` or `a/b/2/c` into its keys.
	 */
	public static function splitPath(path:String):Array<String>
	{
		final keys:Array<String> = [];
		if (path == null || path.length == 0)
			return keys;
		var current = "";
		for (i in 0...path.length)
		{
			final c = path.charAt(i);
			if (c == "." || c == "/" || c == "[" || c == "]")
			{
				if (current.length > 0)
					keys.push(current);
				current = "";
			}
			else
			{
				current += c;
			}
		}
		if (current.length > 0)
			keys.push(current);
		return keys;
	}

	public static function get(data:Dynamic, path:String, ?fallback:Dynamic):Dynamic
	{
		var current:Dynamic = data;
		for (key in splitPath(path))
		{
			current = child(current, key);
			if (current == null)
				return fallback;
		}
		return current == null ? fallback : current;
	}

	public static function has(data:Dynamic, path:String):Bool
	{
		final keys = splitPath(path);
		if (keys.length == 0)
			return data != null;
		final parent = get(data, keys.slice(0, keys.length - 1).join("."));
		final last = keys[keys.length - 1];
		if (isArray(parent))
		{
			return indexIn(parent, last) >= 0;
		}
		return isObject(parent) && Reflect.hasField(parent, last);
	}

	public static function getFloat(data:Dynamic, path:String, fallback:Float = 0):Float
	{
		final value:Dynamic = get(data, path);
		if (value == null)
			return fallback;
		final parsed = Std.parseFloat(Std.string(value));
		return Math.isNaN(parsed) ? fallback : parsed;
	}

	public static function getInt(data:Dynamic, path:String, fallback:Int = 0):Int
	{
		final value = getFloat(data, path, Math.NaN);
		return Math.isNaN(value) ? fallback : Std.int(value);
	}

	public static function getBool(data:Dynamic, path:String, fallback:Bool = false):Bool
	{
		final value:Dynamic = get(data, path);
		if (value == null)
			return fallback;
		if (Std.isOfType(value, Bool))
			return value;
		final text = Std.string(value).toLowerCase();
		return text == "true" || text == "1" || text == "yes";
	}

	public static function getString(data:Dynamic, path:String, fallback:String = ""):String
	{
		final value:Dynamic = get(data, path);
		return value == null ? fallback : Std.string(value);
	}

	public static function getArray(data:Dynamic, path:String):Array<Dynamic>
	{
		final value:Dynamic = get(data, path);
		return isArray(value) ? value : [];
	}

	public static function getColor(data:Dynamic, path:String, fallback:FlxColor = FlxColor.WHITE):FlxColor
	{
		final value:Dynamic = get(data, path);
		if (value == null)
			return fallback;
		if (isArray(value))
		{
			final parts:Array<Dynamic> = value;
			if (parts.length >= 3)
				return FlxColor.fromRGB(Std.int(parts[0]), Std.int(parts[1]), Std.int(parts[2]), parts.length > 3 ? Std.int(parts[3]) : 255);
			return fallback;
		}
		if (Std.isOfType(value, Int) || Std.isOfType(value, Float))
			return Std.int(value);
		final parsed = FlxColor.fromString(Std.string(value));
		return parsed == null ? fallback : parsed;
	}

	/**
	 * Sets a value by path, creating missing objects and arrays on the way.
	 */
	public static function set(data:Dynamic, path:String, value:Dynamic):Dynamic
	{
		final keys = splitPath(path);
		if (keys.length == 0)
			return value;
		var current:Dynamic = data;
		for (i in 0...keys.length - 1)
		{
			var next:Dynamic = child(current, keys[i]);
			if (next == null || (!isObject(next) && !isArray(next)))
			{
				next = indexOf(keys[i + 1]) != null ? [] : {};
				assign(current, keys[i], next);
			}
			current = next;
		}
		assign(current, keys[keys.length - 1], value);
		return data;
	}

	public static function remove(data:Dynamic, path:String):Bool
	{
		final keys = splitPath(path);
		if (keys.length == 0)
			return false;
		final parent:Dynamic = get(data, keys.slice(0, keys.length - 1).join("."), keys.length == 1 ? data : null);
		final last = keys[keys.length - 1];
		if (isArray(parent))
		{
			final index = indexIn(parent, last);
			if (index < 0)
				return false;
			(parent : Array<Dynamic>).splice(index, 1);
			return true;
		}
		return isObject(parent) && Reflect.deleteField(parent, last);
	}

	/**
	 * Deep merges `patch` into a copy of `base`. Objects merge key by key and everything else replaces,
	 * except `{"$append": [...]}` and `{"$prepend": [...]}` which extend a base array, `"$delete": ["key"]` which removes keys,
	 * and `"$replace": true` which replaces an object instead of merging it.
	 */
	public static function merge(base:Dynamic, patch:Dynamic):Dynamic
	{
		return mergeInto(copy(base), patch);
	}

	static function mergeInto(base:Dynamic, patch:Dynamic):Dynamic
	{
		if (!isObject(patch))
			return copy(patch);

		if (isArray(base) && (Reflect.hasField(patch, "$append") || Reflect.hasField(patch, "$prepend")))
		{
			var result:Array<Dynamic> = (base : Array<Dynamic>).copy();
			final prepend:Dynamic = Reflect.field(patch, "$prepend");
			if (isArray(prepend))
				result = (copy(prepend) : Array<Dynamic>).concat(result);
			final append:Dynamic = Reflect.field(patch, "$append");
			if (isArray(append))
				result = result.concat(copy(append));
			return result;
		}

		if (!isObject(base) || Reflect.field(patch, "$replace") == true)
			return strip(patch);

		final deletes:Dynamic = Reflect.field(patch, "$delete");
		if (isArray(deletes))
			for (key in (deletes : Array<Dynamic>))
				Reflect.deleteField(base, Std.string(key));

		for (key in Reflect.fields(patch))
		{
			if (key == "$delete" || key == "$replace")
				continue;
			final value:Dynamic = Reflect.field(patch, key);
			Reflect.setField(base, key, Reflect.hasField(base, key) ? mergeInto(Reflect.field(base, key), value) : strip(value));
		}
		return base;
	}

	static function strip(value:Dynamic):Dynamic
	{
		if (isObject(value))
		{
			if (Reflect.hasField(value, "$append") || Reflect.hasField(value, "$prepend"))
				return mergeInto([], value);
			final result:Dynamic = {};
			for (key in Reflect.fields(value))
				if (key != "$replace" && key != "$delete")
					Reflect.setField(result, key, strip(Reflect.field(value, key)));
			return result;
		}
		if (isArray(value))
			return [for (item in (value : Array<Dynamic>)) strip(item)];
		return value;
	}

	public static function copy(value:Dynamic):Dynamic
	{
		if (isObject(value))
		{
			final result:Dynamic = {};
			for (key in Reflect.fields(value))
				Reflect.setField(result, key, copy(Reflect.field(value, key)));
			return result;
		}
		if (isArray(value))
			return [for (item in (value : Array<Dynamic>)) copy(item)];
		return value;
	}

	public static function equals(a:Dynamic, b:Dynamic):Bool
	{
		if (isArray(a) && isArray(b))
		{
			final x:Array<Dynamic> = a;
			final y:Array<Dynamic> = b;
			if (x.length != y.length)
				return false;
			for (i in 0...x.length)
				if (!equals(x[i], y[i]))
					return false;
			return true;
		}
		if (isObject(a) && isObject(b))
		{
			final keys = Reflect.fields(a);
			if (keys.length != Reflect.fields(b).length)
				return false;
			for (key in keys)
				if (!Reflect.hasField(b, key) || !equals(Reflect.field(a, key), Reflect.field(b, key)))
					return false;
			return true;
		}
		return a == b;
	}

	/**
	 * Writes JSON with keys sorted, so the same data always gives the same text.
	 */
	public static function stringify(value:Dynamic, ?space:String, sortKeys:Bool = true):String
	{
		if (!sortKeys)
			return haxe.Json.stringify(value, null, space);
		final buf = new StringBuf();
		writeSorted(buf, value, space, "");
		return buf.toString();
	}

	static function writeSorted(buf:StringBuf, value:Dynamic, space:Null<String>, indent:String):Void
	{
		final pretty = space != null && space.length > 0;
		final inner = pretty ? indent + space : indent;
		if (isArray(value))
		{
			final list:Array<Dynamic> = value;
			if (list.length == 0)
			{
				buf.add("[]");
				return;
			}
			buf.add("[");
			for (i in 0...list.length)
			{
				if (i > 0)
					buf.add(",");
				if (pretty)
					buf.add("\n" + inner);
				writeSorted(buf, list[i], space, inner);
			}
			if (pretty)
				buf.add("\n" + indent);
			buf.add("]");
		}
		else if (isObject(value))
		{
			final keys = Reflect.fields(value);
			if (keys.length == 0)
			{
				buf.add("{}");
				return;
			}
			keys.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
			buf.add("{");
			for (i in 0...keys.length)
			{
				if (i > 0)
					buf.add(",");
				if (pretty)
					buf.add("\n" + inner);
				buf.add(haxe.Json.stringify(keys[i]));
				buf.add(pretty ? ": " : ":");
				writeSorted(buf, Reflect.field(value, keys[i]), space, inner);
			}
			if (pretty)
				buf.add("\n" + indent);
			buf.add("}");
		}
		else
		{
			buf.add(haxe.Json.stringify(value));
		}
	}

	public static inline function isArray(value:Dynamic):Bool
	{
		return Std.isOfType(value, Array);
	}

	public static function isObject(value:Dynamic):Bool
	{
		return value != null && Type.typeof(value) == TObject;
	}

	static function child(value:Dynamic, key:String):Dynamic
	{
		if (isArray(value))
		{
			final index = indexIn(value, key);
			return index >= 0 ? (value : Array<Dynamic>)[index] : null;
		}
		return isObject(value) ? Reflect.field(value, key) : null;
	}

	static function indexOf(key:String):Null<Int>
	{
		return ~/^-?[0-9]{1,9}$/.match(key) ? Std.parseInt(key) : null;
	}

	static function indexIn(list:Array<Dynamic>, key:String):Int
	{
		final index = indexOf(key);
		if (index == null)
			return -1;
		final real = index < 0 ? list.length + index : index;
		return real >= 0 && real < list.length ? real : -1;
	}

	static function assign(container:Dynamic, key:String, value:Dynamic):Void
	{
		if (isArray(container))
		{
			final list:Array<Dynamic> = container;
			var index = indexOf(key);
			if (index != null && index < 0)
				index += list.length;
			if (index == null || index < 0)
				return;
			while (list.length < index)
				list.push(null);
			list[index] = value;
		}
		else if (container != null)
		{
			Reflect.setField(container, key, value);
		}
	}

	static function startsWord(text:String, index:Int, word:String):Bool
	{
		if (text.substr(index, word.length) != word)
			return false;
		if (index > 0 && isWordChar(text.charCodeAt(index - 1)))
			return false;
		final end = index + word.length;
		return end >= text.length || !isWordChar(text.charCodeAt(end));
	}

	static inline function isWordStart(c:Int):Bool
	{
		return (c >= "a".code && c <= "z".code) || (c >= "A".code && c <= "Z".code) || c == "_".code || c == "$".code;
	}

	static inline function isWordChar(c:Int):Bool
	{
		return (c >= "a".code && c <= "z".code) || (c >= "A".code && c <= "Z".code) || (c >= "0".code && c <= "9".code) || c == "_".code;
	}
}

