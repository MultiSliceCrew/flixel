package flixel.ui;

import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.FlxPointers;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.util.FlxSignal.FlxTypedSignal;

/**
 * A vertical list that only keeps sprites for the rows on screen and reuses them while scrolling,
 * so menus with thousands of entries cost the same as menus with ten.
 *
 * Give it a `factory` that makes a row sprite and a `bind` that fills a row for an index.
 * Rows follow the selection smoothly, can bend sideways with `curve`, and respond to the mouse wheel,
 * dragging with a fling, and `select`/`move` from your own controls.
 */
class FlxVirtualList<T:FlxSprite> extends FlxTypedGroup<T>
{
	public var itemCount(default, set):Int = 0;
	public var itemHeight:Float;
	public var viewport(default, null):FlxRect;
	public var selected(default, null):Int = 0;
	public var wrap:Bool = false;

	/**
	 * Position of the list in rows, follows `selected` smoothly. Set it to jump.
	 */
	public var scroll:Float = 0;

	public var lerpSpeed:Float = 12;

	/**
	 * Which row of the viewport the selected row sits on, from 0 (top) to 1 (bottom).
	 */
	public var anchor:Float = 0.5;

	/**
	 * Horizontal offset per row away from the selection, for curved menus.
	 */
	public var curve:Float = 0;

	/**
	 * Extra rows kept above and below the viewport so rows appear before they are visible.
	 */
	public var overscan:Int = 1;

	public var mouseWheel:Bool = true;
	public var dragging:Bool = true;
	public var friction:Float = 6;

	public var onSelect(default, null) = new FlxTypedSignal<Int->Void>();
	public var onChange(default, null) = new FlxTypedSignal<Int->Void>();

	/**
	 * Called for each visible row after it is placed: the sprite, its index and how many rows it is from the selection.
	 */
	public var style:Null<(T, Int, Float) -> Void> = null;

	public var path:Null<(Float, FlxPoint) -> Void> = null;

	public var keyOf:Null<Int->String> = null;

	public var onPress:Null<(T, Int, FlxPoint) -> Bool> = null;

	public var hitTest:Null<(T, FlxPoint) -> Bool> = null;

	public var interactive:Bool = true;

	public var followDrag:Bool = false;

	public var moving(get, never):Bool;

	var factory:Void->T;
	var bind:(T, Int) -> Void;
	var visibleRows:Map<Int, T> = [];
	var pool:Array<T> = [];
	var dragStart:Float = 0;
	var dragScroll:Float = 0;
	var dragVelocity:Float = 0;
	var lastDragY:Float = 0;
	var isDragging:Bool = false;
	var pointer:Null<FlxPointerState> = null;
	var dragMoved:Bool = false;
	var flinging:Bool = false;
	var keys:Map<Int, String> = [];
	var selectedKey:Null<String> = null;
	var place:FlxPoint = FlxPoint.get();
	var enterTime:Float = -1;
	var enterX:Float = 0;
	var enterY:Float = 0;
	var enterDuration:Float = 0;
	var enterStagger:Float = 0;

	public function new(x:Float, y:Float, width:Float, height:Float, itemHeight:Float, factory:Void->T, bind:(T, Int) -> Void, itemCount:Int = 0)
	{
		super();
		this.viewport = FlxRect.get(x, y, width, height);
		this.itemHeight = itemHeight;
		this.factory = factory;
		this.bind = bind;
		this.itemCount = itemCount;
	}

	public function select(index:Int, instant:Bool = false):Void
	{
		if (itemCount <= 0)
			return;
		var target:Int = wrap ? ((index % itemCount) + itemCount) % itemCount : Std.int(FlxMath.bound(index, 0, itemCount - 1));
		if (instant)
			scroll = target;
		else if (wrap && Math.abs(target - selected) > itemCount / 2)
			scroll += target > selected ? itemCount : -itemCount;
		flinging = false;
		if (target == selected)
			return;
		selected = target;
		selectedKey = keyFor(selected);
		onChange.dispatch(selected);
	}

	public function move(delta:Int):Void
	{
		select(selected + delta);
	}

	public function confirm():Void
	{
		if (itemCount > 0)
			onSelect.dispatch(selected);
	}

	/**
	 * Makes every visible row bind again, after the data behind it changed.
	 */
	public function rebind():Void
	{
		for (index => sprite in visibleRows)
			bind(sprite, index);
	}

