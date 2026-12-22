package flixel;

import flixel.FlxCamera;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.tile.FlxDrawBaseItem;
import flixel.math.FlxMatrix;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxColor;
import openfl.geom.ColorTransform;

using StringTools;
using flixel.util.FlxColorTransformUtil;

class FlxSpriteBatch extends FlxSprite
{
	public final items:Array<FlxBatchItem> = [];
	public var sortByY:Bool = false;
	public var moving:Bool = true;
	public var drawnItems(default, null):Int = 0;
	
	final clips:Map<String, FlxBatchClip> = new Map();
	final itemMatrix:FlxMatrix = new FlxMatrix();
	final itemColor:ColorTransform = new ColorTransform();
	
	public function new(x = 0.0, y = 0.0, ?simpleGraphic:FlxGraphicAsset)
	{
		super(x, y, simpleGraphic);
	}
	
	public function add(x:Float, y:Float, ?frame:String, scale = 1.0):FlxBatchItem
	{
		final item = new FlxBatchItem(x, y, findFrame(frame), scale);
		items.push(item);
		return item;
	}
	
	public function remove(item:FlxBatchItem):Bool
	{
		return items.remove(item);
	}
	
	public function clear():Void
	{
		items.resize(0);
	}
	
	public function findFrame(?name:String):Null<FlxFrame>
	{
		if (frames == null || frames.numFrames == 0)
			return null;
		if (name == null)
			return frames.frames[0];
		if (frames.exists(name))
			return frames.getByName(name);
		for (frame in frames.frames)
		{
			if (frame.name != null && frame.name.startsWith(name))
				return frame;
		}
		return null;
	}
	
	public function addClip(name:String, prefix:String, frameRate = 24.0, looped = true):Bool
	{
		if (frames == null)
			return false;
			
		final found = [for (frame in frames.frames) if (frame.name != null && frame.name.startsWith(prefix)) frame];
		if (found.length == 0)
			return false;
			
		FlxFrame.sortFrames(found, prefix);
		clips.set(name, {frames: found, frameRate: frameRate, looped: looped});
		return true;
	}
	
	public function play(item:FlxBatchItem, clip:String, startTime = 0.0):Bool
	{
		final found = clips.get(clip);
		if (found == null)
			return false;
		item.clip = found;
		item.clipTime = startTime;
		item.finished = false;
		item.frame = found.frames[0];
		return true;
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (!moving)
			return;
			
		var kept = 0;
		for (i in 0...items.length)
		{
			final item = items[i];
			item.x += item.velocityX * elapsed;
			item.y += item.velocityY * elapsed;
			item.velocityX += item.accelerationX * elapsed;
			item.velocityY += item.accelerationY * elapsed;
			item.angle += item.angularVelocity * elapsed;
			if (item.clip != null)
				updateClip(item, elapsed);
			if (item.life > 0)
			{
				item.life -= elapsed;
				if (item.life <= 0)
					continue;
			}
			if (kept != i)
				items[kept] = item;
			kept++;
		}
		if (kept != items.length)
			items.resize(kept);
	}
	
	function updateClip(item:FlxBatchItem, elapsed:Float):Void
	{
		if (item.finished)
			return;
			
		final clip = item.clip;
		item.clipTime += elapsed;
		var index = Std.int(Math.max(0, item.clipTime * clip.frameRate));
		if (clip.looped)
			index %= clip.frames.length;
		else if (index >= clip.frames.length)
		{
			index = clip.frames.length - 1;
			item.finished = true;
		}
		item.frame = clip.frames[index];
	}
	
	override public function draw():Void
	{
		drawnItems = 0;
		if (alpha == 0 || items.length == 0 || FlxG.renderBlit)
			return;
			
		if (sortByY)
			haxe.ds.ArraySort.sort(items, (a, b) -> a.y < b.y ? -1 : (a.y > b.y ? 1 : 0));
			
		var colored = colorTransform.hasRGBMultipliers();
		if (!colored)
		{
			for (item in items)
			{
				if (item.color != FlxColor.WHITE)
				{
					colored = true;
					break;
				}
			}
		}
		
		for (camera in getCamerasLegacy())
		{
			if (camera.visible && camera.exists)
				drawItems(camera, colored);
		}
	}
	
