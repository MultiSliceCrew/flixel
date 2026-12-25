package flixel.system.debug.log;

#if FLX_DEBUG
import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * A simple trace output window for use in the debugger overlay.
 */
class Log extends Window
{
	public static inline var MAX_LOG_LINES:Int = 200;
	static inline var LINE_BREAK:String = #if js "\n" #else "<br>" #end;

	var _text:TextField;
	var _lines:Array<String>;

	/**
	 * Whether lines were added while the window could not be seen. Laying out the text takes
	 * milliseconds, so it waits until someone looks at it.
	 */
	var _outdated:Bool = false;

	/**
	 * Creates a log window object
	 */
	public function new()
	{
		super("Log", Icon.log);

		_text = new TextField();
		_text.x = 2;
		_text.y = 15;
		_text.multiline = true;
		_text.wordWrap = true;
		_text.selectable = true;
		_text.embedFonts = true;
		_text.defaultTextFormat = new TextFormat(FlxAssets.FONT_DEBUGGER, 12, 0xffffff);
		addChild(_text);

		_lines = new Array<String>();
	}

	/**
	 * Clean up memory
	 */
	override public function destroy():Void
	{
		if (_text != null)
		{
			removeChild(_text);
			_text = null;
		}

		_lines = null;
		super.destroy();
	}

	/**
	 * Adds a new line to the log window.
	 * 
	 * @param   data      The data being logged
	 * @param   style     The LogStyle to be used
	 * @param   fireOnce  If true, the log history is checked for matching logs
	 */
	public function add(data:Array<Dynamic>, style:FlxLogStyle, fireOnce = false):Bool
	{
		if (data == null)
		{
			return false;
		}
		
		// Apply text formatting
		final text = style.toHtmlString(data);
		
		// Check if the text has been added yet already
		if (fireOnce)
		{
			for (line in _lines)
			{
				if (text == line)
				{
					return false;
				}
			}
		}

		_lines.push(text);
		if (_lines.length > MAX_LOG_LINES)
			_lines.shift();

		_outdated = true;
		refresh();
		return true;
	}

	override function update():Void
	{
		super.update();
		refresh();
	}

	function refresh():Void
	{
		if (!_outdated || !visible || parent == null || !parent.visible)
			return;

		_outdated = false;
		_text.htmlText = _lines.length > 0 ? _lines.join(LINE_BREAK) + LINE_BREAK : "";
		_text.scrollV = Std.int(_text.maxScrollV);
	}

	public function clear():Void
	{
		_outdated = false;
		_text.text = "";
		_lines.splice(0, _lines.length);
		#if !js
		_text.scrollV = 0;
		#end
	}

	/**
	 * Adjusts the width and height of the text field accordingly.
	 */
	override function updateSize():Void
	{
		super.updateSize();

		_text.width = _width - 10;
		_text.height = _height - 15;
	}
}
#end
