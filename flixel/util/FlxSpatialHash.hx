package flixel.util;

import flixel.FlxBasic;
import flixel.FlxObject;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.tile.FlxBaseTilemap;
import haxe.ds.ObjectMap;

/**
 * A grid that sorts objects by where they are, so finding the objects near a spot is fast.
 * For many objects of similar size (bullets, notes, particles) it is quicker than `FlxG.overlap`'s quad tree.
 * Tilemaps are skipped: use `FlxG.collide` for those.
 *
 * ```haxe
 * FlxSpatialHash.overlap(bullets, enemies, (bullet, enemy) -> enemy.hurt(1));
 * ```
 */
@:access(flixel.group.FlxTypedGroup)
class FlxSpatialHash
{
	/**
	 * Width and height of each grid cell. A bit bigger than a typical object works best.
	 */
	public var cellSize(default, null):Float;

	/**
	 * How many objects were added.
	 */
	public var count(default, null):Int = 0;

	final cells:Map<Int, Array<FlxObject>> = [];

	final large:Array<FlxObject> = [];
	final order:ObjectMap<FlxObject, Int> = new ObjectMap();
	var querySeen:ObjectMap<FlxObject, Bool> = new ObjectMap();

	public function new(cellSize:Float = 64)
	{
		this.cellSize = cellSize > 1 ? cellSize : 1;
	}

	/**
	 * Removes every object.
	 */
	public function clear():Void
	{
		cells.clear();
		large.resize(0);
		order.clear();
		count = 0;
	}

	/**
	 * Adds an object, or every object inside a group and its subgroups.
	 * Dead, missing and non-colliding objects are skipped.
	 */
	public function add(objectOrGroup:FlxBasic):Void
	{
		if (objectOrGroup == null || !objectOrGroup.exists)
			return;
		final group = FlxTypedGroup.resolveGroup(objectOrGroup);
		if (group != null)
		{
			for (member in group.members)
				add(member);
			return;
		}
		if (objectOrGroup is FlxBaseTilemap || !(objectOrGroup is FlxObject))
			return;
		final object:FlxObject = cast objectOrGroup;
		if (!object.alive || object.allowCollisions == NONE || order.exists(object))
			return;
		order.set(object, count++);
		if (!fits(object.width, object.height))
		{
			large.push(object);
			return;
		}
		forEachCell(object.x, object.y, object.width, object.height, key ->
		{
			var list = cells.get(key);
			if (list == null)
			{
				list = [];
				cells.set(key, list);
			}
			list.push(object);
		});
	}

	/**
	 * Finds the objects whose boxes touch the given box.
	 */
	public function query(x:Float, y:Float, width:Float, height:Float, ?result:Array<FlxObject>):Array<FlxObject>
	{
		result ??= [];
		if (!fits(width, height))
		{
			for (object in objects())
				if (touches(object, x, y, width, height))
					result.push(object);
			return result;
		}
		for (object in large)
			if (touches(object, x, y, width, height))
				result.push(object);
		querySeen.clear();
		forEachCell(x, y, width, height, key ->
		{
			final list = cells.get(key);
			if (list == null)
				return;
			for (object in list)
			{
				if (querySeen.exists(object))
					continue;
				querySeen.set(object, true);
				if (touches(object, x, y, width, height))
					result.push(object);
			}
		});
		return result;
	}

	/**
	 * Finds the objects whose boxes contain a point.
	 */
	public inline function queryPoint(x:Float, y:Float, ?result:Array<FlxObject>):Array<FlxObject>
	{
		return query(x, y, 0, 0, result);
	}

	/**
	 * Calls `notify` for every pair of touching objects, one from `a` and one from `b`.
	 * When `a` and `b` are the same group, each pair is reported once.
	 *
	 * @param   process  Optional check run first: the pair only counts when it returns `true`
	 * @return  Whether any pair touched
	 */
	public static function overlap(a:FlxBasic, ?b:FlxBasic, ?notify:(FlxObject, FlxObject) -> Void, ?process:(FlxObject, FlxObject) -> Bool,
			cellSize:Float = 64):Bool
	{
		b ??= a;
		final hash = new FlxSpatialHash(cellSize);
		hash.add(b);
		if (hash.count == 0)
			return false;
		final same = a == b;
		final sources = same ? hash.objects() : collect(a);
		final found:Array<FlxObject> = [];
		var any = false;
		for (object in sources)
		{
			found.resize(0);
			hash.query(object.x, object.y, object.width, object.height, found);
			final mine = same ? hash.order.get(object) : -1;
			for (other in found)
			{
				if (other == object)
					continue;
				if (same && hash.order.get(other) <= mine)
					continue;
				if (!object.exists || !other.exists)
					continue;
				if (process != null && !process(object, other))
					continue;
				any = true;
				if (notify != null)
					notify(object, other);
			}
		}
		return any;
	}

	/**
	 * Like `overlap`, but pushes touching objects apart with `FlxObject.separate`.
	 */
	public static inline function collide(a:FlxBasic, ?b:FlxBasic, ?notify:(FlxObject, FlxObject) -> Void, cellSize:Float = 64):Bool
	{
		return overlap(a, b, notify, FlxObject.separate, cellSize);
	}

	function objects():Array<FlxObject>
	{
		final list:Array<FlxObject> = [];
		list.resize(count);
		for (object => index in order)
			list[index] = object;
		return list;
	}

	static function collect(objectOrGroup:FlxBasic):Array<FlxObject>
	{
		final hash = new FlxSpatialHash(1e9);
		hash.add(objectOrGroup);
		return hash.objects();
	}

	static inline var MAX_CELLS:Int = 1024;

	inline function fits(width:Float, height:Float):Bool
	{
		return (width / cellSize + 1) * (height / cellSize + 1) <= MAX_CELLS;
	}

	inline function touches(object:FlxObject, x:Float, y:Float, width:Float, height:Float):Bool
	{
		return object.x <= x + width && object.x + object.width >= x && object.y <= y + height && object.y + object.height >= y;
	}

	inline function forEachCell(x:Float, y:Float, width:Float, height:Float, callback:Int->Void):Void
	{
		final left = Math.floor(x / cellSize);
		final top = Math.floor(y / cellSize);
		final right = Math.floor((x + width) / cellSize);
		final bottom = Math.floor((y + height) / cellSize);
		for (cy in top...bottom + 1)
			for (cx in left...right + 1)
				callback(((cx & 0xFFFF) << 16) | (cy & 0xFFFF));
	}
}
