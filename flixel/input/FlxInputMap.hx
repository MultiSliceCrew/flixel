package flixel.input;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;
import flixel.util.FlxSave;
import flixel.util.FlxSignal.FlxTypedSignal;

/**
 * Named actions bound to keys and controller buttons, which players can rebind.
 * Check `pressed("jump")` instead of a list of keys, and save or load the bindings with a `FlxSave`.
 *
 * ```haxe
 * var input = new FlxInputMap();
 * input.bind('left', [A, LEFT], [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT]);
 * input.bind('jump', [SPACE, W], [A]);
 * if (input.justPressed('jump')) player.jump();
 * player.velocity.x = input.axis('left', 'right') * 200;
 * ```
 */
class FlxInputMap
{
	/**
	 * Turn off to make every check return `false`.
	 */
	public var enabled:Bool = true;

	/**
	 * Only this controller counts. `null` means any connected controller.
	 */
	public var gamepad:Null<FlxGamepad> = null;

	/**
	 * Dispatched when an action's keys or buttons change, with the action name.
	 */
	public final onRebind = new FlxTypedSignal<String->Void>();

	final keys:Map<String, Array<FlxKey>> = [];
	final buttons:Map<String, Array<FlxGamepadInputID>> = [];
	final defaultKeys:Map<String, Array<FlxKey>> = [];
	final defaultButtons:Map<String, Array<FlxGamepadInputID>> = [];
	final order:Array<String> = [];

	public function new() {}

	/**
	 * Binds an action. The first binding of an action is also its default, used by `resetToDefaults`.
	 */
	public function bind(action:String, ?actionKeys:Array<FlxKey>, ?actionButtons:Array<FlxGamepadInputID>):FlxInputMap
	{
		if (!order.contains(action))
		{
			order.push(action);
			defaultKeys.set(action, (actionKeys ?? []).copy());
			defaultButtons.set(action, (actionButtons ?? []).copy());
		}
		keys.set(action, (actionKeys ?? []).copy());
		buttons.set(action, (actionButtons ?? []).copy());
		onRebind.dispatch(action);
		return this;
	}

	/**
	 * Every action name, in the order they were bound.
	 */
	public function actions():Array<String>
	{
		return order.copy();
	}

	public function keysOf(action:String):Array<FlxKey>
	{
		return (keys.get(action) ?? []).copy();
	}

	public function buttonsOf(action:String):Array<FlxGamepadInputID>
	{
		return (buttons.get(action) ?? []).copy();
	}

	/**
	 * Replaces the keys of an action.
	 */
	public function setKeys(action:String, actionKeys:Array<FlxKey>):Void
	{
		ensure(action);
		keys.set(action, actionKeys.copy());
		onRebind.dispatch(action);
	}

	/**
	 * Replaces the buttons of an action.
	 */
	public function setButtons(action:String, actionButtons:Array<FlxGamepadInputID>):Void
	{
		ensure(action);
		buttons.set(action, actionButtons.copy());
		onRebind.dispatch(action);
	}

	/**
	 * Puts a key in one slot of an action, adding a slot when `slot` is past the end.
	 * @param removeFromOthers Takes the key away from every other action, so one key never does two things.
	 */
	public function rebindKey(action:String, slot:Int, key:FlxKey, removeFromOthers = true):Void
	{
		ensure(action);
		if (removeFromOthers)
			for (other in order)
				if (other != action && keys.get(other).remove(key))
					onRebind.dispatch(other);
		put(keys.get(action), slot, key);
		onRebind.dispatch(action);
	}

	/**
	 * Puts a button in one slot of an action, adding a slot when `slot` is past the end.
	 */
	public function rebindButton(action:String, slot:Int, button:FlxGamepadInputID, removeFromOthers = true):Void
	{
		ensure(action);
		if (removeFromOthers)
			for (other in order)
				if (other != action && buttons.get(other).remove(button))
					onRebind.dispatch(other);
		put(buttons.get(action), slot, button);
		onRebind.dispatch(action);
	}

	static function put<T>(list:Array<T>, slot:Int, value:T):Void
	{
		final at:Int = list.indexOf(value);
		if (slot < 0 || slot >= list.length)
		{
			if (at < 0)
				list.push(value);
			return;
		}
		if (at >= 0)
			list[at] = list[slot];
		list[slot] = value;
	}

	/**
	 * Puts back the keys and buttons each action had when it was first bound.
	 */
	public function resetToDefaults():Void
	{
		for (action in order)
		{
			keys.set(action, defaultKeys.get(action).copy());
			buttons.set(action, defaultButtons.get(action).copy());
			onRebind.dispatch(action);
		}
	}

