package flixel.ui;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.system.FlxOrientation;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Covers the game with a "rotate your device" screen while the screen is not the way
 * `FlxG.orientation.locked` wants it. Turned on with `FlxG.orientation.showPrompt`.
 * @since 6.2.1-fork
 */
class FlxRotatePrompt extends FlxBasic
{
	var orientation:FlxOrientation;
	var wrongFor:Float = 0;
	var shown:Bool = false;
	var promptCamera:Null<FlxCamera> = null;
	var backdrop:FlxSprite;
	var phone:FlxSprite;
	var label:FlxText;
	var spin:Float = 0;

	public function new(orientation:FlxOrientation)
	{
		super();
		this.orientation = orientation;
		backdrop = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		backdrop.color = 0xFF0B0618;
		backdrop.alpha = 0.94;
		phone = new FlxSprite().makeGraphic(60, 100, FlxColor.TRANSPARENT, true);
		drawPhone();
		label = new FlxText(0, 0, 0, orientation.promptText, 28);
		label.alignment = CENTER;
	}

	function drawPhone():Void
	{
		final pixels = phone.pixels;
		pixels.fillRect(new openfl.geom.Rectangle(0, 0, 60, 100), 0xFFF6EFFF);
		pixels.fillRect(new openfl.geom.Rectangle(6, 10, 48, 76), 0xFF3A1F6E);
		pixels.fillRect(new openfl.geom.Rectangle(24, 90, 12, 4), 0xFF3A1F6E);
		phone.dirty = true;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		final wrong:Bool = !orientation.matches;
		wrongFor = wrong ? wrongFor + elapsed : 0;
		final want:Bool = wrong && wrongFor >= orientation.promptDelay;
		if (want != shown)
			setShown(want);
		if (!shown)
			return;
		spin += elapsed;
		final turn:Float = (spin % 2.4) / 2.4;
		final target:Float = orientation.locked == LANDSCAPE ? 90 : 0;
		final start:Float = orientation.locked == LANDSCAPE ? 0 : 90;
		final eased:Float = turn < 0.25 ? 0 : (turn > 0.75 ? 1 : flixel.tweens.FlxEase.quadInOut((turn - 0.25) / 0.5));
		phone.angle = start + (target - start) * eased;
		label.text = orientation.promptText;
		layout();
	}

	function layout():Void
	{
		final width:Float = promptCamera.width;
		final height:Float = promptCamera.height;
		backdrop.setGraphicSize(width + 2, height + 2);
		backdrop.updateHitbox();
		backdrop.setPosition(-1, -1);
		final unit:Float = Math.min(width, height) / 360;
		phone.scale.set(unit, unit);
		phone.updateHitbox();
		phone.centerOrigin();
		phone.setPosition((width - phone.width) / 2, height / 2 - phone.height * 0.75);
		label.size = Std.int(Math.max(14, 26 * unit));
		label.fieldWidth = width * 0.8;
		label.setPosition((width - label.width) / 2, height / 2 + phone.height * 0.6);
	}

	function setShown(value:Bool):Void
	{
		shown = value;
		if (value)
		{
			promptCamera = new FlxCamera(0, 0, FlxG.width, FlxG.height);
			promptCamera.bgColor = FlxColor.TRANSPARENT;
			promptCamera.autoOverscan = false;
			FlxG.cameras.add(promptCamera, false);
			for (sprite in [backdrop, phone, label])
				sprite.cameras = [promptCamera];
		}
		else if (promptCamera != null)
		{
			FlxG.cameras.remove(promptCamera, true);
			promptCamera = null;
		}
	}

	override public function draw():Void
	{
		if (!shown || promptCamera == null)
			return;
		backdrop.draw();
		phone.draw();
		label.draw();
	}

	override public function destroy():Void
	{
		setShown(false);
		backdrop = flixel.util.FlxDestroyUtil.destroy(backdrop);
		phone = flixel.util.FlxDestroyUtil.destroy(phone);
		label = flixel.util.FlxDestroyUtil.destroy(label);
		orientation = null;
		super.destroy();
	}
}