	public function sync(count:Int):Void
	{
		final previous:Int = selected;
		final hadItems:Bool = itemCount > 0;
		if (keyOf == null)
		{
			itemCount = count;
			scroll += selected - previous;
			return;
		}
		if (selectedKey == null && hadItems)
			selectedKey = keys.get(selected);
		final places:Map<String, Int> = [];
		for (index in 0...count)
			places.set(keyOf(index), index);
		final moved:Map<Int, T> = [];
		final movedKeys:Map<Int, String> = [];
		for (index => sprite in visibleRows)
		{
			final key:Null<String> = keys.get(index);
			final next:Null<Int> = key == null ? null : places.get(key);
			if (next == null || moved.exists(next))
			{
				sprite.kill();
				pool.push(sprite);
				continue;
			}
			moved.set(next, sprite);
			movedKeys.set(next, key);
			bind(sprite, next);
		}
		visibleRows = moved;
		keys = movedKeys;
		@:bypassAccessor itemCount = count < 0 ? 0 : count;
		final found:Null<Int> = selectedKey == null ? null : places.get(selectedKey);
		selected = found != null ? found : Std.int(FlxMath.bound(previous, 0, Math.max(0, itemCount - 1)));
		selectedKey = keyFor(selected);
		scroll += selected - previous;
		clampScroll();
	}

	public function enter(fromX:Float, fromY:Float = 0, duration:Float = 0.4, stagger:Float = 0.04):Void
	{
		enterX = fromX;
		enterY = fromY;
		enterDuration = duration;
		enterStagger = stagger;
		enterTime = 0;
		layout();
	}

	public function rowAt(point:FlxPoint):Int
	{
		if (hitTest == null)
			return indexAt(point.y);
		if (visibleRows.exists(selected) && hitTest(visibleRows.get(selected), point))
			return selected;
		for (index => sprite in visibleRows)
			if (hitTest(sprite, point))
				return index;
		return -1;
	}

	function keyFor(index:Int):Null<String>
	{
		return keyOf == null || index < 0 || index >= itemCount ? null : keyOf(index);
	}

	inline function get_moving():Bool
	{
		return isDragging || flinging;
	}

	public function spriteFor(index:Int):Null<T>
	{
		return visibleRows.get(index);
	}

	public function indexAt(screenY:Float):Int
	{
		final row:Float = (screenY - viewport.y - viewport.height * anchor + itemHeight / 2) / itemHeight + scroll;
		final index:Int = Math.floor(row);
		return itemCount <= 0 ? -1 : (wrap ? ((index % itemCount) + itemCount) % itemCount : (index < 0 || index >= itemCount ? -1 : index));
	}

	override public function update(elapsed:Float):Void
	{
		if (interactive)
			handleInput(elapsed);
		else if (pointer != null || flinging)
		{
			pointer = null;
			isDragging = false;
			flinging = false;
			settle();
		}
		if (enterTime >= 0)
			enterTime += elapsed;
		if (!isDragging && !flinging)
		{
			final blend:Float = lerpSpeed <= 0 ? 1 : 1 - Math.exp(-lerpSpeed * elapsed);
			scroll += (selected - scroll) * blend;
			if (Math.abs(selected - scroll) < 0.0005)
				scroll = selected;
		}
		layout();
		super.update(elapsed);
	}

	function handleInput(elapsed:Float):Void
	{
		if (itemCount <= 0)
			return;

		#if FLX_MOUSE
		if (mouseWheel && FlxG.mouse.wheel != 0 && viewport.containsXY(FlxG.mouse.viewX, FlxG.mouse.viewY))
			move(FlxG.mouse.wheel > 0 ? -1 : 1);
		#end

		if (dragging && pointer == null)
			for (state in FlxPointers.list)
				if (state.justPressed && viewport.containsXY(state.x, state.y))
				{
					grab(state);
					break;
				}

		if (pointer != null)
		{
			if (!dragging)
				letGo(false);
			else if (pointer.pressed)
				drag(pointer.y, elapsed);
			else
				letGo(pointer.justReleased);
		}

		if (flinging)
		{
			scroll += dragVelocity * elapsed;
			dragVelocity *= Math.exp(-friction * elapsed);
			clampScroll();
			if (followDrag)
				follow();
			if (Math.abs(dragVelocity) < 0.5)
			{
				flinging = false;
				settle();
			}
		}
	}

	function grab(state:FlxPointerState):Void
	{
		pointer = state;
		isDragging = true;
		dragMoved = false;
		flinging = false;
		dragStart = state.y;
		lastDragY = state.y;
		dragScroll = scroll;
		dragVelocity = 0;
	}

	function drag(y:Float, elapsed:Float):Void
	{
		if (Math.abs(y - dragStart) > 6)
			dragMoved = true;
		scroll = dragScroll - (y - dragStart) / itemHeight;
		if (elapsed > 0)
			dragVelocity = dragVelocity * 0.6 + (-(y - lastDragY) / itemHeight / elapsed) * 0.4;
		lastDragY = y;
		clampScroll();
		if (followDrag && dragMoved)
			follow();
	}

