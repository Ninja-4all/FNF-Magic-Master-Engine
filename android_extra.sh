set -e

cat > source/utils/AndroidStorage.hx <<'EOF'
package utils;

import haxe.io.Path;
import lime.utils.Assets as LimeAssets;
import sys.FileSystem;
import sys.io.File;

class AndroidStorage
{
	public static inline var BUILD:String = "__STAMP__";
	public static var directory:String = "";

	public static function log(msg:String):Void
	{
		#if android
		if (directory == "") return;
		try
		{
			var f = File.append(directory + "/log.txt", false);
			f.writeString(msg + "\n");
			f.close();
		}
		catch (e:Dynamic) {}
		#end
	}

	public static function init():Void
	{
		#if android
		var base:String = "/storage/emulated/0/Android/media/com.yirius.magic";
		try
		{
			if (!FileSystem.exists(base + "/mods")) FileSystem.createDirectory(base + "/mods");
			if (!FileSystem.exists(base + "/mods/put_mods_here.txt")) File.saveContent(base + "/mods/put_mods_here.txt", "Put each mod folder inside this folder.");
			Sys.setCwd(base);
			directory = base;
			File.saveContent(base + "/log.txt", "log started\n");
			haxe.Log.trace = function(v:Dynamic, ?infos:haxe.PosInfos) { log((infos != null ? infos.fileName + ":" + infos.lineNumber + ": " : "") + Std.string(v)); };
			extractAssets(base);
		}
		catch (e:Dynamic)
		{
			trace("Could not use external storage: " + e);
		}
		#end
	}

	#if android
	static function extractAssets(base:String):Void
	{
		var stampFile:String = base + "/assets_stamp.txt";
		var overwrite:Bool = !(FileSystem.exists(stampFile) && File.getContent(stampFile) == BUILD);
		var count:Int = 0;

		@:privateAccess for (name => lib in LimeAssets.libraries)
		{
			var ids:Array<String> = lib.list(null);
			if (ids == null) continue;

			for (id in ids)
			{
				if (!StringTools.startsWith(id, "assets/")) continue;

				var target:String = base + "/" + id;
				try
				{
					if (!overwrite && FileSystem.exists(target)) continue;

					var bytes = lib.getBytes(id);
					if (bytes == null) continue;

					var dir:String = Path.directory(target);
					if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);

					File.saveBytes(target, bytes);
					count++;
					if (count % 200 == 0) log("[extract] " + count + " files");
				}
				catch (e:Dynamic)
				{
					log("[extract] skipped " + id + ": " + e);
				}
			}
		}

		File.saveContent(stampFile, BUILD);
		log("[extract] done: " + count + " files");
	}
	#end
}
EOF

sed -i "s/__STAMP__/$(date +%s)/" source/utils/AndroidStorage.hx

sed -i 's/^\(\s*\)if (!Paths.exists(file)) { return null; }/\1trace("[load] " + file);\n\1if (!Paths.exists(file)) { return null; }/' source/utils/Files.hx
sed -i '0,/^\toverride function create() {/s//\toverride function create() {\n\t\ttrace("[state] " + Type.getClassName(Type.getClass(this)));/' source/states/MusicBeatState.hx
sed -i 's/^\toverride public function create() {/\toverride public function create() {\n\t\ttrace("[PlayState] create start");/' source/states/PlayState.hx

sed -i 's/Paths.image("LOGO")/Paths.image("logo")/' source/states/MainMenuState.hx

cat > source/objects/scripts/ScriptInterp.hx <<'EOF'
package objects.scripts;

class ScriptInterp extends hscript.Interp
{
	public var scriptObject:Dynamic = null;

	override function resolve(id:String):Dynamic
	{
		var l = locals.get(id);
		if (l != null) return l.r;
		if (variables.exists(id)) return variables.get(id);

		if (scriptObject != null)
		{
			var v:Dynamic = Reflect.getProperty(scriptObject, id);
			if (v != null) return v;
		}

		return super.resolve(id);
	}

