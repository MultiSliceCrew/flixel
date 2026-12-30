package flixel.system;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.math.FlxPoint;
import flixel.util.FlxSignal.FlxTypedSignal;
import flixel.util.typeLimit.NextState;
import haxe.ds.ObjectMap;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/**
 * Optional runtime protections for flixel games.
 *
 * When `enabled`, flixel isolates objects that throw during update or draw,
 * replaces missing graphics, recovers from states that fail to build and
 * repairs `NaN` or infinite values before they spread.
 */
class FlxSafety
{
	/**
	 * Master switch. Every protection below only runs while this is `true`.
	 */
	public static var enabled(default, set):Bool = false;

	/**
	 * Catches errors thrown by single members of a group, so the rest of the frame keeps running.
	 */
	public static var isolateObjects:Bool = true;

	/**
	 * How many errors an object may throw before it is turned off.
	 * Update errors set `active = false`, draw errors set `visible = false`.
	 */
	public static var objectErrorLimit:Int = 3;

	/**
	 * Replaces graphics that could not be found with a placeholder and reports missing assets.
	 */
	public static var missingAssets:Bool = true;

	/**
	 * How a missing graphic looks.
	 */
	public static var missingGraphicStyle:FlxSafetyMissingGraphic = INVISIBLE;

	/**
	 * Keeps the game alive when a state throws while being built or destroyed.
	 */
	public static var safeStateSwitch:Bool = true;

	/**
	 * Called with the class name of a state that failed to build. Return the state to open instead,
	 * or `null` to let the error through.
	 */
	public static var stateFallback:Null<(stateName:String, error:haxe.Exception) -> Null<NextState>> = null;

	/**
	 * How many fallbacks in a row may be tried before the error is let through.
	 */
	public static var maxStateFallbacks:Int = 2;

	/**
	 * Repairs `NaN` and infinite positions, scales, zooms and volumes.
	 */
	public static var sanitizeValues:Bool = true;

	/**
	 * How many recent entries `history` keeps.
	 */
	public static var historySize:Int = 30;

	/**
	 * Dispatched when an object throws. `disabled` is `true` when the object was turned off.
	 */
	public static final onObjectError = new FlxTypedSignal<(object:FlxBasic, phase:FlxSafetyPhase, error:haxe.Exception, disabled:Bool) -> Void>();

	/**
	 * Dispatched when an asset could not be found.
	 */
	public static final onMissingAsset = new FlxTypedSignal<(type:String, id:String) -> Void>();

	/**
	 * Dispatched when an asset was found but could not be read, like a broken atlas.
	 */
	public static final onAssetError = new FlxTypedSignal<(kind:String, id:String, error:haxe.Exception) -> Void>();

	/**
	 * Dispatched when a state throws while being built or destroyed. `recovered` is `true` when a fallback was opened.
	 */
	public static final onStateError = new FlxTypedSignal<(stateName:String, phase:FlxSafetyPhase, error:haxe.Exception, recovered:Bool) -> Void>();

	/**
	 * Dispatched when a `NaN` or infinite value was repaired.
	 */
	public static final onInvalidValue = new FlxTypedSignal<(target:Dynamic, field:String) -> Void>();

	public static var objectErrors(default, null):Int = 0;

	public static var disabledObjects(default, null):Int = 0;

	public static var missingAssetCount(default, null):Int = 0;

	public static var assetErrors(default, null):Int = 0;

	public static var stateErrors(default, null):Int = 0;

	public static var invalidValues(default, null):Int = 0;

	/**
	 * The most recent problems, oldest first.
	 */
	public static var history(default, null):Array<FlxSafetyEntry> = [];

	public static var isolating(get, never):Bool;

	public static var sanitizing(get, never):Bool;

	static var errorCounts:ObjectMap<FlxBasic, Int> = new ObjectMap();

	static var listening:Bool = false;

	static var dispatching:Bool = false;

