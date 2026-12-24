package objects.danmaku;

import backend.DanmakuData;
import backend.DanmakuKeys;
import flixel.FlxCamera;
import flixel.group.FlxSpriteGroup;
import flixel.system.FlxAssets.FlxShader;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;

/**
 * Piezas de los menus del danmaku al estilo de Touhou 11 (23/12/2026, maquetas 01A y 02A elegidas por el usuario): elegir nivel (ExtrasState) y elegir
 * jugable y traje (DanmakuSelectState). Los rotulos, las tarjetas y las sombras son imagenes (`images/danmaku/menu/`, `tools/ports/th11_menus.py`);
 * lo que cambia (records, teclas) se escribe con las letras del HUD de la partida.
 */
class DmMenu
{
	public static inline final FONT:String = 'touhou-biolinum.otf';
	public static inline final DIGITS:String = 'touhou-digits.ttf'; // solo 0-9 , . / : + - s
	public static inline final SMALL:String = 'touhou-small.ttf';
	public static inline final GOLD:FlxColor = 0xFFFFE060;
	public static inline final LABEL:FlxColor = 0xFFC8C8E4;

	/** Lo que apunta el script de un castillo: `face` (la cara de la jefa en el menu), `on`, `off` y `sub` (anchos del nombre y del lema en su tarjeta). */
	public static function castle(id:String):Dynamic
		return Reflect.field(Reflect.field(DanmakuData.load('menu'), 'castles'), id);

	/** La caja del dibujo dentro de su lienzo, [x, y, ancho, alto], y si viene cortado por la izquierda y por arriba (0 o 1): `suwako/happy`. Null si no esta. */
	public static function box(key:String):Array<Float>
		return Reflect.field(Reflect.field(DanmakuData.load('menu'), 'boxes'), key);

	public static function image(name:String, x:Float, y:Float, scale:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('danmaku/menu/$name'));
		spr.antialiasing = true;
		if (scale != 1)
		{
			spr.scale.set(scale, scale);
			spr.updateHitbox();
		}
		return spr;
	}

	/** Un texto colocado por su linea de base (`y`), como en las maquetas; `align` dice a que lado de `x` cae. */
	public static function text(x:Float, y:Float, str:String, size:Int, color:FlxColor = FlxColor.WHITE, align:FlxTextAlign = LEFT, ?font:String):FlxText
	{
		var t:FlxText = new FlxText(0, 0, 0, str, size);
		t.setFormat(Paths.font(font == null ? FONT : font), size, color, LEFT, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.borderSize = 2;
		t.antialiasing = true;
		put(t, x, y, align);
		return t;
	}

	public static function put(t:FlxText, x:Float, y:Float, align:FlxTextAlign = LEFT)
	{
		// el campo de texto deja 2 px alrededor: la base cae a 2 + ascendente del borde de arriba
		t.y = y - 2 - (t.text.length > 0 ? t.textField.getLineMetrics(0).ascent : t.size);
		t.x = x - 2 - switch (align)
		{
			case RIGHT: t.textField.textWidth;
			case CENTER: t.textField.textWidth / 2;
			default: 0;
		}
	}

	/** Las cinco estrellas de la velocidad. */
	public static function stars(group:FlxSpriteGroup, x:Float, y:Float, on:Int, step:Float = 30)
	{
		for (i in 0...5)
		{
			var s:FlxSprite = image(i < on ? 'star_on' : 'star_dim', 0, 0);
			s.setPosition(x + i * step - s.width / 2, y - s.height / 2);
			group.add(s);
		}
	}
}

/** La tela de los menus de Touhou 11, del color de cada castillo: al cambiar de uno a otro el color gira despacio. Sigue por donde iba al pasar de una pantalla a la otra. */
class DmCloth extends FlxSprite
{
	static var hue:Float = 0;
	static var sat:Float = 1;
	var toHue:Float = 0;
	var toSat:Float = 1;
	var tintShader:ClothShader = new ClothShader();

