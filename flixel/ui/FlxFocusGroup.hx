package flixel.ui;

import flixel.FlxBasic;
import flixel.FlxObject;
import flixel.util.FlxDirection;
import flixel.util.FlxSignal.FlxTypedSignal;

/**
 * Keeps which item of a menu is chosen and finds the next one in a direction by where the items are on the screen,
 * so keys and gamepads work on any layout without writing which item is next to which. Items in the same row or
 * column come first.
 *
 * ```haxe
 * var focus = new FlxFocusGroup<FlxPanel>();
 * for (card in cards) focus.add(card);
 * focus.onFocus.add((card, previous) -> card.setBorder(2));
 * if (controls.right) focus.move(RIGHT);
 * ```
 */
class FlxFocusGroup<T:FlxObject> extends FlxBasic
{
	public final items:Array<T> = [];

	public var current(default, null):Null<T> = null;

	public var index(get, never):Int;

	/**
	 * Go to the other end when there is nothing further in a direction.
	 */
	public var wrap:Bool = false;

	/**
	 * When nothing is in line, how much worse an item is for being far from the row or column.
	 */
	public var alignment:Float = 2.5;

	/**
	 * Which items can be chosen. By default the ones that exist and are visible.
	 */
	public var filter:T->Bool = item -> item.exists && item.visible;

	/**
	 * Called with the new item and the one before it.
	 */
	public final onFocus = new FlxTypedSignal<(Null<T>, Null<T>) -> Void>();

	/**
	 * Called when `move` finds nothing in that direction, to change the page or go to another menu.
	 */
	public final onEdge = new FlxTypedSignal<FlxDirection->Void>();

	final links:Array<{from:T, direction:FlxDirection, to:T}> = [];

	inline function get_index():Int
	{
		return current == null ? -1 : items.indexOf(current);
	}

	public function add(item:T, focusNow:Bool = false):T
	{
		if (!items.contains(item))
			items.push(item);
		if (focusNow)
			focus(item);
		return item;
	}

	public function remove(item:T):Void
	{
		items.remove(item);
		var i:Int = links.length;
		while (i-- > 0)
			if (links[i].from == item || links[i].to == item)
				links.splice(i, 1);
		if (current == item)
			focus(null);
	}

	public function clear():Void
	{
		items.resize(0);
		links.resize(0);
		current = null;
	}

	/**
	 * Say which item comes next instead of looking for it.
	 */
	public function link(from:T, direction:FlxDirection, to:T, both:Bool = false):Void
	{
		links.push({from: from, direction: direction, to: to});
		if (both)
			links.push({from: to, direction: opposite(direction), to: from});
	}

	public function focus(item:Null<T>):Bool
	{
		if (item == current)
			return false;
		final previous:Null<T> = current;
		current = item;
		onFocus.dispatch(current, previous);
		return true;
	}

	/**
	 * @return Whether the chosen item changed.
	 */
	public function move(direction:FlxDirection):Bool
	{
		final next:Null<T> = neighbor(current, direction);
		if (next == null)
		{
			onEdge.dispatch(direction);
			return false;
		}
		return focus(next);
	}

	/**
	 * Go through the items in the order they were added.
	 */
	public function step(amount:Int):Bool
	{
		final usable:Array<T> = items.filter(filter);
		if (usable.length == 0)
			return false;
		var at:Int = current == null ? -1 : usable.indexOf(current);
		if (at < 0 && amount <= 0)
			at = 0;
		return focus(usable[((at + amount) % usable.length + usable.length) % usable.length]);
	}

	/**
	 * The item under a point, the last added first. Useful for the mouse and touches.
	 */
	public function itemAt(x:Float, y:Float):Null<T>
	{
		var i:Int = items.length;
		while (i-- > 0)
		{
			final item:T = items[i];
			if (filter(item) && x >= item.x && y >= item.y && x < item.x + item.width && y < item.y + item.height)
				return item;
		}
		return null;
	}

	public function neighbor(from:Null<T>, direction:FlxDirection):Null<T>
	{
		if (from == null)
		{
			for (item in items)
				if (filter(item))
					return item;
			return null;
		}
		for (link in links)
			if (link.from == from && link.direction == direction && filter(link.to))
				return link.to;
		final found:Null<T> = search(from, direction, false);
		return found != null || !wrap ? found : search(from, direction, true);
	}

	function search(from:T, direction:FlxDirection, around:Bool):Null<T>
	{
		final horizontal:Bool = direction == LEFT || direction == RIGHT;
		final sign:Float = direction == RIGHT || direction == DOWN ? 1 : -1;
		final fromX:Float = from.x + from.width / 2;
		final fromY:Float = from.y + from.height / 2;
		var best:Null<T> = null;
		var bestCost:Float = Math.POSITIVE_INFINITY;
		var bestInLine:Bool = false;
		for (item in items)
		{
			if (item == from || !filter(item))
				continue;
			final dx:Float = item.x + item.width / 2 - fromX;
			final dy:Float = item.y + item.height / 2 - fromY;
			var ahead:Float = (horizontal ? dx : dy) * sign;
			if (around)
				ahead = -ahead;
			if (ahead <= 1)
				continue;
			final aside:Float = horizontal ? gap(from.y, from.height, item.y, item.height) : gap(from.x, from.width, item.x, item.width);
			final skew:Float = Math.abs(horizontal ? dy : dx) * 0.1;
			final size:Float = horizontal ? (from.width + item.width) / 2 : (from.height + item.height) / 2;
			if (!around && ahead < size * 0.5 && aside > 0)
				continue;
			final inLine:Bool = aside <= 0;
			if (bestInLine && !inLine)
				continue;
			final cost:Float = (around ? -ahead : ahead) + aside * alignment + skew;
			if (cost < bestCost || inLine && !bestInLine)
			{
				bestInLine = inLine;
				bestCost = cost;
				best = item;
			}
		}
		return best;
	}

	static inline function gap(a:Float, aSize:Float, b:Float, bSize:Float):Float
	{
		return Math.max(0, Math.max(b - (a + aSize), a - (b + bSize)));
	}

	static function opposite(direction:FlxDirection):FlxDirection
	{
		return switch (direction)
		{
			case LEFT: RIGHT;
			case RIGHT: LEFT;
			case UP: DOWN;
			case DOWN: UP;
		}
	}

	override public function destroy():Void
	{
		clear();
		onFocus.removeAll();
		onEdge.removeAll();
		super.destroy();
	}
}
