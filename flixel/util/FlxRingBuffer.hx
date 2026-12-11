package flixel.util;

class FlxRingBuffer<T>
{
	public var capacity(default, null):Int;
	public var length(default, null):Int = 0;
	public var isFull(get, never):Bool;
	public var isEmpty(get, never):Bool;

	var items:Array<Null<T>>;
	var head:Int = 0;

	public function new(capacity:Int)
	{
		this.capacity = capacity < 1 ? 1 : capacity;
		items = [for (_ in 0...this.capacity) null];
	}

	public function push(item:T):Null<T>
	{
		var dropped:Null<T> = null;
		final tail = (head + length) % capacity;
		if (length == capacity)
		{
			dropped = items[head];
			items[head] = item;
			head = (head + 1) % capacity;
		}
		else
		{
			items[tail] = item;
			length++;
		}
		return dropped;
	}

	public function shift():Null<T>
	{
		if (length == 0)
			return null;
		final item = items[head];
		items[head] = null;
		head = (head + 1) % capacity;
		length--;
		return item;
	}

	public function pop():Null<T>
	{
		if (length == 0)
			return null;
		final index = (head + length - 1) % capacity;
		final item = items[index];
		items[index] = null;
		length--;
		return item;
	}

	public function get(index:Int):Null<T>
	{
		if (index < 0)
			index += length;
		if (index < 0 || index >= length)
			return null;
		return items[(head + index) % capacity];
	}

	public function set(index:Int, item:T):Void
	{
		if (index < 0)
			index += length;
		if (index < 0 || index >= length)
			return;
		items[(head + index) % capacity] = item;
	}

	public inline function first():Null<T>
	{
		return get(0);
	}

	public inline function last():Null<T>
	{
		return get(length - 1);
	}

	public function clear():Void
	{
		for (i in 0...capacity)
			items[i] = null;
		head = 0;
		length = 0;
	}

	public function resize(newCapacity:Int):Void
	{
		newCapacity = newCapacity < 1 ? 1 : newCapacity;
		final values = toArray();
		capacity = newCapacity;
		items = [for (_ in 0...capacity) null];
		head = 0;
		length = 0;
		final start = values.length > capacity ? values.length - capacity : 0;
		for (i in start...values.length)
			push(values[i]);
	}

	public function toArray():Array<T>
	{
		return [for (i in 0...length) cast items[(head + i) % capacity]];
	}

	public function contains(item:T):Bool
	{
		for (i in 0...length)
			if (items[(head + i) % capacity] == item)
				return true;
		return false;
	}

	public function count(predicate:T->Bool):Int
	{
		var total = 0;
		for (i in 0...length)
			if (predicate(cast items[(head + i) % capacity]))
				total++;
		return total;
	}

	public function iterator():Iterator<T>
	{
		var i = 0;
		return {
			hasNext: () -> i < length,
			next: () -> cast items[(head + i++) % capacity]
		};
	}

	public function keyValueIterator():KeyValueIterator<Int, T>
	{
		var i = 0;
		return {
			hasNext: () -> i < length,
			next: () ->
			{
				final key = i++;
				return {key: key, value: cast items[(head + key) % capacity]};
			}
		};
	}

	inline function get_isFull():Bool
	{
		return length == capacity;
	}

	inline function get_isEmpty():Bool
	{
		return length == 0;
	}
}
