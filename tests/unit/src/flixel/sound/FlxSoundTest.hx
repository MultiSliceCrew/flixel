package flixel.sound;

import massive.munit.Assert;

class FlxSoundTest
{
	@Test // #1511
	function testLoadEmbeddedInvalidSoundPathNoCrash()
	{
		var sound = new FlxSound();
		sound.loadEmbedded("assets/invalid");
		sound.play();
	}

	#if lime
	function make():FlxSound
	{
		final sound = new FlxSound();
		@:privateAccess sound._source = new lime.media.AudioSource();
		sound.exists = true;
		return sound;
	}

	@Test
	function testQueuedStart()
	{
		final sound = make();
		sound.time = -500;
		Assert.isFalse(sound.playing);
		sound.play(true, -500);
		Assert.isTrue(sound.playing);
		sound.pause();
		Assert.isFalse(sound.playing);
		sound.resume();
		Assert.isTrue(sound.playing);
	}

	@Test
	function testRestartInsideOnComplete()
	{
		final sound = make();
		var times = 0;
		sound.onComplete = () ->
		{
			times++;
			sound.play(true, -500);
		};
		@:privateAccess sound.stopped();
		Assert.areEqual(1, times);
		Assert.isTrue(sound.playing);
		sound.onComplete = () -> sound.destroy();
		@:privateAccess sound.stopped();
		Assert.isFalse(sound.playing);
	}

	#if FLX_SOUND_SYSTEM
	@Test
	function testFocus()
	{
		final sound = make();
		sound.play(true, -500);
		@:privateAccess sound.onFocusLost();
		@:privateAccess sound.onFocusLost();
		Assert.isFalse(sound.playing);
		@:privateAccess sound.onFocus();
		Assert.isTrue(sound.playing);

		@:privateAccess sound.onFocusLost();
		sound.pause();
		@:privateAccess sound.onFocus();
		Assert.isFalse(sound.playing);

		sound.resume();
		@:privateAccess sound.onFocusLost();
		sound.stop();
		@:privateAccess sound.onFocus();
		Assert.isFalse(sound.playing);
	}
	#end

	@Test
	function testFadeInStartsAtFrom()
	{
		final sound = make();
		sound.fadeIn(1, 0.25, 1);
		Assert.areEqual(0.25, sound.volume);
		sound.fadeTween.cancel();
	}
	#end
}
