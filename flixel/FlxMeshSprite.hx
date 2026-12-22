package flixel;

import flixel.FlxCamera;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.tile.FlxDrawTrianglesItem.DrawData;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
import flixel.system.FlxAssets.FlxGraphicAsset;

typedef FlxMeshDeform = (point:FlxPoint, u:Float, v:Float, time:Float) -> Void;

class FlxMeshSprite extends FlxSprite
{
	public var columns(default, null):Int = 0;
	public var rows(default, null):Int = 0;
	public var deform:Null<FlxMeshDeform> = null;
	public var time:Float = 0;
	public var timeScale:Float = 1;
	public var stiffness:Float = 120;
	public var damping:Float = 6;
	public var settled(default, null):Bool = true;
	
	var offsetsX:Array<Float> = [];
	var offsetsY:Array<Float> = [];
	var restX:Array<Float> = [];
	var restY:Array<Float> = [];
	var speedsX:Array<Float> = [];
	var speedsY:Array<Float> = [];
	var vertices:DrawData<Float> = new DrawData<Float>();
	var uvs:DrawData<Float> = new DrawData<Float>();
	var indices:DrawData<Int> = new DrawData<Int>();
	
	final meshPoint:FlxPoint = FlxPoint.get();
	final inverse:FlxMatrix = new FlxMatrix();
	final placement:FlxMatrix = new FlxMatrix();
	
	public function new(x = 0.0, y = 0.0, ?simpleGraphic:FlxGraphicAsset, columns = 8, rows = 8)
	{
		super(x, y, simpleGraphic);
		setGrid(columns, rows);
	}
	
	public function setGrid(columns:Int, rows:Int):FlxMeshSprite
	{
		this.columns = columns < 1 ? 1 : columns;
		this.rows = rows < 1 ? 1 : rows;
		
		final count = (this.columns + 1) * (this.rows + 1);
		for (list in [offsetsX, offsetsY, restX, restY, speedsX, speedsY])
		{
			list.resize(0);
			for (i in 0...count)
				list.push(0);
		}
		settled = true;
		
		vertices.length = count * 2;
		uvs.length = count * 2;
		indices.length = this.columns * this.rows * 6;
		var at = 0;
		for (row in 0...this.rows)
		{
			for (column in 0...this.columns)
			{
				final first = row * (this.columns + 1) + column;
				final below = first + this.columns + 1;
				indices[at++] = first;
				indices[at++] = first + 1;
				indices[at++] = below + 1;
				indices[at++] = first;
				indices[at++] = below + 1;
				indices[at++] = below;
			}
		}
		return this;
	}
	
	public function setPoint(column:Int, row:Int, offsetX:Float, offsetY:Float):FlxMeshSprite
	{
		if (column < 0 || row < 0 || column > columns || row > rows)
			return this;
			
		final index = row * (columns + 1) + column;
		restX[index] = offsetsX[index] = offsetX;
		restY[index] = offsetsY[index] = offsetY;
		return this;
	}
	
	public function getPoint(column:Int, row:Int, ?result:FlxPoint):FlxPoint
	{
		if (result == null)
			result = FlxPoint.get();
		if (column < 0 || row < 0 || column > columns || row > rows)
			return result.zero();
			
		final index = row * (columns + 1) + column;
		return result.set(offsetsX[index], offsetsY[index]);
	}
	
	public function resetMesh():FlxMeshSprite
	{
		deform = null;
		return setGrid(columns, rows);
	}
	
	public function setCorners(topLeftX:Float, topLeftY:Float, topRightX:Float, topRightY:Float, bottomRightX:Float, bottomRightY:Float, bottomLeftX:Float,
			bottomLeftY:Float, perspective = true):FlxMeshSprite
	{
		final x0 = topLeftX, y0 = topLeftY;
		final x1 = frameWidth + topRightX, y1 = topRightY;
		final x2 = frameWidth + bottomRightX, y2 = frameHeight + bottomRightY;
		final x3 = bottomLeftX, y3 = frameHeight + bottomLeftY;
		
		var g = 0.0, h = 0.0;
		final dx1 = x1 - x2, dy1 = y1 - y2, dx2 = x3 - x2, dy2 = y3 - y2;
		final sumX = x0 - x1 + x2 - x3, sumY = y0 - y1 + y2 - y3;
		final area = dx1 * dy2 - dx2 * dy1;
		if (perspective && Math.abs(area) > 0.000001)
		{
			g = (sumX * dy2 - dx2 * sumY) / area;
			h = (dx1 * sumY - sumX * dy1) / area;
		}
		final projective = g != 0 || h != 0;
		
		for (row in 0...rows + 1)
		{
			for (column in 0...columns + 1)
			{
				final u = column / columns, v = row / rows;
				var px:Float, py:Float;
				if (projective)
				{
					final w = g * u + h * v + 1;
					px = ((x1 - x0 + g * x1) * u + (x3 - x0 + h * x3) * v + x0) / w;
					py = ((y1 - y0 + g * y1) * u + (y3 - y0 + h * y3) * v + y0) / w;
				}
				else
				{
					px = (x0 * (1 - u) + x1 * u) * (1 - v) + (x3 * (1 - u) + x2 * u) * v;
					py = (y0 * (1 - u) + y1 * u) * (1 - v) + (y3 * (1 - u) + y2 * u) * v;
				}
				setPoint(column, row, px - u * frameWidth, py - v * frameHeight);
			}
		}
		return this;
	}
	
