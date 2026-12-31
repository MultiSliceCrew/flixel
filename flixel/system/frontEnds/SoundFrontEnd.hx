package flixel.system.frontEnds;

#if FLX_SOUND_SYSTEM
import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxMath;
import flixel.sound.FlxSound;
import flixel.sound.FlxSoundGroup;
import flixel.system.FlxAssets;
import flixel.system.ui.FlxSoundTray;
import flixel.text.FlxInputText;
import flixel.util.FlxSignal;
import openfl.media.Sound;

/**
 * Accessed via `FlxG.sound`.
 */
@:allow(flixel.FlxG)
class SoundFrontEnd
{
	/**
	 * A handy container for a background music object.
	 */
	public var music:FlxSound;
	
	/**
	 * Whether or not the game sounds are muted.
	 */
	public var muted(default, set):Bool = false;
	
	public function set_muted(v:Bool):Bool
	{
		return muted = #if mobile false #else v #end;
	}
	
	/**
	 * Set this hook to get a callback whenever the volume changes.
	 * Function should take the form myVolumeHandler(volume:Float).
	 */
	@:deprecated("volumeHandler is deprecated, use onVolumeChange, instead")
	public var volumeHandler:Float->Void;
	
	/**
	 * A signal that gets dispatched whenever the volume changes.
	 */
	public var onVolumeChange(default, null):FlxTypedSignal<Float->Void> = new FlxTypedSignal<Float->Void>();
	
	#if FLX_KEYBOARD
	/**
	 * The key codes used to increase volume (see FlxG.keys for the keys available).
	 * Default keys: + (and numpad +). Set to null to deactivate.
	 */
	public var volumeUpKeys:Array<FlxKey> = [PLUS, NUMPADPLUS];
	
	/**
	 * The keys to decrease volume (see FlxG.keys for the keys available).
	 * Default keys: - (and numpad -). Set to null to deactivate.
	 */
	public var volumeDownKeys:Array<FlxKey> = [MINUS, NUMPADMINUS];
	
	/**
	 * The keys used to mute / unmute the game (see FlxG.keys for the keys available).
	 * Default keys: 0 (and numpad 0). Set to null to deactivate.
	 */
	public var muteKeys:Array<FlxKey> = [ZERO, NUMPADZERO];
	#end
	
	/**
	 * Whether or not the soundTray should be shown when any of the
	 * volumeUp-, volumeDown- or muteKeys is pressed.
	 */
	public var soundTrayEnabled:Bool = true;
	
	#if FLX_SOUND_TRAY
	/**
	 * The sound tray display container.
	 * A getter for `FlxG.game.soundTray`.
	 */
	public var soundTray(get, never):FlxSoundTray;
	
	inline function get_soundTray()
	{
		return FlxG.game.soundTray;
	}
	#end
	
	/**
	 * The group sounds played via playMusic() are added to unless specified otherwise.
	 */
	public var defaultMusicGroup:FlxSoundGroup = new FlxSoundGroup();
	
	/**
	 * The group sounds in load() / play() / stream() are added to unless specified otherwise.
	 */
	public var defaultSoundGroup:FlxSoundGroup = new FlxSoundGroup();
	
	/**
	 * A list of all the sounds being played in the game.
	 */
	public var list(default, null):FlxTypedGroup<FlxSound> = new FlxTypedGroup<FlxSound>();
	
	/**
	 * Set this to a number between 0 and 1 to change the global volume.
	 */
	public var volume(default, set):Float = 1;
	
		public var ducked(default, null):Bool = false;
	
	var _duckRestore:Float = 1;
	
	var _duckSound:Null<FlxSound> = null;
	
	public function duckMusic(volume = 0.3, duration = 0.25):Void
	{
		if (music == null)
			return;
		if (!ducked || _duckSound != music)
		{
			_duckRestore = music.volume;
			_duckSound = music;
		}
		ducked = true;
		fadeTo(music, _duckRestore * volume, duration);
	}
	
	public function unduckMusic(duration = 0.4):Void
	{
		if (!ducked)
			return;
		ducked = false;
		final target = _duckSound;
		_duckSound = null;
		if (target == null || !target.exists)
			return;
		fadeTo(target, _duckRestore, duration);
	}
	
	var _fades:Array<FlxSoundFade> = [];
	
