package flixel.graphics;

import haxe.io.Bytes;
import lime.graphics.Image;
import lime.graphics.ImageBuffer;
import lime.utils.UInt8Array;
import openfl.display.BitmapData;

enum abstract FlxImageFormat(String) to String
{
	var PNG = "png";
	var JPEG = "jpeg";
	var GIF = "gif";
	var WEBP = "webp";
	var BMP = "bmp";
	var TGA = "tga";
	var QOI = "qoi";
	var ASTC = "astc";
	var UNKNOWN = "unknown";
}

typedef FlxDecodedImage =
{
	var width:Int;
	var height:Int;
	var rgba:Bytes;
}

/**
 * Decodes image formats Lime can not read on its own: BMP, TGA and QOI.
 * PNG and JPEG still go through Lime.
 * @since 6.1.2-fork
 */
class FlxImageDecoder
{
	public static function detect(bytes:Bytes, ?fileName:String):FlxImageFormat
	{
		if (bytes == null || bytes.length < 4)
			return UNKNOWN;
		final b0 = bytes.get(0), b1 = bytes.get(1), b2 = bytes.get(2), b3 = bytes.get(3);
		if (b0 == 0x89 && b1 == 0x50 && b2 == 0x4E && b3 == 0x47)
			return PNG;
		if (b0 == 0xFF && b1 == 0xD8)
			return JPEG;
		if (b0 == 0x47 && b1 == 0x49 && b2 == 0x46)
			return GIF;
		if (b0 == 0x71 && b1 == 0x6F && b2 == 0x69 && b3 == 0x66)
			return QOI;
		if (b0 == 0x13 && b1 == 0xAB && b2 == 0xA1 && b3 == 0x5C)
			return ASTC;
		if (b0 == 0x52 && b1 == 0x49 && b2 == 0x46 && b3 == 0x46 && bytes.length >= 12 && bytes.getString(8, 4) == "WEBP")
			return WEBP;
		if (b0 == 0x42 && b1 == 0x4D && bytes.length >= 30)
			return BMP;
		if (fileName != null && StringTools.endsWith(fileName.toLowerCase(), ".tga"))
			return TGA;
		if (looksLikeTga(bytes))
			return TGA;
		return UNKNOWN;
	}

	public static function canDecode(format:FlxImageFormat):Bool
	{
		return format == BMP || format == TGA || format == QOI;
	}

	public static function decodeRaw(bytes:Bytes, ?fileName:String):Null<FlxDecodedImage>
	{
		try
		{
			return switch (detect(bytes, fileName))
			{
				case BMP: decodeBmp(bytes);
				case TGA: decodeTga(bytes);
				case QOI: decodeQoi(bytes);
				default: null;
			}
		}
		catch (_:Dynamic)
		{
			return null;
		}
	}

	/**
	 * Decodes any supported image into a Lime image, trying Lime first for PNG and JPEG.
	 */
	public static function decodeImage(bytes:Bytes, ?fileName:String):Null<Image>
	{
		if (bytes == null)
			return null;
		final format = detect(bytes, fileName);
		if (!canDecode(format))
			return try Image.fromBytes(bytes) catch (_:Dynamic) null;
		final raw = decodeRaw(bytes, fileName);
		if (raw == null)
			return null;
		final buffer = new ImageBuffer(UInt8Array.fromBytes(raw.rgba), raw.width, raw.height);
		return new Image(buffer, 0, 0, raw.width, raw.height);
	}

	public static function decodeBitmapData(bytes:Bytes, ?fileName:String):Null<BitmapData>
	{
		final image = #if (sys && lime_cffi) Image.decodeAs(BGRA32, true, () -> decodeImage(bytes, fileName)) #else decodeImage(bytes, fileName) #end;
		return image == null ? null : BitmapData.fromImage(image);
	}

	#if sys
	public static function fromFile(path:String):Null<BitmapData>
	{
		if (!sys.FileSystem.exists(path))
			return null;
		return decodeBitmapData(sys.io.File.getBytes(path), path);
	}
	#end

	static function looksLikeTga(bytes:Bytes):Bool
	{
		if (bytes.length < 18)
			return false;
		final type = bytes.get(2);
		final colorMap = bytes.get(1);
		final depth = bytes.get(16);
		return (type == 2 || type == 3 || type == 10 || type == 11) && colorMap <= 1 && (depth == 8 || depth == 24 || depth == 32)
			&& bytes.getUInt16(12) > 0 && bytes.getUInt16(14) > 0;
	}

