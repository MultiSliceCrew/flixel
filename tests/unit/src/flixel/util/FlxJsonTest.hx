package flixel.util;

import massive.munit.Assert;

class FlxJsonTest
{
	static function same(expected:Dynamic, actual:Dynamic, ?info:haxe.PosInfos):Void
	{
		if (!FlxJson.equals(expected, actual))
			Assert.fail('Expected ${haxe.Json.stringify(expected)} but was ${haxe.Json.stringify(actual)}', info);
	}

	@Test
	function testParseByHand()
	{
		same({a: 1, b: [1, 2]}, FlxJson.parse('// first\n{"a": 1, /* two */ "b": [1, 2,],}'));
		same({name: "it's", quote: "a \"b\""}, FlxJson.parse("{'name': 'it\\'s', 'quote': 'a \"b\"'}"));
		same({name: "x", other_1: true, list: [null, false]}, FlxJson.parse("{name: 'x', other_1 : true, list: [null, false]}"));
		same({"1": "a", "2": "b"}, FlxJson.parse('{1: "a", 2: "b"}'));
		same([0.5, 5, 5, -0.25, 255, -16, 1200], FlxJson.parse("[.5, 5., +5, -.25, 0xFF, -0x10, 1.2e3]"));
		same({url: "http://a.b/c", c: "/* no */"}, FlxJson.parse('{"url": "http://a.b/c", "c": "/* no */",}'));
		same([1e308, -1e308, null], FlxJson.parse("[Infinity, -Infinity, NaN]"));
		same({a: "line\nbreak\t"}, FlxJson.parse('{"a": "line\nbreak\t",}'));
		same([1], FlxJson.parse("\uFEFF[1,]"));
	}

	@Test
	function testBroken()
	{
		for (text in ["{", '{"a" 1}', "[1,,2]", '{"a": }', "[1 2]", "nothing", '{a: b}'])
			Assert.isNotNull(FlxJson.validate(text), text);
		Assert.areEqual(7, FlxJson.tryParse("{", 7));
		Assert.isNull(FlxJson.parse(null));
	}

	@Test
	function testPaths()
	{
		final data:Dynamic = {song: {notes: [{time: 1}, {time: 2}], name: "Bopeebo", hard: "yes", color: [255, 0, 128]}};
		Assert.areEqual(2, FlxJson.get(data, "song.notes[1].time"));
		Assert.areEqual(2, FlxJson.get(data, "song/notes/-1/time"));
		Assert.areEqual("no", FlxJson.get(data, "song.notes[2].time", "no"));
		Assert.areEqual("no", FlxJson.get(data, "song.notes.1st", "no"));
		Assert.isTrue(FlxJson.has(data, "song.notes[-1]"));
		Assert.isFalse(FlxJson.has(data, "song.notes[2]"));
		Assert.isFalse(FlxJson.has(data, "song.bpm"));
		Assert.isTrue(FlxJson.getBool(data, "song.hard"));
		Assert.areEqual(3, FlxJson.getInt(data, "song.speed", 3));
		FlxAssert.colorsEqual(0xFFFF0080, FlxJson.getColor(data, "song.color"));
	}

	@Test
	function testSetAndRemove()
	{
		var data:Dynamic = {};
		FlxJson.set(data, "songs.2hot.bpm", 160);
		same({songs: {"2hot": {bpm: 160}}}, data);
		data = {};
		FlxJson.set(data, "list[2].x", 1);
		same({list: [null, null, {x: 1}]}, data);
		FlxJson.set(data, "list[-1].x", 2);
		same({list: [null, null, {x: 2}]}, data);
		Assert.isTrue(FlxJson.remove(data, "list[-1]"));
		Assert.isFalse(FlxJson.remove(data, "list[5]"));
		same({list: [null, null]}, data);
		Assert.isTrue(FlxJson.remove(data, "list"));
		same({}, data);
	}

	@Test
	function testMerge()
	{
		final base = {a: 1, list: [1, 2], deep: {x: 1, y: 2}};
		same({a: 1, list: [0, 1, 2, 3], deep: {x: 5, y: 2}, b: true},
			FlxJson.merge(base, {list: {"$append": [3], "$prepend": [0]}, deep: {x: 5}, b: true}));
		same({a: 1, list: [9], deep: {z: 1}}, FlxJson.merge(base, {list: [9], deep: {"$replace": true, z: 1}}));
		same({list: [1, 2], deep: {x: 1, y: 2}}, FlxJson.merge(base, {"$delete": ["a"]}));
		same({a: 1, list: [1, 2], deep: {x: 1, y: 2}}, base);
	}

	@Test
	function testStringify()
	{
		Assert.areEqual('{"a":[1,{"c":null,"d":"\\""}],"b":{}}', FlxJson.stringify({b: {}, a: ([1, {d: '"', c: null}] : Array<Dynamic>)}));
		Assert.areEqual('{\n\t"a": [\n\t\t1\n\t]\n}', FlxJson.stringify({a: [1]}, "\t"));
	}
}