	static var missingGraphics:Map<String, FlxGraphic> = [];

	static var reportedMissing:Map<String, Bool> = [];

	/**
	 * Runs `callback`, returning `false` and recording the error if it throws.
	 */
	public static function guard(name:String, callback:Void->Void):Bool
	{
		try
		{
			callback();
			return true;
		}
		catch (e:haxe.Exception)
		{
			record('guard', '$name: ${e.message}');
			return false;
		}
	}

	/**
	 * Records an error thrown by `object` and turns it off once it reaches `objectErrorLimit`.
	 */
	public static function objectFailed(object:FlxBasic, phase:FlxSafetyPhase, error:haxe.Exception):Void
	{
		objectErrors++;
		final count:Int = (errorCounts.exists(object) ? errorCounts.get(object) : 0) + 1;
		errorCounts.set(object, count);

		final disable:Bool = count >= objectErrorLimit;
		if (disable)
		{
			disabledObjects++;
			if (phase == DRAW)
				object.visible = false;
			else
				object.active = false;
		}

		record('object', '${describe(object)} threw in $phase: ${error.message}${disable ? ' (disabled)' : ''}');
		dispatch(() -> onObjectError.dispatch(object, phase, error, disable));
	}

	/**
	 * Records an asset that could not be found. Each id is only reported once per state.
	 */
	public static function assetMissing(type:String, id:String):Void
	{
		if (!enabled || !missingAssets)
			return;
		final key:String = '$type:$id';
		if (reportedMissing.exists(key))
			return;
		reportedMissing.set(key, true);
		missingAssetCount++;
		record('missing', '$type "$id"');
		dispatch(() -> onMissingAsset.dispatch(type, id));
	}

	/**
	 * Records an asset that could not be read. Returns `false` when the error should be let through.
	 */
	public static function assetFailed(kind:String, id:Null<String>, error:haxe.Exception):Bool
	{
		if (!enabled || !missingAssets)
			return false;
		assetErrors++;
		record('asset', '$kind "$id": ${error.message}');
		dispatch(() -> onAssetError.dispatch(kind, id, error));
		return true;
	}

	/**
	 * Records a state error and returns the state to open instead, or `null`.
	 */
	public static function stateFailed(stateName:String, phase:FlxSafetyPhase, error:haxe.Exception, attempt:Int):Null<NextState>
	{
		stateErrors++;
		var next:Null<NextState> = null;
		if (phase == CREATE && attempt < maxStateFallbacks && stateFallback != null)
		{
			try
			{
				next = stateFallback(stateName, error);
			}
			catch (e:haxe.Exception)
			{
				next = null;
			}
		}
		final recovered:Bool = phase != CREATE || next != null;
		record('state', '$stateName threw in $phase: ${error.message}${recovered ? '' : ' (not recovered)'}');
		dispatch(() -> onStateError.dispatch(stateName, phase, error, recovered));
		return next;
	}

	/**
	 * Records a substate that failed to build. The substate is dropped and its parent keeps running.
	 */
	public static function subStateFailed(stateName:String, error:haxe.Exception):Void
	{
		stateErrors++;
		record('state', '$stateName threw while opening: ${error.message} (closed)');
		dispatch(() -> onStateError.dispatch(stateName, CREATE, error, true));
	}
	
