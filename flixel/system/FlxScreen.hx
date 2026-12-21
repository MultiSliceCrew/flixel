package flixel.system;

import flixel.FlxG;
import flixel.util.FlxSignal.FlxTypedSignal;

enum abstract FlxDeviceType(String) to String
{
	var PHONE = "phone";
	var TABLET = "tablet";
	var DESKTOP = "desktop";
}

/**
 * Information about the screen the game runs on, reached through `FlxG.screen`.
 * @since 6.2.1-fork
 */
class FlxScreen
{
	/**
	 * Dots per inch assumed when the display does not report one.
	 */
	public static inline var DEFAULT_DPI:Float = 160;
	
	/**
	 * Smallest screen side, in density independent pixels, from which a mobile device counts as a tablet.
	 * This is the same rule Android uses for its `sw600dp` layouts.
	 */
	public var tabletMinWidthDp:Float = 600;
	
	/**
	 * Set to force a device type, for testing tablet layouts on a phone or desktop. `null` detects it.
	 */
	public var forcedType(default, set):Null<FlxDeviceType> = null;
	
	/**
	 * The kind of device, detected from the platform and the physical screen size.
	 */
	public var deviceType(default, null):FlxDeviceType = DESKTOP;
	
	/**
	 * Dispatched when `deviceType` or the orientation changes, for example after unfolding a foldable phone.
	 */
	public var changed(default, null):FlxTypedSignal<FlxScreen->Void> = new FlxTypedSignal<FlxScreen->Void>();
	
	public var isTablet(get, never):Bool;
	public var isPhone(get, never):Bool;
	public var isDesktop(get, never):Bool;
	
	/**
	 * Screen width and height in device pixels.
	 */
	public var pixelWidth(get, never):Int;
	public var pixelHeight(get, never):Int;
	
	/**
	 * Dots per inch reported by the display, or `DEFAULT_DPI`.
	 */
	public var dpi(get, never):Float;
	
	public var widthInches(get, never):Float;
	public var heightInches(get, never):Float;
	public var diagonalInches(get, never):Float;
	
	/**
	 * The smaller screen side in density independent pixels (160 per inch).
	 */
	public var smallestWidthDp(get, never):Float;
	
	/**
	 * Width divided by height of the screen.
	 */
	public var aspectRatio(get, never):Float;
	
	public var isPortrait(get, never):Bool;
	public var isLandscape(get, never):Bool;
	
	var lastPortrait:Bool = false;
	var initialized:Bool = false;
	
	@:allow(flixel.FlxG)
	function new() {}
	
	@:allow(flixel.FlxG)
	function init():Void
	{
		if (initialized)
			return;
		initialized = true;
		refresh(false);
		FlxG.signals.gameResized.add(function(_, _) refresh(true));
	}
	
	/**
	 * Detects the device type and orientation again, dispatching `changed` when they differ.
	 */
	public function refresh(notify:Bool = true):Void
	{
		final type:FlxDeviceType = forcedType != null ? forcedType : detectType();
		final portrait:Bool = isPortrait;
		final different:Bool = type != deviceType || portrait != lastPortrait;
		deviceType = type;
		lastPortrait = portrait;
		if (different && notify)
			changed.dispatch(this);
	}
	
	/**
	 * How many game pixels cover the given physical length on screen.
	 */
	public function inchesToGame(inches:Float):Float
	{
		final scale:Float = FlxG.scaleMode != null && FlxG.scaleMode.scale.x > 0 ? FlxG.scaleMode.scale.x : 1;
		return inches * dpi / scale;
	}
	
	/**
	 * How much to scale a control that is `designSize` game pixels big so it is about `targetMm` on screen,
	 * kept between `min` and `max`. Use it to size buttons for fingers on any screen.
	 */
	public function scaleFor(designSize:Float, targetMm:Float, min:Float = 0.5, max:Float = 2):Float
	{
		if (designSize <= 0)
			return 1;
		final value:Float = mmToGame(targetMm) / designSize;
		return Math.max(min, Math.min(max, value));
	}

	public inline function mmToGame(mm:Float):Float
	{
		return inchesToGame(mm / 25.4);
	}
	
	/**
	 * How many millimeters the given number of game pixels covers on screen.
	 */
	public function gameToMm(pixels:Float):Float
	{
		final scale:Float = FlxG.scaleMode != null && FlxG.scaleMode.scale.x > 0 ? FlxG.scaleMode.scale.x : 1;
		return pixels * scale / dpi * 25.4;
	}
	
	function detectType():FlxDeviceType
	{
		#if mobile
		return smallestWidthDp >= tabletMinWidthDp ? TABLET : PHONE;
		#else
		return DESKTOP;
		#end
	}
	
	function set_forcedType(value:Null<FlxDeviceType>):Null<FlxDeviceType>
	{
		forcedType = value;
		if (initialized)
			refresh(true);
		return value;
	}
	
	inline function get_isTablet():Bool
		return deviceType == TABLET;
		
	inline function get_isPhone():Bool
		return deviceType == PHONE;
		