	/**
	 * Keys and buttons used by more than one action, one line each.
	 */
	public function conflicts():Array<String>
	{
		final result:Array<String> = [];
		final keyOwners:Map<Int, Array<String>> = [];
		for (action in order)
			for (key in keys.get(action))
			{
				final owners = keyOwners.get(key) ?? [];
				owners.push(action);
				keyOwners.set(key, owners);
			}
		for (key => owners in keyOwners)
			if (owners.length > 1)
				result.push('Key ${(key : FlxKey).toString()} is used by ${owners.join(', ')}');
		final buttonOwners:Map<Int, Array<String>> = [];
		for (action in order)
			for (button in buttons.get(action))
			{
				final owners = buttonOwners.get(button) ?? [];
				owners.push(action);
				buttonOwners.set(button, owners);
			}
		for (button => owners in buttonOwners)
			if (owners.length > 1)
				result.push('Button ${(button : FlxGamepadInputID).toString()} is used by ${owners.join(', ')}');
		return result;
	}

	public function pressed(action:String):Bool
	{
		if (!enabled)
			return false;
		#if FLX_KEYBOARD
		final actionKeys = keys.get(action);
		if (actionKeys != null && actionKeys.length > 0 && FlxG.keys.anyPressed(actionKeys))
			return true;
		#end
		return checkButtons(action, 0);
	}

	public function justPressed(action:String):Bool
	{
		if (!enabled)
			return false;
		#if FLX_KEYBOARD
		final actionKeys = keys.get(action);
		if (actionKeys != null && actionKeys.length > 0 && FlxG.keys.anyJustPressed(actionKeys))
			return true;
		#end
		return checkButtons(action, 1);
	}

	public function justReleased(action:String):Bool
	{
		if (!enabled)
			return false;
		#if FLX_KEYBOARD
		final actionKeys = keys.get(action);
		if (actionKeys != null && actionKeys.length > 0 && FlxG.keys.anyJustReleased(actionKeys))
			return true;
		#end
		return checkButtons(action, 2);
	}

	/**
	 * `-1` when only `negative` is held, `1` when only `positive` is held, `0` otherwise.
	 */
	public function axis(negative:String, positive:String):Float
	{
		return (pressed(positive) ? 1 : 0) - (pressed(negative) ? 1 : 0);
	}

	/**
	 * Whether any of the actions is held.
	 */
	public function anyPressed(actionList:Array<String>):Bool
	{
		for (action in actionList)
			if (pressed(action))
				return true;
		return false;
	}

	/**
	 * Whether any of the actions was just pressed.
	 */
	public function anyJustPressed(actionList:Array<String>):Bool
	{
		for (action in actionList)
			if (justPressed(action))
				return true;
		return false;
	}

	/**
	 * The bindings as plain data, ready for a save or JSON.
	 */
	public function serialize():Dynamic
	{
		final data:Dynamic = {};
		for (action in order)
			Reflect.setField(data, action, {keys: [for (key in keys.get(action)) (key : Int)], buttons: [for (button in buttons.get(action)) (button : Int)]});
		return data;
	}

	/**
	 * Loads bindings made by `serialize`. Actions that are not bound here are ignored.
	 */
	public function deserialize(data:Dynamic):Void
	{
		if (data == null)
			return;
		for (action in order)
		{
			final entry:Dynamic = Reflect.field(data, action);
			if (entry == null)
				continue;
			final savedKeys = codes(Reflect.field(entry, 'keys'));
			final savedButtons = codes(Reflect.field(entry, 'buttons'));
			if (savedKeys != null)
				keys.set(action, [for (key in savedKeys) (key : FlxKey)]);
			if (savedButtons != null)
				buttons.set(action, [for (button in savedButtons) (button : FlxGamepadInputID)]);
			onRebind.dispatch(action);
		}
	}

	/**
	 * Writes the bindings into a save under `field`.
	 */
	public function saveTo(save:FlxSave, field:String = 'controls', flushNow = true):Void
	{
		if (save == null || save.data == null)
			return;
		Reflect.setField(save.data, field, serialize());
		if (flushNow)
			save.flush();
	}

	/**
	 * Reads the bindings from a save written by `saveTo`.
	 * @return Whether bindings were found.
	 */
	public function loadFrom(save:FlxSave, field:String = 'controls'):Bool
	{
		if (save == null || save.data == null || !Reflect.hasField(save.data, field))
			return false;
		deserialize(Reflect.field(save.data, field));
		return true;
	}

	static function codes(value:Dynamic):Null<Array<Int>>
	{
		if (!Std.isOfType(value, Array))
			return null;
		return [for (code in (value : Array<Dynamic>)) if (Std.isOfType(code, Int)) (code : Int)];
	}

	function ensure(action:String):Void
	{
		if (!order.contains(action))
			bind(action);
	}

	function checkButtons(action:String, mode:Int):Bool
	{
		#if FLX_GAMEPAD
		final actionButtons = buttons.get(action);
		if (actionButtons == null || actionButtons.length == 0)
			return false;
		if (gamepad != null)
		{
			return switch (mode)
			{
				case 0: gamepad.anyPressed(actionButtons);
				case 1: gamepad.anyJustPressed(actionButtons);
				default: gamepad.anyJustReleased(actionButtons);
			}
		}
		for (button in actionButtons)
		{
			final hit = switch (mode)
			{
				case 0: FlxG.gamepads.anyPressed(button);
				case 1: FlxG.gamepads.anyJustPressed(button);
				default: FlxG.gamepads.anyJustReleased(button);
			}
			if (hit)
				return true;
		}
		#end
		return false;
	}
}