	public static function decodeBmp(bytes:Bytes):Null<FlxDecodedImage>
	{
		final dataOffset = bytes.getInt32(10);
		final headerSize = bytes.getInt32(14);
		final width = bytes.getInt32(18);
		var height = bytes.getInt32(22);
		final bpp = bytes.getUInt16(28);
		final compression = headerSize >= 40 ? bytes.getInt32(30) : 0;
		final topDown = height < 0;
		if (topDown)
			height = -height;
		if (width <= 0 || height <= 0 || (compression != 0 && compression != 3 && compression != 6))
			return null;

		var redMask = 0x00FF0000, greenMask = 0x0000FF00, blueMask = 0x000000FF, alphaMask = 0;
		if (compression == 3 || compression == 6)
		{
			final masks = headerSize >= 52 ? 14 + 40 : 14 + headerSize;
			redMask = bytes.getInt32(masks);
			greenMask = bytes.getInt32(masks + 4);
			blueMask = bytes.getInt32(masks + 8);
			if (headerSize >= 56 || compression == 6)
				alphaMask = bytes.getInt32(masks + 12);
		}
		else if (bpp == 32)
		{
			alphaMask = 0xFF000000;
		}

		var palette:Array<Int> = null;
		if (bpp <= 8)
		{
			final colors = headerSize >= 40 && bytes.getInt32(46) > 0 ? bytes.getInt32(46) : 1 << bpp;
			final start = 14 + headerSize;
			palette = [for (i in 0...colors) bytes.get(start + i * 4 + 2) << 16 | bytes.get(start + i * 4 + 1) << 8 | bytes.get(start + i * 4)];
		}

		final stride = ((width * bpp + 31) >> 5) << 2;
		final out = Bytes.alloc(width * height * 4);
		var anyAlpha = false;

		for (row in 0...height)
		{
			final y = topDown ? row : height - 1 - row;
			final rowStart = dataOffset + row * stride;
			for (x in 0...width)
			{
				var r = 0, g = 0, b = 0, a = 255;
				switch (bpp)
				{
					case 32 | 16:
						final value = bpp == 32 ? bytes.getInt32(rowStart + x * 4) : bytes.getUInt16(rowStart + x * 2);
						if (bpp == 16 && compression == 0)
						{
							r = ((value >> 10) & 31) * 255 >> 5;
							g = ((value >> 5) & 31) * 255 >> 5;
							b = (value & 31) * 255 >> 5;
						}
						else
						{
							r = channel(value, redMask);
							g = channel(value, greenMask);
							b = channel(value, blueMask);
							if (alphaMask != 0)
							{
								a = channel(value, alphaMask);
								if (a != 0)
									anyAlpha = true;
							}
						}
					case 24:
						final p = rowStart + x * 3;
						b = bytes.get(p);
						g = bytes.get(p + 1);
						r = bytes.get(p + 2);
					case 8 | 4 | 1:
						final bitIndex = x * bpp;
						final byte = bytes.get(rowStart + (bitIndex >> 3));
						final shift = 8 - bpp - (bitIndex & 7);
						final index = (byte >> shift) & ((1 << bpp) - 1);
						final color = index < palette.length ? palette[index] : 0;
						r = (color >> 16) & 0xFF;
						g = (color >> 8) & 0xFF;
						b = color & 0xFF;
					default:
						return null;
				}
				final o = (y * width + x) * 4;
				out.set(o, r);
				out.set(o + 1, g);
				out.set(o + 2, b);
				out.set(o + 3, a);
			}
		}

		if (alphaMask != 0 && !anyAlpha)
			for (i in 0...width * height)
				out.set(i * 4 + 3, 255);

		return {width: width, height: height, rgba: out};
	}

	static function channel(value:Int, mask:Int):Int
	{
		if (mask == 0)
			return 0;
		var shift = 0;
		var m = mask;
		while ((m & 1) == 0)
		{
			m = m >>> 1;
			shift++;
		}
		final bits = m;
		final raw = (value >>> shift) & bits;
		return bits == 0xFF ? raw : Std.int(raw * 255 / bits);
	}

