package flixel.ui;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.math.FlxMatrix;
import flixel.math.FlxRect;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.geom.ColorTransform;

/**
 * A rounded box with an optional border and soft shadow, for cards, buttons, bars and windows.
 *
 * Every panel with the same shape shares one tiny picture that is cut in nine parts, so changing the size,
 * colors or border costs nothing, corners never stretch, and hundreds of panels are drawn together.
 * `color` and `fillAlpha` paint the inside, `borderColor` and `shadowColor` the rest, and `alpha` fades it all.
 *
 * ```haxe
 * var card = new FlxPanel(20, 20, 300, 180, 12, 0xFF202030);
 * card.setBorder(2, 0xFF5CC8FF).setShadow(16, 0x80000000, 0, 6);
 * card.resize(320, 180);
 * ```
 */
class FlxPanel extends FlxSprite
{
	/**
	 * How many pixels of the shared picture make one pixel of the panel, so corners stay sharp on big screens.
	 */
	public static var detail:Int = 2;

	/**
	 * How round the corners are. Never more than half of the smallest side.
	 */
	public var radius(default, null):Float;

	public var borderSize(default, null):Float = 0;

	public var borderColor:FlxColor = FlxColor.WHITE;

	/**
	 * How far the shadow goes past the panel.
	 */
	public var shadowSize(default, null):Float = 0;

	public var shadowColor:FlxColor = 0x80000000;

	public var shadowOffsetX:Float = 0;

	public var shadowOffsetY:Float = 0;

	/**
	 * How solid the inside is. With 0 only the border and the shadow are drawn.
	 */
	public var fillAlpha:Float = 1;

	/**
	 * The part of the inside that is drawn, from the left, from 0 to 1. For progress bars.
	 */
	public var fillAmount:Float = 1;

	var shape:Null<PanelShape>;

	static final sliceMatrix:FlxMatrix = new FlxMatrix();
	static final sliceTransform:ColorTransform = new ColorTransform();

	public function new(x:Float = 0, y:Float = 0, width:Float = 100, height:Float = 100, radius:Float = 8, color:FlxColor = FlxColor.WHITE)
	{
		super(x, y);
		this.radius = Math.max(0, radius);
		moves = false;
		paint(color);
		resize(width, height);
	}

	/**
	 * Set the color of the inside and how solid it is from one color.
	 */
	public function paint(color:FlxColor):FlxPanel
	{
		this.color = color.rgb;
		fillAlpha = color.alphaFloat;
		return this;
	}

	public function resize(width:Float, height:Float):FlxPanel
	{
		this.width = Math.max(0, width);
		this.height = Math.max(0, height);
		frameWidth = Math.ceil(this.width);
		frameHeight = Math.ceil(this.height);
		origin.set(this.width / 2, this.height / 2);
		return this;
	}

	public function setRadius(value:Float):FlxPanel
	{
		value = Math.max(0, value);
		if (value != radius)
		{
			radius = value;
			dropShape();
		}
		return this;
	}

	public function setBorder(size:Float, ?color:FlxColor):FlxPanel
	{
		size = Math.max(0, size);
		if (size != borderSize)
		{
			borderSize = size;
			dropShape();
		}
		if (color != null)
			borderColor = color;
		return this;
	}

	public function setShadow(size:Float, ?color:FlxColor, offsetX:Float = 0, offsetY:Float = 0):FlxPanel
	{
		size = Math.max(0, size);
		if (size != shadowSize)
		{
			shadowSize = size;
			dropShape();
		}
		if (color != null)
			shadowColor = color;
		shadowOffsetX = offsetX;
		shadowOffsetY = offsetY;
		return this;
	}

	function dropShape():Void
	{
		if (shape != null)
			shape.release();
		shape = null;
	}

	override public function draw():Void
	{
		if (alpha == 0 || width <= 0 || height <= 0 || FlxG.renderBlit)
			return;
		if (shape == null || !shape.alive())
		{
			dropShape();
			shape = PanelShape.get(radius, borderSize, shadowSize, detail);
		}
		updateTrig();
		for (camera in getCamerasLegacy())
		{
			if (!camera.visible || !camera.exists || !isOnScreen(camera))
				continue;
			final position = getScreenPosition(camera);
			final left:Float = position.x - offset.x + origin.x;
			final top:Float = position.y - offset.y + origin.y;
			position.put();
			if (shadowSize > 0 && shadowColor.alpha > 0)
			{
				tint(shadowColor);
				drawLayer(camera, shape.shadow, left + shadowOffsetX, top + shadowOffsetY, -shadowSize, width + shadowSize * 2, height + shadowSize * 2, 1);
			}
			if (fillAlpha > 0 && fillAmount > 0)
			{
				sliceTransform.redMultiplier = colorTransform.redMultiplier;
				sliceTransform.greenMultiplier = colorTransform.greenMultiplier;
				sliceTransform.blueMultiplier = colorTransform.blueMultiplier;
				sliceTransform.alphaMultiplier = alpha * fillAlpha;
				drawLayer(camera, shape.fill, left, top, 0, width, height, fillAmount);
			}
			if (borderSize > 0 && borderColor.alpha > 0)
			{
				tint(borderColor);
				drawLayer(camera, shape.border, left, top, 0, width, height, 1);
			}
			#if FLX_DEBUG
			FlxBasic.visibleCount++;
			#end
		}
		#if FLX_DEBUG
		if (FlxG.debugger.drawDebug)
			drawDebug();
		#end
	}

