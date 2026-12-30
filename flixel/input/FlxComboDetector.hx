package flixel.input;

import flixel.FlxBasic;
import flixel.util.FlxSignal.FlxTypedSignal;

/**
 * Watches the actions of a `FlxInputMap` and notices sequences, like a cheat code or a fighting game move.
 * Add it to the state so it updates. It also keeps an input buffer, so a press made a moment too early still counts.
 *
 * ```haxe
 * var combos = new FlxComboDetector(input);
 * combos.addCombo('dash', ['right', 'right'], 0.25);
 * combos.addCombo('konami', ['up', 'up', 'down', 'down', 'left', 'right', 'left', 'right'], 0.6);
 * combos.onCombo.add(name -> trace('Combo: $name'));
 * add(combos);
 *
 * if (combos.buffer.consume('jump')) player.jump();
 * ```
 */
class FlxComboDetector extends FlxBasic
{
	/**
	 * The actions being watched.
	 */
	public var map:FlxInputMap;

	/**
	 * Every press of the watched actions, kept for `buffer.window` seconds.
	 */
	public final buffer:FlxInputBuffer<String>;

	/**
	 * Dispatched with the combo name when a sequence is completed.
	 */
	public final onCombo = new FlxTypedSignal<String->Void>();

	/**
	 * Uses real time instead of game time, so slow motion does not make combos easier.
	 */
	public var useRealTime:Bool = true;

	final combos:Array<ComboDefinition> = [];
	final history:Array<{action:String, time:Float, order:Int}> = [];
	var presses:Int = 0;
	var clock:Float = 0;
	var lastStamp:Float = -1;

	public function new(map:FlxInputMap, bufferWindow:Float = 0.15)
	{
		super();
		this.map = map;
		buffer = new FlxInputBuffer<String>(bufferWindow);
		visible = false;
	}

	/**
	 * Adds a sequence.
	 * @param maxGap Most seconds allowed between two presses.
	 */
	public function addCombo(name:String, sequence:Array<String>, maxGap:Float = 0.35):Void
	{
		removeCombo(name);
		if (sequence.length > 0)
		{
			combos.push({name: name, sequence: sequence.copy(), maxGap: maxGap, used: 0});
			combos.sort((a, b) -> b.sequence.length - a.sequence.length);
		}
	}

	public function removeCombo(name:String):Void
	{
		for (combo in combos)
			if (combo.name == name)
			{
				combos.remove(combo);
				return;
			}
	}

	/**
	 * Forgets the presses seen so far.
	 */
	public function reset():Void
	{
		history.resize(0);
		buffer.clear();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var delta = elapsed;
		if (useRealTime)
		{
			final now = haxe.Timer.stamp();
			delta = lastStamp < 0 ? elapsed : now - lastStamp;
			lastStamp = now;
		}
		clock += delta;
		buffer.update(delta);
		if (map == null)
			return;

		var longest = 0.0;
		for (combo in combos)
			if (combo.maxGap * combo.sequence.length > longest)
				longest = combo.maxGap * combo.sequence.length;

		for (action in map.actions())
		{
			if (!map.justPressed(action))
				continue;
			buffer.press(action);
			history.push({action: action, time: clock, order: ++presses});
			checkCombos();
		}

		while (history.length > 0 && clock - history[0].time > longest)
			history.shift();
	}

	function checkCombos():Void
	{
		for (combo in combos)
		{
			final length = combo.sequence.length;
			if (history.length < length)
				continue;
			final start = history.length - length;
			var matched = history[start].order > combo.used;
			for (i in 0...length)
			{
				final entry = history[start + i];
				if (entry.action != combo.sequence[i])
				{
					matched = false;
					break;
				}
				if (i > 0 && entry.time - history[start + i - 1].time > combo.maxGap)
				{
					matched = false;
					break;
				}
			}
			if (matched)
			{
				combo.used = presses;
				onCombo.dispatch(combo.name);
				return;
			}
		}
	}

	override function destroy():Void
	{
		onCombo.destroy();
		combos.resize(0);
		history.resize(0);
		map = null;
		super.destroy();
	}
}

private typedef ComboDefinition =
{
	var name:String;
	var sequence:Array<String>;
	var maxGap:Float;

	var used:Int;
}
