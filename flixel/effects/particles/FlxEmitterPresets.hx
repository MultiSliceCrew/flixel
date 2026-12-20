package flixel.effects.particles;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.effects.particles.FlxEmitter.FlxEmitterMode;
import flixel.effects.particles.FlxEmitter.FlxTypedEmitter;
import flixel.effects.particles.FlxParticle.IFlxParticle;
import flixel.util.FlxColor;

/**
 * Ready-made settings for common particle effects. Each preset only changes the emitter's settings,
 * and makes small square particles when the emitter has none yet.
 *
 * ```haxe
 * var sparks = FlxEmitterPresets.sparks(new FlxEmitter(), FlxColor.YELLOW);
 * add(sparks);
 * sparks.burst(x, y, 20);
 * ```
 */
class FlxEmitterPresets
{
	/**
	 * Quick bright sparks that fly out in every direction, fall and shrink.
	 */
	public static function sparks<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, color:FlxColor = FlxColor.YELLOW, quantity:Int = 60):FlxTypedEmitter<T>
	{
		fill(emitter, 3, quantity);
		reset(emitter);
		emitter.launchMode = FlxEmitterMode.CIRCLE;
		emitter.speed.set(160, 360, 0, 40);
		emitter.lifespan.set(0.25, 0.55);
		emitter.scale.set(1, 1, 1.4, 1.4, 0, 0, 0.2, 0.2);
		emitter.alpha.set(1, 1, 0, 0.2);
		emitter.color.set(color, color, color.getDarkened(0.4));
		emitter.acceleration.set(0, 380, 0, 520);
		emitter.blend = ADD;
		return emitter;
	}

	/**
	 * Soft puffs that rise slowly, grow and fade.
	 */
	public static function smoke<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, color:FlxColor = 0xFF9A9A9A, quantity:Int = 40):FlxTypedEmitter<T>
	{
		fill(emitter, 10, quantity);
		reset(emitter);
		emitter.launchMode = FlxEmitterMode.CIRCLE;
		emitter.launchAngle.set(-115, -65);
		emitter.speed.set(15, 45, 5, 15);
		emitter.lifespan.set(1.1, 2.0);
		emitter.scale.set(0.6, 0.6, 0.9, 0.9, 1.6, 1.6, 2.4, 2.4);
		emitter.alpha.set(0.55, 0.7, 0, 0);
		emitter.color.set(color, color);
		emitter.angularVelocity.set(-30, 30);
		emitter.acceleration.set(0, -25, 0, -10);
		return emitter;
	}

	/**
	 * Paper bits thrown up that spin and fall. Each piece gets one of `colors`.
	 */
	public static function confetti<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, ?colors:Array<FlxColor>, quantity:Int = 80):FlxTypedEmitter<T>
	{
		if (colors == null || colors.length == 0)
			colors = [0xFFFF4D6D, 0xFFFFD23F, 0xFF3EC1D3, 0xFF7AE582, 0xFFB388EB];
		fill(emitter, 6, quantity);
		reset(emitter);
		emitter.launchMode = FlxEmitterMode.CIRCLE;
		emitter.launchAngle.set(-125, -55);
		emitter.speed.set(240, 460, 40, 80);
		emitter.lifespan.set(1.8, 3.0);
		emitter.alpha.set(1, 1, 0, 0.3);
		emitter.color.active = false;
		emitter.angularVelocity.set(-540, 540);
		emitter.scale.set(0.6, 1, 1, 1.4);
		emitter.acceleration.set(0, 420, 0, 460);
		emitter.drag.set(40, 0, 80, 0);
		emitter.onParticleEmit.add(particle -> particle.color = FlxG.random.getObject(colors));
		return emitter;
	}

	/**
	 * Small dust kicked up from the ground, good for footsteps and landings.
	 */
	public static function dust<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, color:FlxColor = 0xFFD8C8A8, quantity:Int = 24):FlxTypedEmitter<T>
	{
		fill(emitter, 5, quantity);
		reset(emitter);
		emitter.launchMode = FlxEmitterMode.CIRCLE;
		emitter.launchAngle.set(-170, -10);
		emitter.speed.set(30, 90, 0, 10);
		emitter.lifespan.set(0.3, 0.6);
		emitter.scale.set(0.5, 0.5, 0.8, 0.8, 1.2, 1.2, 1.6, 1.6);
		emitter.alpha.set(0.6, 0.8, 0, 0);
		emitter.color.set(color, color);
		emitter.acceleration.set(0, -30);
		return emitter;
	}

	/**
	 * Falling rain over the emitter's width. Make the emitter as wide as the screen and put it above it.
	 */
	public static function rain<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, color:FlxColor = 0xFF9FC4FF, quantity:Int = 150):FlxTypedEmitter<T>
	{
		if (emitter.length == 0)
			emitter.makeParticles(2, 12, FlxColor.WHITE, quantity);
		reset(emitter);
		emitter.launchMode = FlxEmitterMode.SQUARE;
		emitter.velocity.set(-60, 600, -30, 820);
		emitter.lifespan.set(0.8, 1.4);
		emitter.alpha.set(0.35, 0.6);
		emitter.color.set(color, color);
		return emitter;
	}

	/**
	 * Slow glowing specks that drift up, for magic or menu backgrounds.
	 */
	public static function sparkle<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, color:FlxColor = 0xFFFFF3B0, quantity:Int = 50):FlxTypedEmitter<T>
	{
		fill(emitter, 3, quantity);
		reset(emitter);
		emitter.launchMode = FlxEmitterMode.SQUARE;
		emitter.velocity.set(-15, -60, 15, -25);
		emitter.lifespan.set(1.5, 3);
		emitter.scale.set(0.5, 0.5, 1.4, 1.4, 0, 0, 0.3, 0.3);
		emitter.alpha.set(0.2, 1, 0, 0);
		emitter.color.set(color, color);
		emitter.blend = ADD;
		return emitter;
	}

	static function fill<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>, size:Int, quantity:Int):Void
	{
		if (emitter.length == 0)
			emitter.makeParticles(size, size, FlxColor.WHITE, quantity);
	}

	static function reset<T:FlxSprite & IFlxParticle>(emitter:FlxTypedEmitter<T>):Void
	{
		emitter.velocity.active = true;
		emitter.speed.active = true;
		emitter.color.active = true;
		emitter.alpha.active = true;
		emitter.scale.active = true;
		emitter.drag.set(0, 0);
		emitter.acceleration.set(0, 0);
		emitter.angularVelocity.set(0, 0);
		emitter.launchAngle.set(-180, 180);
		emitter.blend = null;
	}
}
