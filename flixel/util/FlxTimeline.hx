package flixel.util;

typedef FlxTimelineEvent =
{
	var time:Float;
	var ?duration:Float;
	var ?onStart:Void->Void;
	var ?onUpdate:Float->Void;
	var ?onEnd:Void->Void;
	var ?label:String;
}

class FlxTimeline
{
	public var time(default, null):Float = 0;
	public var playing(default, null):Bool = false;
	public var speed:Float = 1;
	public var loop:Bool = false;
	public var length(get, never):Float;
	public var onComplete:Null<Void->Void> = null;

	var events:Array<FlxTimelineEvent> = [];
	var started:Array<Bool> = [];
	var ended:Array<Bool> = [];
	var labels:Map<String, Float> = [];

	public function new() {}

	public function at(time:Float, callback:Void->Void, ?label:String):FlxTimeline
	{
		return add({time: time, onStart: callback, label: label});
	}

	public function span(time:Float, duration:Float, onUpdate:Float->Void, ?onEnd:Void->Void, ?label:String):FlxTimeline
	{
		return add({time: time, duration: duration, onUpdate: onUpdate, onEnd: onEnd, label: label});
	}

	public function add(event:FlxTimelineEvent):FlxTimeline
	{
		var index:Int = events.length;
		while (index > 0 && events[index - 1].time > event.time)
			index--;
		events.insert(index, event);
		started.insert(index, false);
		ended.insert(index, false);
		if (event.label != null)
			labels.set(event.label, event.time);
		return this;
	}

	public function mark(label:String, time:Float):FlxTimeline
	{
		labels.set(label, time);
		return this;
	}

	public function play(?from:Float):FlxTimeline
	{
		if (from != null)
			seek(from, false);
		else if (!playing && time > 0 && time >= length)
			seek(0, false);
		playing = true;
		return this;
	}

	public function playLabel(label:String):Bool
	{
		if (!labels.exists(label))
			return false;
		play(labels.get(label));
		return true;
	}

	public function pause():Void
	{
		playing = false;
	}

	public function stop():Void
	{
		playing = false;
		seek(0, false);
	}

	public function seek(target:Float, fire:Bool = true):Void
	{
		if (fire && target >= time)
		{
			advance(target - time);
			return;
		}
		time = Math.max(0, target);
		for (i in 0...events.length)
		{
			var event = events[i];
			var end:Float = event.time + (event.duration ?? 0);
			started[i] = event.time < time;
			ended[i] = end < time;
		}
	}

	public function update(elapsed:Float):Void
	{
		if (!playing || elapsed <= 0)
			return;
		if (speed < 0)
			seek(time + elapsed * speed, false);
		else
			advance(elapsed * speed);
	}

	function advance(delta:Float):Void
	{
		var target:Float = time + delta;
		var total:Float = length;
		var finished:Bool = false;
		var overflow:Float = 0;
		if (target >= total)
		{
			overflow = target - total;
			target = total;
			finished = true;
		}
		time = target;
		var i:Int = -1;
		while (++i < events.length)
		{
			var event = events[i];
			if (event.time > time)
				break;
			if (!started[i])
			{
				started[i] = true;
				if (event.onStart != null)
					event.onStart();
			}
			var duration:Float = event.duration ?? 0;
			if (ended[i])
				continue;
			if (duration > 0 && event.onUpdate != null)
				event.onUpdate(Math.min(1, (time - event.time) / duration));
			if (time >= event.time + duration)
			{
				ended[i] = true;
				if (event.onEnd != null)
					event.onEnd();
			}
		}
		if (finished && playing)
		{
			if (loop && total > 0)
			{
				seek(0, false);
				if (onComplete != null)
					onComplete();
				if (overflow > 0 && playing)
					advance(overflow % total);
			}
			else
			{
				playing = false;
				if (onComplete != null)
					onComplete();
			}
		}
	}

	public function clear():Void
	{
		events.resize(0);
		started.resize(0);
		ended.resize(0);
		labels.clear();
		time = 0;
		playing = false;
	}

	function get_length():Float
	{
		var result:Float = 0;
		for (event in events)
			result = Math.max(result, event.time + (event.duration ?? 0));
		for (value in labels)
			result = Math.max(result, value);
		return result;
	}
}
