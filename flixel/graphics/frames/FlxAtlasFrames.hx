package flixel.graphics.frames;

import flixel.system.FlxSafety;
import flixel.graphics.FlxGraphic;
import flixel.graphics.atlas.AtlasBase;
import flixel.graphics.atlas.TexturePackerAtlas;
import flixel.graphics.frames.FlxAtlasParser;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFramesCollection;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.system.FlxAssets;

/**
 * Atlas frames collection. It makes possible to use texture atlases in Flixel.
 * Plus it contains few packer parser methods for most commonly used atlas formats.
 */
class FlxAtlasFrames extends FlxFramesCollection
{
	var usedGraphics:Array<FlxGraphic> = [];
	
	var descriptionId:Null<String>;
	
	public function new(parent:FlxGraphic, ?border:FlxPoint)
	{
		super(parent, FlxFrameCollectionType.ATLAS, border);
	}
	
	override function destroy()
	{
		while (usedGraphics.length > 0)
			usedGraphics.shift().decrementUseCount();
			
		super.destroy();
	}
	
	/**
	 * Parsing method for atlases generated from Aseprite's JSON export options. Note that Aseprite
	 * and Texture Packer use the same JSON format, however this method honors frames' `duration`
	 * whereas `fromTexturePackerJson` ignores it by default (for backwards compatibility reasons).
	 *
	 * @param   source       The image source (can be `FlxGraphic`, `String`, or `BitmapData`).
	 * @param   description  Contents of JSON file with atlas description.
	 *                       You can get it with `FlxG.assets.getText(path/to/description.json)`.
	 *                       Or you can just pass a path to the JSON file in the assets directory.
	 *                       You can also directly pass in the parsed object.
	 * @return  Newly created `FlxAtlasFrames` collection.
	 * @see [Exporting texture atlases with Aseprite](https://www.aseprite.org/docs/sprite-sheet/#texture-atlases)
	 */
	public static inline function fromAseprite(source:FlxGraphicAsset, description:FlxAsepriteJsonAsset):FlxAtlasFrames
	{
		return fromTexturePackerJson(source, description, true);
	}
	
	/**
	 * Parsing method for TexturePacker atlases in JSON format, arrays, hashes and the files with several pages.
	 *
	 * @param   source            The image source (can be `FlxGraphic`, `String`, or `BitmapData`).
	 * @param   description       Contents of JSON file with atlas description.
	 *                            You can get it with `FlxG.assets.getText(path/to/description.json)`.
	 *                            Or you can just pass a path to the JSON file in the assets directory.
	 *                            You can also directly pass in the parsed object.
	 * @param   useFrameDuration  If true, any frame durations defined in the JSON will override the
	 *                            frameRate set in your `FlxAnimationController`.
	 *                            Note: You can also use `fromAseprite` which uses duration.
	 * @return  Newly created `FlxAtlasFrames` collection.
	 */
	public static function fromTexturePackerJson(source:FlxGraphicAsset, description:FlxTexturePackerJsonAsset, useFrameDuration = false):FlxAtlasFrames
	{
		final asset:Dynamic = description;
		return parse(TEXTURE_PACKER_JSON, source, asset, (frames) ->
		{
			if ((asset is String))
			{
				final text = readText(asset);
				FlxAtlasParser.texturePackerJson(frames, FlxG.assets.parseJson(text), text, useFrameDuration);
			}
			else
				FlxAtlasParser.texturePackerJson(frames, asset, null, useFrameDuration);
		});
	}
	
	/**
	 * Parsing method for LibGDX and Spine atlases, in both the old format and the one with `bounds` and `offsets`.
	 * When the file has several pages, the one named like the graphic is used, see `fromLibGdxPages` for all of them.
	 *
	 * @param   source        The image source (can be `FlxGraphic`, `String` or `BitmapData`).
	 * @param   description   Contents of the file with atlas description.
	 *                        You can get it with `FlxG.assets.getText(path/to/description/file)`.
	 *                        Or you can just pass path to the description file in the assets directory.
	 * @return  Newly created `FlxAtlasFrames` collection.
	 */
	public static function fromLibGdx(source:FlxGraphicAsset, description:String):FlxAtlasFrames
	{
		return parse(LIBGDX, source, description, (frames) -> FlxAtlasParser.libGdx(frames, readText(description)));
	}
	
