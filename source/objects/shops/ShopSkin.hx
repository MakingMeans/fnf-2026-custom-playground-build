package objects.shops;

import backend.Items;
import backend.Shops.ShopOwner;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.UndertaleUI;

/** Una frase del dueno de la tienda: el texto, la cara (cada dueno tiene las suyas) y, Femme, con que voz. */
typedef ShopLine =
{
	var text:String;
	@:optional var face:String;
	@:optional var after:String; // la cara cuando ya te has ganado su ayuda (sin ella, la de siempre)
	@:optional var voice:String;
}

/** Una fila de una lista. */
typedef ShopRow =
{
	var name:String;
	var price:String;                // '' si no es algo que se compre
	var text:String;                 // la ayuda de abajo
	var picture:String;              // el objeto, el traje o la maldicion ('curse:<id>'); '?' lo cerrado; null, nada
	var pick:Void->Void;
	@:optional var was:String;       // el precio normal, si este dueno pide otro
	@:optional var mood:Int;         // -1, le gusta (mas barato, o paga mas); 1, no le gusta
	@:optional var remark:String;    // lo que dice de ese precio
	@:optional var stars:Int;        // cerrado hasta tener ese star power
	@:optional var gray:Bool;        // no lo hace este dueno
	@:optional var facts:Array<Array<String>>; // datos sueltos: [rotulo, valor]
}

/** Lo que hay que dibujar en cada momento. */
typedef ShopView =
{
	var screen:String;               // 'talk' (hablando), 'main', 'buy', 'sell', 'pray', 'topics' (listas); 'ask', 'full' y 'duel' (preguntas)
	@:optional var rows:Array<ShopRow>;
	@:optional var row:Int;
	@:optional var top:Int;
	@:optional var title:String;     // preguntas: que se pregunta
	@:optional var name:String;      // y de que
	@:optional var picture:String;
	@:optional var options:Array<String>; // la de no y la de si
	@:optional var choice:Int;
	@:optional var price:String;
	@:optional var facts:Array<Array<String>>;
}

/**
 * El aspecto de una tienda: el fondo, el dueno, sus letras, su voz y como ensena las listas y las preguntas (24/12/2026; docs/specs/shops.md). La logica es
 * la misma para las cuatro (states/ShopState). Cada dueno tiene su clase: GasterSkin (la de siempre), FemmeSkin, TetolingSkin y PhanesSkin, con las medidas de
 * las maquetas que aprobo el usuario. Los dibujos los hace tools/build_shops.py.
 */
class ShopSkin extends FlxGroup
{
	/** Cuantas filas caben en su lista. */
	public var maxRows:Int = 5;
	/** Segundos por letra. */
	public var letterTime:Float = 0.045;
	/** Lo que se dice al abrir una lista se escribe con la lista ya abierta (Gaster no: su cuadro es la lista). */
	public var chatty:Bool = true;
	/** El menu y las preguntas van de lado. */
	public var sideways:Bool = true;

	var owner:ShopOwner;
	var page:FlxGroup;      // lo que cambia con cada pantalla
	var view:ShopView;
	var speech:FlxText;
	var full:String = '';

	public static function make(owner:ShopOwner):ShopSkin
	{
		return switch (owner.id)
		{
			case 'femme': new FemmeSkin(owner);
			case 'tetoling': new TetolingSkin(owner);
			case 'phanes': new PhanesSkin(owner);
			default: new GasterSkin(owner);
		}
	}

	function new(owner:ShopOwner)
	{
		super();
		this.owner = owner;
		page = new FlxGroup();
	}

	// ------------------------------------------------------------------ lo que hace cada uno
	/** Empieza una frase: la cara y el hueco del texto. */
	public function say(line:ShopLine)
	{
		full = line.text;
		if (speech != null) speech.text = '';
	}

	/** Lo que se lleva escrito de la frase. */
	public function type(shown:String)
		if (speech != null) speech.text = shown;

	/** Si en la pantalla de ahora hay sitio para lo que dice. */
	public function speaks():Bool
		return speech != null;

	/** Una letra. */
	public function voice() {}

	/** El dueno ya no esta. */
	public function desert() {}

	/** El centro del hueco donde ensena su key item (ShopState.showKeepsake). */
	public function keepsakeSpot():Array<Float>
		return [640, 330];

	/** Una pantalla entera. */
	public function open(view:ShopView)
	{
		this.view = view;
		clearPage();
	}

	/** El cursor se ha movido. */
	public function refresh()
		open(view);

	/** La ayuda de la fila elegida cambia sola (la de siempre y la del precio), donde no caben las dos. */
	public function hint(text:String) {}

	/** La EXP o las estrellas han cambiado. */
	public function wallet() {}

	public function sfx(name:String)
	{
		switch (name)
		{
			case 'move': FlxG.sound.play(Paths.sound('cards/move'), 0.7);
			case 'back': FlxG.sound.play(Paths.sound('overworld/back'), 0.7);
			case 'wrong': FlxG.sound.play(Paths.sound('overworld/wrong'));
			case 'sell': FlxG.sound.play(Paths.sound('s3k/register'));
			case 'pray': FlxG.sound.play(Paths.sound('danmaku/spell'), 0.7);
			default: FlxG.sound.play(Paths.sound('cards/equip'));
		}
	}

	/** Se va el jugador: lo que tenga que hacer antes del negro. */
	public function leave(done:Void->Void)
		done();

	// ------------------------------------------------------------------ piezas
	function clearPage()
	{
		page.forEach(piece -> piece.destroy());
		page.clear();
	}