	public function fadeTo(sound:FlxSound, volume:Float, duration = 1.0, ?onComplete:Void->Void):Void
	{
		if (sound == null || !sound.exists)
			return;
		cancelFade(sound);
		if (sound.fadeTween != null)
			sound.fadeTween.cancel();
		if (duration <= 0)
		{
			sound.volume = volume;
			if (onComplete != null)
				onComplete();
			return;
		}
		_fades.push(new FlxSoundFade(sound, volume, duration, onComplete));
	}
	
	public function cancelFade(sound:FlxSound):Bool
	{
		for (fade in _fades)
		{
			if (fade.sound == sound)
				return _fades.remove(fade);
		}
		return false;
	}
	
	public function isFading(sound:FlxSound):Bool
	{
		for (fade in _fades)
		{
			if (fade.sound == sound)
				return true;
		}
		return false;
	}
	
	function updateFades(elapsed:Float):Void
	{
		if (_fades.length == 0)
			return;
		for (fade in _fades.copy())
		{
			if (!_fades.contains(fade))
				continue;
			if (fade.taken())
			{
				_fades.remove(fade);
				if (fade.sound.exists && fade.sound != music && _leaving.contains(fade.sound))
					leave(fade.sound);
				continue;
			}
			if (!fade.step(elapsed))
				continue;
			_fades.remove(fade);
			if (fade.onComplete != null)
				fade.onComplete();
		}
	}
	
	var _leaving:Array<FlxSound> = [];
	
	function leave(sound:FlxSound):Void
	{
		_leaving.remove(sound);
		sound.stop();
		sound.destroy();
	}
	
	var _namedGroups:Map<String, FlxSoundGroup> = new Map();
	var _lastPlayed:Map<String, Float> = new Map();
	var _playing:Map<String, Array<FlxSound>> = new Map();
	var _positional:Array<FlxPositionalSound> = [];

	/**
	 * Where the player hears from, for `playAt()`. The center of the main camera when `null`.
	 * @since 6.2.1-fork
	 */
	public var listener:Null<flixel.FlxObject> = null;

	/**
	 * A sound group made the first time its name is asked for, such as "sfx", "voices" or "ui",
	 * so each kind of sound can have its own volume.
	 * @since 6.2.1-fork
	 */
	public function group(name:String, volume:Float = 1):FlxSoundGroup
	{
		var found = _namedGroups.get(name);
		if (found == null)
			_namedGroups.set(name, found = new FlxSoundGroup(volume));
		return found;
	}

	/**
	 * Plays a sound with its pitch moved at random by up to `pitchVariance`, so repeated sounds
	 * don't sound the same. Picks one of `sounds` at random when more than one is given.
	 * @since 6.2.1-fork
	 */
	public function playVaried(sounds:Array<FlxSoundAsset>, volume = 1.0, pitchVariance = 0.08, ?group:FlxSoundGroup):Null<FlxSound>
	{
		if (sounds == null || sounds.length == 0)
			return null;
		final sound = play(sounds[FlxG.random.int(0, sounds.length - 1)], volume, false, group);
		#if FLX_PITCH
		if (sound != null)
			sound.pitch = 1 + FlxG.random.float(-pitchVariance, pitchVariance);
		#end
		return sound;
	}

	/**
	 * Plays a sound only if it was not played in the last `minInterval` seconds and fewer than
	 * `maxInstances` copies of it are playing, so fast repeats don't pile up.
	 * @since 6.2.1-fork
	 */
	public function playLimited(embeddedSound:FlxSoundAsset, minInterval = 0.05, maxInstances = 4, volume = 1.0, ?group:FlxSoundGroup):Null<FlxSound>
	{
		final key:String = limitKey(embeddedSound);
		final now:Float = haxe.Timer.stamp();
		final last:Null<Float> = _lastPlayed.get(key);
		if (last != null && now - last < minInterval)
			return null;
		var active = _playing.get(key);
		if (active == null)
			_playing.set(key, active = []);
		for (sound in active.copy())
			if (!sound.playing || !sound.exists)
				active.remove(sound);
		if (active.length >= maxInstances)
			active.shift().stop();
		final sound = play(embeddedSound, volume, false, group);
		if (sound != null)
			active.push(sound);
		_lastPlayed.set(key, now);
		return sound;
	}

	var _limited:haxe.ds.ObjectMap<Dynamic, String> = new haxe.ds.ObjectMap();
	var _limitedCount:Int = 0;
	
