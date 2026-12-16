set -e

cat > source/utils/AndroidStorage.hx <<'EOF'
package utils;

import sys.FileSystem;
import sys.io.File;

class AndroidStorage
{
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
		}
		catch (e:Dynamic)
		{
			trace("Could not use external storage: " + e);
		}
		#end
	}
}
EOF

sed -i 's/^\(\s*\)if (!Paths.exists(file)) { return null; }/\1trace("[load] " + file);\n\1if (!Paths.exists(file)) { return null; }/' source/utils/Files.hx
sed -i '0,/^\toverride function create() {/s//\toverride function create() {\n\t\ttrace("[state] " + Type.getClassName(Type.getClass(this)));/' source/states/MusicBeatState.hx
sed -i 's/^\toverride public function create() {/\toverride public function create() {\n\t\ttrace("[PlayState] create start");/' source/states/PlayState.hx
