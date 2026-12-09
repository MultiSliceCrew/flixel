package flixel.math;

import flixel.util.FlxDestroyUtil;

class FlxPolygon implements IFlxDestroyable
{
	public var points:Array<FlxPoint> = [];

	public var length(get, never):Int;

	public function new(?points:Array<FlxPoint>)
	{
		if (points != null)
			for (point in points)
				add(point.x, point.y);
	}

	public static function fromArray(values:Array<Float>):FlxPolygon
	{
		final polygon:FlxPolygon = new FlxPolygon();
		var i:Int = 0;
		while (i + 1 < values.length)
		{
			polygon.add(values[i], values[i + 1]);
			i += 2;
		}
		return polygon;
	}

	public static function fromRect(rect:FlxRect):FlxPolygon
	{
		return fromArray([rect.x, rect.y, rect.right, rect.y, rect.right, rect.bottom, rect.x, rect.bottom]);
	}

	public static function regular(centerX:Float, centerY:Float, radius:Float, sides:Int, rotation:Float = 0):FlxPolygon
	{
		final polygon:FlxPolygon = new FlxPolygon();
		final count:Int = sides < 3 ? 3 : sides;
		for (i in 0...count)
		{
			final angle:Float = rotation * FlxAngle.TO_RAD + Math.PI * 2 * i / count;
			polygon.add(centerX + Math.cos(angle) * radius, centerY + Math.sin(angle) * radius);
		}
		return polygon;
	}

	inline function get_length():Int
		return points.length;

	public function add(x:Float, y:Float):FlxPolygon
	{
		points.push(FlxPoint.get(x, y));
		return this;
	}

	public function clear():FlxPolygon
	{
		for (point in points)
			point.put();
		points.resize(0);
		return this;
	}

	public function copy():FlxPolygon
	{
		return new FlxPolygon(points);
	}

	public function translate(x:Float, y:Float):FlxPolygon
	{
		for (point in points)
			point.add(x, y);
		return this;
	}

	public function scale(x:Float, ?y:Float, ?origin:FlxPoint):FlxPolygon
	{
		final scaleY:Float = y == null ? x : y;
		final ox:Float = origin == null ? 0 : origin.x;
		final oy:Float = origin == null ? 0 : origin.y;
		for (point in points)
			point.set(ox + (point.x - ox) * x, oy + (point.y - oy) * scaleY);
		origin?.putWeak();
		return this;
	}

	public function rotate(degrees:Float, ?origin:FlxPoint):FlxPolygon
	{
		final ox:Float = origin == null ? 0 : origin.x;
		final oy:Float = origin == null ? 0 : origin.y;
		final radians:Float = degrees * FlxAngle.TO_RAD;
		final cos:Float = Math.cos(radians);
		final sin:Float = Math.sin(radians);
		for (point in points)
		{
			final dx:Float = point.x - ox;
			final dy:Float = point.y - oy;
			point.set(ox + dx * cos - dy * sin, oy + dx * sin + dy * cos);
		}
		origin?.putWeak();
		return this;
	}

	public function signedArea():Float
	{
		var area:Float = 0;
		for (i in 0...points.length)
		{
			final a:FlxPoint = points[i];
			final b:FlxPoint = points[(i + 1) % points.length];
			area += a.x * b.y - b.x * a.y;
		}
		return area * 0.5;
	}

	public function area():Float
	{
		return Math.abs(signedArea());
	}

	public function perimeter():Float
	{
		var total:Float = 0;
		for (i in 0...points.length)
		{
			final a:FlxPoint = points[i];
			final b:FlxPoint = points[(i + 1) % points.length];
			total += Math.sqrt((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y));
		}
		return total;
	}

	public function centroid(?result:FlxPoint):FlxPoint
	{
		result = result == null ? FlxPoint.get() : result;
		final area:Float = signedArea();
		if (points.length == 0)
			return result.set();
		if (Math.abs(area) < 1e-9)
		{
			var sx:Float = 0;
			var sy:Float = 0;
			for (point in points)
			{
				sx += point.x;
				sy += point.y;
			}
			return result.set(sx / points.length, sy / points.length);
		}
		var cx:Float = 0;
		var cy:Float = 0;
		for (i in 0...points.length)
		{
			final a:FlxPoint = points[i];
			final b:FlxPoint = points[(i + 1) % points.length];
			final cross:Float = a.x * b.y - b.x * a.y;
			cx += (a.x + b.x) * cross;
			cy += (a.y + b.y) * cross;
		}
		return result.set(cx / (6 * area), cy / (6 * area));
	}

	public function getBounds(?result:FlxRect):FlxRect
	{
		result = result == null ? FlxRect.get() : result;
		if (points.length == 0)
			return result.set();
		var minX:Float = points[0].x;
		var minY:Float = points[0].y;
		var maxX:Float = minX;
		var maxY:Float = minY;
		for (point in points)
		{
			minX = Math.min(minX, point.x);
			minY = Math.min(minY, point.y);
			maxX = Math.max(maxX, point.x);
			maxY = Math.max(maxY, point.y);
		}
		return result.set(minX, minY, maxX - minX, maxY - minY);
	}

