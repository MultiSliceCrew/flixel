package flixel.math;

import flixel.math.FlxSpline;
import massive.munit.Assert;

class FlxCurvesTest
{
	@Test
	function testSplineGoesThroughPoints()
	{
		for (type in [FlxSplineType.CATMULL_ROM, FlxSplineType.LINEAR])
			for (closed in [false, true])
			{
				final points = [FlxPoint.get(0, 0), FlxPoint.get(100, 50), FlxPoint.get(200, -30), FlxPoint.get(250, 90)];
				final spline = new FlxSpline(points, type, closed);
				final count = spline.segmentCount;
				for (i in 0...points.length)
					if (closed || i <= count)
						FlxAssert.pointsNear(points[i], spline.getPoint(i / count), 0.01);
			}
	}

	@Test
	function testSplineDistance()
	{
		final line = new FlxSpline([FlxPoint.get(0, 0), FlxPoint.get(100, 0), FlxPoint.get(100, 300)], LINEAR);
		FlxAssert.areNear(400, line.length, 0.01);
		FlxAssert.pointNearXY(50, 0, line.getPointAtDistance(50), 0.01);
		FlxAssert.pointNearXY(100, 100, line.getPointAtPercent(0.5), 0.01);
		FlxAssert.areNear(90, line.getAngle(0.75), 0.01);
		final t = line.closestT(120, 150);
		FlxAssert.pointNearXY(100, 150, line.getPoint(t), 1);
		Assert.areEqual(0, new FlxSpline().length);
	}

	@Test
	function testBezierEvenSpeed()
	{
		final curve = new FlxBezier([FlxPoint.get(0, 0), FlxPoint.get(0, 200), FlxPoint.get(300, 200), FlxPoint.get(300, 0)], 200);
		FlxAssert.pointNearXY(0, 0, curve.pointAt(0));
		FlxAssert.pointNearXY(300, 0, curve.pointAt(1));
		final steps = 20;
		final previous = curve.pointAtProgress(0);
		for (i in 1...steps + 1)
		{
			final point = curve.pointAtProgress(i / steps);
			FlxAssert.areNear(curve.length / steps, point.distanceTo(previous), curve.length / steps * 0.03);
			previous.copyFrom(point);
		}
	}

	@Test
	function testSpringDoesNotDependOnFramerate()
	{
		for (ratio in [0.2, 0.7, 1.0, 1.8])
		{
			final big = new FlxSpring(0, 200, ratio);
			final small = new FlxSpring(0, 200, ratio);
			big.target = small.target = 10;
			big.update(0.2);
			for (_ in 0...200)
				small.update(0.001);
			FlxAssert.areNear(big.value, small.value, 0.0001);
			FlxAssert.areNear(big.velocity, small.velocity, 0.001);
			for (_ in 0...600)
				big.update(1 / 60);
			Assert.isTrue(big.resting);
		}
	}

	@Test
	function testDamp()
	{
		FlxAssert.areNear(5, FlxDamp.damp(0, 10, 0.5, 0.5));
		FlxAssert.areNear(FlxDamp.damp(FlxDamp.damp(0, 10, 0.5, 0.1), 10, 0.5, 0.2), FlxDamp.damp(0, 10, 0.5, 0.3), 0.00001);
		FlxAssert.areNear(355, FlxDamp.moveTowardsAngle(350, 10, 5));
		FlxAssert.areNear(370, FlxDamp.moveTowardsAngle(350, 10, 50));
		FlxAssert.areNear(10, FlxDamp.dampAngle(0, 380, 0.5, 0.5));
	}

	@Test
	function testNoise()
	{
		final a = new FlxNoise(5);
		final b = new FlxNoise(5);
		var low = 1.0;
		var high = -1.0;
		for (i in 0...2000)
		{
			final value = a.fractal2D(i * 0.37, i * 0.11);
			Assert.areEqual(value, b.fractal2D(i * 0.37, i * 0.11));
			Assert.isTrue(value >= -1 && value <= 1);
			Assert.isTrue(Math.abs(a.fractal1D(i * 0.13)) <= 1);
			low = Math.min(low, value);
			high = Math.max(high, value);
		}
		Assert.isTrue(high - low > 0.8);
		FlxAssert.areNear(a.simplex2D(1, 1), a.simplex2D(1.00001, 1), 0.001);
	}

	@Test
	function testPolygon()
	{
		final square = FlxPolygon.fromRect(FlxRect.get(0, 0, 10, 10));
		FlxAssert.areNear(100, square.area());
		FlxAssert.areNear(40, square.perimeter());
		FlxAssert.pointNearXY(5, 5, square.centroid());
		Assert.isTrue(square.containsPoint(5, 5));
		Assert.isFalse(square.containsPoint(15, 5));
		Assert.isTrue(square.isConvex());
		final turned = square.copy().rotate(45, FlxPoint.get(5, 5));
		FlxAssert.areNear(100, turned.area());
		Assert.isTrue(square.overlaps(turned.translate(11, 0)));
		Assert.isFalse(square.overlaps(turned.translate(2, 0)));
		Assert.isTrue(square.overlapsCircle(12, 5, 2.5));
		Assert.isFalse(square.overlapsCircle(12, 12, 2.5));
		final hull = FlxPolygon.fromArray([0, 0, 10, 0, 5, 3, 10, 10, 0, 10]).convexHull();
		Assert.areEqual(4, hull.length);
		FlxAssert.areNear(100, hull.area());
		FlxAssert.areNear(Math.PI * 100, FlxPolygon.regular(0, 0, 10, 200).area(), 0.2);
	}

	@Test
	function testRotations3D()
	{
		final random = new FlxRandom(4);
		for (_ in 0...50)
		{
			final pitch = random.float(-89, 89);
			final yaw = random.float(-179, 179);
			final roll = random.float(-179, 179);
			final rotation = FlxQuaternion.fromEuler(pitch, yaw, roll);
			final euler = rotation.toEuler();
			FlxAssert.areNear(pitch, euler.x, 0.01);
			FlxAssert.areNear(yaw, euler.y, 0.01);
			FlxAssert.areNear(roll, euler.z, 0.01);
			final byAngles = FlxVector3.get(1, 2, 3).rotateZ(roll).rotateX(pitch).rotateY(yaw);
			Assert.isTrue(byAngles.equals(FlxVector3.get(1, 2, 3).rotate(rotation), 0.0001));
			final other = FlxQuaternion.fromEuler(roll / 3, pitch, yaw / 2);
			final both = FlxVector3.get(1, 2, 3).rotate(other).rotate(rotation);
			Assert.isTrue(both.equals(FlxVector3.get(1, 2, 3).rotate(rotation.clone().multiply(other)), 0.0001));
			FlxAssert.areNear(1, Math.abs(rotation.clone().slerp(other, 1).dot(other)), 0.0001);
		}
	}
}