	public static function fromLibGdxPages(description:String, getPage:(image:String)->FlxGraphicAsset):FlxAtlasFrames
	{
		final text = readText(description);
		var result:Null<FlxAtlasFrames> = null;
		for (page in FlxAtlasParser.libGdxPages(text))
		{
			final frames = parse(LIBGDX, getPage(page), page + "\n" + text, (frames) -> FlxAtlasParser.libGdx(frames, text, page));
			if (frames == null)
				FlxG.log.warn('The page "$page" of the atlas has no image');
			else if (result == null)
				result = frames;
			else
				result.addAtlas(frames);
		}
		return result;
	}
	
	public static function fromTexturePackerPages(description:String, getPage:(image:String)->FlxGraphicAsset, useFrameDuration = false):FlxAtlasFrames
	{
		final text = readText(description);
		final data:Dynamic = FlxG.assets.parseJson(text);
		final pages:Array<Dynamic> = data.textures ?? [{image: data.meta?.image, frames: data.frames}];
		var result:Null<FlxAtlasFrames> = null;
		for (page in pages)
		{
			final image:String = page.image;
			final frames = parse(TEXTURE_PACKER_JSON, getPage(image), image + "\n" + text,
				(frames) -> FlxAtlasParser.texturePackerJson(frames, page, null, useFrameDuration));
			if (frames == null)
				FlxG.log.warn('The page "$image" of the atlas has no image');
			else if (result == null)
				result = frames;
			else
				result.addAtlas(frames);
		}
		return result;
	}
	
	/**
	 * Parsing method for Sparrow texture atlases
	 * (they can be generated with Shoebox http://renderhjs.net/shoebox/ for example).
	 *
	 * @param   source  The image source (can be `FlxGraphic`, `String` or `BitmapData`).
	 * @param   xml     Contents of the XML file with atlas description.
	 *                  Can be a path to the XML asset, an XML string, or an `Xml` object.
	 * @return  Newly created `FlxAtlasFrames` collection.
	 */
	public static function fromSparrow(source:FlxGraphicAsset, xml:FlxXmlAsset):FlxAtlasFrames
	{
		return parse(SPARROW, source, xml, function(frames)
		{
			if (!((xml : Dynamic) is String) || !FlxSparrowReader.read(frames, readText(cast xml)))
				FlxAtlasParser.sparrow(frames, xml.getXml());
		});
	}
	
	/**
	 * Parsing method for TexturePacker atlases in generic XML format.
	 *
	 * @param   source  The image source (can be `FlxGraphic`, `String` or `BitmapData`).
	 * @param   xml     Contents of the XML file with atlas description.
	 *                  Can be a path to the XML asset, an XML string, or an `Xml` object.
	 * @return  Newly created `FlxAtlasFrames` collection.
	 */
	public static function fromTexturePackerXml(source:FlxGraphicAsset, xml:FlxXmlAsset):FlxAtlasFrames
	{
		return parse(TEXTURE_PACKER_XML, source, xml, (frames) -> FlxAtlasParser.texturePackerXml(frames, xml.getXml()));
	}
	
	public static function fromCocos2d(source:FlxGraphicAsset, plist:FlxXmlAsset):FlxAtlasFrames
	{
		return parse(COCOS2D, source, plist, (frames) -> FlxAtlasParser.cocos2d(frames, plist.getXml()));
	}
	
