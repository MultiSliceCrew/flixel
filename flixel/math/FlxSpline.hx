package flixel.math;

import flixel.FlxObject;
import flixel.util.FlxDestroyUtil.IFlxDestroyable;

enum abstract FlxSplineType(Int)
{
	var CATMULL_ROM = 0;
	var LINEAR = 1;
	var BEZIER = 2;
}

class FlxSpline implements IFlxDestroyable
{
	public var points(default, null):Array<FlxPoint> = [];
	public var type(default, set):FlxSplineType;
	public var closed(default, set):Bool;
	public var tension(default, set):Float = 0.5;
	public var samplesPerSegment(default, set):Int = 24;

	public var length(get, never):Float;

	var dirty:Bool = true;
	var table:Array<Float> = [];
	var totalLength:Float = 0;

	public function new(?points:Array<FlxPoint>, type:FlxSplineType = CATMULL_ROM, closed:Bool = false)
	{
		this.type = type;
		this.closed = closed;
		if (points != null)
			for (point in points)
				this.points.push(FlxPoint.get(point.x, point.y));
	}

	public function add(x:Float, y:Float):FlxSpline
	{
		points.push(FlxPoint.get(x, y));
		dirty = true;
		return this;
	}

	public function insert(index:Int, x:Float, y:Float):FlxSpline
	{
		points.insert(index, FlxPoint.get(x, y));
		dirty = true;
		return this;
	}

	public function removeAt(index:Int):FlxSpline
	{
		if (index >= 0 && index < points.length)
			points.splice(index, 1)[0].put();
		dirty = true;
		return this;
	}

	public function setPoint(index:Int, x:Float, y:Float):FlxSpline
	{
		if (index >= 0 && index < points.length)
			points[index].set(x, y);
		dirty = true;
		return this;
	}

	public function clear():FlxSpline
	{
		for (point in points)
			point.put();
		points = [];
		dirty = true;
		return this;
	}

	public function invalidate():Void
	{
		dirty = true;
	}

	public var segmentCount(get, never):Int;

	function get_segmentCount():Int
	{
		final n = points.length;
		if (n < 2)
			return 0;
		if (type == BEZIER)
			return Std.int((n - 1) / 3);
		return closed ? n : n - 1;
	}

	public function getPoint(t:Float, ?result:FlxPoint):FlxPoint
	{
		if (result == null)
			result = FlxPoint.get();
		final count = segmentCount;
		if (count == 0)
			return points.length == 1 ? result.copyFrom(points[0]) : result.set();
		t = closed ? t - Math.floor(t) : FlxMath.bound(t, 0, 1);
		var scaled:Float = t * count;
		var segment:Int = Std.int(scaled);
		if (segment >= count)
			segment = count - 1;
		return segmentPoint(segment, scaled - segment, result);
	}

	public function getPointAtDistance(distance:Float, ?result:FlxPoint):FlxPoint
	{
		return getPoint(distanceToT(distance), result);
	}

	public function getPointAtPercent(percent:Float, ?result:FlxPoint):FlxPoint
	{
		return getPointAtDistance(percent * length, result);
	}

	public function getTangent(t:Float, ?result:FlxPoint):FlxPoint
	{
		if (result == null)
			result = FlxPoint.get();
		final step:Float = 0.5 / Math.max(1, segmentCount * samplesPerSegment);
		final a = getPoint(closed ? t - step : Math.max(0, t - step), FlxPoint.get());
		final b = getPoint(closed ? t + step : Math.min(1, t + step), FlxPoint.get());
		result.set(b.x - a.x, b.y - a.y);
		a.put();
		b.put();
		final len = result.length;
		if (len > 0)
			result.scale(1 / len);
		return result;
	}

	public function getAngle(t:Float):Float
	{
		final tangent = getTangent(t);
		final angle = Math.atan2(tangent.y, tangent.x) * FlxAngle.TO_DEG;
		tangent.put();
		return angle;
	}

	public function distanceToT(distance:Float):Float
	{
		rebuild();
		if (totalLength <= 0 || table.length < 2)
			return 0;
		if (closed)
			distance = distance - Math.floor(distance / totalLength) * totalLength;
		else
			distance = FlxMath.bound(distance, 0, totalLength);
		var low = 0;
		var high = table.length - 1;
		while (low < high)
		{
			final mid = (low + high) >> 1;
			if (table[mid] < distance)
				low = mid + 1;
			else
				high = mid;
		}
		if (low == 0)
			return 0;
		final before = table[low - 1];
		final after = table[low];
		final fraction = after > before ? (distance - before) / (after - before) : 0;
		return (low - 1 + fraction) / (table.length - 1);
	}