	/** Un dibujo de su carpeta. Con ancho y alto, a ese tamano. */
	function art(group:FlxGroup, name:String, x:Float, y:Float, ?width:Float, ?height:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('shops/' + folder() + '/' + name));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		if (width != null)
		{
			spr.scale.set(width / spr.frameWidth, (height != null ? height : spr.frameHeight * width / spr.frameWidth) / spr.frameHeight);
			spr.updateHitbox();
		}
		group.add(spr);
		return spr;
	}

	function folder():String
		return owner.id;

	/** Un texto suelto: `y` es su mitad, y `x`, la izquierda ('l'), la mitad ('m') o la derecha ('r'). `most`: si es mas ancho, se achica. */
	function label(group:FlxGroup, x:Float, y:Float, content:String, font:String, size:Int, color:FlxColor, align:String = 'l', ?outline:FlxColor, border:Float = 0, most:Float = 0):FlxText
	{
		var txt:FlxText = new FlxText(0, 0, 0, content, size);
		while (true)
		{
			if (border > 0) txt.setFormat(Paths.font(font), size, color, align == 'm' ? CENTER : align == 'r' ? RIGHT : LEFT, FlxTextBorderStyle.OUTLINE, outline);
			else txt.setFormat(Paths.font(font), size, color, align == 'm' ? CENTER : align == 'r' ? RIGHT : LEFT);
			txt.borderSize = border;
			if (most <= 0 || txt.width <= most || size <= 14) break;
			size--;
		}
		txt.antialiasing = ClientPrefs.data.antialiasing;
		txt.scrollFactor.set();
		txt.setPosition(Math.round(align == 'l' ? x - 2 : align == 'm' ? x - txt.width / 2 : x - txt.width + 2), Math.round(y - txt.height / 2));
		group.add(txt);
		return txt;
	}

	/** Un parrafo, desde arriba: con ese ancho y esa separacion entre renglones. */
	function paragraph(group:FlxGroup, x:Float, y:Float, width:Float, content:String, font:String, size:Int, color:FlxColor, leading:Int = 0, center:Bool = false):FlxText
	{
		var txt:FlxText = new FlxText(x, y, width, content, size);
		txt.setFormat(Paths.font(font), size, color, center ? CENTER : LEFT);
		UndertaleUI.leading(txt, leading);
		txt.antialiasing = ClientPrefs.data.antialiasing;
		txt.scrollFactor.set();
		group.add(txt);
		return txt;
	}

	/** Un precio tachado: el texto y su raya. */
	function struck(group:FlxGroup, right:Float, y:Float, content:String, font:String, size:Int, color:FlxColor, line:FlxColor):FlxText
	{
		var txt:FlxText = label(group, right, y, content, font, size, color, 'r');
		var bar:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE, false, 'shop_bar');
		bar.color = line;
		bar.scale.set(txt.width, 2);
		bar.updateHitbox();
		bar.angle = -4;
		bar.scrollFactor.set();
		bar.setPosition(txt.x, y);
		group.add(bar);
		return txt;
	}

	/** El rango de lo que se ensena (backend/Ranks), centrado ahi. Lo que no tiene, nada. */
	function rank(group:FlxGroup, id:String, x:Float, y:Float, font:String, size:Int, border:Float = 3):FlxText
	{
		var tier:Int = backend.Ranks.of(id);
		return tier < 0 ? null : label(group, x, y, backend.Ranks.name(tier), font, size, backend.Ranks.COLORS[tier], 'm', FlxColor.BLACK, border);
	}

	/** El objeto, el traje o la maldicion de una fila, centrado ahi y sin pasar de ese alto. */
	function picture(group:FlxGroup, id:String, x:Float, y:Float, size:Float):FlxSprite
	{
		var spr:FlxSprite = pictureOf(id, size);
		if (spr == null) return null;
		spr.scrollFactor.set();
		spr.setPosition(Math.round(x - spr.width / 2), Math.round(y - spr.height / 2));
		group.add(spr);
		return spr;
	}

	public static function pictureOf(id:String, size:Float):FlxSprite
	{
		if (id == null || id == '?') return null;
		var pixel:Float = Math.max(1, Math.floor(size / 16));
		if (id.startsWith('curse:')) return objects.CurseEffects.icon(0, 0, id.substr(6), pixel);
		if (Items.info(id) != null || Items.keyInfo(id) != null || id == Items.STAR_SHARD) return UndertaleUI.item(0, 0, id, pixel);
		if (!id.startsWith('outfit_')) return UndertaleUI.card(0, 0, 'slot', Math.max(1, Math.floor(size / 48)));
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas('shops/outfits'); // en las tiendas, los de GPT; en el danmaku y al elegir traje, los de Touhou (el, 25 y 29/12/2026; tools/build_shops.py trajes)
		spr.animation.addByPrefix('idle', id.substr(7) + '_', 8, true);
		spr.animation.play('idle');
		spr.antialiasing = true;
		var k:Float = size * 1.25 / spr.frameHeight;
		spr.scale.set(k, k);
		spr.updateHitbox();
		return spr;
	}

	/** El color de un precio: normal, rebajado o subido. */
	function moodColor(row:ShopRow, normal:FlxColor, good:FlxColor, bad:FlxColor):FlxColor
		return row.mood == null || row.mood == 0 ? normal : row.mood < 0 ? good : bad;

	/** Cuanto se tarda en dar una vuelta por las caras de un atlas, a `fps`. */
	function pose(spr:FlxSprite, name:String, fps:Int = 12)
	{
		if (spr.animation.getByName(name) == null) spr.animation.addByPrefix(name, name + '0', fps, true);
		if (spr.animation.getByName(name) != null && (spr.animation.curAnim == null || spr.animation.curAnim.name != name)) spr.animation.play(name);
	}

	override function destroy()
	{
		super.destroy();
		view = null;
	}
}
