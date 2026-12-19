package flixel.util;

import flixel.FlxG;
import flixel.FlxObject;
import flixel.math.FlxRect;

enum abstract FlxAnchorArea(Int)
{
	/**
	 * The game rectangle, `0, 0, FlxG.width, FlxG.height`.
	 */
	var GAME = 0;
	
	/**
	 * Everything on screen, `FlxG.visibleArea`, which includes the camera overscan.
	 */
	var VISIBLE = 1;
	
	/**
	 * The visible area without notches, rounded corners and system bars, `FlxG.safeArea`.
	 */
	var SAFE = 2;
}

/**
 * Keeps objects pinned to an edge or corner of the screen, moving them again whenever the
 * window is resized or the camera overscan changes. Positions are game coordinates, so this
 * is meant for objects with a `scrollFactor` of 0, like a HUD.
 * @since 6.2.1-fork
 */
class FlxScreenAnchor
{
	static var anchors:Array<FlxScreenAnchor> = [];
	static var listening:Bool = false;
	
	public var object(default, null):FlxObject;
	public var horizontal:FlxHorizontalAlign;
	public var vertical:FlxVerticalAlign;
	public var offsetX:Float;
	public var offsetY:Float;
	public var area:FlxAnchorArea;
	
	/**
	 * Pins `object` to the given side of `area`. Offsets push it inwards from that side.
	 * Attaching an object again replaces its previous anchor.
	 */
	public static function attach(object:FlxObject, horizontal:FlxHorizontalAlign = CENTER, vertical:FlxVerticalAlign = CENTER, offsetX:Float = 0,
			offsetY:Float = 0, area:FlxAnchorArea = SAFE):FlxScreenAnchor
	{
		detach(object);
		listen();
		final anchor = new FlxScreenAnchor(object, horizontal, vertical, offsetX, offsetY, area);
		anchors.push(anchor);
		anchor.apply();
		return anchor;
	}
	
	/**
	 * Stops moving `object`. Its current position is kept.
	 */
	public static function detach(object:FlxObject):Bool
	{
		for (i in 0...anchors.length)
		{
			if (anchors[i].object == object)
			{
				anchors.splice(i, 1);
				return true;
			}
		}
		return false;
	}
	
	/**
	 * Moves every anchored object again and drops the ones that were destroyed.
	 */
	public static function refreshAll():Void
	{
		var i:Int = anchors.length - 1;
		while (i >= 0)
		{
			final anchor = anchors[i];
			if (anchor.object == null || anchor.object.scrollFactor == null)
				anchors.splice(i, 1);
			else
				anchor.apply();
			i--;
		}
	}
	
	/**
	 * Clears every anchor.
	 */
	public static function clear():Void
	{
		anchors.resize(0);
	}
	
	/**
	 * Where an object of the given size goes for these settings, without moving anything.
	 */
	public static function position(width:Float, height:Float, horizontal:FlxHorizontalAlign, vertical:FlxVerticalAlign, offsetX:Float, offsetY:Float,
			area:FlxAnchorArea, ?result:flixel.math.FlxPoint):flixel.math.FlxPoint
	{
		if (result == null)
			result = flixel.math.FlxPoint.get();
		final rect:FlxRect = areaRect(area);
		final x:Float = switch (horizontal)
		{
			case LEFT: rect.left + offsetX;
			case RIGHT: rect.right - width - offsetX;
			default: rect.x + (rect.width - width) / 2 + offsetX;
		}
		final y:Float = switch (vertical)
		{
			case TOP: rect.top + offsetY;
			case BOTTOM: rect.bottom - height - offsetY;
			default: rect.y + (rect.height - height) / 2 + offsetY;
		}
		rect.put();
		return result.set(x, y);
	}
	
	/**
	 * The rectangle of an area, in game coordinates.
	 */
	public static function areaRect(area:FlxAnchorArea):FlxRect
	{
		return switch (area)
		{
			case GAME: FlxRect.get(0, 0, FlxG.width, FlxG.height);
			case VISIBLE: FlxG.visibleArea;
			case SAFE: FlxG.safeArea;
		}
	}
	
	function new(object:FlxObject, horizontal:FlxHorizontalAlign, vertical:FlxVerticalAlign, offsetX:Float, offsetY:Float, area:FlxAnchorArea)
	{
		this.object = object;
		this.horizontal = horizontal;
		this.vertical = vertical;
		this.offsetX = offsetX;
		this.offsetY = offsetY;
		this.area = area;
	}
	
	/**
	 * Moves the object to its anchored position now.
	 */
	public function apply():Void
	{
		if (object == null || object.scrollFactor == null)
			return;
		final point = position(object.width, object.height, horizontal, vertical, offsetX, offsetY, area);
		object.setPosition(point.x, point.y);
		point.put();
	}
	
	static function listen():Void
	{
		if (listening)
			return;
		listening = true;
		FlxG.signals.gameResized.add(function(_, _) refreshAll());
		FlxG.signals.postStateSwitch.add(refreshAll);
		FlxG.cameras.overscanChanged.add(function(_, _) refreshAll());
	}
}
