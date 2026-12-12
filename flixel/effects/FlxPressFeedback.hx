package flixel.effects;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.input.FlxPointer;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase;
import flixel.util.FlxSignal;

enum abstract FlxPressPhase(Int)
{
	var IDLE = 0;
	var PRESSING = 1;
	var RELEASING = 2;
}

class FlxPressFeedback extends FlxBasic
{
	public var target(default, set):FlxSprite;

	public var pressScale:Float = 0.92;

	public var overshoot:Float = 1.06;

	public var pressDuration:Float = 0.08;

	public var releaseDuration:Float = 0.24;

	public var maxMovement:Float = 24;

	public var enabled:Bool = true;

	public var pressed(default, null):Bool = false;

	public var phase(default, null):FlxPressPhase = IDLE;

	public final onPress:FlxSignal = new FlxSignal();

	public final onRelease:FlxSignal = new FlxSignal();

	public final onClick:FlxSignal = new FlxSignal();

	var baseScaleX:Float = 1;

	var baseScaleY:Float = 1;

	var timer:Float = 0;

	var fromScale:Float = 1;

	var mousePressed:Bool = false;

	var touchID:Int = -1;

	var startX:Float = 0;

	var startY:Float = 0;

	var moved:Bool = false;

	final point:FlxPoint = FlxPoint.get();

	public function new(?target:FlxSprite, pressScale:Float = 0.92)
	{
		super();
		this.pressScale = pressScale;
		this.target = target;
	}

	public static function attach(target:FlxSprite, ?onClick:Void->Void, pressScale:Float = 0.92):FlxPressFeedback
	{
		final feedback:FlxPressFeedback = new FlxPressFeedback(target, pressScale);
		if (onClick != null)
			feedback.onClick.add(onClick);
		return feedback;
	}

	public function press():Void
	{
		if (target == null)
			return;
		if (phase == IDLE)
		{
			baseScaleX = target.scale.x;
			baseScaleY = target.scale.y;
		}
		fromScale = currentFactor();
		pressed = true;
		phase = PRESSING;
		timer = 0;
		onPress.dispatch();
	}

	public function release(click:Bool = false):Void
	{
		if (!pressed)
			return;
		pressed = false;
		mousePressed = false;
		touchID = -1;
		fromScale = currentFactor();
		phase = RELEASING;
		timer = 0;
		onRelease.dispatch();
		if (click)
			onClick.dispatch();
	}

	public function cancel():Void
	{
		pressed = false;
		mousePressed = false;
		touchID = -1;
		restore();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (target == null)
			return;
		if (!target.exists || !target.visible || !enabled)
		{
			if (pressed || phase != IDLE)
				cancel();
			return;
		}
		updateInput();
		animate(elapsed);
	}

	function updateInput():Void
	{
		#if FLX_MOUSE
		if (mousePressed)
		{
			trackMovement(FlxG.mouse);
			if (FlxG.mouse.justReleased)
				release(!moved && overlapsPointer(FlxG.mouse));
			return;
		}
		#end

		#if FLX_TOUCH
		if (touchID != -1)
		{
			final touch = FlxG.touches.getByID(touchID);
			if (touch == null)
			{
				release(false);
				return;
			}
			trackMovement(touch);
			if (touch.justReleased)
				release(!moved && overlapsPointer(touch));
			return;
		}
		#end

		if (pressed)
			return;

		#if FLX_MOUSE
		if (FlxG.mouse.justPressed && overlapsPointer(FlxG.mouse))
		{
			mousePressed = true;
			begin(FlxG.mouse);
			return;
		}
		#end

		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			if (touch.justPressed && overlapsPointer(touch))
			{
				touchID = touch.touchPointID;
				begin(touch);
				return;
			}
		}
		#end
	}

	function begin(pointer:FlxPointer):Void
	{
		startX = pointer.gameX;
		startY = pointer.gameY;
		moved = false;
		press();
	}

	function trackMovement(pointer:FlxPointer):Void
	{
		if (moved || maxMovement < 0)
			return;
		final dx:Float = pointer.gameX - startX;
		final dy:Float = pointer.gameY - startY;
		if (dx * dx + dy * dy > maxMovement * maxMovement)
			moved = true;
	}

	public function overlapsPointer(pointer:FlxPointer):Bool
	{
		for (camera in target.getCameras())
		{
			if (target.overlapsPoint(pointer.getWorldPosition(camera, point), true, camera))
				return true;
		}
		return false;
	}

	function animate(elapsed:Float):Void
	{
		switch (phase)
		{
			case IDLE:
				return;
			case PRESSING:
				timer += elapsed;
				final progress:Float = pressDuration <= 0 ? 1 : Math.min(1, timer / pressDuration);
				apply(fromScale + (pressScale - fromScale) * FlxEase.quadOut(progress));
			case RELEASING:
				timer += elapsed;
				final progress:Float = releaseDuration <= 0 ? 1 : Math.min(1, timer / releaseDuration);
				final peak:Float = 0.55;
				var factor:Float;
				if (progress < peak)
					factor = fromScale + (overshoot - fromScale) * FlxEase.quadOut(progress / peak);
				else
					factor = overshoot + (1 - overshoot) * FlxEase.quadInOut((progress - peak) / (1 - peak));
				apply(factor);
				if (progress >= 1)
					restore();
		}
	}

	function currentFactor():Float
	{
		if (target == null || phase == IDLE || baseScaleX == 0)
			return 1;
		return target.scale.x / baseScaleX;
	}

	function apply(factor:Float):Void
	{
		target.scale.set(baseScaleX * factor, baseScaleY * factor);
	}

	function restore():Void
	{
		if (target != null && phase != IDLE)
			target.scale.set(baseScaleX, baseScaleY);
		phase = IDLE;
		timer = 0;
	}

	function set_target(value:FlxSprite):FlxSprite
	{
		if (value != target)
			cancel();
		return target = value;
	}

	override public function destroy():Void
	{
		cancel();
		target = null;
		onPress.destroy();
		onRelease.destroy();
		onClick.destroy();
		point.put();
		super.destroy();
	}
}
