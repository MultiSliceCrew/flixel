package flixel.util;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.input.FlxGestures;
import flixel.math.FlxRect;
import flixel.util.FlxDestroyUtil.IFlxDestroyable;

/**
 * Lets the player move a camera by dragging and zoom it by pinching or with the mouse wheel,
 * with inertia after a drag and optional world bounds.
 */
class FlxCameraPanZoom implements IFlxDestroyable
{
	public var camera(default, null):FlxCamera;
	public var enabled:Bool = true;
	public var allowPan:Bool = true;
	public var allowZoom:Bool = true;
	public var minZoom:Float = 0.25;
	public var maxZoom:Float = 4;
	public var inertia:Bool = true;
	public var friction:Float = 6;
	public var bounds:Null<FlxRect> = null;
	public var onChange:Null<FlxCamera->Void> = null;

	var velocityX:Float = 0;
	var velocityY:Float = 0;
	var dragListener:(Float, Float) -> Void;
	var dragEndListener:(Float, Float) -> Void;
	var pinchListener:(Float, Float, Float) -> Void;
	var panListener:(Float, Float) -> Void;
	var dragStartListener:(Float, Float) -> Void;

	public function new(camera:FlxCamera)
	{
		this.camera = camera;
		dragListener = (dx, dy) -> pan(dx, dy);
		panListener = (dx, dy) -> pan(dx, dy);
		dragStartListener = (_, _) ->
		{
			velocityX = velocityY = 0;
		};
		dragEndListener = (vx, vy) ->
		{
			if (inertia && enabled && allowPan)
			{
				velocityX = vx;
				velocityY = vy;
			}
		};
		pinchListener = (scale, x, y) -> zoomAt(camera.zoom * scale, x, y);
		FlxGestures.enable();
		FlxGestures.onDrag.add(dragListener);
		FlxGestures.onDragStart.add(dragStartListener);
		FlxGestures.onDragEnd.add(dragEndListener);
		FlxGestures.onPinch.add(pinchListener);
		FlxGestures.onTwoFingerPan.add(panListener);
		FlxG.signals.postUpdate.add(update);
	}

	public function pan(viewDeltaX:Float, viewDeltaY:Float):Void
	{
		if (!enabled || !allowPan || camera == null)
			return;
		var view = FlxGestures.camera != null ? FlxGestures.camera : FlxG.camera;
		var ratio = view.zoom / camera.zoom;
		camera.scroll.x -= viewDeltaX * ratio;
		camera.scroll.y -= viewDeltaY * ratio;
		clamp();
		changed();
	}

	public function zoomAt(zoom:Float, viewX:Float, viewY:Float):Void
	{
		if (!enabled || !allowZoom || camera == null)
			return;
		var target = Math.max(minZoom, Math.min(maxZoom, zoom));
		if (target == camera.zoom)
			return;
		var before = worldAt(viewX, viewY);
		camera.zoom = target;
		var after = worldAt(viewX, viewY);
		camera.scroll.x += before.x - after.x;
		camera.scroll.y += before.y - after.y;
		before.put();
		after.put();
		clamp();
		changed();
	}

	public function worldAt(viewX:Float, viewY:Float):flixel.math.FlxPoint
	{
		var view = FlxGestures.camera != null ? FlxGestures.camera : FlxG.camera;
		var gameX = view.x + (viewX - view.viewMarginLeft) * view.zoom;
		var gameY = view.y + (viewY - view.viewMarginTop) * view.zoom;
		return flixel.math.FlxPoint.get(camera.scroll.x + camera.viewMarginLeft + (gameX - camera.x) / camera.zoom,
			camera.scroll.y + camera.viewMarginTop + (gameY - camera.y) / camera.zoom);
	}

	public function stop():Void
	{
		velocityX = velocityY = 0;
	}

	function update():Void
	{
		if (!enabled || camera == null || (velocityX == 0 && velocityY == 0) || FlxGestures.dragging)
			return;
		var elapsed = FlxG.elapsed;
		pan(velocityX * elapsed, velocityY * elapsed);
		var decay = Math.max(0, 1 - friction * elapsed);
		velocityX *= decay;
		velocityY *= decay;
		if (Math.abs(velocityX) < 5 && Math.abs(velocityY) < 5)
			velocityX = velocityY = 0;
	}

	function clamp():Void
	{
		if (bounds == null)
			return;
		var viewWidth = camera.width / camera.zoom;
		var viewHeight = camera.height / camera.zoom;
		var minX = bounds.x - camera.viewMarginLeft;
		var minY = bounds.y - camera.viewMarginTop;
		var maxX = bounds.right - viewWidth - camera.viewMarginLeft;
		var maxY = bounds.bottom - viewHeight - camera.viewMarginTop;
		camera.scroll.x = maxX < minX ? (minX + maxX) / 2 : Math.max(minX, Math.min(maxX, camera.scroll.x));
		camera.scroll.y = maxY < minY ? (minY + maxY) / 2 : Math.max(minY, Math.min(maxY, camera.scroll.y));
	}

	function changed():Void
	{
		if (onChange != null)
			onChange(camera);
	}

	public function destroy():Void
	{
		FlxGestures.onDrag.remove(dragListener);
		FlxGestures.onDragStart.remove(dragStartListener);
		FlxGestures.onDragEnd.remove(dragEndListener);
		FlxGestures.onPinch.remove(pinchListener);
		FlxGestures.onTwoFingerPan.remove(panListener);
		FlxG.signals.postUpdate.remove(update);
		camera = null;
	}
}
