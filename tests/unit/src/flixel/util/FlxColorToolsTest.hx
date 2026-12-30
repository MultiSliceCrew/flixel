package flixel.util;

import flixel.math.FlxRandom;
import flixel.util.FlxColorBlend;
import flixel.util.FlxColorMatrix;
import massive.munit.Assert;
import openfl.display.BitmapData;

class FlxColorToolsTest
{
	static function near(expected:FlxColor, actual:FlxColor, margin:Int = 1, ?info:haxe.PosInfos):Void
	{
		if (Math.abs(expected.red - actual.red) > margin || Math.abs(expected.green - actual.green) > margin
			|| Math.abs(expected.blue - actual.blue) > margin || Math.abs(expected.alpha - actual.alpha) > margin)
			Assert.fail('Expected ${expected.toHexString()} but was ${actual.toHexString()}', info);
	}

	@Test
	function testRoundTrips()
	{
		final random = new FlxRandom(3);
		for (_ in 0...200)
		{
			final color:FlxColor = random.int(0, 0xFFFFFF) | (random.int(0, 255) << 24);
			final lab = FlxColorSpace.toOKLab(color);
			near(color, FlxColorSpace.fromOKLab(lab[0], lab[1], lab[2], color.alphaFloat));
			final lch = FlxColorSpace.toOKLCH(color);
			near(color, FlxColorSpace.fromOKLCH(lch[0], lch[1], lch[2], color.alphaFloat));
			near(color, FlxColorSpace.mix(color, FlxColor.RED, 0));
			near(FlxColor.RED, FlxColorSpace.mix(color, FlxColor.RED, 1));
		}
	}

	@Test
	function testContrast()
	{
		FlxAssert.areNear(21, FlxColorSpace.contrast(FlxColor.BLACK, FlxColor.WHITE));
		FlxAssert.areNear(1, FlxColorSpace.contrast(FlxColor.RED, FlxColor.RED));
		FlxAssert.colorsEqual(FlxColor.BLACK, FlxColorSpace.readableOn(FlxColor.YELLOW));
		FlxAssert.colorsEqual(FlxColor.WHITE, FlxColorSpace.readableOn(FlxColor.BLUE));
	}

	@Test
	function testCSS()
	{
		final cases:Map<String, Int> = [
			"red" => 0xFFFF0000,
			"Rebecca Purple" => 0xFF663399,
			"#0f8" => 0xFF00FF88,
			"#0f84" => 0x4400FF88,
			"#12345678" => 0x78123456,
			"rgb(255, 0, 128)" => 0xFFFF0080,
			"rgb(100% 0% 0% / 50%)" => 0x80FF0000,
			"rgba(0, 0, 255, 0.5)" => 0x800000FF,
			"rgb(none 255 none)" => 0xFF00FF00,
			"hsl(120, 100%, 50%)" => 0xFF00FF00,
			"hsl(0.5turn 100% 50%)" => 0xFF00FFFF,
			"hsl(400grad 100% 50%)" => 0xFFFF0000,
			"hsl(100grad 100% 50%)" => 0xFF80FF00,
			"hsv(240, 100%, 100%)" => 0xFF0000FF,
			"hwb(0 50% 50%)" => 0xFF808080,
			"oklch(100% 0 0)" => 0xFFFFFFFF,
			"transparent" => 0x00000000
		];
		for (text => expected in cases)
		{
			final color = FlxColorSpace.parseCSS(text);
			Assert.isNotNull(color, text);
			near(expected, color);
		}
		for (text in ["", "nope", "#12", "#12345", "rgb(1,2)", "rgb(a, b, c)", "rgb(1 2 3 / x)", "foo(1,2,3)"])
			Assert.isNull(FlxColorSpace.parseCSS(text), text);
	}

