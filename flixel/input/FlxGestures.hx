package flixel.input;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;
import flixel.util.FlxDirection;
import flixel.util.FlxSignal.FlxTypedSignal;

typedef GesturePointer =
{
	var id:Int;
	var x:Float;
	var y:Float;
	var pressed:Bool;
	var justPressed:Bool;
	var justReleased:Bool;
}

/**
 * Recognizes taps, double taps, long presses, swipes, drags, pinches, two finger pans and rotations
 * from touches, or from the mouse when there are no touches.
 * Positions are in view coordinates of `FlxG.camera` unless `camera` is set.
 */
class FlxGestures
{
	public static var onTap(default, null) = new FlxTypedSignal<(x:Float, y:Float) -> Void>();
	public static var onDoubleTap(default, null) = new FlxTypedSignal<(x:Float, y:Float) -> Void>();
	public static var onLongPress(default, null) = new FlxTypedSignal<(x:Float, y:Float) -> Void>();
	public static var onSwipe(default, null) = new FlxTypedSignal<(direction:FlxDirection, speed:Float) -> Void>();
	public static var onDragStart(default, null) = new FlxTypedSignal<(x:Float, y:Float) -> Void>();
	public static var onDrag(default, null) = new FlxTypedSignal<(deltaX:Float, deltaY:Float) -> Void>();
	public static var onDragEnd(default, null) = new FlxTypedSignal<(velocityX:Float, velocityY:Float) -> Void>();
	public static var onPinch(default, null) = new FlxTypedSignal<(scale:Float, centerX:Float, centerY:Float) -> Void>();
	public static var onRotate(default, null) = new FlxTypedSignal<(degrees:Float, centerX:Float, centerY:Float) -> Void>();
	public static var onTwoFingerPan(default, null) = new FlxTypedSignal<(deltaX:Float, deltaY:Float) -> Void>();
	public static var onTwoFingerTap(default, null) = new FlxTypedSignal<(x:Float, y:Float) -> Void>();

	public static var tapDistance:Float = 18;
	public static var tapTime:Float = 0.3;
	public static var doubleTapTime:Float = 0.3;
	public static var doubleTapDistance:Float = 40;
	public static var longPressTime:Float = 0.5;
	public static var swipeDistance:Float = 60;
	public static var swipeTime:Float = 0.4;
	public static var mouseWheelZoom:Float = 0.1;
	public static var useMouse:Bool = true;
	public static var camera:Null<FlxCamera> = null;

	public static var enabled(default, null):Bool = false;
	public static var dragging(default, null):Bool = false;
	public static var pinching(default, null):Bool = false;
	public static var pointerCount(default, null):Int = 0;

	static var downId:Int = -999;
	static var downX:Float = 0;
	static var downY:Float = 0;
	static var downTime:Float = 0;
	static var lastX:Float = 0;
	static var lastY:Float = 0;
	static var moved:Bool = false;
	static var longFired:Bool = false;
	static var cancelled:Bool = false;
	static var lastTapTime:Float = -10;
	static var lastTapX:Float = 0;
	static var lastTapY:Float = 0;
	static var velocityX:Float = 0;
	static var velocityY:Float = 0;
	static var pinchDistance:Float = 0;
	static var pinchAngle:Float = 0;
	static var pinchCenterX:Float = 0;
	static var pinchCenterY:Float = 0;
	static var pinchMoved:Bool = false;
	static var pinchStartDistance:Float = 0;
	static var pinchStartAngle:Float = 0;
	static var pinchStartX:Float = 0;
	static var pinchStartY:Float = 0;
	static var twoFingerStart:Float = 0;
	static var clock:Float = 0;

	public static function enable():Void
	{
		if (enabled)
			return;
		enabled = true;
		FlxG.signals.preUpdate.add(update);
	}

	public static function disable():Void
	{
		if (!enabled)
			return;
		enabled = false;
		FlxG.signals.preUpdate.remove(update);
		reset();
	}