	function follow():Void
	{
		final target:Int = Math.round(scroll);
		final index:Int = wrap ? ((target % itemCount) + itemCount) % itemCount : Std.int(FlxMath.bound(target, 0, itemCount - 1));
		if (index == selected)
			return;
		selected = index;
		selectedKey = keyFor(selected);
		onChange.dispatch(selected);
	}

	function letGo(tap:Bool):Void
	{
		final point:FlxPoint = FlxPoint.weak(pointer.x, pointer.y);
		pointer = null;
		isDragging = false;
		if (dragMoved)
			flinging = Math.abs(dragVelocity) > 1;
		else if (tap)
		{
			final index:Int = rowAt(point);
			final sprite:Null<T> = visibleRows.get(index);
			final used:Bool = sprite != null && onPress != null && onPress(sprite, index, point);
			point.putWeak();
			if (used)
				return;
			if (index == selected && index >= 0)
				confirm();
			else if (index >= 0)
				select(index);
			return;
		}
		point.putWeak();
		if (!flinging)
			settle();
	}

	function settle():Void
	{
		final target:Int = Math.round(scroll);
		final previous:Int = selected;
		selected = wrap ? ((target % itemCount) + itemCount) % itemCount : Std.int(FlxMath.bound(target, 0, itemCount - 1));
		if (wrap)
			scroll -= target - selected;
		if (selected == previous)
			return;
		selectedKey = keyFor(selected);
		onChange.dispatch(selected);
	}

	function clampScroll():Void
	{
		if (!wrap && itemCount > 0)
			scroll = FlxMath.bound(scroll, -0.5, itemCount - 0.5);
	}

	function layout():Void
	{
		if (itemCount <= 0)
		{
			releaseAll();
			return;
		}
		final rowsAbove:Int = Math.ceil(viewport.height * anchor / itemHeight) + overscan;
		final rowsBelow:Int = Math.ceil(viewport.height * (1 - anchor) / itemHeight) + overscan;
		final center:Int = Math.round(scroll);
		final wanted:Map<Int, Bool> = [];
		final rows:Array<Int> = [];
		for (offset in -rowsAbove...rowsBelow + 1)
		{
			final row:Int = center + offset;
			if (!wrap && (row < 0 || row >= itemCount))
				continue;
			rows.push(row);
		}
		final indices:Map<Int, Int> = [];
		for (row in rows)
		{
			final index:Int = wrap ? ((row % itemCount) + itemCount) % itemCount : row;
			if (indices.exists(index))
				continue;
			indices.set(index, row);
			wanted.set(index, true);
		}
		for (index in [for (key in visibleRows.keys()) key])
		{
			if (wanted.exists(index))
				continue;
			final sprite:T = visibleRows.get(index);
			visibleRows.remove(index);
			keys.remove(index);
			sprite.kill();
			pool.push(sprite);
		}
		if (enterTime >= enterDuration + enterStagger * rows.length)
			enterTime = -1;
		final first:Int = rows.length > 0 ? rows[0] : 0;
		for (index => row in indices)
		{
			var sprite:Null<T> = visibleRows.get(index);
			if (sprite == null)
			{
				sprite = pool.length > 0 ? pool.pop() : add(factory());
				sprite.revive();
				visibleRows.set(index, sprite);
				if (keyOf != null)
					keys.set(index, keyOf(index));
				bind(sprite, index);
			}
			final distance:Float = row - scroll;
			place.set(viewport.x + Math.abs(distance) * curve, viewport.y + viewport.height * anchor - itemHeight / 2 + distance * itemHeight);
			if (path != null)
				path(distance, place);
			if (enterTime >= 0)
			{
				final progress:Float = enterDuration <= 0 ? 1 : FlxMath.bound((enterTime - (row - first) * enterStagger) / enterDuration, 0, 1);
				final rest:Float = (1 - progress) * (1 - progress) * (1 - progress);
				place.add(enterX * rest, enterY * rest);
			}
			sprite.setPosition(place.x, place.y);
			if (style != null)
				style(sprite, index, distance);
		}
	}

	function releaseAll():Void
	{
		for (sprite in visibleRows)
		{
			sprite.kill();
			pool.push(sprite);
		}
		visibleRows.clear();
		keys.clear();
	}

	function set_itemCount(value:Int):Int
	{
		itemCount = value < 0 ? 0 : value;
		releaseAll();
		if (itemCount > 0 && selected >= itemCount)
			selected = itemCount - 1;
		if (itemCount == 0)
			selected = 0;
		selectedKey = keyFor(selected);
		return itemCount;
	}

	override public function destroy():Void
	{
		viewport = flixel.util.FlxDestroyUtil.put(viewport);
		place = flixel.util.FlxDestroyUtil.put(place);
		visibleRows.clear();
		pointer = null;
		pool = [];
		onSelect.removeAll();
		onChange.removeAll();
		super.destroy();
	}
}
