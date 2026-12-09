package flixel.math;

class FlxQuaternion
{
	public var x:Float;
	public var y:Float;
	public var z:Float;
	public var w:Float;

	public function new(x:Float = 0, y:Float = 0, z:Float = 0, w:Float = 1)
	{
		this.x = x;
		this.y = y;
		this.z = z;
		this.w = w;
	}

	public static function identity():FlxQuaternion
	{
		return new FlxQuaternion();
	}

	public static function fromAxisAngle(axisX:Float, axisY:Float, axisZ:Float, degrees:Float):FlxQuaternion
	{
		final len = Math.sqrt(axisX * axisX + axisY * axisY + axisZ * axisZ);
		if (len == 0)
			return identity();
		final half = degrees * FlxAngle.TO_RAD * 0.5;
		final s = Math.sin(half) / len;
		return new FlxQuaternion(axisX * s, axisY * s, axisZ * s, Math.cos(half));
	}

	public static function fromEuler(pitch:Float, yaw:Float, roll:Float):FlxQuaternion
	{
		final hx = pitch * FlxAngle.TO_RAD * 0.5;
		final hy = yaw * FlxAngle.TO_RAD * 0.5;
		final hz = roll * FlxAngle.TO_RAD * 0.5;
		final cx = Math.cos(hx);
		final sx = Math.sin(hx);
		final cy = Math.cos(hy);
		final sy = Math.sin(hy);
		final cz = Math.cos(hz);
		final sz = Math.sin(hz);
		return new FlxQuaternion(sx * cy * cz + cx * sy * sz, cx * sy * cz - sx * cy * sz, cx * cy * sz - sx * sy * cz, cx * cy * cz + sx * sy * sz);
	}

	public function toEuler(?result:FlxVector3):FlxVector3
	{
		if (result == null)
			result = FlxVector3.get();
		final m23 = 2 * (y * z - w * x);
		final m13 = 2 * (x * z + w * y);
		final m33 = 1 - 2 * (x * x + y * y);
		final m21 = 2 * (x * y + w * z);
		final m22 = 1 - 2 * (x * x + z * z);
		final m11 = 1 - 2 * (y * y + z * z);
		final m31 = 2 * (x * z - w * y);
		final clamped = Math.max(-1, Math.min(1, -m23));
		final pitch = Math.asin(clamped);
		var yaw:Float;
		var roll:Float;
		if (Math.abs(m23) < 0.9999999)
		{
			yaw = Math.atan2(m13, m33);
			roll = Math.atan2(m21, m22);
		}
		else
		{
			yaw = Math.atan2(-m31, m11);
			roll = 0;
		}
		return result.set(pitch * FlxAngle.TO_DEG, yaw * FlxAngle.TO_DEG, roll * FlxAngle.TO_DEG);
	}

	public function multiply(other:FlxQuaternion):FlxQuaternion
	{
		final nx = w * other.x + x * other.w + y * other.z - z * other.y;
		final ny = w * other.y - x * other.z + y * other.w + z * other.x;
		final nz = w * other.z + x * other.y - y * other.x + z * other.w;
		final nw = w * other.w - x * other.x - y * other.y - z * other.z;
		x = nx;
		y = ny;
		z = nz;
		w = nw;
		return this;
	}

	public function normalize():FlxQuaternion
	{
		final len = Math.sqrt(x * x + y * y + z * z + w * w);
		if (len == 0)
			return set(0, 0, 0, 1);
		return set(x / len, y / len, z / len, w / len);
	}

	public inline function conjugate():FlxQuaternion
	{
		return set(-x, -y, -z, w);
	}

	public inline function set(x:Float, y:Float, z:Float, w:Float):FlxQuaternion
	{
		this.x = x;
		this.y = y;
		this.z = z;
		this.w = w;
		return this;
	}

	public inline function copyFrom(other:FlxQuaternion):FlxQuaternion
	{
		return set(other.x, other.y, other.z, other.w);
	}

	public inline function clone():FlxQuaternion
	{
		return new FlxQuaternion(x, y, z, w);
	}

	public inline function dot(other:FlxQuaternion):Float
	{
		return x * other.x + y * other.y + z * other.z + w * other.w;
	}

	public function slerp(target:FlxQuaternion, t:Float):FlxQuaternion
	{
		var tx = target.x;
		var ty = target.y;
		var tz = target.z;
		var tw = target.w;
		var cosine = x * tx + y * ty + z * tz + w * tw;
		if (cosine < 0)
		{
			cosine = -cosine;
			tx = -tx;
			ty = -ty;
			tz = -tz;
			tw = -tw;
		}
		var a = 1 - t;
		var b = t;
		if (cosine < 0.9995)
		{
			final angle = Math.acos(cosine);
			final sine = Math.sin(angle);
			a = Math.sin((1 - t) * angle) / sine;
			b = Math.sin(t * angle) / sine;
		}
		set(x * a + tx * b, y * a + ty * b, z * a + tz * b, w * a + tw * b);
		return normalize();
	}

	public function rotateVector(vector:FlxVector3):FlxVector3
	{
		final ix = w * vector.x + y * vector.z - z * vector.y;
		final iy = w * vector.y + z * vector.x - x * vector.z;
		final iz = w * vector.z + x * vector.y - y * vector.x;
		final iw = -x * vector.x - y * vector.y - z * vector.z;
		return vector.set(ix * w + iw * -x + iy * -z - iz * -y, iy * w + iw * -y + iz * -x - ix * -z, iz * w + iw * -z + ix * -y - iy * -x);
	}

	public function toString():String
	{
		return '($x, $y, $z, $w)';
	}
}
