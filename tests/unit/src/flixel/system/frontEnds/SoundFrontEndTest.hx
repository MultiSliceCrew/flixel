package flixel.system.frontEnds;

import flixel.FlxG;
import flixel.sound.FlxSound;
import massive.munit.Assert;

class SoundFrontEndTest
{
	#if FLX_SOUND_SYSTEM
	@Test // #1511
	function testPlayInvalidSoundPathNoCrash()
	{
		FlxG.sound.play("assets/invalid");
	}

	@Test // #1511
	function testPlayMusicInvalidSoundPathNoCrash()
	{
		FlxG.sound.playMusic("assets/invalid");
	}

	@Test // #1511
	function testLoadInvalidSoundPathNoCrash()
	{
		FlxG.sound.load("assets/invalid").play();
	}

	@Test
	function testFadeTo()
	{
		final sound = new FlxSound();
		sound.exists = true;
		var done = 0;
		FlxG.sound.fadeTo(sound, 0, 1, () -> done++);
		Assert.isTrue(FlxG.sound.isFading(sound));
		@:privateAccess FlxG.sound.updateFades(0.5);
		Assert.isTrue(Math.abs(sound.volume - 0.5) < 0.001);
		flixel.tweens.FlxTween.globalManager.clear();
		@:privateAccess FlxG.sound.updateFades(0.75);
		Assert.areEqual(0, sound.volume);
		Assert.areEqual(1, done);
		Assert.isFalse(FlxG.sound.isFading(sound));

		FlxG.sound.fadeTo(sound, 1, 1, () -> done++);
		@:privateAccess FlxG.sound.updateFades(0.25);
		sound.volume = 0.9;
		@:privateAccess FlxG.sound.updateFades(0.25);
		Assert.areEqual(0.9, sound.volume);
		Assert.isFalse(FlxG.sound.isFading(sound));
		Assert.areEqual(1, done);

		FlxG.sound.fadeTo(sound, 0.2, 0, () -> done++);
		Assert.areEqual(0.2, sound.volume);
		Assert.areEqual(2, done);
		sound.destroy();
	}

	@Test
	function testDuckMusic()
	{
		final before = FlxG.sound.music;
		final music = new FlxSound();
		music.exists = true;
		FlxG.sound.music = music;
		music.volume = 0.8;
		FlxG.sound.duckMusic(0.5, 0.2);
		@:privateAccess FlxG.sound.updateFades(1);
		Assert.isTrue(Math.abs(music.volume - 0.4) < 0.001);
		FlxG.sound.duckMusic(0.25, 0.2);
		@:privateAccess FlxG.sound.updateFades(1);
		Assert.isTrue(Math.abs(music.volume - 0.2) < 0.001);
		FlxG.sound.unduckMusic(0.2);
		@:privateAccess FlxG.sound.updateFades(1);
		Assert.isTrue(Math.abs(music.volume - 0.8) < 0.001);
		FlxG.sound.music = before;
		music.destroy();
	}

	@Test
	function testLimitKeysOfSounds()
	{
		final first = new openfl.media.Sound();
		final second = new openfl.media.Sound();
		@:privateAccess
		{
			Assert.areEqual(FlxG.sound.limitKey(first), FlxG.sound.limitKey(first));
			Assert.isFalse(FlxG.sound.limitKey(first) == FlxG.sound.limitKey(second));
			Assert.areEqual('a', FlxG.sound.limitKey('a'));
		}
	}
	#end
}