	/**
	 * Parsing method for Sprite Sheet Packer atlases (http://spritesheetpacker.codeplex.com/).
	 *
	 * @param   Source        The image source (can be `FlxGraphic`, `String` or `BitmapData`).
	 * @param   Description   Contents of the file with atlas description.
	 *                        You can get it with `FlxG.assets.getText(path/to/description/file)`.
	 *                        Or you can just pass a path to the description file in the assets directory.
	 * @return  Newly created `FlxAtlasFrames` collection.
	 */
	public static function fromSpriteSheetPacker(Source:FlxGraphicAsset, Description:String):FlxAtlasFrames
	{
		return parse(SPRITE_SHEET_PACKER, Source, Description, (frames) -> FlxAtlasParser.spriteSheetPacker(frames, readText(Description)));
	}
	
	public static function fromText(source:FlxGraphicAsset, description:String):Null<FlxAtlasFrames>
	{
		return switch (FlxAtlasParser.detect(readText(description)))
		{
			case SPARROW: fromSparrow(source, description);
			case TEXTURE_PACKER_XML: fromTexturePackerXml(source, description);
			case TEXTURE_PACKER_JSON: fromTexturePackerJson(source, description);
			case ASEPRITE: fromAseprite(source, description);
			case LIBGDX: fromLibGdx(source, description);
			case SPRITE_SHEET_PACKER: fromSpriteSheetPacker(source, description);
			case COCOS2D: fromCocos2d(source, description);
			case UNKNOWN:
				FlxG.log.warn("Unknown atlas format");
				null;
		}
	}
	
	static function parse(format:FlxAtlasTextFormat, source:FlxGraphicAsset, description:Dynamic, read:FlxAtlasFrames->Void):Null<FlxAtlasFrames>
	{
		final graphic:FlxGraphic = FlxG.bitmap.add(source, false);
		if (graphic == null)
			return null;
			
		// No need to parse data again
		final id = describe(description);
		final existing = findParsed(graphic, id);
		if (existing != null)
			return existing;
			
		if (description == null)
			return null;
			
		final frames = new FlxAtlasFrames(graphic);
		frames.descriptionId = id;
		try
		{
			read(frames);
		}
		catch (e:haxe.Exception)
		{
			if (!FlxSafety.assetFailed(format, graphic.assetsKey ?? graphic.key, e))
			{
				graphic.getFramesCollections(FlxFrameCollectionType.ATLAS).remove(frames);
				throw e;
			}
		}
		
		return frames;
	}
	
	static function readText(pathOrText:String):String
	{
		return FlxAtlasParser.clean(FlxG.assets.exists(pathOrText) ? FlxG.assets.getTextUnsafe(pathOrText) : pathOrText);
	}
	
	static function describe(description:Dynamic):Null<String>
	{
		if (!(description is String))
			return null;
			
		final text:String = description;
		if (text.length < 260 && text.indexOf("\n") == -1 && text.indexOf("<") == -1 && text.indexOf("{") == -1)
			return 'path:$text';
			
		var hash:Int = 0x811C9DC5;
		for (i in 0...text.length)
			hash = (hash ^ StringTools.fastCodeAt(text, i)) * 0x01000193;
		return 'text:${text.length}:$hash';
	}
	
	static function findParsed(graphic:FlxGraphic, id:Null<String>):Null<FlxAtlasFrames>
	{
		final collections:Array<FlxAtlasFrames> = cast graphic.getFramesCollections(FlxFrameCollectionType.ATLAS);
		var other:Null<FlxAtlasFrames> = null;
		for (atlas in collections)
		{
			if (atlas.border == null || Math.round(atlas.border.x) != 0 || Math.round(atlas.border.y) != 0)
				continue;
			if (id != null && atlas.descriptionId == id)
				return atlas;
			if (other == null && (id == null || atlas.descriptionId == null || atlas.descriptionId.substr(0, 5) != id.substr(0, 5)))
				other = atlas;
		}
		return other;
	}
	
