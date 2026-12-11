package flixel.effects;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxStrip;
import flixel.math.FlxPoint;

class FlxSprite3D extends FlxStrip
{
	public var rotationX:Float = 0;
	public var rotationY:Float = 0;
	public var rotationZ:Float = 0;
	public var z:Float = 0;
	public var fov:Float = 60;
	public var subdivisions(default, set):Int = 6;
	public var cullBackFace:Bool = false;
	public var depthShade:Float = 0;
	public var facingCamera(default, null):Bool = true;

	var _projected:Array<Float> = [];
	var _depths:Array<Float> = [];
	var _indicesDirty:Bool = true;

	public function new(x:Float = 0, y:Float = 0, ?simpleGraphic:flixel.system.FlxAssets.FlxGraphicAsset)
	{
		super(x, y, simpleGraphic);
	}

	public function setRotation3D(rx:Float, ry:Float, rz:Float = 0):FlxSprite3D
	{
		rotationX = rx;
		rotationY = ry;
		rotationZ = rz;
		return this;
	}

	public function focalLength(?camera:FlxCamera):Float
	{
		final h = camera != null ? camera.height : FlxG.height;
		final half = Math.max(1, Math.min(179, fov)) * Math.PI / 360;
		return (h / 2) / Math.tan(half);
	}

	override public function draw():Void
	{
		if (alpha == 0 || frame == null || graphic == null)
			return;

		final cameras = getCamerasLegacy();
		for (camera in cameras)
		{
			if (!camera.visible || !camera.exists)
				continue;
			buildMesh(camera);
			if (cullBackFace && !facingCamera)
				continue;
			getScreenPosition(_point, camera);
			_point.x += origin.x - offset.x;
			_point.y += origin.y - offset.y;
			camera.drawTriangles(graphic, vertices, indices, uvtData, depthShade > 0 ? colors : null, _point, blend, repeat, antialiasing, colorTransform,
				shader);
		}
	}

	function buildMesh(camera:FlxCamera)
	{
		final n = subdivisions;
		final row = n + 1;
		final count = row * row;
		final w = frameWidth;
		final h = frameHeight;
		final sx = scale.x * (flipX ? -1 : 1);
		final sy = scale.y * (flipY ? -1 : 1);

		final rx = rotationX * Math.PI / 180;
		final ry = rotationY * Math.PI / 180;
		final rz = (rotationZ + angle) * Math.PI / 180;
		final cxr = Math.cos(rx), sxr = Math.sin(rx);
		final cyr = Math.cos(ry), syr = Math.sin(ry);
		final czr = Math.cos(rz), szr = Math.sin(rz);
		final f = focalLength(camera);

		if (vertices.length != count * 2)
			vertices.length = count * 2;
		if (uvtData.length != count * 2)
			uvtData.length = count * 2;
		if (colors.length != count)
			colors.length = count;
		_depths.resize(count);

		final uv = frame.uv;
		final u0 = uv.left;
		final v0 = uv.top;
		final u1 = uv.right;
		final v1 = uv.bottom;

		var minDepth = Math.POSITIVE_INFINITY;
		var maxDepth = Math.NEGATIVE_INFINITY;
		for (iy in 0...row)
		{
			final ty = iy / n;
			for (ix in 0...row)
			{
				final tx = ix / n;
				final i = iy * row + ix;
				var px = (tx * w - origin.x) * sx;
				var py = (ty * h - origin.y) * sy;
				var pz = 0.0;

				var t = px * czr - py * szr;
				py = px * szr + py * czr;
				px = t;

				t = py * cxr - pz * sxr;
				pz = py * sxr + pz * cxr;
				py = t;

				t = px * cyr + pz * syr;
				pz = -px * syr + pz * cyr;
				px = t;

				pz += z;
				final depth = f + pz;
				final k = depth > 1 ? f / depth : f;
				vertices[i * 2] = px * k;
				vertices[i * 2 + 1] = py * k;
				_depths[i] = pz;
				if (pz < minDepth)
					minDepth = pz;
				if (pz > maxDepth)
					maxDepth = pz;

				uvtData[i * 2] = u0 + (u1 - u0) * tx;
				uvtData[i * 2 + 1] = v0 + (v1 - v0) * ty;
			}
		}

		final ax = vertices[2 * n] - vertices[0];
		final ay = vertices[2 * n + 1] - vertices[1];
		final bx = vertices[2 * (n * row)] - vertices[0];
		final by = vertices[2 * (n * row) + 1] - vertices[1];
		facingCamera = (ax * by - ay * bx) * (sx * sy < 0 ? -1 : 1) >= 0;

		if (depthShade > 0)
		{
			final range = maxDepth - minDepth;
			for (i in 0...count)
			{
				final d = range > 0 ? (_depths[i] - minDepth) / range : 0;
				final c = Std.int(255 * (1 - d * Math.min(1, depthShade)));
				colors[i] = 0xFF000000 | (c << 16) | (c << 8) | c;
			}
		}

		if (_indicesDirty || indices.length != n * n * 6)
		{
			indices.length = 0;
			for (iy in 0...n)
			{
				for (ix in 0...n)
				{
					final a = iy * row + ix;
					final b = a + 1;
					final c = a + row;
					final d = c + 1;
					indices.push(a);
					indices.push(b);
					indices.push(c);
					indices.push(b);
					indices.push(d);
					indices.push(c);
				}
			}
			_indicesDirty = false;
		}
	}

	public function projectPoint(localX:Float, localY:Float, ?camera:FlxCamera, ?result:FlxPoint):FlxPoint
	{
		result ??= FlxPoint.get();
		final rx = rotationX * Math.PI / 180;
		final ry = rotationY * Math.PI / 180;
		final rz = (rotationZ + angle) * Math.PI / 180;
		var px = (localX - origin.x) * scale.x;
		var py = (localY - origin.y) * scale.y;
		var pz = 0.0;
		var t = px * Math.cos(rz) - py * Math.sin(rz);
		py = px * Math.sin(rz) + py * Math.cos(rz);
		px = t;
		t = py * Math.cos(rx) - pz * Math.sin(rx);
		pz = py * Math.sin(rx) + pz * Math.cos(rx);
		py = t;
		t = px * Math.cos(ry) + pz * Math.sin(ry);
		pz = -px * Math.sin(ry) + pz * Math.cos(ry);
		px = t;
		final f = focalLength(camera);
		final depth = f + pz + z;
		final k = depth > 1 ? f / depth : f;
		return result.set(x + origin.x - offset.x + px * k, y + origin.y - offset.y + py * k);
	}

	function set_subdivisions(value:Int):Int
	{
		value = value < 1 ? 1 : (value > 32 ? 32 : value);
		if (value != subdivisions)
			_indicesDirty = true;
		return subdivisions = value;
	}
}
