package flixel;

import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.graphics.tile.FlxDrawTrianglesItem.DrawData;
import flixel.math.FlxPoint;
import flixel.math.FlxVector3;
import flixel.system.FlxAssets.FlxGraphicAsset;

class FlxSprite3D extends FlxSprite
{
	public static var defaultFocalLength:Float = 800;

	public var z:Float = 0;
	public var rotationX:Float = 0;
	public var rotationY:Float = 0;
	public var focalLength:Float = -1;
	public var segments(default, set):Int = 6;
	public var backfaceVisible:Bool = true;
	public var depthShading:Float = 0;
	public var vanishingPoint:Null<FlxPoint> = null;

	public var isFacingBack(default, null):Bool = false;
	public var projectedDepth(default, null):Float = 0;

	var vertices:DrawData<Float> = new DrawData<Float>();
	var indices:DrawData<Int> = new DrawData<Int>();
	var uvs:DrawData<Float> = new DrawData<Float>();
	var colors:DrawData<Int> = new DrawData<Int>();
	var corner:FlxVector3 = new FlxVector3();
	var drawPoint:FlxPoint = FlxPoint.get();

	public function new(x:Float = 0, y:Float = 0, z:Float = 0, ?simpleGraphic:FlxGraphicAsset)
	{
		super(x, y, simpleGraphic);
		this.z = z;
		buildIndices();
	}

	public var is3D(get, never):Bool;

	function get_is3D():Bool
	{
		return z != 0 || rotationX != 0 || rotationY != 0;
	}

	override public function draw():Void
	{
		if (!is3D || frame == null || frame.angle != FlxFrameAngle.ANGLE_0)
		{
			super.draw();
			return;
		}
		if (alpha == 0 || graphic == null)
			return;

		checkEmptyFrame();
		for (camera in getCamerasLegacy())
		{
			if (!camera.visible || !camera.exists)
				continue;
			if (!project(camera))
				continue;
			drawPoint.set(0, 0);
			camera.drawTriangles(graphic, vertices, indices, uvs, depthShading > 0 ? colors : null, drawPoint, blend, false, antialiasing, colorTransform,
				shader);
			#if FLX_DEBUG
			FlxBasic.visibleCount++;
			#end
		}
	}

	public function project(camera:FlxCamera):Bool
	{
		final focal:Float = focalLength > 0 ? focalLength : defaultFocalLength;
		final screen:FlxPoint = getScreenPosition(FlxPoint.get(), camera).subtractPoint(offset);
		final width:Float = frameWidth * scale.x;
		final height:Float = frameHeight * scale.y;
		final pivotX:Float = origin.x * scale.x;
		final pivotY:Float = origin.y * scale.y;
		final centerX:Float = vanishingPoint != null ? vanishingPoint.x : camera.width / 2;
		final centerY:Float = vanishingPoint != null ? vanishingPoint.y : camera.height / 2;

		final uv = frame.uv;
		var left:Float = uv.left;
		var right:Float = uv.right;
		var top:Float = uv.top;
		var bottom:Float = uv.bottom;
		if (checkFlipX())
		{
			final tmp = left;
			left = right;
			right = tmp;
		}
		if (checkFlipY())
		{
			final tmp = top;
			top = bottom;
			bottom = tmp;
		}

		final count:Int = segments + 1;
		vertices.length = count * count * 2;
		uvs.length = count * count * 2;
		if (depthShading > 0)
			colors.length = count * count;

		var minDepth:Float = Math.POSITIVE_INFINITY;
		var depthSum:Float = 0;
		var index:Int = 0;
		for (row in 0...count)
		{
			final v:Float = row / segments;
			for (column in 0...count)
			{
				final u:Float = column / segments;
				corner.set(u * width - pivotX, v * height - pivotY, 0);
				if (angle != 0)
					corner.rotateZ(angle);
				if (rotationY != 0)
					corner.rotateY(rotationY);
				if (rotationX != 0)
					corner.rotateX(-rotationX);

				final depth:Float = z + corner.z;
				final perspective:Float = focal / Math.max(1, focal + depth);
				final worldX:Float = screen.x + pivotX + corner.x;
				final worldY:Float = screen.y + pivotY + corner.y;
				vertices[index * 2] = centerX + (worldX - centerX) * perspective;
				vertices[index * 2 + 1] = centerY + (worldY - centerY) * perspective;
				uvs[index * 2] = left + (right - left) * u;
				uvs[index * 2 + 1] = top + (bottom - top) * v;
				if (depthShading > 0)
				{
					final shade:Int = Std.int(255 * Math.max(0, Math.min(1, 1 - depthShading * Math.max(0, depth) / focal)));
					colors[index] = 0xFF000000 | (shade << 16) | (shade << 8) | shade;
				}
				if (focal + depth < minDepth)
					minDepth = focal + depth;
				depthSum += depth;
				index++;
			}
		}
		screen.put();

		projectedDepth = depthSum / (count * count);
		final ax = vertices[0];
		final ay = vertices[1];
		final bx = vertices[segments * 2];
		final by = vertices[segments * 2 + 1];
		final cx = vertices[(count * segments) * 2];
		final cy = vertices[(count * segments) * 2 + 1];
		isFacingBack = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) < 0;
		if (isFacingBack && !backfaceVisible)
			return false;
		return minDepth > 1;
	}

	public static function sortByDepth(order:Int, a:FlxBasic, b:FlxBasic):Int
	{
		final za:Float = (a is FlxSprite3D) ? (cast a : FlxSprite3D).z : 0;
		final zb:Float = (b is FlxSprite3D) ? (cast b : FlxSprite3D).z : 0;
		return za > zb ? -order : (za < zb ? order : 0);
	}

	function buildIndices():Void
	{
		final count:Int = segments + 1;
		indices.length = 0;
		for (row in 0...segments)
		{
			for (column in 0...segments)
			{
				final a:Int = row * count + column;
				final b:Int = a + 1;
				final c:Int = a + count;
				final d:Int = c + 1;
				indices.push(a);
				indices.push(b);
				indices.push(c);
				indices.push(b);
				indices.push(d);
				indices.push(c);
			}
		}
	}

	function set_segments(value:Int):Int
	{
		segments = value < 1 ? 1 : (value > 32 ? 32 : value);
		buildIndices();
		return segments;
	}

	override public function destroy():Void
	{
		vertices = null;
		indices = null;
		uvs = null;
		colors = null;
		drawPoint.put();
		vanishingPoint = null;
		super.destroy();
	}
}