	public static function decodeTga(bytes:Bytes):Null<FlxDecodedImage>
	{
		final idLength = bytes.get(0);
		final colorMapType = bytes.get(1);
		final type = bytes.get(2);
		final mapLength = bytes.getUInt16(5);
		final mapDepth = bytes.get(7);
		final width = bytes.getUInt16(12);
		final height = bytes.getUInt16(14);
		final depth = bytes.get(16);
		final descriptor = bytes.get(17);
		if (width == 0 || height == 0)
			return null;

		final rle = type == 10 || type == 11;
		final gray = type == 3 || type == 11;
		if (type != 2 && type != 3 && type != 10 && type != 11)
			return null;
		final pixelSize = depth >> 3;
		if (pixelSize < 1 || pixelSize > 4)
			return null;

		var pos = 18 + idLength + (colorMapType == 1 ? mapLength * ((mapDepth + 7) >> 3) : 0);
		final topOrigin = (descriptor & 0x20) != 0;
		final rightOrigin = (descriptor & 0x10) != 0;
		final out = Bytes.alloc(width * height * 4);
		final total = width * height;
		var index = 0;

		inline function write(p:Int)
		{
			var r, g, b, a = 255;
			if (gray)
			{
				r = g = b = bytes.get(p);
				if (pixelSize == 2)
					a = bytes.get(p + 1);
			}
			else if (pixelSize == 2)
			{
				final v = bytes.getUInt16(p);
				r = ((v >> 10) & 31) * 255 >> 5;
				g = ((v >> 5) & 31) * 255 >> 5;
				b = (v & 31) * 255 >> 5;
			}
			else
			{
				b = bytes.get(p);
				g = bytes.get(p + 1);
				r = bytes.get(p + 2);
				if (pixelSize == 4)
					a = bytes.get(p + 3);
			}
			final px = index % width;
			final py = Std.int(index / width);
			final x = rightOrigin ? width - 1 - px : px;
			final y = topOrigin ? py : height - 1 - py;
			final o = (y * width + x) * 4;
			out.set(o, r);
			out.set(o + 1, g);
			out.set(o + 2, b);
			out.set(o + 3, a);
			index++;
		}

		while (index < total)
		{
			if (!rle)
			{
				write(pos);
				pos += pixelSize;
				continue;
			}
			final header = bytes.get(pos++);
			final count = (header & 0x7F) + 1;
			if ((header & 0x80) != 0)
			{
				for (_ in 0...count)
					if (index < total)
						write(pos);
				pos += pixelSize;
			}
			else
			{
				for (_ in 0...count)
					if (index < total)
					{
						write(pos);
						pos += pixelSize;
					}
			}
		}

		return {width: width, height: height, rgba: out};
	}

	public static function decodeQoi(bytes:Bytes):Null<FlxDecodedImage>
	{
		final width = readUInt32BE(bytes, 4);
		final height = readUInt32BE(bytes, 8);
		if (width <= 0 || height <= 0)
			return null;

		final out = Bytes.alloc(width * height * 4);
		final index = new haxe.ds.Vector<Int>(64);
		for (i in 0...64)
			index[i] = 0;

		var r = 0, g = 0, b = 0, a = 255;
		var pos = 14;
		var run = 0;
		final end = bytes.length - 8;

		for (pixel in 0...width * height)
		{
			if (run > 0)
			{
				run--;
			}
			else if (pos < end)
			{
				final tag = bytes.get(pos++);
				if (tag == 0xFE)
				{
					r = bytes.get(pos++);
					g = bytes.get(pos++);
					b = bytes.get(pos++);
				}
				else if (tag == 0xFF)
				{
					r = bytes.get(pos++);
					g = bytes.get(pos++);
					b = bytes.get(pos++);
					a = bytes.get(pos++);
				}
				else
				{
					switch (tag >> 6)
					{
						case 0:
							final c = index[tag & 63];
							r = (c >> 24) & 0xFF;
							g = (c >> 16) & 0xFF;
							b = (c >> 8) & 0xFF;
							a = c & 0xFF;
						case 1:
							r = (r + ((tag >> 4) & 3) - 2) & 0xFF;
							g = (g + ((tag >> 2) & 3) - 2) & 0xFF;
							b = (b + (tag & 3) - 2) & 0xFF;
						case 2:
							final next = bytes.get(pos++);
							final dg = (tag & 63) - 32;
							r = (r + dg - 8 + ((next >> 4) & 15)) & 0xFF;
							g = (g + dg) & 0xFF;
							b = (b + dg - 8 + (next & 15)) & 0xFF;
						default:
							run = tag & 63;
					}
				}
				index[(r * 3 + g * 5 + b * 7 + a * 11) & 63] = (r << 24) | (g << 16) | (b << 8) | a;
			}
			final o = pixel * 4;
			out.set(o, r);
			out.set(o + 1, g);
			out.set(o + 2, b);
			out.set(o + 3, a);
		}

		return {width: width, height: height, rgba: out};
	}

	static inline function readUInt32BE(bytes:Bytes, pos:Int):Int
	{
		return (bytes.get(pos) << 24) | (bytes.get(pos + 1) << 16) | (bytes.get(pos + 2) << 8) | bytes.get(pos + 3);
	}
}
