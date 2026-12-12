package flixel.effects;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.input.FlxPointer;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import flixel.util.FlxSignal.FlxTypedSignal;

class FlxClickEffects extends FlxBasic
{
	public static final NOTE_COLORS:Array<FlxColor> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	public var ripples(default, null):FlxRipple;

	public var bursts(default, null):FlxBurst;

	public var ringColor:FlxColor = 0xFFFDD835;

	public var ringRadius:Float = 34;

	public var ringThickness:Int = 4;

	public var ringDuration:Float = 0.42;

	public var colors:Array<FlxColor> = NOTE_COLORS;

	public var particles:Int = 6;

	public var particleSpeed:Float = 160;

	public var particleSize:Float = 8;

	public var particleLife:Float = 0.5;

	public var maxMovement:Float = 24;

	public var enabled:Bool = true;

	public final onClick:FlxTypedSignal<(x:Float, y:Float) -> Void> = new FlxTypedSignal();

	var mouseStart:FlxPoint = FlxPoint.get();

	var mouseDown:Bool = false;

	var touchStarts:Map<Int, FlxPoint> = [];

	final point:FlxPoint = FlxPoint.get();

	public function new(?camera:FlxCamera)
	{
		super();
		ripples = new FlxRipple();
		bursts = new FlxBurst(48);
		bursts.gravity = 0;
		bursts.shrink = true;
		if (camera != null)
			this.camera = camera;
	}

	public static function install(?camera:FlxCamera):FlxClickEffects
	{
		final effects:FlxClickEffects = new FlxClickEffects(camera);
		FlxG.plugins.addPlugin(effects);
		return effects;
	}

	public function spawn(x:Float, y:Float):Void
	{
		if (ringRadius > 0 && ringDuration > 0)
			ripples.ripple(x, y, ringColor, ringRadius, ringThickness, ringDuration);
		if (particles > 0)
			bursts.burst(x, y, particles, colors, particleSpeed, particleLife, particleSize, 360, 0);
		onClick.dispatch(x, y);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		syncCameras();
		if (enabled)
			checkInput();
		ripples.update(elapsed);
		bursts.update(elapsed);
	}

	override public function draw():Void
	{
		syncCameras();
		ripples.draw();
		bursts.draw();
	}

	function targetCamera():FlxCamera
	{
		if (_cameras != null && _cameras.length > 0)
			return _cameras[_cameras.length - 1];
		final list:Array<FlxCamera> = FlxG.cameras.list;
		return list.length > 0 ? list[list.length - 1] : FlxG.camera;
	}

	function syncCameras():Void
	{
		final cameras:Array<FlxCamera> = [targetCamera()];
		ripples.cameras = cameras;
		bursts.cameras = cameras;
	}

	function checkInput():Void
	{
		final camera:FlxCamera = targetCamera();
		if (camera == null)
			return;

		#if FLX_MOUSE
		if (FlxG.mouse.justPressed)
		{
			mouseDown = true;
			mouseStart.set(FlxG.mouse.gameX, FlxG.mouse.gameY);
		}
		if (mouseDown && FlxG.mouse.justReleased)
		{
			mouseDown = false;
			if (withinMovement(FlxG.mouse, mouseStart))
				spawnAt(FlxG.mouse, camera);
		}
		#end

		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			final id:Int = touch.touchPointID;
			if (touch.justPressed)
			{
				var start:Null<FlxPoint> = touchStarts.get(id);
				if (start == null)
					touchStarts.set(id, start = FlxPoint.get());
				start.set(touch.gameX, touch.gameY);
			}
			if (touch.justReleased)
			{
				final start:Null<FlxPoint> = touchStarts.get(id);
				if (start != null)
				{
					if (withinMovement(touch, start))
						spawnAt(touch, camera);
					touchStarts.remove(id);
					start.put();
				}
			}
		}
		#end
	}

	function withinMovement(pointer:FlxPointer, start:FlxPoint):Bool
	{
		if (maxMovement < 0)
			return true;
		final dx:Float = pointer.gameX - start.x;
		final dy:Float = pointer.gameY - start.y;
		return dx * dx + dy * dy <= maxMovement * maxMovement;
	}

	function spawnAt(pointer:FlxPointer, camera:FlxCamera):Void
	{
		pointer.getViewPosition(camera, point);
		spawn(point.x, point.y);
	}

	override public function destroy():Void
	{
		ripples.destroy();
		bursts.destroy();
		onClick.destroy();
		for (start in touchStarts)
			start.put();
		touchStarts.clear();
		mouseStart.put();
		point.put();
		super.destroy();
	}
}