	function limitKey(asset:Dynamic):String
	{
		if (Std.isOfType(asset, String))
			return asset;
		var key:Null<String> = _limited.get(asset);
		if (key == null)
		{
			key = '#${_limitedCount++}';
			_limited.set(asset, key);
		}
		return key;
	}
	
	/**
	 * Plays a sound that comes from a point in the world: it gets quieter with distance from
	 * `listener` and pans left or right. Pass `source` to have it follow an object while it plays.
	 * @since 6.2.1-fork
	 */
	public function playAt(embeddedSound:FlxSoundAsset, x:Float, y:Float, radius = 600.0, volume = 1.0, ?source:flixel.FlxObject, ?group:FlxSoundGroup, looped = false):Null<FlxSound>
	{
		final sound = load(embeddedSound, volume, looped, group, !looped);
		if (sound == null)
			return null;
		final entry = new FlxPositionalSound(sound, x, y, radius, volume, source);
		_positional.push(entry);
		updatePositional(entry);
		sound.play();
		return sound;
	}

	function updatePositional(entry:FlxPositionalSound):Void
	{
		var listenX:Float = 0;
		var listenY:Float = 0;
		if (listener != null)
		{
			listenX = listener.x + listener.width / 2;
			listenY = listener.y + listener.height / 2;
		}
		else if (FlxG.camera != null)
		{
			listenX = FlxG.camera.scroll.x + FlxG.camera.width / 2;
			listenY = FlxG.camera.scroll.y + FlxG.camera.height / 2;
		}
		if (entry.source != null)
		{
			entry.x = entry.source.x + entry.source.width / 2;
			entry.y = entry.source.y + entry.source.height / 2;
		}
		final dx:Float = entry.x - listenX;
		final dy:Float = entry.y - listenY;
		final distance:Float = Math.sqrt(dx * dx + dy * dy);
		final near:Float = Math.max(0, 1 - distance / entry.radius);
		entry.sound.volume = entry.volume * near * near;
		entry.sound.pan = Math.max(-1, Math.min(1, dx / entry.radius));
	}

	function updateAllPositional():Void
	{
		if (_positional.length == 0)
			return;
		for (entry in _positional.copy())
		{
			if (entry.sound == null || !entry.sound.exists || (!entry.sound.playing && !entry.sound.looped))
			{
				_positional.remove(entry);
				continue;
			}
			updatePositional(entry);
		}
	}

	public function crossFadeMusic(embeddedMusic:FlxSoundAsset, duration = 1.0, volume = 1.0, looped = true, stream:Bool = true, ?group:FlxSoundGroup):FlxSound
	{
		if (group == null)
			group = defaultMusicGroup;
		final old:Null<FlxSound> = music;
		if (ducked)
		{
			ducked = false;
			_duckSound = null;
		}
		final next = new FlxSound();
		next.loadAudio(embeddedMusic, stream, looped, false);
		next.persist = true;
		group.add(next);
		next.volume = duration > 0 ? 0 : volume;
		next.play();
		music = next;
		if (duration > 0)
			fadeTo(next, volume, duration);
		if (old != null && old != next)
		{
			if (duration > 0 && old.playing)
			{
				_leaving.push(old);
				fadeTo(old, 0, duration, () -> leave(old));
			}
			else
				leave(old);
		}
		return next;
	}
	
	/**
	 * Set up and play a looping background soundtrack.
	 *
	 * **Note:** If the `FLX_DEFAULT_SOUND_EXT` flag is enabled, you may omit the file extension
	 *
	 * @param   embeddedMusic  The sound file you want to loop in the background.
	 * @param   volume         How loud the sound should be, from 0 to 1.
	 * @param   looped         Whether to loop this music.
	 * @param   stream         Whether to stream the sound.
	 * @param   group          The group to add this sound to.
	 */
	public function playMusic(embeddedMusic:FlxSoundAsset, volume = 1.0, looped = true, stream:Bool = true, ?group:FlxSoundGroup):Void
	{
		if (group == null)
			group = defaultMusicGroup;
			
		if (music == null)
		{
			music = new FlxSound();
		}
		else if (music.active)
		{
			music.stop();
		}
		
		cancelFade(music);
		if (_duckSound == music)
		{
			ducked = false;
			_duckSound = null;
		}
		
		music.loadAudio(embeddedMusic, stream, looped, false);
		music.volume = volume;
		music.persist = true;
		group.add(music);
		music.play();
	}
	
