package flixel.util;

import flixel.util.FlxSignal.FlxTypedSignal;

class FlxValue<T>
{
	public var value(default, set):T;
	public var previous(default, null):Null<T>;
	public var onChange(default, null):FlxTypedSignal<(T, Null<T>) -> Void> = new FlxTypedSignal();
	public var equals:Null<(T, T) -> Bool> = null;

	var bindings:Array<T->Void> = [];

	public function new(initial:T, ?equals:(T, T) -> Bool)
	{
		@:bypassAccessor value = initial;
		this.equals = equals;
	}

	public function bind(target:T->Void, fireNow:Bool = true):Void->Void
	{
		bindings.push(target);
		if (fireNow)
			target(value);
		return () -> bindings.remove(target);
	}

	public function map<R>(transform:T->R):FlxValue<R>
	{
		var result:FlxValue<R> = new FlxValue<R>(transform(value));
		bind(next -> result.value = transform(next), false);
		return result;
	}

	public function setSilently(next:T):Void
	{
		@:bypassAccessor value = next;
	}

	public function notify():Void
	{
		for (binding in bindings.copy())
			binding(value);
		onChange.dispatch(value, previous);
	}

	public function destroy():Void
	{
		onChange.removeAll();
		bindings.resize(0);
	}

	function set_value(next:T):T
	{
		var same:Bool = equals != null ? equals(value, next) : value == next;
		if (same)
			return value;
		previous = value;
		value = next;
		notify();
		return value;
	}
}