	inline function tint(color:FlxColor):Void
	{
		sliceTransform.redMultiplier = color.redFloat;
		sliceTransform.greenMultiplier = color.greenFloat;
		sliceTransform.blueMultiplier = color.blueFloat;
		sliceTransform.alphaMultiplier = color.alphaFloat * alpha;
	}

	function drawLayer(camera:FlxCamera, layer:PanelLayer, left:Float, top:Float, start:Float, fullWidth:Float, fullHeight:Float, amount:Float):Void
	{
		final corner:Float = layer.corner;
		final shrink:Float = corner <= 0 ? 1 : Math.min(1, Math.min(fullWidth, fullHeight) / (corner * 2));
		final edge:Float = corner * shrink;
		final limit:Float = fullWidth * Math.min(1, amount);
		for (row in 0...3)
		{
			final y:Float = row == 0 ? 0 : (row == 1 ? edge : fullHeight - edge);
			final sliceHeight:Float = row == 1 ? fullHeight - edge * 2 : edge;
			if (sliceHeight <= 0.001)
				continue;
			for (column in 0...3)
			{
				final x:Float = column == 0 ? 0 : (column == 1 ? edge : fullWidth - edge);
				final sliceWidth:Float = column == 1 ? fullWidth - edge * 2 : edge;
				if (sliceWidth <= 0.001 || x >= limit)
					continue;
				if (layer.hollow && row == 1 && column == 1)
					continue;
				var frame:FlxFrame = layer.frames[row * 3 + column];
				var shownWidth:Float = sliceWidth;
				if (x + sliceWidth > limit)
				{
					shownWidth = limit - x;
					if (column != 1)
						frame = layer.cut(row * 3 + column, shownWidth / sliceWidth);
				}
				sliceMatrix.identity();
				sliceMatrix.scale(shownWidth / frame.frame.width, sliceHeight / frame.frame.height);
				sliceMatrix.translate(start + x - origin.x, start + y - origin.y);
				sliceMatrix.scale(scale.x, scale.y);
				if (angle != 0)
					sliceMatrix.rotateWithTrig(_cosAngle, _sinAngle);
				sliceMatrix.translate(left, top);
				camera.drawPixels(frame, null, sliceMatrix, sliceTransform, blend, true, shader);
			}
		}
	}

	override public function isOnScreen(?camera:FlxCamera):Bool
	{
		if (camera == null)
			camera = getDefaultCamera();
		final bounds:FlxRect = getScreenBounds(_rect, camera);
		if (shadowSize > 0)
		{
			bounds.x -= shadowSize + Math.abs(shadowOffsetX);
			bounds.y -= shadowSize + Math.abs(shadowOffsetY);
			bounds.width += (shadowSize + Math.abs(shadowOffsetX)) * 2;
			bounds.height += (shadowSize + Math.abs(shadowOffsetY)) * 2;
		}
		return camera.containsRect(bounds);
	}

	override public function updateHitbox():Void
	{
		width = Math.abs(scale.x) * frameWidth;
		height = Math.abs(scale.y) * frameHeight;
	}

	override public function destroy():Void
	{
		dropShape();
		super.destroy();
	}
}

private class PanelLayer
{
	public final frames:Array<FlxFrame>;
	public final corner:Float;
	public final hollow:Bool;

	var cuts:Null<FlxFrame>;

	public function new(graphic:FlxGraphic, x:Int, cornerPixels:Int, corner:Float, hollow:Bool, middle:Int)
	{
		this.corner = corner;
		this.hollow = hollow;
		frames = [];
		final starts:Array<Int> = [0, cornerPixels, cornerPixels + middle];
		final sizes:Array<Int> = [cornerPixels, middle, cornerPixels];
		for (row in 0...3)
			for (column in 0...3)
				frames.push(slice(graphic, x + starts[column], starts[row], sizes[column], sizes[row]));
	}