	public function wave(amplitudeX:Float, amplitudeY:Float, waves = 1.0, speed = 1.0, pinned = false):FlxMeshSprite
	{
		deform = (point, u, v, time) ->
		{
			final phase = time * speed * Math.PI * 2;
			final hold = pinned ? u : 1.0;
			point.x += Math.sin(v * waves * Math.PI * 2 + phase) * amplitudeX * hold;
			point.y += Math.sin(u * waves * Math.PI * 2 - phase) * amplitudeY * hold;
		};
		return this;
	}
	
	public function bend(degrees:Float, vertical = false):FlxMeshSprite
	{
		final arc = degrees * Math.PI / 180;
		if (Math.abs(arc) < 0.0001)
		{
			deform = null;
			return this;
		}
		
		deform = (point, u, v, time) ->
		{
			if (vertical)
			{
				final radius = frameHeight / arc;
				final angle = (v - 0.5) * arc;
				final across = radius - (u - 0.5) * frameWidth;
				point.x += radius - across * Math.cos(angle) - (u - 0.5) * frameWidth;
				point.y += across * Math.sin(angle) - (v - 0.5) * frameHeight;
			}
			else
			{
				final radius = frameWidth / arc;
				final angle = (u - 0.5) * arc;
				final across = radius - (v - 0.5) * frameHeight;
				point.x += across * Math.sin(angle) - (u - 0.5) * frameWidth;
				point.y += radius - across * Math.cos(angle) - (v - 0.5) * frameHeight;
			}
		};
		return this;
	}
	
	public function push(x:Float, y:Float, forceX:Float, forceY:Float, radius:Float):FlxMeshSprite
	{
		if (radius <= 0)
			return this;
			
		for (row in 0...rows + 1)
		{
			for (column in 0...columns + 1)
			{
				final dx = column / columns * frameWidth - x, dy = row / rows * frameHeight - y;
				final near = 1 - Math.sqrt(dx * dx + dy * dy) / radius;
				if (near <= 0)
					continue;
					
				final index = row * (columns + 1) + column;
				final amount = near * near * (3 - 2 * near);
				speedsX[index] += forceX * amount;
				speedsY[index] += forceY * amount;
				settled = false;
			}
		}
		return this;
	}
	
	public function wobble(force:Float):FlxMeshSprite
	{
		for (row in 0...rows + 1)
		{
			final v = row / rows - 0.5;
			for (column in 0...columns + 1)
			{
				final index = row * (columns + 1) + column;
				final u = column / columns - 0.5;
				speedsX[index] += u * 2 * force;
				speedsY[index] -= v * 2 * force;
			}
		}
		settled = false;
		return this;
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		time += elapsed * timeScale;
		if (!settled)
			updateSprings(elapsed);
	}
	
	function updateSprings(elapsed:Float):Void
	{
		final steps = Std.int(Math.min(8, Math.ceil(elapsed * 120)));
		final step = Math.min(elapsed, 0.1) / (steps < 1 ? 1 : steps);
		final slow = Math.exp(-damping * step);
		var moving = false;
		for (index in 0...offsetsX.length)
		{
			var x = offsetsX[index] - restX[index], y = offsetsY[index] - restY[index];
			var speedX = speedsX[index], speedY = speedsY[index];
			for (i in 0...steps)
			{
				speedX = (speedX - x * stiffness * step) * slow;
				speedY = (speedY - y * stiffness * step) * slow;
				x += speedX * step;
				y += speedY * step;
			}
			if (Math.abs(x) + Math.abs(y) < 0.01 && Math.abs(speedX) + Math.abs(speedY) < 0.1)
			{
				x = y = speedX = speedY = 0;
			}
			else
				moving = true;
			offsetsX[index] = restX[index] + x;
			offsetsY[index] = restY[index] + y;
			speedsX[index] = speedX;
			speedsY[index] = speedY;
		}
		settled = !moving;
	}
	