	public function containsPoint(x:Float, y:Float):Bool
	{
		var inside:Bool = false;
		var j:Int = points.length - 1;
		for (i in 0...points.length)
		{
			final a:FlxPoint = points[i];
			final b:FlxPoint = points[j];
			if ((a.y > y) != (b.y > y) && x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x)
				inside = !inside;
			j = i;
		}
		return inside;
	}

	public function isConvex():Bool
	{
		if (points.length < 3)
			return false;
		var sign:Int = 0;
		for (i in 0...points.length)
		{
			final a:FlxPoint = points[i];
			final b:FlxPoint = points[(i + 1) % points.length];
			final c:FlxPoint = points[(i + 2) % points.length];
			final cross:Float = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x);
			if (Math.abs(cross) < 1e-9)
				continue;
			final current:Int = cross > 0 ? 1 : -1;
			if (sign == 0)
				sign = current;
			else if (sign != current)
				return false;
		}
		return true;
	}

	public function convexHull():FlxPolygon
	{
		final sorted:Array<FlxPoint> = points.copy();
		sorted.sort((a, b) -> a.x == b.x ? (a.y < b.y ? -1 : (a.y > b.y ? 1 : 0)) : (a.x < b.x ? -1 : 1));
		final hull:FlxPolygon = new FlxPolygon();
		if (sorted.length < 3)
		{
			for (point in sorted)
				hull.add(point.x, point.y);
			return hull;
		}
		function cross(o:FlxPoint, a:FlxPoint, b:FlxPoint):Float
			return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);
		final lower:Array<FlxPoint> = [];
		for (point in sorted)
		{
			while (lower.length >= 2 && cross(lower[lower.length - 2], lower[lower.length - 1], point) <= 0)
				lower.pop();
			lower.push(point);
		}
		final upper:Array<FlxPoint> = [];
		var i:Int = sorted.length - 1;
		while (i >= 0)
		{
			final point:FlxPoint = sorted[i];
			while (upper.length >= 2 && cross(upper[upper.length - 2], upper[upper.length - 1], point) <= 0)
				upper.pop();
			upper.push(point);
			i--;
		}
		lower.pop();
		upper.pop();
		for (point in lower.concat(upper))
			hull.add(point.x, point.y);
		return hull;
	}

	public function overlaps(other:FlxPolygon):Bool
	{
		if (points.length < 3 || other.points.length < 3)
			return false;
		return !hasSeparatingAxis(this, other) && !hasSeparatingAxis(other, this);
	}

	public function overlapsCircle(x:Float, y:Float, radius:Float):Bool
	{
		if (containsPoint(x, y))
			return true;
		final radiusSquared:Float = radius * radius;
		for (i in 0...points.length)
		{
			final a:FlxPoint = points[i];
			final b:FlxPoint = points[(i + 1) % points.length];
			final dx:Float = b.x - a.x;
			final dy:Float = b.y - a.y;
			final lengthSquared:Float = dx * dx + dy * dy;
			final t:Float = lengthSquared == 0 ? 0 : FlxMath.bound(((x - a.x) * dx + (y - a.y) * dy) / lengthSquared, 0, 1);
			final px:Float = a.x + dx * t - x;
			final py:Float = a.y + dy * t - y;
			if (px * px + py * py <= radiusSquared)
				return true;
		}
		return false;
	}

	static function hasSeparatingAxis(a:FlxPolygon, b:FlxPolygon):Bool
	{
		for (i in 0...a.points.length)
		{
			final p1:FlxPoint = a.points[i];
			final p2:FlxPoint = a.points[(i + 1) % a.points.length];
			final nx:Float = p1.y - p2.y;
			final ny:Float = p2.x - p1.x;
			var minA:Float = Math.POSITIVE_INFINITY;
			var maxA:Float = Math.NEGATIVE_INFINITY;
			for (point in a.points)
			{
				final projection:Float = point.x * nx + point.y * ny;
				minA = Math.min(minA, projection);
				maxA = Math.max(maxA, projection);
			}
			var minB:Float = Math.POSITIVE_INFINITY;
			var maxB:Float = Math.NEGATIVE_INFINITY;
			for (point in b.points)
			{
				final projection:Float = point.x * nx + point.y * ny;
				minB = Math.min(minB, projection);
				maxB = Math.max(maxB, projection);
			}
			if (maxA < minB || maxB < minA)
				return true;
		}
		return false;
	}

	public function toArray():Array<Float>
	{
		final result:Array<Float> = [];
		for (point in points)
		{
			result.push(point.x);
			result.push(point.y);
		}
		return result;
	}

	public function destroy():Void
	{
		clear();
	}

	public function toString():String
	{
		return 'FlxPolygon(${points.length} points)';
	}
}
