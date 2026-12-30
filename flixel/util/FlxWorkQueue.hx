package flixel.util;

import flixel.FlxG;

/**
 * A job for `FlxWorkQueue`. `step` does a small piece of work and returns `true` once everything is done.
 * @since 6.2.1-fork
 */
class FlxWorkJob
{
	public var name(default, null):String;
	public var priority(default, null):Int;
	public var done(default, null):Bool = false;
	public var cancelled(default, null):Bool = false;
	
	/**
	 * From 0 to 1 when the job knows how far along it is, otherwise -1.
	 */
	public var progress(default, null):Float = -1;
	
	public var error(default, null):Null<haxe.Exception> = null;
	
	public var onComplete:Null<Void->Void> = null;
	
	public var onError:Null<haxe.Exception->Void> = null;
	
	var step:Void->Bool;
	var total:Int = 0;
	var position:Int = 0;
	
	@:allow(flixel.util.FlxWorkQueue)
	function new(name:String, priority:Int, step:Void->Bool)
	{
		this.name = name;
		this.priority = priority;
		this.step = step;
	}
	
	public function cancel():Void
	{
		cancelled = true;
	}
	
	@:allow(flixel.util.FlxWorkQueue)
	function run():Bool
	{
		if (cancelled || done)
			return true;
		var ended:Bool = false;
		try
		{
			ended = step();
		}
		catch (e:haxe.Exception)
		{
			error = e;
			cancelled = true;
			if (onError != null)
				onError(e);
			else
				FlxG.log.error('The job "$name" stopped: ${e.message}');
			return true;
		}
		if (ended)
		{
			done = true;
			progress = 1;
			if (onComplete != null)
				onComplete();
			return true;
		}
		if (total > 0)
			progress = position / total;
		return false;
	}
}

/**
 * Spreads heavy work over several frames so the game keeps its frame rate, for example
 * caching graphics, parsing many files or building a big level. Each frame it runs queued
 * jobs until `budget` milliseconds are used.
 * @since 6.2.1-fork
 */
class FlxWorkQueue
{
	/**
	 * Milliseconds of work allowed per frame.
	 */
	public static var budget:Float = 4;
	
	/**
	 * Whether the queue runs. While paused nothing advances.
	 */
	public static var paused:Bool = false;
	
	public static var pending(get, never):Int;
	public static var busy(get, never):Bool;
	
	static final jobs:Array<FlxWorkJob> = [];
	static var listening:Bool = false;
	
	/**
	 * Queues a job that calls `step` until it returns `true`. Higher `priority` runs first.
	 */
	public static function add(name:String, step:Void->Bool, priority:Int = 0, ?onComplete:Void->Void):FlxWorkJob
	{
		final job = new FlxWorkJob(name, priority, step);
		job.onComplete = onComplete;
		insert(job);
		return job;
	}
	
	/**
	 * Queues a job that calls `work` once for each item, a few items per frame.
	 */
	public static function each<T>(name:String, items:Array<T>, work:T->Void, priority:Int = 0, ?onComplete:Void->Void):FlxWorkJob
	{
		final list:Array<T> = items.copy();
		var index:Int = 0;
		var job:FlxWorkJob = null;
		job = new FlxWorkJob(name, priority, function():Bool
		{
			if (index < list.length)
			{
				work(list[index]);
				index++;
				@:privateAccess job.position = index;
			}
			return index >= list.length;
		});
		@:privateAccess job.total = list.length;
		job.onComplete = onComplete;
		insert(job);
		return job;
	}
	
	/**
	 * Runs one function on a later frame, when there is time left in the budget.
	 */
	public static function later(name:String, work:Void->Void, priority:Int = 0):FlxWorkJob
	{
		return add(name, function():Bool
		{
			work();
			return true;
		}, priority);
	}
	
	/**
	 * Runs every queued job to the end right now, ignoring the budget.
	 */
	public static function flush():Void
	{
		while (jobs.length > 0)
		{
			final job = jobs[0];
			if (job.run())
				jobs.remove(job);
		}
	}
	
	public static function cancel(name:String):Int
	{
		var removed:Int = 0;
		var i:Int = jobs.length - 1;
		while (i >= 0)
		{
			if (jobs[i].name == name)
			{
				jobs[i].cancel();
				jobs.splice(i, 1);
				removed++;
			}
			i--;
		}
		return removed;
	}
	
	public static function clear():Void
	{
		for (job in jobs)
			job.cancel();
		jobs.resize(0);
	}
	
	/**
	 * Runs jobs until the budget is used. It is called by itself every frame once a job is queued.
	 */
	public static function update():Void
	{
		if (paused || jobs.length == 0)
			return;
		final start:Float = haxe.Timer.stamp();
		final limit:Float = Math.max(0.1, budget) / 1000;
		while (jobs.length > 0 && haxe.Timer.stamp() - start < limit)
		{
			final job = jobs[0];
			if (job.run())
				jobs.remove(job);
		}
	}
	
	static function insert(job:FlxWorkJob):Void
	{
		listen();
		var index:Int = jobs.length;
		for (i in 0...jobs.length)
		{
			if (jobs[i].priority < job.priority)
			{
				index = i;
				break;
			}
		}
		jobs.insert(index, job);
	}
	
	static function listen():Void
	{
		if (listening)
			return;
		listening = true;
		FlxG.signals.postUpdate.add(update);
	}
	
	static inline function get_pending():Int
		return jobs.length;
		
	static inline function get_busy():Bool
		return jobs.length > 0;
}
