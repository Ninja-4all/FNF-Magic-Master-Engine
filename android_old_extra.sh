set -e

# Custom shaders written for desktop OpenGL crash on phones: use a plain pass-through shader instead
python3 - <<'PY'
p = 'source/FlxCustom.hx'
s = open(p, encoding='utf8').read()
a = s.index("if(options.fragmentsrc != null)")
b = s.index("super();", a)
block = s[a:b]
new = ("#if android\n"
       "        this.glFragmentSource += '\n"
       "            void main(){\n"
       "                gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);\n"
       "            }\n"
       "        ';\n"
       "        #else\n"
       "        " + block + "\n"
       "        #end\n"
       "        ")
s = s[:a] + new + s[b:]
open(p, 'w', encoding='utf8').write(s)
PY

# less log spam, plus memory and image-size markers
sed -i 's/^\(\s*\)trace("\[call\] " + Name + "\." + name);/\1if (name != "update") trace("[call] " + Name + "." + name);/' source/Script.hx
sed -i 's|^\(\tpublic static var directory:String = "";\)|\1\n\tpublic static var memFrames:Int = 0;|' source/AndroidStorage.hx
sed -i 's|^\(\t*\)extractAssets(base);|&\n\1openfl.Lib.current.stage.addEventListener(openfl.events.Event.ENTER_FRAME, function(_) { memFrames++; if (memFrames % 120 == 0) log("[mem] " + Std.int(cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576) + " MB used, " + Std.int(cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED) / 1048576) + " MB reserved"); });|' source/AndroidStorage.hx
sed -i 's|^\(\t\tgraphic.persist = true;\)|\t\ttrace("[img] " + file + " " + graphic.width + "x" + graphic.height);\n&|' source/SavedFiles.hx

# the mod's script asks Controls for the name of a key: add that function
cat > /tmp/ctl.txt <<'EOF'
	public function getTextFromControl(name:String):String
	{
		var action = ACTIONS[name];
		if (action == null) return name;
		for (input in action.inputs)
		{
			if (input.device == KEYBOARD)
			{
				var k:FlxKey = cast input.inputID;
				var s = FlxKey.toStringMap.get(k);
				if (s != null) return s;
			}
		}
		for (input in action.inputs)
		{
			if (input.device == GAMEPAD)
			{
				var b:FlxGamepadInputID = cast input.inputID;
				var s = FlxGamepadInputID.toStringMap.get(b);
				if (s != null) return s;
			}
		}
		return name;
	}

EOF
perl -0pi -e 'BEGIN{local $/; open F,"<","/tmp/ctl.txt"; $f=<F>; close F} s/(\tpublic function getStrumCheckers)/$f$1/' source/Controls.hx