	/**
	 * Creates a new FlxSound object.
	 *
	 * **Note:** If the `FLX_DEFAULT_SOUND_EXT` flag is enabled, you may omit the file extension
	 *
	 * @param   embeddedSound   The embedded sound resource you want to play.  To stream, use the optional URL parameter instead.
	 * @param   volume          How loud to play it (0 to 1).
	 * @param   looped          Whether to loop this sound.
	 * @param   group           The group to add this sound to.
	 * @param   autoDestroy     Whether to destroy this sound when it finishes playing.
	 *                          Leave this value set to "false" if you want to re-use this FlxSound instance.
	 * @param   autoPlay        Whether to play the sound.
	 * @param   stream          Whether to stream the sound.
	 * @param   onComplete      Called when the sound finished playing.
	 * @param   onLoad          Called when the sound finished loading.  Called immediately for succesfully loaded embedded sounds.
	 * @return  A FlxSound object.
	 */
	public function load(?embeddedSound:FlxSoundAsset, volume = 1.0, looped = false, ?group:FlxSoundGroup, autoDestroy = false, autoPlay = false,
			stream:Bool = false, ?onComplete:Void->Void, ?onLoad:Void->Void):FlxSound
	{
		if (embeddedSound == null)
		{
			FlxG.log.warn("FlxG.sound.load() requires either\nan embedded sound or a URL to work.");
			return null;
		}
		
		var sound:FlxSound = list.recycle(FlxSound);
		
		if (embeddedSound != null)
		{
			sound.loadAudio(embeddedSound, stream, looped, autoDestroy, onComplete);
			loadHelper(sound, volume, group, autoPlay);
			// Call OnlLoad() because the sound already loaded
			if (onLoad != null && sound._sound != null)
				onLoad();
		}
		
		return sound;
	}
	
	public function create(asset:FlxSoundAsset, ?group:FlxSoundGroup, allowCache = true):FlxSound
	{
		return load(asset, 1.0, false, group);
	}

	public function createStreamed(assetId:String, ?group:FlxSoundGroup):FlxSound
	{
		return load(assetId, 1.0, false, group, false, false, true);
	}

	function loadHelper(sound:FlxSound, volume:Float, group:FlxSoundGroup, autoPlay = false):FlxSound
	{
		if (group == null)
			group = defaultSoundGroup;
			
		sound.volume = volume;
		group.add(sound);
		
		if (autoPlay)
			sound.play();
			
		return sound;
	}
	
	/**
	 * Method for sound caching (especially useful on mobile targets). The game may freeze
	 * for some time the first time you try to play a sound if you don't use this method.
	 *
	 * @param   embeddedSound  Name of sound assets specified in your .xml project file
	 * @return  Cached Sound object
	 */
	public inline function cache(embeddedSound:String):Sound
	{
		// load the sound into the OpenFL assets cache
		if (FlxG.assets.exists(embeddedSound, SOUND))
			return FlxG.assets.getSoundUnsafe(embeddedSound, true);
		FlxG.log.error('Could not find a Sound asset with an ID of \'$embeddedSound\'.');
		return null;
	}
	
	/**
	 * Calls FlxG.sound.cache() on all sounds that are embedded.
	 * WARNING: can lead to high memory usage.
	 */
	public function cacheAll():Void
	{
		for (id in FlxG.assets.list(SOUND))
		{
			cache(id);
		}
	}
	
	/**
	 * Plays a sound from an embedded sound. Tries to recycle a cached sound first only if not streaming.
	 *
	 * **Note:** If the `FLX_DEFAULT_SOUND_EXT` flag is enabled, you may omit the file extension
	 *
	 * @param   embeddedSound  The embedded sound resource you want to play.
	 * @param   volume         How loud to play it (0 to 1).
	 * @param   looped         Whether to loop this sound.
	 * @param   group          The group to add this sound to.
	 * @param   autoDestroy    Whether to destroy this sound when it finishes playing.
	 *                         Leave this value set to "false" if you want to re-use this FlxSound instance.
	 * @param   stream         Whether to stream the sound.
	 * @param   onComplete     Called when the sound finished playing
	 * @return  A FlxSound object.
	 */
	public function play(embeddedSound:FlxSoundAsset, volume = 1.0, looped = false, ?group:FlxSoundGroup, autoDestroy = true, stream = false,
			?onComplete:Void->Void):FlxSound
	{
		if ((embeddedSound is String) && !stream)
		{
			embeddedSound = cache(embeddedSound);
		}
		var sound = list.recycle(FlxSound).loadAudio(embeddedSound, stream, looped, autoDestroy, onComplete);
		return loadHelper(sound, volume, group, true);
	}
	
