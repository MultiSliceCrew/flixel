package flixel.util;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.util.FlxSpriteTools;
import massive.munit.Assert;
import openfl.display.BitmapData;

class FlxSpriteToolsTest extends FlxTest
{
	static function sparrow(names:Array<String>):FlxAtlasFrames
	{
		final graphic = FlxGraphic.fromBitmapData(new BitmapData(100, 100), true);
		final xml = '<TextureAtlas>${[for (i => name in names) '<SubTexture name="$name" x="${i * 5}" y="0" width="5" height="5"/>'].join("")}</TextureAtlas>';
		return FlxAtlasFrames.fromSparrow(graphic, Xml.parse(xml));
	}

	static function framesOf(sprite:FlxSprite, animation:String):String
	{
		return [for (index in sprite.animation.getByName(animation).frames) sprite.frames.frames[index].name].join(",");
	}

	@Test
	function testAllAnimations()
	{
		final sprite = new FlxSprite();
		sprite.frames = sparrow(["note0010", "note0002", "note hold0000", "note hold0001", "end_1.png", "alone"]);
		FlxSpriteTools.addAllAnimations(sprite, 24, false, "note hold");
		FlxAssert.arraysEqual(["note", "note hold", "end", "alone"], FlxSpriteTools.framePrefixes(sprite.frames));
		Assert.areEqual("note0002,note0010", framesOf(sprite, "note"));
		Assert.areEqual("note hold0000,note hold0001", framesOf(sprite, "note hold"));
		Assert.areEqual("end_1.png", framesOf(sprite, "end"));
		Assert.areEqual("alone", framesOf(sprite, "alone"));
		Assert.areEqual("note hold", FlxSpriteTools.currentAnimation(sprite));
		Assert.isFalse(FlxSpriteTools.playIfExists(sprite, "nothing"));
		Assert.areEqual("end", FlxSpriteTools.playFirst(sprite, ["nothing", "end", "note"]));
	}

	@Test
	function testFit()
	{
		final sprite = new FlxSprite().makeGraphic(100, 50);
		FlxSpriteTools.fitInto(sprite, 0, 0, 200, 200);
		FlxAssert.areNear(2, sprite.scale.x);
		FlxAssert.areNear(50, sprite.y);
		FlxSpriteTools.fitInto(sprite, 0, 0, 200, 200, COVER);
		FlxAssert.areNear(4, sprite.scale.x);
		FlxAssert.areNear(-100, sprite.x);
		FlxSpriteTools.fitInto(sprite, 0, 0, 200, 200, STRETCH);
		FlxAssert.areNear(200, sprite.width);
		FlxAssert.areNear(200, sprite.height);
	}

	@Test
	function testAlign()
	{
		final target = new FlxObject(100, 100, 50, 50);
		final object = new FlxObject(0, 0, 10, 20);
		FlxSpriteTools.alignTo(object, target, RIGHT, BOTTOM, false, 5);
		FlxAssert.areNear(135, object.x);
		FlxAssert.areNear(125, object.y);
		FlxSpriteTools.alignTo(object, target, LEFT, TOP, true, 5);
		FlxAssert.areNear(85, object.x);
		FlxAssert.areNear(75, object.y);
		FlxSpriteTools.alignTo(object, target, CENTER);
		FlxAssert.areNear(120, object.x);
		FlxAssert.areNear(75, object.y);
	}
}