	public function new()
	{
		super();
		loadGraphic(Paths.image('danmaku/menu/cloth')); // 640x480, a x2
		scale.set(2, 2);
		updateHitbox();
		antialiasing = true;
		moves = false;
		shader = tintShader;
		apply();
	}

	public function tint(color:FlxColor, now:Bool = false)
	{
		toHue = color.hue / 360;
		toSat = FlxMath.bound(0.35 + color.saturation, 0.25, 1.05) / 1.05;
		if (!now) return;
		hue = toHue;
		sat = toSat;
		apply();
	}

	function apply()
	{
		tintShader.hue.value = [hue];
		tintShader.sat.value = [sat];
		// se mece muy despacio de arriba abajo (sobran 240 px); por el reloj del juego, para que no salte al cambiar de pantalla
		y = -120 + 70 * Math.sin(FlxG.game.ticks / 1000 * 0.12);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		var t:Float = Math.min(1, elapsed * 5);
		var way:Float = toHue - hue;
		if (way > 0.5) way -= 1;
		else if (way < -0.5) way += 1; // por el lado corto del circulo
		hue += way * t;
		hue -= Math.floor(hue);
		sat += (toSat - sat) * t;
		apply();
	}
}

private class ClothShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float hue;
		uniform float sat;

		vec3 toHsv(vec3 c)
		{
			vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
			vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
			vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
			float d = q.x - min(q.w, q.y);
			float e = 1.0e-10;
			return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
		}

		vec3 toRgb(vec3 c)
		{
			vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
			vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
			return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
		}

		void main()
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			vec3 hsv = toHsv(color.rgb);
			hsv.x = fract(hsv.x + hue);
			hsv.y = clamp(hsv.y * sat, 0.0, 1.0);
			gl_FragColor = vec4(toRgb(hsv), color.a);
		}
	')
	public function new()
	{
		super();
	}
}

/** Un retrato grande con su sombra, colocado por la caja de su dibujo (cada cara tiene un lienzo distinto) y no por la de la imagen. */
class DmFigure extends FlxSpriteGroup
{
	public var pic:FlxSprite;
	var shade:FlxSprite;
	var key:String = null;
	/** Lo que mide a lo ancho el dibujo, ya a su tamano. */
	public var wide(default, null):Float = 0;
	var look:FigureShader = new FigureShader();
	var shadeLook:FigureShader = new FigureShader();

	public function new()
	{
		super();
		shade = new FlxSprite();
		pic = new FlxSprite();
		add(shade);
		add(pic);
		pic.shader = look;
		shade.shader = shadeLook;
	}

	/** `key`: de `DanmakuData.portrait`. `h`: lo que mide de alto el dibujo. Devuelve false si ya era esa. */
	public function show(key:String, h:Float):Bool
	{
		if (key == null) key = '';
		if (key == this.key) return false;
		this.key = key;
		pic.visible = shade.visible = key != '';
		if (key == '') return true;
		var parts:Array<String> = key.split('/');
		// los trajes de color tienen la misma silueta que los de siempre
		var box:Array<Float> = DmMenu.box(parts[parts.length - 2].split('_')[0] + '/' + parts[parts.length - 1]);
		for (spr in [shade, pic])
		{
			spr.loadGraphic(Paths.image(key));
			spr.antialiasing = DanmakuData.isStanding(key);
			var b:Array<Float> = box != null ? box : [0, 0, spr.frameWidth, spr.frameHeight];
			var s:Float = h / b[3];
			spr.scale.set(s, s);
			spr.updateHitbox();
			spr.setPosition(x - b[0] * s, y - b[1] * s);
			wide = b[2] * s;
		}
		// en los dialogos ese borde cae fuera de la pantalla; aqui se veria el corte
		for (l in [look, shadeLook]) l.cut.value = [box != null ? box[4] * 0.16 : 0, box != null ? box[5] * 0.16 : 0];
		shade.color = FlxColor.BLACK;
		shade.alpha = 0.5 * alpha;
		shade.x += 10;
		shade.y += 10;
		return true;
	}