	/**
	 * Pause all sounds currently playing.
	 */
	public function pause():Void
	{
		if (music != null && music.exists)
		{
			music.pause();
		}
		
		for (sound in list.members)
		{
			if (sound != null && sound.exists)
			{
				sound.pause();
			}
		}
	}
	
	/**
	 * Resume playing existing sounds.
	 */
	public function resume():Void
	{
		if (music != null && music.exists)
		{
			music.resume();
		}
		
		for (sound in list.members)
		{
			if (sound != null && sound.exists)
			{
				sound.resume();
			}
		}
	}
	
	/**
	 * Stops the current music and all sounds currently playing.
	 */
	public function stopAll():Void
	{
		if (music != null && music.exists && music.active)
		{
			music.stop();
		}
		
		for (sound in list.members)
		{
			if (sound != null && sound.exists && sound.active)
			{
				sound.stop();
			}
		}
	}

	public function playingSounds(includeMusic = false):Array<FlxSound>
	{
		final result:Array<FlxSound> = [];
		if (includeMusic && music != null && music.exists && music.playing)
			result.push(music);
		for (sound in list.members)
		{
			if (sound != null && sound.exists && sound.playing)
				result.push(sound);
		}
		return result;
	}

	public function stopAllExcept(keep:Array<FlxSound>, includeMusic = false):Void
	{
		if (includeMusic && music != null && music.exists && music.playing && !keep.contains(music))
			music.stop();
		for (sound in list.members)
		{
			if (sound != null && sound.exists && sound.playing && !keep.contains(sound))
				sound.stop();
		}
	}

	public function seekBy(ms:Float, includeMusic = true):Void
	{
		if (includeMusic && music != null && music.exists)
			music.time += ms;
		for (sound in list.members)
		{
			if (sound != null && sound.exists)
				sound.time += ms;
		}
	}

	/**
	 * Called by FlxGame on state changes to stop and destroy sounds.
	 *
	 * @param   forceDestroy  Kill sounds even if persist is true.
	 */
	public function destroy(forceDestroy = false):Void
	{
		if (music != null && (forceDestroy || !music.persist))
		{
			music.destroy();
			music = null;
		}
		
		if (forceDestroy)
			for (sound in _leaving.copy())
				leave(sound);
		
		for (sound in list.members)
		{
			if (sound != null && (forceDestroy || !sound.persist))
			{
				sound.destroy();
			}
		}
	}
	
	/**
	 * Toggles muted, also activating the sound tray.
	 */
	@:haxe.warning("-WDeprecated")
	public function toggleMuted():Void
	{
		muted = !muted;
		
		if (volumeHandler != null)
		{
			volumeHandler(muted ? 0 : volume);
		}
		
		onVolumeChange.dispatch(muted ? 0 : volume);
		
		showSoundTray(true);
	}
	
	/**
	 * Changes the volume by a certain amount, also activating the sound tray.
	 */
	public function changeVolume(Amount:Float):Void
	{
		muted = false;
		
		var logVolume:Float = linearToLog(logToLinear(volume) + Amount);
		
		// Makes sure that the volume is fully muted when it hits the lower limit and is fully set back to max when increased
		if (logVolume < 0.0011)
			logVolume = 0;
		else if (logVolume > 0.99)
			logVolume = 1;
			
		volume = logVolume;
		
		showSoundTray(Amount > 0);
	}
	
	public function linearToLog(x:Float, minValue:Float = 0.001):Float
	{
		// Ensure x is between 0 and 1
		x = Math.max(0, Math.min(1, x));
		
		// Convert linear scale to logarithmic
		return Math.exp(Math.log(minValue) * (1 - x));
	}
	
	public function logToLinear(x:Float, minValue:Float = 0.001):Float
	{
		// Ensure x is between minValue and 1
		x = Math.max(minValue, Math.min(1, x));
		
		// Convert logarithmic scale to linear
		return 1 - (Math.log(x) / Math.log(minValue));
	}
	
