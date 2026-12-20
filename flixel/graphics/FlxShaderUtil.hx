package flixel.graphics;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.tweens.FlxEase.EaseFunction;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.display.Shader;
import openfl.display.ShaderInput;
import openfl.display.ShaderParameter;
import openfl.display3D.Context3DTextureFilter;
import openfl.display3D.Context3DWrapMode;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;

class FlxShaderUtil
{
	static var _clocks:Array<ShaderClock> = [];
	static var _hooked:Bool = false;

	public static function has(shader:Shader, name:String):Bool
	{
		return shader != null && shader.data != null && Reflect.field(shader.data, name) != null;
	}

	public static function setFloat(shader:Shader, name:String, value:Float):Bool
	{
		final param:ShaderParameter<Float> = cast getParam(shader, name);
		if (param == null)
			return false;
		if (param.value == null)
			param.value = [value];
		else
			param.value[0] = value;
		return true;
	}

	public static function getFloat(shader:Shader, name:String, fallback:Float = 0):Float
	{
		final param:ShaderParameter<Float> = cast getParam(shader, name);
		return param?.value != null && param.value.length > 0 ? param.value[0] : fallback;
	}

	public static function setFloats(shader:Shader, name:String, values:Array<Float>):Bool
	{
		final param:ShaderParameter<Float> = cast getParam(shader, name);
		if (param == null)
			return false;
		param.value = values.copy();
		return true;
	}

	public static function getFloats(shader:Shader, name:String):Array<Float>
	{
		final param:ShaderParameter<Float> = cast getParam(shader, name);
		return param?.value != null ? param.value.copy() : null;
	}

	public static function setInt(shader:Shader, name:String, value:Int):Bool
	{
		final param:ShaderParameter<Int> = cast getParam(shader, name);
		if (param == null)
			return false;
		param.value = [value];
		return true;
	}

	public static function setBool(shader:Shader, name:String, value:Bool):Bool
	{
		final param:ShaderParameter<Bool> = cast getParam(shader, name);
		if (param == null)
			return false;
		param.value = [value];
		return true;
	}

	public static function setColor(shader:Shader, name:String, color:FlxColor, withAlpha:Bool = false):Bool
	{
		final values = [color.redFloat, color.greenFloat, color.blueFloat];
		if (withAlpha)
			values.push(color.alphaFloat);
		return setFloats(shader, name, values);
	}

	public static function setBitmap(shader:Shader, name:String, bitmap:BitmapData, smoothing:Bool = true, repeat:Bool = false):Bool
	{
		if (shader == null || shader.data == null)
			return false;
		final input:ShaderInput<BitmapData> = Reflect.field(shader.data, name);
		if (input == null)
			return false;
		input.input = bitmap;
		input.filter = smoothing ? Context3DTextureFilter.LINEAR : Context3DTextureFilter.NEAREST;
		input.wrap = repeat ? Context3DWrapMode.REPEAT : Context3DWrapMode.CLAMP;
		return true;
	}

	public static function tween(shader:Shader, name:String, to:Float, duration:Float, ?ease:EaseFunction, ?onComplete:Void->Void):FlxTween
	{
		final from = getFloat(shader, name);
		return FlxTween.num(from, to, duration, {ease: ease, onComplete: onComplete != null ? _ -> onComplete() : null}, v -> setFloat(shader, name, v));
	}

	public static function tweenFloats(shader:Shader, name:String, to:Array<Float>, duration:Float, ?ease:EaseFunction):FlxTween
	{
		final from = getFloats(shader, name) ?? [for (_ in to) 0.0];
		final current = to.copy();
		return FlxTween.num(0, 1, duration, {ease: ease}, t ->
		{
			for (i in 0...to.length)
				current[i] = (from[i] ?? 0) + (to[i] - (from[i] ?? 0)) * t;
			setFloats(shader, name, current);
		});
	}

	public static function pulse(shader:Shader, name:String, peak:Float, rest:Float, duration:Float, ?ease:EaseFunction):FlxTween
	{
		setFloat(shader, name, peak);
		return FlxTween.num(peak, rest, duration, {ease: ease}, v -> setFloat(shader, name, v));
	}