	function drawItems(camera:FlxCamera, colored:Bool):Void
	{
		final hasOffsets = colorTransform.hasRGBAOffsets();
		final position = getScreenPosition(_point, camera).subtract(offset.x, offset.y);
		final baseX = position.x, baseY = position.y;
		final left = camera.viewMarginLeft, top = camera.viewMarginTop, right = camera.viewMarginRight, bottom = camera.viewMarginBottom;
		var batch:FlxDrawBaseItem<Dynamic> = null;
		var graphic:FlxGraphic = null;
		
		itemColor.redOffset = colorTransform.redOffset;
		itemColor.greenOffset = colorTransform.greenOffset;
		itemColor.blueOffset = colorTransform.blueOffset;
		itemColor.alphaOffset = colorTransform.alphaOffset;
		
		for (item in items)
		{
			final frame = item.frame;
			if (!item.visible || item.alpha <= 0 || frame == null || frame.type == FlxFrameType.EMPTY)
				continue;
				
			final itemX = baseX + item.x, itemY = baseY + item.y;
			final sizeX = frame.sourceSize.x * Math.abs(item.scaleX), sizeY = frame.sourceSize.y * Math.abs(item.scaleY);
			final reach = (sizeX + sizeY) * (1 + Math.abs(item.originX - 0.5) + Math.abs(item.originY - 0.5));
			if (itemX + reach < left || itemX - reach > right || itemY + reach < top || itemY - reach > bottom)
				continue;
				
			if (frame.parent != graphic)
			{
				graphic = frame.parent;
				#if FLX_RENDER_TRIANGLE
				batch = camera.startTrianglesBatch(graphic, antialiasing, colored, blend, hasOffsets, shader, blendTarget);
				#else
				batch = camera.startQuadBatch(graphic, colored, hasOffsets, blend, antialiasing, shader, blendTarget);
				#end
			}
			
			frame.prepareMatrix(itemMatrix, FlxFrameAngle.ANGLE_0, item.flipX, item.flipY);
			itemMatrix.translate(-frame.sourceSize.x * item.originX, -frame.sourceSize.y * item.originY);
			itemMatrix.scale(item.scaleX, item.scaleY);
			if (item.angle != 0)
				itemMatrix.rotate(item.angle * Math.PI / 180);
			itemMatrix.translate(itemX, itemY);
			
			itemColor.alphaMultiplier = colorTransform.alphaMultiplier * item.alpha;
			if (colored)
			{
				itemColor.redMultiplier = colorTransform.redMultiplier * item.color.redFloat;
				itemColor.greenMultiplier = colorTransform.greenMultiplier * item.color.greenFloat;
				itemColor.blueMultiplier = colorTransform.blueMultiplier * item.color.blueFloat;
			}
			batch.addQuad(frame, itemMatrix, itemColor);
			drawnItems++;
		}
	}
	
	override public function destroy():Void
	{
		super.destroy();
		items.resize(0);
		clips.clear();
	}
}

typedef FlxBatchClip =
{
	var frames:Array<FlxFrame>;
	var frameRate:Float;
	var looped:Bool;
}

class FlxBatchItem
{
	public var x:Float;
	public var y:Float;
	public var frame:Null<FlxFrame>;
	public var scaleX:Float;
	public var scaleY:Float;
	public var angle:Float = 0;
	public var originX:Float = 0.5;
	public var originY:Float = 0.5;
	public var alpha:Float = 1;
	public var color:FlxColor = FlxColor.WHITE;
	public var flipX:Bool = false;
	public var flipY:Bool = false;
	public var visible:Bool = true;
	public var velocityX:Float = 0;
	public var velocityY:Float = 0;
	public var accelerationX:Float = 0;
	public var accelerationY:Float = 0;
	public var angularVelocity:Float = 0;
	public var life:Float = 0;
	public var finished:Bool = false;
	
	@:allow(flixel.FlxSpriteBatch) var clip:Null<FlxBatchClip> = null;
	@:allow(flixel.FlxSpriteBatch) var clipTime:Float = 0;
	
	public function new(x:Float, y:Float, frame:Null<FlxFrame>, scale = 1.0)
	{
		this.x = x;
		this.y = y;
		this.frame = frame;
		scaleX = scale;
		scaleY = scale;
	}
}