	public static function reset():Void
	{
		downId = -999;
		dragging = false;
		pinching = false;
		moved = false;
		longFired = false;
		cancelled = false;
		pinchDistance = 0;
	}

	public static function removeAll():Void
	{
		for (signal in [onTap, onDoubleTap, onLongPress, onDragStart, onTwoFingerTap])
			signal.removeAll();
		onSwipe.removeAll();
		onDrag.removeAll();
		onDragEnd.removeAll();
		onPinch.removeAll();
		onRotate.removeAll();
		onTwoFingerPan.removeAll();
	}

	/**
	 * Whether a pressed or just released pointer is over an object.
	 */
	public static function isOver(object:FlxBasic):Bool
	{
		if (object == null)
			return false;
		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
			if ((touch.pressed || touch.justReleased) && touch.overlaps(object))
				return true;
		#end
		#if FLX_MOUSE
		if (useMouse && FlxG.mouse.overlaps(object))
			return true;
		#end
		return false;
	}

	public static function pointers():Array<GesturePointer>
	{
		var list:Array<GesturePointer> = [];
		var view = camera != null ? camera : FlxG.camera;
		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			if (!touch.pressed && !touch.justReleased)
				continue;
			var position = touch.getViewPosition(view);
			list.push({
				id: touch.touchPointID,
				x: position.x,
				y: position.y,
				pressed: touch.pressed,
				justPressed: touch.justPressed,
				justReleased: touch.justReleased
			});
			position.put();
		}
		#end
		#if FLX_MOUSE
		if (useMouse && list.length == 0 && (FlxG.mouse.pressed || FlxG.mouse.justReleased))
		{
			var position = FlxG.mouse.getViewPosition(view);
			list.push({
				id: -1,
				x: position.x,
				y: position.y,
				pressed: FlxG.mouse.pressed,
				justPressed: FlxG.mouse.justPressed,
				justReleased: FlxG.mouse.justReleased
			});
			position.put();
		}
		#end
		return list;
	}

	static function update():Void
	{
		var elapsed:Float = FlxG.elapsed;
		clock += elapsed;
		var list = pointers();
		var active = list.filter(pointer -> pointer.pressed);
		pointerCount = active.length;

		#if FLX_MOUSE
		if (useMouse && mouseWheelZoom != 0 && FlxG.mouse.wheel != 0)
		{
			var view = camera != null ? camera : FlxG.camera;
			var position = FlxG.mouse.getViewPosition(view);
			onPinch.dispatch(1 + FlxG.mouse.wheel * mouseWheelZoom, position.x, position.y);
			position.put();
		}
		#end

		if (active.length >= 2)
		{
			updateTwoFingers(active[0], active[1]);
			return;
		}

		if (pinching)
		{
			pinching = false;
			if (!pinchMoved && clock - twoFingerStart <= tapTime)
				onTwoFingerTap.dispatch(pinchCenterX, pinchCenterY);
			pinchDistance = 0;
			cancelled = true;
		}

		if (active.length == 1)
		{
			updateOneFinger(active[0], elapsed);
			return;
		}

		var released = list.filter(pointer -> pointer.justReleased && pointer.id == downId);
		if (released.length > 0)
			release(released[0]);
		else if (downId != -999 && list.length == 0)
			release(null);
	}

	static function updateOneFinger(pointer:GesturePointer, elapsed:Float):Void
	{
		if (pointer.id != downId)
		{
			downId = pointer.id;
			downX = lastX = pointer.x;
			downY = lastY = pointer.y;
			downTime = clock;
			moved = false;
			longFired = false;
			cancelled = pointer.justPressed ? false : cancelled;
			dragging = false;
			velocityX = velocityY = 0;
			return;
		}

		var deltaX = pointer.x - lastX;
		var deltaY = pointer.y - lastY;
		if (elapsed > 0)
		{
			velocityX = velocityX * 0.6 + deltaX / elapsed * 0.4;
			velocityY = velocityY * 0.6 + deltaY / elapsed * 0.4;
		}
		lastX = pointer.x;
		lastY = pointer.y;

		if (!moved && distance(pointer.x, pointer.y, downX, downY) > tapDistance)
		{
			moved = true;
			if (!cancelled)
			{
				dragging = true;
				onDragStart.dispatch(downX, downY);
				deltaX = pointer.x - downX;
				deltaY = pointer.y - downY;
			}
		}

		if (dragging && (deltaX != 0 || deltaY != 0))
			onDrag.dispatch(deltaX, deltaY);

		if (!moved && !longFired && !cancelled && clock - downTime >= longPressTime)
		{
			longFired = true;
			onLongPress.dispatch(pointer.x, pointer.y);
		}
	}

	static function release(pointer:Null<GesturePointer>):Void
	{
		var x = pointer == null ? lastX : pointer.x;
		var y = pointer == null ? lastY : pointer.y;
		var duration = clock - downTime;

		if (dragging)
		{
			dragging = false;
			onDragEnd.dispatch(velocityX, velocityY);
		}

		if (!cancelled)
		{
			var travelX = x - downX;
			var travelY = y - downY;
			var travel = Math.sqrt(travelX * travelX + travelY * travelY);
			if (!moved && !longFired && duration <= tapTime)
			{
				onTap.dispatch(x, y);
				if (clock - lastTapTime <= doubleTapTime && distance(x, y, lastTapX, lastTapY) <= doubleTapDistance)
				{
					onDoubleTap.dispatch(x, y);
					lastTapTime = -10;
				}
				else
				{
					lastTapTime = clock;
					lastTapX = x;
					lastTapY = y;
				}
			}
			else if (travel >= swipeDistance && duration <= swipeTime)
			{
				var direction:FlxDirection = Math.abs(travelX) > Math.abs(travelY) ? (travelX > 0 ? RIGHT : LEFT) : (travelY > 0 ? DOWN : UP);
				onSwipe.dispatch(direction, travel / Math.max(0.001, duration));
			}
		}

		downId = -999;
		moved = false;
		longFired = false;
		cancelled = false;
	}

	static function updateTwoFingers(a:GesturePointer, b:GesturePointer):Void
	{
		var currentDistance = distance(a.x, a.y, b.x, b.y);
		var currentAngle = Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI;
		var centerX = (a.x + b.x) / 2;
		var centerY = (a.y + b.y) / 2;

		if (dragging)
		{
			dragging = false;
			onDragEnd.dispatch(0, 0);
		}

		if (!pinching || pinchDistance <= 0)
		{
			pinching = true;
			pinchMoved = false;
			twoFingerStart = clock;
			cancelled = true;
			pinchDistance = pinchStartDistance = currentDistance;
			pinchAngle = pinchStartAngle = currentAngle;
			pinchCenterX = pinchStartX = centerX;
			pinchCenterY = pinchStartY = centerY;
			return;
		}

		if (Math.abs(currentDistance - pinchStartDistance) > tapDistance || distance(centerX, centerY, pinchStartX, pinchStartY) > tapDistance
			|| Math.abs(turnBetween(pinchStartAngle, currentAngle)) > 10)
			pinchMoved = true;


		if (currentDistance > 0 && pinchDistance > 0 && currentDistance != pinchDistance)
		{
			onPinch.dispatch(currentDistance / pinchDistance, centerX, centerY);
		}

		var turn = turnBetween(pinchAngle, currentAngle);
		if (turn != 0)
		{
			onRotate.dispatch(turn, centerX, centerY);
		}

		if (centerX != pinchCenterX || centerY != pinchCenterY)
		{
			onTwoFingerPan.dispatch(centerX - pinchCenterX, centerY - pinchCenterY);
		}

		pinchDistance = currentDistance;
		pinchAngle = currentAngle;
		pinchCenterX = centerX;
		pinchCenterY = centerY;
	}

	static function turnBetween(from:Float, to:Float):Float
	{
		var turn = to - from;
		while (turn > 180)
			turn -= 360;
		while (turn < -180)
			turn += 360;
		return turn;
	}

	static inline function distance(ax:Float, ay:Float, bx:Float, by:Float):Float
	{
		return Math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
	}
}
