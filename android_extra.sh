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