	public static function processImports(interp:hscript.Interp, script:String):String
	{
		var re = ~/^[ \t]*import[ \t]+([A-Za-z0-9_\.]+)[ \t\r]*;[ \t\r]*$/gm;
		return re.map(script, function(r:EReg):String
		{
			var path:String = r.matched(1);
			var short:String = path.substr(path.lastIndexOf(".") + 1);
			var cls:Dynamic = Type.resolveClass(path);
			if (cls == null) cls = Type.resolveEnum(path);
			if (cls != null) interp.variables.set(short, cls);
			return "";
		});
	}
}
EOF

sed -i 's/this\.program = parser\.parseString(script);/this.program = parser.parseString(objects.scripts.ScriptInterp.processImports(interp, script));/' source/objects/scripts/Script.hx
sed -i 's/return __parentObj;/return interp.scriptObject;/; s/return __parentObj = _parent;/return interp.scriptObject = _parent;/' source/objects/scripts/Script.hx
sed -i 's/new hscript\.Interp()/new objects.scripts.ScriptInterp()/' source/objects/scripts/Script.hx
sed -i 's/^\t\tgenerateSong();/\t\ttry { generateSong(); } catch (e:Dynamic) { trace("[gen] EXCEPTION: " + e + " " + haxe.CallStack.toString(haxe.CallStack.exceptionStack())); throw e; }/' source/states/PlayState.hx
sed -i 's|^\t\t//Loading Instrumental|\t\ttrace("[gen] instrumental");\n&|' source/states/PlayState.hx
sed -i 's|^\t\tsong_Length = inst.length;|&\n\t\ttrace("[gen] inst ok, length " + song_Length);|' source/states/PlayState.hx
sed -i 's|^\t\t//Loading Voices|\t\ttrace("[gen] voices");\n&|' source/states/PlayState.hx
sed -i 's|^\t\t//Loading Strumlines|\t\ttrace("[gen] strumlines");\n&|' source/states/PlayState.hx
sed -i 's|^\t\t\tnew_strum.load(song.strums\[i\]);|\t\t\ttrace("[gen] strum " + i);\n&|' source/states/PlayState.hx
sed -i 's|^\t\tif (Songs.players.length <= 0) { Songs.players = \[song.player\]; }|\t\ttrace("[gen] players");\n&|' source/states/PlayState.hx
sed -i 's|^\(\t*\)var strumCharacter:Character = stage.getCharacterById(song.strums\[i\].characters\[0\]);|&\n\1trace("[gen] character " + song.strums[i].characters[0] + " found: " + (strumCharacter != null));|' source/states/PlayState.hx
sed -i 's|^\t\t// Loading Events|\t\ttrace("[gen] events");\n&|' source/states/PlayState.hx
sed -i "s|^\t\tscripts.call('preload');|\t\ttrace(\"[gen] preload scripts\");\n&|" source/states/PlayState.hx
sed -i 's|^\t\tsongGenerated = true;|\t\ttrace("[gen] song generated");\n&|' source/states/PlayState.hx
cat > /tmp/modfile.txt <<'EOF'
	public static function modFile(modPath:String, file:String):String
	{
		var path:String = modPath + "/assets/" + file;
		#if sys
		if (FileSystem.exists(path)) return path;
		var alts:Array<String> = [];
		if (StringTools.startsWith(file, "data/")) alts.push(file.substr(5));
		if (StringTools.startsWith(file, "shared/images/")) alts.push(file.substr(14));
		if (StringTools.startsWith(file, "shared/data/")) alts.push(file.substr(12));
		for (a in alts)
		{
			var p:String = modPath + "/assets/" + a;
			if (FileSystem.exists(p)) return p;
		}
		#end
		return path;
	}

EOF
perl -0pi -e 'BEGIN{local $/; open F,"<","/tmp/modfile.txt"; $f=<F>; close F} s/(\tinline static function getForcedPath)/$f$1/' source/utils/Paths.hx
perl -0pi -e 's/path = \x27\$\{mod\.path\}\/assets\/\$file\x27;/path = modFile(mod.path, file);/g' source/utils/Paths.hx
