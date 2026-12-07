package flixel.effects;

import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.util.FlxColor;

class FlxBurst extends FlxTypedGroup<FlxSprite>
{
	public var gravity:Float = 700;

	public var followScroll:Bool = false;

	public var shrink:Bool = true;

	final lifetimes:haxe.ds.ObjectMap<FlxSprite, Float> = new haxe.ds.ObjectMap();

	public function new(maxSize:Int = 96)
	{
		super(maxSize);
	}

	function makeParticle():FlxSprite
	{
		final particle:FlxSprite = new FlxSprite();
		particle.makeGraphic(8, 8, FlxColor.WHITE);
		return particle;
	}

	public function burst(x:Float, y:Float, count:Int = 14, ?colors:Array<FlxColor>, speed:Float = 280, life:Float = 0.7, size:Float = 8, spread:Float = 360,
			direction:Float = -90):Void
	{
		final palette:Array<FlxColor> = colors != null && colors.length > 0 ? colors : [FlxColor.WHITE];
		for (i in 0...count)
		{
			final particle:FlxSprite = recycle(FlxSprite, makeParticle);
			particle.scale.set(size / 8, size / 8);
			particle.updateHitbox();
			particle.color = palette[FlxG.random.int(0, palette.length - 1)];
			particle.alpha = 1;
			particle.angle = FlxG.random.float(0, 360);
			particle.angularVelocity = FlxG.random.float(-360, 360);
			if (!followScroll)
				particle.scrollFactor.set();
			particle.setPosition(x - particle.width / 2, y - particle.height / 2);
			final heading:Float = (direction + FlxG.random.float(-spread / 2, spread / 2)) * Math.PI / 180;
			final power:Float = speed * FlxG.random.float(0.45, 1);
			particle.velocity.set(Math.cos(heading) * power, Math.sin(heading) * power);
			particle.acceleration.set(0, gravity);
			final duration:Float = life * FlxG.random.float(0.7, 1.15);
			particle.health = duration;
			lifetimes.set(particle, duration);
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		for (particle in members)
		{
			if (particle == null || !particle.exists)
				continue;
			particle.health -= elapsed;
			final total:Float = lifetimes.exists(particle) ? lifetimes.get(particle) : 1;
			final ratio:Float = Math.max(0, particle.health / total);
			particle.alpha = ratio;
			if (shrink)
			{
				final base:Float = particle.frameWidth > 0 ? particle.width / particle.frameWidth : 1;
				particle.scale.set(base * (0.4 + 0.6 * ratio), base * (0.4 + 0.6 * ratio));
			}
			if (particle.health <= 0)
				particle.kill();
		}
	}

	override public function destroy():Void
	{
		lifetimes.clear();
		super.destroy();
	}
}
