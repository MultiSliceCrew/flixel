package flixel.group;

import flixel.FlxBasic;
import flixel.group.FlxGroup;

/**
 * A stack of named layers, each one a group. Layers with a lower `depth` draw first.
 * Handy to keep backgrounds, characters, effects and HUD in order without counting `add` calls.
 *
 * ```haxe
 * var layers = new FlxLayers();
 * add(layers);
 * layers.layer('background', -10).add(bg);
 * layers.layer('characters').add(player);
 * layers.layer('effects', 10).add(sparks);
 * layers.hide('effects');
 * ```
 */
class FlxLayers extends FlxTypedGroup<FlxLayer>
{
	final named:Map<String, FlxLayer> = [];

	public function new()
	{
		super();
		autoSort = (a, b) -> a.depth < b.depth ? -1 : (a.depth > b.depth ? 1 : 0);
	}

	/**
	 * Gets a layer, making it when it does not exist yet.
	 * @param depth Where the layer goes when it is made. Leave out to put it above the others.
	 */
	public function layer(name:String, ?depth:Float):FlxLayer
	{
		var found = named.get(name);
		if (found == null)
		{
			found = new FlxLayer(name, depth ?? nextDepth());
			named.set(name, found);
			add(found);
		}
		else if (depth != null)
			found.depth = depth;
		return found;
	}

	/**
	 * Whether a layer with this name exists.
	 */
	public inline function hasLayer(name:String):Bool
	{
		return named.exists(name);
	}

	/**
	 * Changes where a layer draws.
	 */
	public function setDepth(name:String, depth:Float):Void
	{
		final found = named.get(name);
		if (found != null)
			found.depth = depth;
	}

	/**
	 * Shows a hidden layer.
	 */
	public function show(name:String):Void
	{
		final found = named.get(name);
		if (found != null)
			found.visible = true;
	}

	/**
	 * Hides a layer without removing what is in it.
	 */
	public function hide(name:String):Void
	{
		final found = named.get(name);
		if (found != null)
			found.visible = false;
	}

	/**
	 * Moves an object from whatever layer it is in to another layer.
	 */
	public function moveTo(object:FlxBasic, name:String):Void
	{
		for (each in members)
			if (each != null)
				each.remove(object, true);
		layer(name).add(object);
	}

	/**
	 * The name of the layer that holds an object, or `null`.
	 */
	public function layerOf(object:FlxBasic):Null<String>
	{
		for (each in members)
			if (each != null && each.members.indexOf(object) >= 0)
				return each.name;
		return null;
	}

	/**
	 * Removes a layer, and destroys what is in it when `destroyMembers` is `true`.
	 */
	public function removeLayer(name:String, destroyMembers = false):Void
	{
		final found = named.get(name);
		if (found == null)
			return;
		named.remove(name);
		remove(found, true);
		if (destroyMembers)
			found.destroy();
	}

	/**
	 * The layer names, from back to front.
	 */
	public function layerNames():Array<String>
	{
		applyAutoSort();
		return [for (each in members) if (each != null) each.name];
	}

	override function destroy():Void
	{
		named.clear();
		super.destroy();
	}

	function nextDepth():Float
	{
		var highest = Math.NEGATIVE_INFINITY;
		for (each in members)
			if (each != null && each.depth > highest)
				highest = each.depth;
		return highest == Math.NEGATIVE_INFINITY ? 0 : highest + 1;
	}
}

/**
 * One layer of `FlxLayers`.
 */
class FlxLayer extends FlxGroup
{
	public var name(default, null):String;
	public var depth:Float;

	public function new(name:String, depth:Float)
	{
		super();
		this.name = name;
		this.depth = depth;
	}
}