	/**
	 * Shows the sound tray if it is enabled.
	 * @param up Whether or not the volume is increasing.
	 */
	public function showSoundTray(up:Bool = false):Void
	{
		#if FLX_SOUND_TRAY
		if (FlxG.game.soundTray != null && soundTrayEnabled)
		{
			if (up)
				FlxG.game.soundTray.showIncrement();
			else
				FlxG.game.soundTray.showDecrement();
		}
		#end
	}
	
	function new()
	{
		#if FLX_SAVE
		loadSavedPrefs();
		#end
	}
	
	/**
	 * Called by the game loop to make sure the sounds get updated each frame.
	 */
	@:allow(flixel.FlxGame)
	function update(elapsed:Float):Void
	{
		if (music != null && music.active)
			music.update(elapsed);
			
		if (list != null && list.active)
			list.update(elapsed);

		updateFades(elapsed);
		updateAllPositional();
			
		#if FLX_KEYBOARD
		if (!FlxInputText.globalManager.isTyping)
		{
			if (FlxG.keys.anyJustReleased(muteKeys))
				toggleMuted();
			else if (FlxG.keys.anyJustReleased(volumeUpKeys))
				changeVolume(0.1);
			else if (FlxG.keys.anyJustReleased(volumeDownKeys))
				changeVolume(-0.1);
		}
		#end
	}
	
	@:allow(flixel.FlxGame)
	function onFocusLost():Void
	{
		if (music != null)
		{
			music.onFocusLost();
		}
		
		for (sound in _leaving)
			sound.onFocusLost();
		
		for (sound in list.members)
		{
			if (sound != null)
			{
				sound.onFocusLost();
			}
		}
	}
	
	@:allow(flixel.FlxGame)
	function onFocus():Void
	{
		if (music != null)
		{
			music.onFocus();
		}
		
		for (sound in _leaving)
			sound.onFocus();
		
		for (sound in list.members)
		{
			if (sound != null)
			{
				sound.onFocus();
			}
		}
	}
	
	#if FLX_SAVE
	/**
	 * Loads saved sound preferences if they exist.
	 */
	function loadSavedPrefs():Void
	{
		if (!FlxG.save.isBound)
			return;
			
		if (FlxG.save.data.volume != null)
		{
			volume = FlxG.save.data.volume;
		}
		
		if (FlxG.save.data.mute != null)
		{
			muted = FlxG.save.data.mute;
		}
	}
	#end
	
	@:haxe.warning("-WDeprecated")
	function set_volume(Volume:Float):Float
	{
		#if mobile Volume = 1; #end
		volume = FlxMath.bound(Volume, 0, 1);
		
		if (volumeHandler != null)
		{
			volumeHandler(muted ? 0 : volume);
		}
		
		onVolumeChange.dispatch(muted ? 0 : volume);
		
		return volume;
	}
}
#end

private class FlxSoundFade
{
	public final sound:flixel.sound.FlxSound;
	public final onComplete:Null<Void->Void>;
	
	final from:Float;
	final to:Float;
	final duration:Float;
	var elapsed:Float = 0;
	var last:Float;
	
	public function new(sound:flixel.sound.FlxSound, to:Float, duration:Float, onComplete:Null<Void->Void>)
	{
		this.sound = sound;
		this.to = to;
		this.duration = duration;
		this.onComplete = onComplete;
		from = sound.volume;
		last = from;
	}
	
	public function taken():Bool
	{
		return !sound.exists || Math.abs(sound.volume - last) > 0.000001 || (sound.fadeTween != null && sound.fadeTween.active);
	}
	
	public function step(seconds:Float):Bool
	{
		elapsed += seconds;
		final done:Bool = elapsed >= duration;
		sound.volume = done ? to : from + (to - from) * (elapsed / duration);
		last = sound.volume;
		return done;
	}
}

private class FlxPositionalSound
{
	public var sound:flixel.sound.FlxSound;
	public var x:Float;
	public var y:Float;
	public var radius:Float;
	public var volume:Float;
	public var source:Null<flixel.FlxObject>;

	public function new(sound:flixel.sound.FlxSound, x:Float, y:Float, radius:Float, volume:Float, source:Null<flixel.FlxObject>)
	{
		this.sound = sound;
		this.x = x;
		this.y = y;
		this.radius = Math.max(1, radius);
		this.volume = volume;
		this.source = source;
	}
}
