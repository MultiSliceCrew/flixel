package flixel.system.debug;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.util.FlxColor;
import haxe.ds.ObjectMap;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * Draws lines, boxes, circles and labels in world space on top of the cameras, in release builds too.
 * Shapes last one frame unless a `duration` is given, so call them every frame from `update`.
 * Only works with tile rendering (every target except Flash).
 *
 * ```haxe
 * FlxDebugDraw.object(player);
 * FlxDebugDraw.line(player.x, player.y, enemy.x, enemy.y, FlxColor.YELLOW);
 * FlxDebugDraw.text(enemy.x, enemy.y - 12, 'hp ${enemy.health}');
 * ```
 */
@:access(flixel.FlxCamera)
@:access(flixel.group.FlxTypedGroup)
class FlxDebugDraw
{
	/**
	 * Turn off to skip every call, without removing them from the code.
	 */
	public static var enabled:Bool = true;

	/**
	 * Text size of labels.
	 */
	public static var textSize:Int = 10;

	static final commands:Array<DebugCommand> = [];
	static final layers:ObjectMap<FlxCamera, DebugLayer> = new ObjectMap();
	static var hooked:Bool = false;

	/**
	 * Outline (or filled) rectangle in world space.
	 */
	public static function rect(x:Float, y:Float, width:Float, height:Float, color:FlxColor = FlxColor.RED, thickness:Float = 1, fill:Bool = false,
			duration:Float = 0, ?camera:FlxCamera, scrollFactor:Float = 1):Void
	{
		push(RECT, x, y, width, height, color, thickness, fill, duration, camera, scrollFactor);
	}

	/**
	 * Line between two world points.
	 */
	public static function line(x1:Float, y1:Float, x2:Float, y2:Float, color:FlxColor = FlxColor.RED, thickness:Float = 1, duration:Float = 0,
			?camera:FlxCamera, scrollFactor:Float = 1):Void
	{
		push(LINE, x1, y1, x2, y2, color, thickness, false, duration, camera, scrollFactor);
	}

	/**
	 * Circle around a world point.
	 */
	public static function circle(x:Float, y:Float, radius:Float, color:FlxColor = FlxColor.RED, thickness:Float = 1, fill:Bool = false,
			duration:Float = 0, ?camera:FlxCamera, scrollFactor:Float = 1):Void
	{
		push(CIRCLE, x, y, radius, 0, color, thickness, fill, duration, camera, scrollFactor);
	}

	/**
	 * Small cross marking a world point.
	 */
	public static function point(x:Float, y:Float, color:FlxColor = FlxColor.RED, size:Float = 4, duration:Float = 0, ?camera:FlxCamera,
			scrollFactor:Float = 1):Void
	{
		push(CROSS, x, y, size, 0, color, 1, false, duration, camera, scrollFactor);
	}

	/**
	 * Text label at a world point.
	 */
	public static function text(x:Float, y:Float, label:String, color:FlxColor = FlxColor.WHITE, duration:Float = 0, ?camera:FlxCamera,
			scrollFactor:Float = 1):Void
	{
		final command = push(TEXT, x, y, 0, 0, color, 1, false, duration, camera, scrollFactor);
		if (command != null)
			command.label = label;
	}

	/**
	 * The hitbox of an object, using its own scroll factor and cameras.
	 */
	public static function object(object:FlxObject, color:FlxColor = FlxColor.LIME, ?label:String, duration:Float = 0):Void
	{
		if (object == null || !object.exists)
			return;
		final cameras = object.cameras;
		final camera = cameras != null && cameras.length == 1 ? cameras[0] : null;
		rect(object.x, object.y, object.width, object.height, color, 1, false, duration, camera, object.scrollFactor.x);
		if (label != null)
			text(object.x, object.y - textSize - 4, label, color, duration, camera, object.scrollFactor.x);
	}

	/**
	 * The hitboxes of every living object inside a group and its subgroups.
	 */
	public static function group(objectOrGroup:FlxBasic, color:FlxColor = FlxColor.LIME, duration:Float = 0):Void
	{
		if (!enabled || objectOrGroup == null || !objectOrGroup.exists)
			return;
		final resolved = FlxTypedGroup.resolveGroup(objectOrGroup);
		if (resolved != null)
		{
			for (member in resolved.members)
				group(member, color, duration);
		}
		else if (objectOrGroup is FlxObject && objectOrGroup.alive)
			object(cast objectOrGroup, color, null, duration);
	}

	/**
	 * Removes every shape, including the ones with a duration left.
	 */
	public static function clear():Void
	{
		commands.resize(0);
	}

	static function push(kind:DebugKind, a:Float, b:Float, c:Float, d:Float, color:FlxColor, thickness:Float, fill:Bool, duration:Float,
			camera:Null<FlxCamera>, scrollFactor:Float):Null<DebugCommand>
	{
		if (!enabled || FlxG.renderBlit)
			return null;
		hook();
		final command = new DebugCommand();
		command.kind = kind;
		command.a = a;
		command.b = b;
		command.c = c;
		command.d = d;
		command.color = color;
		command.thickness = thickness;
		command.fill = fill;
		command.time = duration;
		command.camera = camera;
		command.scrollFactor = scrollFactor;
		commands.push(command);
		return command;
	}

