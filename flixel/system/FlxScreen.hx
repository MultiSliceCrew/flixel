package flixel.system;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.math.FlxRect;
import flixel.util.FlxSignal.FlxTypedSignal;

enum abstract FlxScreenAlign(Int)
{
	var TOP_LEFT;
	var TOP;
	var TOP_RIGHT;
	var LEFT;
	var CENTER;
	var RIGHT;
	var BOTTOM_LEFT;
	var BOTTOM;
	var BOTTOM_RIGHT;
}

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
	 * The smaller picture is drawn on the GPU; without hardware rendering the game is drawn at full resolution.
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
		
		final context = stage.context3D;
		if (context == null)
		{
			game.visible = true;
			if (scaledView != null && scaledView.parent != null)
				scaledView.parent.removeChild(scaledView);
			return;
		}
		
		if (scaledTarget == null || scaledTarget.width != width || scaledTarget.height != height)
		{
			if (scaledTarget != null)
				scaledTarget.dispose();
			final created = new openfl.display.BitmapData(width, height, true, 0xFF000000);
			created.getTexture(context);
			created.disposeImage();
			scaledTarget = created;
			if (scaledView != null)
				scaledView.bitmapData = created;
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
		context.setRenderToTexture(scaledTarget.getTexture(context), true);
		context.clear(0, 0, 0, 1, 1, 0);
		context.setRenderToBackBuffer();
		game.visible = true;
		scaledTarget.draw(game, scaledMatrix, null, null, null, renderSmoothing);
		game.visible = false;
	}

	/**
	 * Part of the game area that is shown on screen, in game pixels. With a stage wider or taller than the game
	 * this is the whole game; when the scale mode crops the game it is the uncropped part.
	 */
	public var visibleArea(get, never):FlxRect;
	
	/**
	 * Part of `visibleArea` not covered by a notch, rounded corner cutout or system bar, in game pixels.
	 * Place buttons and other things that must be tapped inside it.
	 */
	public var safeArea(get, never):FlxRect;
	
	/**
	 * Extra space kept free from every screen edge by `anchor` and `keepInside`, in game pixels, on top of
	 * the margin passed to them. Phones with rounded corners need a little.
	 */
	public var edgePadding:Float = 0;
	
	var visibleRect:FlxRect = FlxRect.get();
	var safeRect:FlxRect = FlxRect.get();
	
	function get_visibleArea():FlxRect
	{
		final game = FlxG.game;
		final stage = game != null ? game.stage : null;
		final bounds:FlxRect = FlxG.cameras != null ? FlxG.cameras.visibleArea() : FlxRect.get(0, 0, FlxG.width, FlxG.height);
		if (stage == null || game.scaleX <= 0 || game.scaleY <= 0)
		{
			visibleRect.copyFrom(bounds);
			bounds.put();
			return visibleRect;
		}
		final left:Float = Math.max(bounds.left, -game.x / game.scaleX);
		final top:Float = Math.max(bounds.top, -game.y / game.scaleY);
		final right:Float = Math.min(bounds.right, (stage.stageWidth - game.x) / game.scaleX);
		final bottom:Float = Math.min(bounds.bottom, (stage.stageHeight - game.y) / game.scaleY);
		bounds.put();
		return visibleRect.set(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
	}
	
	function get_safeArea():FlxRect
	{
		final visible:FlxRect = get_visibleArea();
		safeRect.copyFrom(visible);
		#if lime
		final game = FlxG.game;
		final stage = game != null ? game.stage : null;
		final window = stage != null ? stage.window : null;
		if (window == null || window.width <= 0 || game.scaleX <= 0)
			return safeRect;
		final insets = window.safeAreaInsets;
		final pixelsX:Float = stage.stageWidth / window.width;
		final pixelsY:Float = stage.stageHeight / window.height;
		final left:Float = Math.max(visible.left, (insets.left * pixelsX - game.x) / game.scaleX);
		final top:Float = Math.max(visible.top, (insets.top * pixelsY - game.y) / game.scaleY);
		final right:Float = Math.min(visible.right, (stage.stageWidth - insets.right * pixelsX - game.x) / game.scaleX);
		final bottom:Float = Math.min(visible.bottom, (stage.stageHeight - insets.bottom * pixelsY - game.y) / game.scaleY);
		safeRect.set(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
		#end
		final stageSafe:FlxRect = FlxG.safeArea;
		final l:Float = Math.max(safeRect.left, stageSafe.left);
		final t:Float = Math.max(safeRect.top, stageSafe.top);
		final r:Float = Math.min(safeRect.right, stageSafe.right);
		final b:Float = Math.min(safeRect.bottom, stageSafe.bottom);
		stageSafe.put();
		if (r > l && b > t)
			safeRect.set(l, t, r - l, b - t);
		return safeRect;
	}
	
	/**
	 * The safe area as seen through `camera`, in world coordinates, so an object drawn by that camera can be
	 * placed in it. Takes the camera position, zoom and scroll into account.
	 */
	public function safeAreaFor(?camera:FlxCamera, ?result:FlxRect):FlxRect
	{
		if (camera == null)
			camera = FlxG.camera;
		if (result == null)
			result = FlxRect.get();
		final area:FlxRect = get_safeArea();
		final pad:Float = Math.max(0, edgePadding);
		final left:Float = Math.max(area.left + pad, camera.x);
		final top:Float = Math.max(area.top + pad, camera.y);
		final right:Float = Math.min(area.right - pad, camera.x + camera.width * camera.zoom);
		final bottom:Float = Math.min(area.bottom - pad, camera.y + camera.height * camera.zoom);
		final zoom:Float = camera.zoom > 0 ? camera.zoom : 1;
		final worldLeft:Float = camera.scroll.x + camera.viewMarginX + (left - camera.x) / zoom;
		final worldTop:Float = camera.scroll.y + camera.viewMarginY + (top - camera.y) / zoom;
		return result.set(worldLeft, worldTop, Math.max(0, (right - left) / zoom), Math.max(0, (bottom - top) / zoom));
	}
	
	/**
	 * Moves `object` to a corner, edge or the center of the safe area of `camera`, `marginX` and `marginY`
	 * game pixels in from the edges. Objects with a scroll factor other than `1` are placed for the current
	 * camera scroll.
	 */
	public function anchor(object:FlxObject, align:FlxScreenAlign, marginX:Float = 0, marginY:Float = 0, ?camera:FlxCamera):FlxObject
	{
		if (camera == null)
			camera = object.camera != null ? object.camera : FlxG.camera;
		final area:FlxRect = safeAreaFor(camera);
		final parallaxX:Float = camera.scroll.x * (1 - object.scrollFactor.x);
		final parallaxY:Float = camera.scroll.y * (1 - object.scrollFactor.y);
		final horizontal:Int = switch (align)
		{
			case TOP_LEFT, LEFT, BOTTOM_LEFT: -1;
			case TOP_RIGHT, RIGHT, BOTTOM_RIGHT: 1;
			default: 0;
		}
		final vertical:Int = switch (align)
		{
			case TOP_LEFT, TOP, TOP_RIGHT: -1;
			case BOTTOM_LEFT, BOTTOM, BOTTOM_RIGHT: 1;
			default: 0;
		}
		object.x = (horizontal < 0 ? area.left + marginX : horizontal > 0 ? area.right - marginX - object.width : area.x + (area.width - object.width) / 2) - parallaxX;
		object.y = (vertical < 0 ? area.top + marginY : vertical > 0 ? area.bottom - marginY - object.height : area.y + (area.height - object.height) / 2) - parallaxY;
		area.put();
		return object;
	}
	
	/**
	 * Pushes `object` back inside the safe area of `camera` when part of it is outside, keeping `margin`
	 * game pixels from the edges. Returns `true` when it moved.
	 */
	public function keepInside(object:FlxObject, margin:Float = 0, ?camera:FlxCamera):Bool
	{
		if (camera == null)
			camera = object.camera != null ? object.camera : FlxG.camera;
		final area:FlxRect = safeAreaFor(camera);
		final parallaxX:Float = camera.scroll.x * (1 - object.scrollFactor.x);
		final parallaxY:Float = camera.scroll.y * (1 - object.scrollFactor.y);
		final screenX:Float = object.x + parallaxX;
		final screenY:Float = object.y + parallaxY;
		final x:Float = Math.max(area.left + margin, Math.min(screenX, area.right - margin - object.width));
		final y:Float = Math.max(area.top + margin, Math.min(screenY, area.bottom - margin - object.height));
		area.put();
		if (x == screenX && y == screenY)
			return false;
		object.x = x - parallaxX;
		object.y = y - parallaxY;
		return true;
	}
	
	/**
	 * Calls `anchor` now and again every time the screen changes size or orientation, until `object` is
	 * destroyed. Returns a function that stops following.
	 */
	public function pin(object:FlxObject, align:FlxScreenAlign, marginX:Float = 0, marginY:Float = 0, ?camera:FlxCamera):Void->Void
	{
		anchor(object, align, marginX, marginY, camera);
		var stop:Void->Void = null;
		final follow = function(_:Int, _:Int):Void
		{
			if (object.scrollFactor == null)
			{
				stop();
				return;
			}
			anchor(object, align, marginX, marginY, camera);
		};
		stop = function():Void
		{
			FlxG.signals.gameResized.remove(follow);
		};
		FlxG.signals.gameResized.add(follow);
		return stop;
	}
}