	public function closestT(x:Float, y:Float, ?refineSteps:Int = 8):Float
	{
		final samples = Std.int(Math.max(1, segmentCount * samplesPerSegment));
		var bestT:Float = 0;
		var bestDistance:Float = Math.POSITIVE_INFINITY;
		final point = FlxPoint.get();
		for (i in 0...samples + 1)
		{
			final t = i / samples;
			getPoint(t, point);
			final d = (point.x - x) * (point.x - x) + (point.y - y) * (point.y - y);
			if (d < bestDistance)
			{
				bestDistance = d;
				bestT = t;
			}
		}
		var step:Float = 1 / samples;
		for (_ in 0...refineSteps)
		{
			step *= 0.5;
			for (candidate in [bestT - step, bestT + step])
			{
				final t = closed ? candidate : FlxMath.bound(candidate, 0, 1);
				getPoint(t, point);
				final d = (point.x - x) * (point.x - x) + (point.y - y) * (point.y - y);
				if (d < bestDistance)
				{
					bestDistance = d;
					bestT = t;
				}
			}
		}
		point.put();
		return bestT;
	}

	public function sample(count:Int, evenly:Bool = true):Array<FlxPoint>
	{
		if (count < 2)
			count = 2;
		final divisor = closed ? count : count - 1;
		return [
			for (i in 0...count)
				evenly ? getPointAtPercent(i / divisor) : getPoint(i / divisor)
		];
	}

	public function placeObject(object:FlxObject, t:Float, rotate:Bool = false, byDistance:Bool = false):Void
	{
		final param = byDistance ? distanceToT(t) : t;
		final point = getPoint(param);
		object.x = point.x - object.width * 0.5;
		object.y = point.y - object.height * 0.5;
		point.put();
		if (rotate)
			object.angle = getAngle(param);
	}

	function segmentPoint(segment:Int, t:Float, result:FlxPoint):FlxPoint
	{
		final n = points.length;
		switch (type)
		{
			case LINEAR:
				final a = points[segment % n];
				final b = points[(segment + 1) % n];
				return result.set(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
			case BEZIER:
				final i = segment * 3;
				final p0 = points[i];
				final p1 = points[i + 1];
				final p2 = points[i + 2];
				final p3 = points[i + 3];
				final u = 1 - t;
				final a = u * u * u;
				final b = 3 * u * u * t;
				final c = 3 * u * t * t;
				final d = t * t * t;
				return result.set(a * p0.x + b * p1.x + c * p2.x + d * p3.x, a * p0.y + b * p1.y + c * p2.y + d * p3.y);
			default:
				final p0 = points[wrap(segment - 1)];
				final p1 = points[wrap(segment)];
				final p2 = points[wrap(segment + 1)];
				final p3 = points[wrap(segment + 2)];
				final t2 = t * t;
				final t3 = t2 * t;
				final s = tension;
				final m1x = s * (p2.x - p0.x);
				final m1y = s * (p2.y - p0.y);
				final m2x = s * (p3.x - p1.x);
				final m2y = s * (p3.y - p1.y);
				final h00 = 2 * t3 - 3 * t2 + 1;
				final h10 = t3 - 2 * t2 + t;
				final h01 = -2 * t3 + 3 * t2;
				final h11 = t3 - t2;
				return result.set(h00 * p1.x + h10 * m1x + h01 * p2.x + h11 * m2x, h00 * p1.y + h10 * m1y + h01 * p2.y + h11 * m2y);
		}
	}

	function wrap(index:Int):Int
	{
		final n = points.length;
		if (closed)
			return ((index % n) + n) % n;
		return index < 0 ? 0 : (index >= n ? n - 1 : index);
	}

	function rebuild():Void
	{
		if (!dirty)
			return;
		dirty = false;
		table = [0];
		totalLength = 0;
		final count = segmentCount;
		if (count == 0)
			return;
		final steps = count * samplesPerSegment;
		final previous = getPoint(0, FlxPoint.get());
		final current = FlxPoint.get();
		for (i in 1...steps + 1)
		{
			getPoint(closed && i == steps ? 0.9999999 : i / steps, current);
			totalLength += previous.distanceTo(current);
			table.push(totalLength);
			previous.copyFrom(current);
		}
		previous.put();
		current.put();
	}

	function get_length():Float
	{
		rebuild();
		return totalLength;
	}

	function set_type(value:FlxSplineType):FlxSplineType
	{
		dirty = true;
		return type = value;
	}

	function set_closed(value:Bool):Bool
	{
		dirty = true;
		return closed = value;
	}

	function set_tension(value:Float):Float
	{
		dirty = true;
		return tension = value;
	}

	function set_samplesPerSegment(value:Int):Int
	{
		dirty = true;
		return samplesPerSegment = value < 1 ? 1 : value;
	}

	public function destroy():Void
	{
		clear();
		table = null;
	}
}