	/**
	 * Returns a cached placeholder graphic for a missing image.
	 */
	public static function getMissingGraphic(width:Int = 0, height:Int = 0):FlxGraphic
	{
		final style:FlxSafetyMissingGraphic = missingGraphicStyle;
		if (width <= 0)
			width = style == CHECKER ? 64 : 1;
		if (height <= 0)
			height = style == CHECKER ? 64 : 1;

		final key:String = 'flixel-safety-missing-$style-${width}x$height';
		final cached:Null<FlxGraphic> = missingGraphics.get(key);
		if (cached != null && !cached.isDestroyed && FlxG.bitmap.get(key) == cached)
			return cached;

		final bitmap:BitmapData = new BitmapData(width, height, true, 0x00000000);
		if (style == CHECKER)
		{
			final cell:Int = Std.int(Math.max(4, Math.min(width, height) / 8));
			final rect:Rectangle = new Rectangle();
			var cy:Int = 0;
			while (cy * cell < height)
			{
				var cx:Int = 0;
				while (cx * cell < width)
				{
					rect.setTo(cx * cell, cy * cell, cell, cell);
					bitmap.fillRect(rect, (cx + cy) % 2 == 0 ? 0xFFFF00FF : 0xFF000000);
					cx++;
				}
				cy++;
			}
		}

		final graphic:FlxGraphic = FlxGraphic.fromBitmapData(bitmap, false, key);
		graphic.persist = true;
		missingGraphics.set(key, graphic);
		return graphic;
	}

	/**
	 * Repairs `NaN` and infinite motion values of `object`.
	 */
	public static function sanitizeObject(object:FlxObject):Void
	{
		if (isFinite(object.x + object.y + object.angle + object.angularVelocity + sumOf(object.velocity) + sumOf(object.acceleration) + sumOf(object.scrollFactor)))
			return;

		if (!Math.isFinite(object.x))
		{
			object.x = Math.isFinite(object.last.x) ? object.last.x : 0;
			invalid(object, 'x');
		}
		if (!Math.isFinite(object.y))
		{
			object.y = Math.isFinite(object.last.y) ? object.last.y : 0;
			invalid(object, 'y');
		}
		if (!Math.isFinite(object.angle))
		{
			object.angle = 0;
			invalid(object, 'angle');
		}
		if (!Math.isFinite(object.angularVelocity))
		{
			object.angularVelocity = 0;
			invalid(object, 'angularVelocity');
		}
		if (object.velocity != null)
			fixPoint(object, object.velocity, 'velocity', 0);
		if (object.acceleration != null)
			fixPoint(object, object.acceleration, 'acceleration', 0);
		if (object.scrollFactor != null)
			fixPoint(object, object.scrollFactor, 'scrollFactor', 1);
	}

	/**
	 * Repairs `NaN` and infinite drawing values of `sprite`.
	 */
	public static function sanitizeSprite(sprite:FlxSprite):Void
	{
		sanitizeObject(sprite);
		if (isFinite(sprite.alpha + sumOf(sprite.scale) + sumOf(sprite.offset) + sumOf(sprite.origin)))
			return;

		if (sprite.scale != null)
			fixPoint(sprite, sprite.scale, 'scale', 1);
		if (sprite.offset != null)
			fixPoint(sprite, sprite.offset, 'offset', 0);
		if (sprite.origin != null)
			fixPoint(sprite, sprite.origin, 'origin', 0);
		if (Math.isNaN(sprite.alpha))
		{
			sprite.alpha = 1;
			invalid(sprite, 'alpha');
		}
	}

	/**
	 * Repairs `NaN` and infinite values of `camera`.
	 */
	public static function sanitizeCamera(camera:FlxCamera):Void
	{
		if (!Math.isFinite(camera.zoom) || camera.zoom == 0)
		{
			camera.zoom = FlxCamera.defaultZoom;
			invalid(camera, 'zoom');
		}
		if (camera.scroll != null)
			fixPoint(camera, camera.scroll, 'scroll', 0);
		if (!Math.isFinite(camera.angle))
		{
			camera.angle = 0;
			invalid(camera, 'angle');
		}
		if (Math.isNaN(camera.alpha))
		{
			camera.alpha = 1;
			invalid(camera, 'alpha');
		}
		if (camera.targetOffset != null)
			fixPoint(camera, camera.targetOffset, 'targetOffset', 0);
	}