	static function hook():Void
	{
		if (hooked)
			return;
		hooked = true;
		FlxG.signals.postDraw.add(render);
		FlxG.signals.preStateSwitch.add(clear);
	}

	static function render():Void
	{
		final gone = [for (camera in layers.keys()) if (!camera.exists || FlxG.cameras.list.indexOf(camera) < 0) camera];
		for (camera in gone)
		{
			layers.get(camera).destroy();
			layers.remove(camera);
		}

		for (camera in FlxG.cameras.list)
		{
			if (camera == null || !camera.exists)
				continue;
			var layer = layers.get(camera);
			if (layer == null)
			{
				if (commands.length == 0)
					continue;
				layer = new DebugLayer(camera);
				layers.set(camera, layer);
			}
			layer.begin();
			if (camera.visible)
				for (command in commands)
					if (command.camera == null || command.camera == camera)
						layer.draw(command, camera);
			layer.end();
		}

		var i = commands.length;
		final elapsed = FlxG.elapsed;
		while (i-- > 0)
		{
			final command = commands[i];
			command.time -= elapsed;
			if (command.time <= 0)
				commands.splice(i, 1);
		}
	}
}

private enum DebugKind
{
	RECT;
	LINE;
	CIRCLE;
	CROSS;
	TEXT;
}

private class DebugCommand
{
	public var kind:DebugKind;
	public var a:Float;
	public var b:Float;
	public var c:Float;
	public var d:Float;
	public var color:FlxColor;
	public var thickness:Float;
	public var fill:Bool;
	public var time:Float;
	public var camera:Null<FlxCamera>;
	public var scrollFactor:Float;
	public var label:String;

	public function new() {}
}

@:access(flixel.FlxCamera)
private class DebugLayer
{
	final sprite:Sprite = new Sprite();
	final labels:Array<TextField> = [];
	final camera:FlxCamera;
	var usedLabels:Int = 0;

	public function new(camera:FlxCamera)
	{
		this.camera = camera;
		sprite.mouseEnabled = false;
		sprite.mouseChildren = false;
		camera._scrollRect.addChild(sprite);
	}

	public function begin():Void
	{
		final canvas = camera.canvas;
		if (canvas != null)
		{
			sprite.x = canvas.x;
			sprite.y = canvas.y;
			sprite.scaleX = canvas.scaleX;
			sprite.scaleY = canvas.scaleY;
		}
		if (sprite.parent != null)
			sprite.parent.setChildIndex(sprite, sprite.parent.numChildren - 1);
		sprite.graphics.clear();
		usedLabels = 0;
	}

	public function draw(command:DebugCommand, camera:FlxCamera):Void
	{
		final gfx = sprite.graphics;
		final offsetX = camera.scroll.x * command.scrollFactor;
		final offsetY = camera.scroll.y * command.scrollFactor;
		final thickness = command.thickness / Math.max(0.01, Math.abs(sprite.scaleX));
		switch (command.kind)
		{
			case RECT:
				beginShape(gfx, command, thickness);
				gfx.drawRect(command.a - offsetX, command.b - offsetY, command.c, command.d);
				gfx.endFill();
			case LINE:
				gfx.lineStyle(thickness, command.color.rgb, command.color.alphaFloat);
				gfx.moveTo(command.a - offsetX, command.b - offsetY);
				gfx.lineTo(command.c - offsetX, command.d - offsetY);
			case CIRCLE:
				beginShape(gfx, command, thickness);
				gfx.drawCircle(command.a - offsetX, command.b - offsetY, command.c);
				gfx.endFill();
			case CROSS:
				final x = command.a - offsetX;
				final y = command.b - offsetY;
				final size = command.c;
				gfx.lineStyle(thickness, command.color.rgb, command.color.alphaFloat);
				gfx.moveTo(x - size, y);
				gfx.lineTo(x + size, y);
				gfx.moveTo(x, y - size);
				gfx.lineTo(x, y + size);
			case TEXT:
				final field = nextLabel();
				field.textColor = command.color.rgb;
				field.text = command.label ?? "";
				field.x = command.a - offsetX;
				field.y = command.b - offsetY;
				field.scaleX = field.scaleY = 1 / Math.max(0.01, Math.abs(sprite.scaleX));
		}
	}

	inline function beginShape(gfx:openfl.display.Graphics, command:DebugCommand, thickness:Float):Void
	{
		if (command.fill)
		{
			gfx.lineStyle();
			gfx.beginFill(command.color.rgb, command.color.alphaFloat);
		}
		else
			gfx.lineStyle(thickness, command.color.rgb, command.color.alphaFloat);
	}

	function nextLabel():TextField
	{
		if (usedLabels >= labels.length)
		{
			final field = new TextField();
			field.selectable = false;
			field.mouseEnabled = false;
			field.autoSize = LEFT;
			field.background = true;
			field.backgroundColor = 0x000000;
			field.defaultTextFormat = new TextFormat(null, FlxDebugDraw.textSize, 0xFFFFFF);
			labels.push(field);
			sprite.addChild(field);
		}
		final field = labels[usedLabels++];
		field.visible = true;
		return field;
	}

	public function end():Void
	{
		for (i in usedLabels...labels.length)
			labels[i].visible = false;
	}

	public function destroy():Void
	{
		if (sprite.parent != null)
			sprite.parent.removeChild(sprite);
		labels.resize(0);
	}
}
