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