	/**
	 * Returns the `FlxAtlasFrame` of the specified `FlxGraphic` object.
	 *
	 * @param   graphic   `FlxGraphic` object to find the `FlxAtlasFrames` collection for.
	 * @return  `FlxAtlasFrames` collection for the specified `FlxGraphic` object
	 *          Could be `null` if `FlxGraphic` doesn't have it yet.
	 */
	public static function findFrame(graphic:FlxGraphic, ?border:FlxPoint):FlxAtlasFrames
	{
		if (border == null)
			return findFrameWithBorder(graphic, 0, 0);
			
		final result = findFrameWithBorder(graphic, Math.round(border.x), Math.round(border.y));
		border.putWeak();
		return result;
	}
	
	/**
	 * Returns the `FlxAtlasFrame` of the specified `FlxGraphic` object with the specified border.
	 *
	 * @param   graphic   `FlxGraphic` object to find the `FlxAtlasFrames` collection for.
	 * @return  `FlxAtlasFrames` collection for the specified `FlxGraphic` object
	 *          Could be `null` if `FlxGraphic` doesn't have it yet, or no atlas has the target border size.
	 */
	static function findFrameWithBorder(graphic:FlxGraphic, borderX:Int, borderY:Int):Null<FlxAtlasFrames> // TODO: Make public in next minor version (6.3.0)
	{
		final atlasFrames:Array<FlxAtlasFrames> = cast graphic.getFramesCollections(FlxFrameCollectionType.ATLAS);
		
		for (atlas in atlasFrames)
			if (Math.round(atlas.border.x) == borderX && Math.round(atlas.border.y) == borderY)
				return atlas;
				
		return null;
	}
	
	override public function addBorder(border:FlxPoint):FlxAtlasFrames
	{
		var resultBorder = FlxPoint.weak().add(this.border).add(border);
		var atlasFrames = FlxAtlasFrames.findFrame(parent, resultBorder);
		if (atlasFrames != null)
			return atlasFrames;
			
		atlasFrames = new FlxAtlasFrames(parent, resultBorder);
		
		for (frame in frames)
			atlasFrames.pushFrame(frame.setBorderTo(border));
			
		return atlasFrames;
	}
	
	/**
	 * Adds all of the frames from the specified collection
	 * 
	 * @param   collection     The frames to add. Note: calling destroy() on this collection
	 *                         after it has been added can cause crashes.
	 * @param   overwriteHash  If true, any new frames with matching names will replace old ones.
	 * 
	 * @since 5.3.0
	 */
	public function addAtlas(collection:FlxAtlasFrames, overwriteHash = false)
	{
		for (frame in collection.frames)
			pushFrame(frame, overwriteHash);
			
		useGraphic(collection.parent);
		for (graphic in collection.usedGraphics)
			useGraphic(graphic);
			
		return this;
	}
	
	function useGraphic(graphic:FlxGraphic):Void
	{
		if (graphic == null || graphic == parent || usedGraphics.contains(graphic))
			return;
		usedGraphics.push(graphic);
		graphic.incrementUseCount();
	}
	
	/**
	 * Creates a new `FlxAtlasFrames` instance with all the frames from this and the desired instance.
	 * 
	 * Note: Calling `destroy` on either of these graphics after concatenating them may cause crashes
	 * @param   collection     The other frames to add.
	 * @param   overwriteHash  If true, any new frames with matching names will replace old ones.
	 * 
	 * @since 5.3.0
	 */
	public function concat(collection:FlxAtlasFrames, overwriteHash = false)
	{
		final newCollection = new FlxAtlasFrames(parent);
		for (frame in frames)
			newCollection.pushFrame(frame.copyTo());
		for (frame in collection.frames)
			newCollection.pushFrame(frame.copyTo(), overwriteHash);
		for (graphic in [collection.parent].concat(usedGraphics).concat(collection.usedGraphics))
			newCollection.useGraphic(graphic);
		return newCollection;
	}
}

@:deprecated("Use TexturePackerAtlas instead") // 5.4.0
typedef TexturePackerObject = TexturePackerAtlas;

@:deprecated("Use TexturePackerAtlasFrame instead") // 5.4.0
typedef TexturePackerFrameData = TexturePackerAtlasFrame;

@:deprecated("Use AtlasRect instead") // 5.4.0
typedef TexturePackerFrameRect = AtlasRect;