	@Test
	function testPalette()
	{
		final palette = FlxColorPalette.parse("red, #00f hsv(120, 100%, 100%)\nhwb(0 100% 0%) nothing");
		Assert.areEqual(4, palette.length);
		near(FlxColor.LIME, palette.get(2));
		near(FlxColor.WHITE, palette.get(-1));
		near(FlxColor.RED, palette.nearest(0xFFEE1111));
		final empty = new FlxColorPalette();
		FlxAssert.colorsEqual(FlxColor.TRANSPARENT, empty.get(3));
		FlxAssert.colorsEqual(FlxColor.PINK, empty.nearest(FlxColor.PINK));
		Assert.areEqual(6, FlxColorPalette.wheel(FlxColor.RED, 6).length);
		palette.sortByLightness();
		near(FlxColor.WHITE, palette.get(-1));
	}

	@Test
	function testSortByHueIsConsistent()
	{
		final random = new FlxRandom(9);
		final colors:Array<FlxColor> = [for (_ in 0...80) 0xFF000000 | random.int(0, 0xFFFFFF)];
		final first = new FlxColorPalette(colors).sortByHue().toString();
		random.shuffle(colors);
		Assert.areEqual(first, new FlxColorPalette(colors).sortByHue().toString());
	}

	@Test
	function testPaletteFromImage()
	{
		final bitmap = new BitmapData(20, 20, true, 0);
		bitmap.fillRect(new openfl.geom.Rectangle(0, 0, 20, 10), 0xFFFF0000);
		bitmap.fillRect(new openfl.geom.Rectangle(0, 10, 10, 5), 0xFF0000FF);
		final palette = FlxColorPalette.fromBitmap(bitmap, 5);
		Assert.areEqual(2, palette.length);
		near(FlxColor.RED, palette.get(0));
		near(FlxColor.BLUE, palette.get(1));
		new FlxColorPalette([FlxColor.WHITE]).quantize(bitmap, true);
		Assert.areEqual(0xFFFFFFFF, bitmap.getPixel32(1, 1));
		Assert.areEqual(0, bitmap.getPixel32(19, 19));
	}

	@Test
	function testBlend()
	{
		near(0xFF800000, FlxColorBlend.multiply(FlxColor.RED, 0xFF808080));
		near(FlxColor.WHITE, FlxColorBlend.screen(FlxColor.WHITE, 0xFF123456));
		near(0xFF804000, FlxColorBlend.blend(0xFF800000, 0xFF004000, ADD));
		near(FlxColor.RED, FlxColorBlend.blend(FlxColor.RED, FlxColor.BLUE, NORMAL, 0));
		near(0xFF7F007F, FlxColorBlend.over(FlxColor.RED, 0x7F0000FF), 2);
		final gray = FlxColorBlend.blend(FlxColor.BLUE, 0xFF777777, HUE);
		Assert.areEqual(gray.red, gray.green);
		Assert.areEqual(gray.red, gray.blue);
		near(0xFF777777, FlxColorBlend.blend(0xFF777777, FlxColor.RED, SATURATION));
	}

	@Test
	function testMatrix()
	{
		final color:FlxColor = 0xFF336699;
		FlxAssert.colorsEqual(color, new FlxColorMatrix().transform(color));
		FlxAssert.colorsEqual(0xFFCC9966, new FlxColorMatrix().invert().transform(color));
		FlxAssert.colorsEqual(color, new FlxColorMatrix().invert().invert().transform(color));
		near(color, new FlxColorMatrix().hue(360).transform(color));
		near(color, new FlxColorMatrix().hue(90).hue(-90).transform(color));
		final gray = new FlxColorMatrix().grayscale().transform(color);
		Assert.areEqual(gray.red, gray.blue);
		FlxAssert.colorsEqual(color, new FlxColorMatrix().sepia().lerp(0).transform(color));
		FlxAssert.colorsEqual(FlxColor.WHITE, new FlxColorMatrix().threshold(0.5).transform(0xFFC0C0C0));
		FlxAssert.colorsEqual(FlxColor.BLACK, new FlxColorMatrix().threshold(0.5).transform(0xFF404040));
		near(FlxColor.RED, new FlxColorMatrix().duotone(FlxColor.BLUE, FlxColor.RED).transform(FlxColor.WHITE));
	}
}