	/** Un traje sin comprar: en gris y a oscuras. */
	public function locked(on:Bool)
		look.gray.value = [on ? 1 : 0];
}

/** El retrato: `cut` (parte de la izquierda y de arriba que se funde, 0 a 1) y `gray` (1: en gris y a oscuras). */
private class FigureShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform vec2 cut;
		uniform float gray;

		void main()
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			color.rgb = mix(color.rgb, vec3(max(color.r, max(color.g, color.b)) * 0.45), gray);
			float keep = 1.0;
			if (cut.x > 0.0) keep *= smoothstep(0.0, cut.x, openfl_TextureCoordv.x);
			if (cut.y > 0.0) keep *= smoothstep(0.0, cut.y, openfl_TextureCoordv.y);
			gl_FragColor = color * keep;
		}
	')
	public function new()
	{
		super();
		cut.value = [0, 0];
		gray.value = [0];
	}
}

/** La leyenda de abajo: la tecla (o el boton) en dorado y lo que hace. Se reescribe sola si se pasa de teclado a mando o al reves. */
class DmLegend extends FlxSpriteGroup
{
	/** [tecla, verbo]. La tecla: `ud` y `lr` son las flechas; `ok` y `no`, las que aceptan y vuelven; `focus`, la de ir despacio. */
	public var items(default, set):Array<Array<String>>;
	var texts:Array<FlxText> = [];
	var baseX:Float;
	var baseY:Float;
	var max:Float;
	var center:Bool;
	var usedPad:Bool = false;

	/** `x`: su borde izquierdo o, con `center`, su centro. `max`: lo mas ancha que puede ser. */
	public function new(x:Float, y:Float, max:Float, center:Bool, items:Array<Array<String>>)
	{
		super();
		baseX = x;
		baseY = y;
		this.max = max;
		this.center = center;
		this.items = items;
	}

	function set_items(v:Array<Array<String>>):Array<Array<String>>
	{
		items = v;
		write();
		return v;
	}

	static function keyName(key:String):String
		return switch (key)
		{
			case 'ud': DanmakuKeys.pad() ? 'D-PAD' : 'UP / DOWN';
			case 'lr': DanmakuKeys.pad() ? 'D-PAD' : 'LEFT / RIGHT';
			case 'ok': DanmakuKeys.accept();
			case 'no': DanmakuKeys.back();
			case 'focus': DanmakuKeys.one('dm_focus');
			default: key;
		}

	function write()
	{
		usedPad = DanmakuKeys.pad();
		for (t in texts)
		{
			remove(t, true);
			t.destroy();
		}
		texts = [];
		var widths:Array<Float> = [];
		var total:Float = 0;
		for (i in items)
		{
			var k:FlxText = DmMenu.text(0, 0, keyName(i[0]), 20, DmMenu.GOLD, LEFT, DmMenu.SMALL);
			var v:FlxText = DmMenu.text(0, 0, i[1], 26);
			texts.push(k);
			texts.push(v);
			widths.push(k.textField.textWidth);
			widths.push(v.textField.textWidth);
			total += k.textField.textWidth + v.textField.textWidth + 12;
		}
		var gap:Float = Math.min(center ? 46 : 30, (max - total) / Math.max(1, items.length - 1));
		var at:Float = center ? baseX - (total + gap * (items.length - 1)) / 2 : baseX;
		for (n in 0...texts.length)
		{
			DmMenu.put(texts[n], at - x, baseY - y - (n % 2 == 0 ? 1 : 0));
			at += widths[n] + (n % 2 == 0 ? 12 : gap);
			add(texts[n]);
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (DanmakuKeys.pad() != usedPad) write();
	}
}