	override public function draw():Void
	{
		if (FlxG.renderBlit)
		{
			super.draw();
			return;
		}
		
		checkClipRect();
		checkEmptyFrame();
		if (alpha == 0 || _frame.type == FlxFrameType.EMPTY)
			return;
		if (dirty)
			calcFrame(useFramePixels);
			
		buildMesh(_frame);
		for (camera in getCamerasLegacy())
		{
			if (!camera.visible || !camera.exists)
				continue;
				
			final position = getScreenPosition(_point, camera).subtract(offset.x, offset.y);
			camera.drawTriangles(_frame.parent, vertices, indices, uvs, null, position, blend, false, antialiasing, colorTransform, shader, blendTarget);
			
			#if FLX_DEBUG
			FlxBasic.visibleCount++;
			#end
		}
		
		#if FLX_DEBUG
		if (FlxG.debugger.drawDebug)
			drawDebug();
		#end
	}
	
	function buildMesh(frame:FlxFrame):Void
	{
		frame.prepareMatrix(inverse, FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		final corner = cornersOf(frame);
		inverse.invert();
		
		placement.identity();
		placement.translate(-origin.x, -origin.y);
		placement.scale(scale.x, scale.y);
		if (angle != 0)
		{
			updateTrig();
			placement.rotateWithTrig(_cosAngle, _sinAngle);
		}
		placement.translate(origin.x, origin.y);
		
		final bitmap = frame.parent.bitmap;
		final scaleU = frame.parent.textureScaleX / bitmap.width, scaleV = frame.parent.textureScaleY / bitmap.height;
		final sourceWidth = frame.sourceSize.x, sourceHeight = frame.sourceSize.y;
		var at = 0;
		for (row in 0...rows + 1)
		{
			for (column in 0...columns + 1)
			{
				final sourceX = corner.x + corner.width * column / columns;
				final sourceY = corner.y + corner.height * row / rows;
				final u = sourceWidth > 0 ? sourceX / sourceWidth : 0, v = sourceHeight > 0 ? sourceY / sourceHeight : 0;
				
				meshPoint.set(sourceX, sourceY);
				addOffset(meshPoint, u, v);
				if (deform != null)
					deform(meshPoint, u, v, time);
					
				vertices[at] = meshPoint.x * placement.a + meshPoint.y * placement.c + placement.tx;
				vertices[at + 1] = meshPoint.x * placement.b + meshPoint.y * placement.d + placement.ty;
				uvs[at] = (frame.frame.x + sourceX * inverse.a + sourceY * inverse.c + inverse.tx) * scaleU;
				uvs[at + 1] = (frame.frame.y + sourceX * inverse.b + sourceY * inverse.d + inverse.ty) * scaleV;
				at += 2;
			}
		}
		corner.put();
	}
	
	function cornersOf(frame:FlxFrame):flixel.math.FlxRect
	{
		final width = frame.frame.width, height = frame.frame.height;
		final x0 = inverse.tx, y0 = inverse.ty;
		final x1 = width * inverse.a + height * inverse.c + inverse.tx, y1 = width * inverse.b + height * inverse.d + inverse.ty;
		return flixel.math.FlxRect.get(Math.min(x0, x1), Math.min(y0, y1), Math.abs(x1 - x0), Math.abs(y1 - y0));
	}
	
	function addOffset(point:FlxPoint, u:Float, v:Float):Void
	{
		final gridX = Math.max(0, Math.min(columns, u * columns)), gridY = Math.max(0, Math.min(rows, v * rows));
		final column = Std.int(Math.min(columns - 1, gridX)), row = Std.int(Math.min(rows - 1, gridY));
		final right = gridX - column, down = gridY - row;
		final first = row * (columns + 1) + column, below = first + columns + 1;
		point.x += (offsetsX[first] * (1 - right) + offsetsX[first + 1] * right) * (1 - down)
			+ (offsetsX[below] * (1 - right) + offsetsX[below + 1] * right) * down;
		point.y += (offsetsY[first] * (1 - right) + offsetsY[first + 1] * right) * (1 - down)
			+ (offsetsY[below] * (1 - right) + offsetsY[below + 1] * right) * down;
	}
	
	override public function destroy():Void
	{
		super.destroy();
		meshPoint.put();
		deform = null;
		vertices = null;
		uvs = null;
		indices = null;
	}
}