	inline function get_isDesktop():Bool
		return deviceType == DESKTOP;
		
	function get_pixelWidth():Int
	{
		return FlxG.stage != null ? FlxG.stage.stageWidth : FlxG.width;
	}
	
	function get_pixelHeight():Int
	{
		return FlxG.stage != null ? FlxG.stage.stageHeight : FlxG.height;
	}
	
	function get_dpi():Float
	{
		#if lime
		final window = FlxG.stage != null ? FlxG.stage.window : null;
		final display = window != null ? window.display : null;
		if (display != null && display.dpi > 0)
			return display.dpi;
		#end
		return DEFAULT_DPI;
	}
	
	inline function get_widthInches():Float
		return pixelWidth / dpi;
		
	inline function get_heightInches():Float
		return pixelHeight / dpi;
		
	function get_diagonalInches():Float
	{
		final w:Float = widthInches;
		final h:Float = heightInches;
		return Math.sqrt(w * w + h * h);
	}
	
	function get_smallestWidthDp():Float
	{
		return Math.min(pixelWidth, pixelHeight) / dpi * DEFAULT_DPI;
	}
	
	function get_aspectRatio():Float
	{
		return pixelHeight > 0 ? pixelWidth / pixelHeight : 1;
	}
	
	inline function get_isPortrait():Bool
		return pixelHeight > pixelWidth;
		
	inline function get_isLandscape():Bool
		return !isPortrait;

	/**
	 * The share of the screen resolution the game draws at, from `0.25` to `1`.
	 * Below `1` the game is drawn into a smaller texture every frame and stretched over the same area of the
	 * window, so it keeps its size and position (letterboxing, notches and tall screens included) while the GPU
	 * fills fewer pixels. Anything added to the stage outside `FlxG.game` stays at full resolution.
	 */
	public var renderScale(default, set):Float = 1;
	
	/**
	 * Smooth the stretched picture when `renderScale` is below `1`.
	 */
	public var renderSmoothing:Bool = true;
	
	var scaledView:Null<openfl.display.Bitmap> = null;
	var scaledTarget:Null<openfl.display.BitmapData> = null;
	var scaledMatrix:openfl.geom.Matrix = new openfl.geom.Matrix();
	var scaledHooked:Bool = false;
	
	function set_renderScale(value:Float):Float
	{
		var clamped = Math.isNaN(value) ? 1 : Math.max(0.25, Math.min(1, value));
		if (clamped >= 0.999)
			clamped = 1;
		renderScale = clamped;
		if (clamped < 1)
			startScaledRender();
		else
			stopScaledRender();
		return renderScale;
	}
	
	function startScaledRender():Void
	{
		if (scaledHooked || FlxG.game == null)
			return;
		scaledHooked = true;
		FlxG.signals.postDraw.add(drawScaled);
	}
	
	function stopScaledRender():Void
	{
		if (!scaledHooked)
			return;
		scaledHooked = false;
		FlxG.signals.postDraw.remove(drawScaled);
		if (FlxG.game != null)
			FlxG.game.visible = true;
		if (scaledView != null && scaledView.parent != null)
			scaledView.parent.removeChild(scaledView);
		scaledView = null;
		if (scaledTarget != null)
			scaledTarget.dispose();
		scaledTarget = null;
	}
	
	function drawScaled():Void
	{
		final game = FlxG.game;
		if (game == null || game.stage == null)
			return;
		final stage = game.stage;
		final width = Math.ceil(stage.stageWidth * renderScale);
		final height = Math.ceil(stage.stageHeight * renderScale);
		if (width <= 0 || height <= 0)
			return;
		
		if (scaledTarget == null || scaledTarget.width != width || scaledTarget.height != height)
		{
			if (scaledTarget != null)
				scaledTarget.dispose();
			scaledTarget = new openfl.display.BitmapData(width, height, false, 0xFF000000);
			if (scaledView != null)
				scaledView.bitmapData = scaledTarget;
		}
		if (scaledView == null)
			scaledView = new openfl.display.Bitmap(scaledTarget);
		final parent = game.parent;
		if (parent != null && scaledView.parent != parent)
			parent.addChildAt(scaledView, parent.getChildIndex(game) + 1);
		else if (parent != null && parent.getChildIndex(scaledView) != parent.getChildIndex(game) + 1)
			parent.setChildIndex(scaledView, Std.int(Math.min(parent.numChildren - 1, parent.getChildIndex(game) + 1)));
		scaledView.smoothing = renderSmoothing;
		scaledView.scaleX = stage.stageWidth / width;
		scaledView.scaleY = stage.stageHeight / height;
		scaledView.x = 0;
		scaledView.y = 0;
		
		scaledMatrix.copyFrom(game.transform.concatenatedMatrix);
		scaledMatrix.scale(width / stage.stageWidth, height / stage.stageHeight);
		scaledTarget.fillRect(scaledTarget.rect, 0xFF000000);
		game.visible = true;
		scaledTarget.draw(game, scaledMatrix, null, null, null, renderSmoothing);
		game.visible = false;
	}
}
