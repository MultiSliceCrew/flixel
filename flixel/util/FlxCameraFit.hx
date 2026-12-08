package flixel.util;

import flixel.FlxCamera;
import flixel.FlxObject;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.util.FlxDestroyUtil.IFlxDestroyable;

/**
 * Keeps several objects on screen with one camera, like both singers or fighters:
 * it centers on the group and zooms out when they move apart, within limits, smoothly.
 *
 * Call `update(elapsed)` each frame, or `snap()` to jump there.
 */
class FlxCameraFit implements IFlxDestroyable
{
	public var camera:FlxCamera;
	public var targets:Array<FlxObject> = [];
	public var weights:Map<FlxObject, Float> = [];

	/**
	 * Space kept around the targets, in world pixels.
	 */
	public var padding:Float = 120;

	public var minZoom:Float = 0.5;
	public var maxZoom:Float = 1.2;
	public var moveSpeed:Float = 5;
	public var zoomSpeed:Float = 3;
	public var controlZoom:Bool = true;
	public var offset:FlxPoint = FlxPoint.get();

	/**
	 * Optional world area the camera must stay inside.
	 */
	public var bounds:Null<FlxRect> = null;

	public var targetZoom(default, null):Float = 1;
	public var focus(default, null):FlxPoint = FlxPoint.get();

	public function new(camera:FlxCamera, ?targets:Array<FlxObject>)
	{
		this.camera = camera;
		if (targets != null)
			this.targets = targets;
		targetZoom = camera.zoom;
	}

	public function add(target:FlxObject, weight:Float = 1):FlxCameraFit
	{
		if (!targets.contains(target))
			targets.push(target);
		weights.set(target, weight);
		return this;
	}

	public function remove(target:FlxObject):FlxCameraFit
	{
		targets.remove(target);
		weights.remove(target);
		return this;
	}

	public function update(elapsed:Float):Void
	{
		if (!compute())
			return;
		final moveBlend:Float = moveSpeed <= 0 ? 1 : 1 - Math.exp(-moveSpeed * elapsed);
		final zoomBlend:Float = zoomSpeed <= 0 ? 1 : 1 - Math.exp(-zoomSpeed * elapsed);
		if (controlZoom)
			camera.zoom += (targetZoom - camera.zoom) * zoomBlend;
		final goalX:Float = focus.x - camera.width / 2;
		final goalY:Float = focus.y - camera.height / 2;
		camera.scroll.x += (goalX - camera.scroll.x) * moveBlend;
		camera.scroll.y += (goalY - camera.scroll.y) * moveBlend;
	}

	public function snap():Void
	{
		if (!compute())
			return;
		if (controlZoom)
			camera.zoom = targetZoom;
		camera.scroll.set(focus.x - camera.width / 2, focus.y - camera.height / 2);
	}

	function compute():Bool
	{
		var minX:Float = Math.POSITIVE_INFINITY;
		var minY:Float = Math.POSITIVE_INFINITY;
		var maxX:Float = Math.NEGATIVE_INFINITY;
		var maxY:Float = Math.NEGATIVE_INFINITY;
		var sumX:Float = 0;
		var sumY:Float = 0;
		var total:Float = 0;
		for (target in targets)
		{
			if (target == null || !target.exists || !target.visible)
				continue;
			final weight:Float = weights.exists(target) ? weights.get(target) : 1;
			if (weight <= 0)
				continue;
			final centerX:Float = target.x + target.width / 2;
			final centerY:Float = target.y + target.height / 2;
			minX = Math.min(minX, target.x);
			minY = Math.min(minY, target.y);
			maxX = Math.max(maxX, target.x + target.width);
			maxY = Math.max(maxY, target.y + target.height);
			sumX += centerX * weight;
			sumY += centerY * weight;
			total += weight;
		}
		if (total <= 0)
			return false;
		final spanX:Float = (maxX - minX) + padding * 2;
		final spanY:Float = (maxY - minY) + padding * 2;
		final fit:Float = Math.min(camera.width / Math.max(1, spanX), camera.height / Math.max(1, spanY));
		targetZoom = FlxMath.bound(fit, minZoom, maxZoom);
		focus.set(sumX / total + offset.x, sumY / total + offset.y);
		if (bounds != null)
		{
			final halfW:Float = camera.width / 2 / targetZoom;
			final halfH:Float = camera.height / 2 / targetZoom;
			focus.x = bounds.width <= halfW * 2 ? bounds.x + bounds.width / 2 : FlxMath.bound(focus.x, bounds.x + halfW, bounds.right - halfW);
			focus.y = bounds.height <= halfH * 2 ? bounds.y + bounds.height / 2 : FlxMath.bound(focus.y, bounds.y + halfH, bounds.bottom - halfH);
		}
		return true;
	}

	public function destroy():Void
	{
		targets = [];
		weights.clear();
		offset = FlxDestroyUtil.put(offset);
		focus = FlxDestroyUtil.put(focus);
		bounds = null;
		camera = null;
	}
}