	/**
	 * Returns `value` when it is finite, otherwise reports it and returns `fallback`.
	 */
	public static function finiteOr(target:Dynamic, field:String, value:Float, fallback:Float):Float
	{
		if (Math.isFinite(value))
			return value;
		invalid(target, field);
		return fallback;
	}

	/**
	 * A readable report of everything that was caught, for logs and crash reports.
	 */
	public static function report():String
	{
		final lines:Array<String> = [
			'Object errors: $objectErrors ($disabledObjects disabled)',
			'Missing assets: $missingAssetCount',
			'Broken assets: $assetErrors',
			'State errors: $stateErrors',
			'Invalid values: $invalidValues'
		];
		if (history.length > 0)
		{
			lines.push('Recent:');
			for (entry in history)
				lines.push('  [${Std.int(entry.time * 10) / 10}s] ${entry.kind}: ${entry.message}');
		}
		return lines.join('\n');
	}

	/**
	 * Clears counters and history.
	 */
	public static function reset():Void
	{
		objectErrors = 0;
		disabledObjects = 0;
		missingAssetCount = 0;
		assetErrors = 0;
		stateErrors = 0;
		invalidValues = 0;
		history = [];
		errorCounts = new ObjectMap();
		reportedMissing.clear();
	}

	static function invalid(target:Dynamic, field:String):Void
	{
		invalidValues++;
		record('value', '${describe(target)}.$field was not a finite number');
		dispatch(() -> onInvalidValue.dispatch(target, field));
	}

	static inline function isFinite(sum:Float):Bool
	{
		return sum - sum == 0;
	}

	static inline function sumOf(point:Null<FlxPoint>):Float
	{
		return point == null ? 0 : point.x + point.y;
	}

	static function fixPoint(target:Dynamic, point:FlxPoint, field:String, fallback:Float):Void
	{
		if (!Math.isFinite(point.x))
		{
			point.x = fallback;
			invalid(target, '$field.x');
		}
		if (!Math.isFinite(point.y))
		{
			point.y = fallback;
			invalid(target, '$field.y');
		}
	}

	static function record(kind:String, message:String):Void
	{
		history.push({time: haxe.Timer.stamp(), kind: kind, message: message});
		while (history.length > historySize)
			history.shift();
	}

	static function dispatch(callback:Void->Void):Void
	{
		if (dispatching)
			return;
		dispatching = true;
		try
		{
			callback();
		}
		catch (e:haxe.Exception) {}
		dispatching = false;
	}

	static function describe(target:Dynamic):String
	{
		if (target == null)
			return 'null';
		final cls:Null<Class<Dynamic>> = Type.getClass(target);
		var name:String = cls == null ? 'Object' : Type.getClassName(cls);
		final dot:Int = name.lastIndexOf('.');
		if (dot >= 0)
			name = name.substr(dot + 1);
		if ((target is FlxSprite))
		{
			final sprite:FlxSprite = cast target;
			if (sprite.graphic != null && sprite.graphic.assetsKey != null)
				name += '(${sprite.graphic.assetsKey})';
		}
		return name;
	}

	static function onStateSwitch():Void
	{
		errorCounts = new ObjectMap();
		reportedMissing.clear();
	}

	static function set_enabled(value:Bool):Bool
	{
		if (value && !listening)
		{
			listening = true;
			FlxG.signals.preStateSwitch.add(onStateSwitch);
		}
		return enabled = value;
	}

	static inline function get_isolating():Bool
	{
		return enabled && isolateObjects;
	}

	static inline function get_sanitizing():Bool
	{
		return enabled && sanitizeValues;
	}
}

enum abstract FlxSafetyPhase(String) to String
{
	var UPDATE = "update";
	var DRAW = "draw";
	var CREATE = "create";
	var DESTROY = "destroy";
}

enum abstract FlxSafetyMissingGraphic(String) to String
{
	var INVISIBLE = "invisible";
	var CHECKER = "checker";
}

typedef FlxSafetyEntry =
{
	time:Float,
	kind:String,
	message:String
}
