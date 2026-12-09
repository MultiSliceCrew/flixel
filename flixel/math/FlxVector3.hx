package flixel.math;

import flixel.util.FlxPool;

class FlxVector3 implements IFlxPooled
{
	static var pool:FlxPool<FlxVector3> = new FlxPool(FlxVector3.new.bind(0, 0, 0));

	public var x:Float;
	public var y:Float;
	public var z:Float;

	public var length(get, never):Float;
	public var lengthSquared(get, never):Float;

	var inPool:Bool = false;

	public static function get(x:Float = 0, y:Float = 0, z:Float = 0):FlxVector3
	{
		final vector = pool.get().set(x, y, z);
		vector.inPool = false;
		vector.isWeak = false;
		return vector;
	}

	public function new(x:Float = 0, y:Float = 0, z:Float = 0)
	{
		this.x = x;
		this.y = y;
		this.z = z;
	}

	public function put():Void
	{
		if (!inPool)
		{
			inPool = true;
			pool.putUnsafe(this);
		}
	}

	public function putWeak():Void
	{
		if (isWeak)
			put();
	}

	public static function weak(x:Float = 0, y:Float = 0, z:Float = 0):FlxVector3
	{
		final vector = get(x, y, z);
		vector.isWeak = true;
		return vector;
	}

	var isWeak:Bool = false;

	public function destroy():Void {}

	public inline function set(x:Float = 0, y:Float = 0, z:Float = 0):FlxVector3
	{
		this.x = x;
		this.y = y;
		this.z = z;
		return this;
	}

	public inline function copyFrom(other:FlxVector3):FlxVector3
	{
		return set(other.x, other.y, other.z);
	}

	public inline function clone():FlxVector3
	{
		return get(x, y, z);
	}

	public inline function add(other:FlxVector3):FlxVector3
	{
		return set(x + other.x, y + other.y, z + other.z);
	}

	public inline function subtract(other:FlxVector3):FlxVector3
	{
		return set(x - other.x, y - other.y, z - other.z);
	}

	public inline function scale(factor:Float):FlxVector3
	{
		return set(x * factor, y * factor, z * factor);
	}

	public inline function addScaled(other:FlxVector3, factor:Float):FlxVector3
	{
		return set(x + other.x * factor, y + other.y * factor, z + other.z * factor);
	}

	public inline function dot(other:FlxVector3):Float
	{
		return x * other.x + y * other.y + z * other.z;
	}

	public inline function cross(other:FlxVector3):FlxVector3
	{
		return set(y * other.z - z * other.y, z * other.x - x * other.z, x * other.y - y * other.x);
	}

	public function normalize():FlxVector3
	{
		final len = length;
		return len > 0 ? scale(1 / len) : this;
	}

	public inline function negate():FlxVector3
	{
		return set(-x, -y, -z);
	}

	public inline function lerp(target:FlxVector3, t:Float):FlxVector3
	{
		return set(x + (target.x - x) * t, y + (target.y - y) * t, z + (target.z - z) * t);
	}

	public inline function distanceTo(other:FlxVector3):Float
	{
		final dx = other.x - x;
		final dy = other.y - y;
		final dz = other.z - z;
		return Math.sqrt(dx * dx + dy * dy + dz * dz);
	}

	public function rotateX(degrees:Float):FlxVector3
	{
		final r = degrees * FlxAngle.TO_RAD;
		final c = Math.cos(r);
		final s = Math.sin(r);
		return set(x, y * c - z * s, y * s + z * c);
	}

	public function rotateY(degrees:Float):FlxVector3
	{
		final r = degrees * FlxAngle.TO_RAD;
		final c = Math.cos(r);
		final s = Math.sin(r);
		return set(x * c + z * s, y, -x * s + z * c);
	}

	public function rotateZ(degrees:Float):FlxVector3
	{
		final r = degrees * FlxAngle.TO_RAD;
		final c = Math.cos(r);
		final s = Math.sin(r);
		return set(x * c - y * s, x * s + y * c, z);
	}

	public function rotate(quaternion:FlxQuaternion):FlxVector3
	{
		return quaternion.rotateVector(this);
	}

	public inline function equals(other:FlxVector3, epsilon:Float = 0.000001):Bool
	{
		return Math.abs(x - other.x) <= epsilon && Math.abs(y - other.y) <= epsilon && Math.abs(z - other.z) <= epsilon;
	}

	inline function get_length():Float
	{
		return Math.sqrt(x * x + y * y + z * z);
	}

	inline function get_lengthSquared():Float
	{
		return x * x + y * y + z * z;
	}

	public function toString():String
	{
		return '($x, $y, $z)';
	}
}