	public static function bindTime(shader:Shader, name:String = "iTime", speed:Float = 1, ignoreTimeScale:Bool = false):Void
	{
		if (!has(shader, name))
			return;
		unbindTime(shader, name);
		_clocks.push({shader: shader, name: name, time: 0, speed: speed, ignoreTimeScale: ignoreTimeScale, paused: false});
		hook();
	}

	public static function unbindTime(shader:Shader, ?name:String):Void
	{
		var i = _clocks.length;
		while (i-- > 0)
		{
			final clock = _clocks[i];
			if (clock.shader == shader && (name == null || clock.name == name))
				_clocks.splice(i, 1);
		}
	}

	public static function pauseTime(shader:Shader, paused:Bool = true):Void
	{
		for (clock in _clocks)
			if (clock.shader == shader)
				clock.paused = paused;
	}

	public static function setTime(shader:Shader, time:Float, ?name:String):Void
	{
		for (clock in _clocks)
		{
			if (clock.shader == shader && (name == null || clock.name == name))
			{
				clock.time = time;
				setFloat(shader, clock.name, time);
			}
		}
	}

	public static function clearTimes():Void
	{
		_clocks.resize(0);
	}

	static function hook():Void
	{
		if (_hooked)
			return;
		_hooked = true;
		FlxG.signals.preUpdate.add(updateClocks);
		FlxG.signals.preStateSwitch.add(clearTimes);
	}

	static function updateClocks():Void
	{
		if (_clocks.length == 0)
			return;
		final raw = FlxG.elapsed / (FlxG.timeScale == 0 ? 1 : FlxG.timeScale);
		for (clock in _clocks)
		{
			if (clock.paused)
				continue;
			clock.time += (clock.ignoreTimeScale ? raw : FlxG.elapsed) * clock.speed;
			setFloat(clock.shader, clock.name, clock.time);
		}
	}

	/**
	 * Adds a shader on top of everything a camera draws. Shaders added later run after earlier ones.
	 * @return The filter that holds the shader.
	 */
	public static function addCameraShader(camera:FlxCamera, shader:Shader):ShaderFilter
	{
		camera ??= FlxG.camera;
		final existing = findCameraFilter(camera, shader);
		if (existing != null)
			return existing;
		final filter = new ShaderFilter(shader);
		final list:Array<BitmapFilter> = camera.filters != null ? camera.filters.copy() : [];
		list.push(filter);
		camera.filters = list;
		return filter;
	}

	/**
	 * Removes a shader added with `addCameraShader`.
	 * @return Whether the shader was found.
	 */
	public static function removeCameraShader(camera:FlxCamera, shader:Shader):Bool
	{
		camera ??= FlxG.camera;
		final filter = findCameraFilter(camera, shader);
		if (filter == null)
			return false;
		final list = camera.filters.copy();
		list.remove(filter);
		camera.filters = list.length > 0 ? list : null;
		return true;
	}

	/**
	 * Removes every shader filter from a camera, leaving other filters alone.
	 */
	public static function clearCameraShaders(camera:FlxCamera):Void
	{
		camera ??= FlxG.camera;
		if (camera.filters == null)
			return;
		final list = [for (filter in camera.filters) if (!(filter is ShaderFilter)) filter];
		camera.filters = list.length > 0 ? list : null;
	}

	/**
	 * Whether a camera is drawing with this shader.
	 */
	public static function hasCameraShader(camera:FlxCamera, shader:Shader):Bool
	{
		return findCameraFilter(camera ?? FlxG.camera, shader) != null;
	}

	static function findCameraFilter(camera:FlxCamera, shader:Shader):Null<ShaderFilter>
	{
		if (camera == null || camera.filters == null)
			return null;
		for (filter in camera.filters)
			if (filter is ShaderFilter && (cast filter : ShaderFilter).shader == shader)
				return cast filter;
		return null;
	}

	static inline function getParam(shader:Shader, name:String):Dynamic
	{
		return shader != null && shader.data != null ? Reflect.field(shader.data, name) : null;
	}
}

private typedef ShaderClock =
{
	shader:Shader,
	name:String,
	time:Float,
	speed:Float,
	ignoreTimeScale:Bool,
	paused:Bool
}