	static function slice(graphic:FlxGraphic, x:Float, y:Float, width:Float, height:Float):FlxFrame
	{
		final frame:FlxFrame = @:privateAccess new FlxFrame(graphic);
		frame.sourceSize.set(width, height);
		frame.offset.set(0, 0);
		frame.frame = FlxRect.get(x, y, width, height);
		return frame;
	}

	public function cut(index:Int, amount:Float):FlxFrame
	{
		final whole:FlxFrame = frames[index];
		final width:Float = Math.max(0.01, whole.frame.width * amount);
		if (cuts == null)
			cuts = slice(whole.parent, whole.frame.x, whole.frame.y, width, whole.frame.height);
		else
			cuts.frame = cuts.frame.set(whole.frame.x, whole.frame.y, width, whole.frame.height);
		return cuts;
	}
}

private class PanelShape
{
	static final shapes:Map<String, PanelShape> = [];

	public final fill:PanelLayer;
	public final border:PanelLayer;
	public final shadow:PanelLayer;

	final graphic:FlxGraphic;
	final key:String;

	public static function get(radius:Float, border:Float, shadow:Float, detail:Int):PanelShape
	{
		final key:String = 'flxpanel:$radius:$border:$shadow:$detail';
		var shape:Null<PanelShape> = shapes.get(key);
		if (shape == null || !shape.alive())
		{
			shape = new PanelShape(key, radius, border, shadow, detail);
			shapes.set(key, shape);
		}
		shape.graphic.incrementUseCount();
		return shape;
	}

	public function alive():Bool
	{
		return graphic.bitmap != null && !graphic.isDestroyed;
	}

	public function release():Void
	{
		if (alive())
			graphic.decrementUseCount();
		if (!alive() && shapes.get(key) == this)
			shapes.remove(key);
	}

	function new(key:String, radius:Float, border:Float, shadow:Float, detail:Int)
	{
		this.key = key;
		final corner:Int = Math.ceil(Math.max(radius, border)) + 1;
		final middle:Int = detail * 2;
		final cornerPixels:Int = corner * detail;
		final size:Int = cornerPixels * 2 + middle;
		final shadowCorner:Int = Math.ceil(corner + shadow * 2);
		final shadowPixels:Int = shadowCorner * detail;
		final shadowTotal:Int = shadow > 0 ? shadowPixels * 2 + middle : 0;
		final gap:Int = 2;
		final bitmap:BitmapData = new BitmapData(size * 2 + gap * 2 + shadowTotal, Std.int(Math.max(size, shadowTotal)), true, 0);
		bitmap.lock();
		final half:Float = size / 2;
		for (y in 0...size)
		{
			for (x in 0...size)
			{
				final distance:Float = distanceTo(x + 0.5 - half, y + 0.5 - half, half, radius * detail);
				final inside:Float = clamp(0.5 - distance);
				put(bitmap, x, y, inside);
				if (border > 0)
					put(bitmap, size + gap + x, y, inside * (1 - clamp(0.5 - distance - border * detail)));
			}
		}
		if (shadow > 0)
		{
			final center:Float = shadowTotal / 2;
			final reach:Float = shadow * detail;
			final box:Float = center - reach;
			for (y in 0...shadowTotal)
			{
				for (x in 0...shadowTotal)
				{
					final distance:Float = distanceTo(x + 0.5 - center, y + 0.5 - center, box, Math.max(radius * detail, reach * 0.5));
					final strength:Float = clamp(0.5 - distance / (reach * 2));
					put(bitmap, size * 2 + gap * 2 + x, y, strength * strength * (3 - 2 * strength));
				}
			}
		}
		bitmap.unlock();
		graphic = FlxGraphic.fromBitmapData(bitmap, false, key);
		graphic.persist = false;
		fill = new PanelLayer(graphic, 0, cornerPixels, corner, false, middle);
		this.border = new PanelLayer(graphic, size + gap, cornerPixels, corner, true, middle);
		this.shadow = shadow > 0 ? new PanelLayer(graphic, size * 2 + gap * 2, shadowPixels, shadowCorner, false, middle) : fill;
	}

	static inline function clamp(value:Float):Float
	{
		return value < 0 ? 0 : (value > 1 ? 1 : value);
	}

	static function distanceTo(x:Float, y:Float, half:Float, radius:Float):Float
	{
		final qx:Float = Math.abs(x) - half + radius;
		final qy:Float = Math.abs(y) - half + radius;
		final outX:Float = Math.max(qx, 0);
		final outY:Float = Math.max(qy, 0);
		return Math.sqrt(outX * outX + outY * outY) + Math.min(Math.max(qx, qy), 0) - radius;
	}

	static inline function put(bitmap:BitmapData, x:Int, y:Int, strength:Float):Void
	{
		if (strength > 0)
			bitmap.setPixel32(x, y, (Math.round(strength * 255) << 24) | 0xFFFFFF);
	}
}
