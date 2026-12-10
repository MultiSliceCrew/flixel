package flixel.math;

import flixel.FlxObject;
import flixel.FlxSprite;

class FlxBezier
{
	public var points(default, null):Array<FlxPoint> = [];

	public var length(get, never):Float;

	var lengths:Array<Float> = [];
	var dirty:Bool = true;
	var samples:Int;

	public function new(?points:Array<FlxPoint>, samples:Int = 32)
	{
		this.samples = samples < 4 ? 4 : samples;
		if (points != null)
			for (point in points)
				add(point.x, point.y);
	}

	public static function cubicAt(p0:Float, p1:Float, p2:Float, p3:Float, t:Float):Float
	{
		final u:Float = 1 - t;
		return u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3;
	}

	public static function cubicSlope(p0:Float, p1:Float, p2:Float, p3:Float, t:Float):Float
	{
		final u:Float = 1 - t;
		return 3 * u * u * (p1 - p0) + 6 * u * t * (p2 - p1) + 3 * t * t * (p3 - p2);
	}

	public static function quadraticAt(p0:Float, p1:Float, p2:Float, t:Float):Float
	{
		final u:Float = 1 - t;
		return u * u * p0 + 2 * u * t * p1 + t * t * p2;
	}

	public function add(x:Float, y:Float):FlxBezier
	{
		points.push(FlxPoint.get(x, y));
		dirty = true;
		return this;
	}

	public function clear():FlxBezier
	{
		for (point in points)
			point.put();
		points.resize(0);
		dirty = true;
		return this;
	}

	public var segments(get, never):Int;

	function get_segments():Int
	{
		return points.length < 4 ? 0 : Std.int((points.length - 1) / 3);
	}

	public function pointAt(t:Float, ?result:FlxPoint):FlxPoint
	{
		result = result == null ? FlxPoint.get() : result;
		final count:Int = segments;
		if (count == 0)
			return points.length == 0 ? result.set() : result.copyFrom(points[0]);
		final scaled:Float = Math.max(0, Math.min(1, t)) * count;
		final segment:Int = Std.int(Math.min(count - 1, Math.floor(scaled)));
		final local:Float = scaled - segment;
		final i:Int = segment * 3;
		return result.set(cubicAt(points[i].x, points[i + 1].x, points[i + 2].x, points[i + 3].x, local),
			cubicAt(points[i].y, points[i + 1].y, points[i + 2].y, points[i + 3].y, local));
	}

	public function tangentAt(t:Float, ?result:FlxPoint):FlxPoint
	{
		result = result == null ? FlxPoint.get() : result;
		final count:Int = segments;
		if (count == 0)
			return result.set(1, 0);
		final scaled:Float = Math.max(0, Math.min(1, t)) * count;
		final segment:Int = Std.int(Math.min(count - 1, Math.floor(scaled)));
		final local:Float = scaled - segment;
		final i:Int = segment * 3;
		result.set(cubicSlope(points[i].x, points[i + 1].x, points[i + 2].x, points[i + 3].x, local),
			cubicSlope(points[i].y, points[i + 1].y, points[i + 2].y, points[i + 3].y, local));
		final size:Float = Math.sqrt(result.x * result.x + result.y * result.y);
		return size > 0 ? result.set(result.x / size, result.y / size) : result.set(1, 0);
	}

	public function angleAt(t:Float):Float
	{
		final tangent:FlxPoint = tangentAt(t);
		final angle:Float = Math.atan2(tangent.y, tangent.x) * FlxAngle.TO_DEG;
		tangent.put();
		return angle;
	}

	function rebuild():Void
	{
		dirty = false;
		lengths.resize(0);
		final count:Int = segments;
		if (count == 0)
			return;
		final total:Int = samples * count;
		var previous:FlxPoint = pointAt(0);
		var sum:Float = 0;
		lengths.push(0);
		final current:FlxPoint = FlxPoint.get();
		for (i in 1...total + 1)
		{
			pointAt(i / total, current);
			sum += Math.sqrt((current.x - previous.x) * (current.x - previous.x) + (current.y - previous.y) * (current.y - previous.y));
			lengths.push(sum);
			previous.copyFrom(current);
		}
		previous.put();
		current.put();
	}

	function get_length():Float
	{
		if (dirty)
			rebuild();
		return lengths.length == 0 ? 0 : lengths[lengths.length - 1];
	}

	public function timeAtDistance(distance:Float):Float
	{
		if (dirty)
			rebuild();
		if (lengths.length < 2)
			return 0;
		final total:Float = lengths[lengths.length - 1];
		final target:Float = Math.max(0, Math.min(total, distance));
		var low:Int = 0;
		var high:Int = lengths.length - 1;
		while (low < high - 1)
		{
			final middle:Int = (low + high) >> 1;
			if (lengths[middle] < target)
				low = middle;
			else
				high = middle;
		}
		final span:Float = lengths[high] - lengths[low];
		final local:Float = span <= 0 ? 0 : (target - lengths[low]) / span;
		return (low + local) / (lengths.length - 1);
	}

	public function pointAtDistance(distance:Float, ?result:FlxPoint):FlxPoint
	{
		return pointAt(timeAtDistance(distance), result);
	}

	public function pointAtProgress(progress:Float, ?result:FlxPoint):FlxPoint
	{
		return pointAtDistance(progress * length, result);
	}

	public function placeOn(object:FlxObject, progress:Float, rotate:Bool = false, centered:Bool = true):Void
	{
		final t:Float = timeAtDistance(progress * length);
		final point:FlxPoint = pointAt(t);
		object.x = point.x - (centered ? object.width / 2 : 0);
		object.y = point.y - (centered ? object.height / 2 : 0);
		if (rotate && Std.isOfType(object, FlxSprite))
			(cast object : FlxSprite).angle = angleAt(t);
		point.put();
	}

	public function destroy():Void
	{
		clear();
		lengths = null;
	}
}
