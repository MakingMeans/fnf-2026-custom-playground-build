package objects.events;

import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import objects.shops.TetolingSkin;

/**
 * El cuadro de quien habla en un evento del mapa, letra a letra y con su voz: 'phanes' (el de Undertale, con su cara), 'femme' (solo su
 * panel y su letra: sus dibujos desentonan con el pixel art, decision del usuario) o 'teto' (el globo de su tienda, y ella asomada con otro
 * traje al azar en cada cuadro).
 */
class EventSpeech extends FlxSpriteGroup
{
	static inline final LETTER:Float = 0.045;

	public var finished(default, null):Bool = true;

	var kind:String;
	var body:FlxText;
	var mark:FlxSprite;
	var teto:FlxSprite;
	/** Sus voces, y cada cuantas letras suena una. */
	var voices:Array<String>;
	var every:Int = 2;

	var full:String = '';
	var shown:Int = 0;
	var letters:Int = 0;
	var timer:Float = 0;
	var blink:Float = 0;

	public function new(kind:String, camera:FlxCamera)
	{
		super();
		this.kind = kind;
		cameras = [camera];
		visible = false;
		switch (kind)
		{
			case 'femme':
				every = 3;
				voices = [for (i in 0...4) 'shops/femme/voice_a$i'];
				picture('shops/femme/panel_talk', 206, 462, 868, 238);
				var serif:String = Paths.font('femme-serif.ttf');
				var name:FlxText = new FlxText(256, 476, 0, 'Infemme', 34);
				name.setFormat(serif, 34, 0xFFF08CAA);
				add(name);
				body = new FlxText(256, 534, 770, '', 40);
				body.setFormat(serif, 40, FlxColor.WHITE);
				UndertaleUI.leading(body, 4);
				body.antialiasing = name.antialiasing = ClientPrefs.data.antialiasing;
				add(mark = UndertaleUI.arrow(1016, 652));
				mark.color = 0xFFF08CAA;
			case 'teto':
				voices = [for (i in 0...4) 'shops/tetoling/voice$i'];
				add(teto = new FlxSprite());
				teto.antialiasing = ClientPrefs.data.antialiasing;
				picture('shops/tetoling/bubble', 290, 432, 832, 272);
				body = new FlxText(478, 474, 590, '', 40);
				body.setFormat(Paths.font(TetolingSkin.FONT), 40, TetolingSkin.INK);
				UndertaleUI.leading(body, 4);
				body.antialiasing = ClientPrefs.data.antialiasing;
				add(mark = UndertaleUI.arrow(1056, 652));
				mark.color = TetolingSkin.RED;
			default:
				voices = [for (i in 0...4) 'shops/phanes/voice$i'];
				add(UndertaleUI.box(240, 508, 800, 176));
				var face:FlxSprite = new FlxSprite();
				face.frames = Paths.getSparrowAtlas('shops/phanes/phanes');
				face.animation.addByPrefix('worried', 'worried', 8, true);
				face.animation.play('worried');
				face.antialiasing = ClientPrefs.data.antialiasing;
				// su recorte dentro del fotograma de 1280x720, a 128 px de alto
				var size:Float = 128 / face.frame.frame.height;
				face.origin.set(0, 0);
				face.scale.set(size, size);
				face.setPosition(264 - face.frame.offset.x * size, 532 - face.frame.offset.y * size);
				add(face);
				var left:Float = 264 + face.frame.frame.width * size + 24;
				add(body = UndertaleUI.text(left, 530, 1004 - left, '', FlxColor.WHITE, LEFT, 48));
				add(mark = UndertaleUI.arrow(994, 648));
		}
		if (!members.contains(body)) insert(members.indexOf(mark), body);
		scrollFactor.set();
	}

	function picture(image:String, x:Float, y:Float, width:Int, height:Int)
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(image));
		spr.setGraphicSize(width, height);
		spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
	}

	public function say(text:String)
	{
		if (teto != null) TetolingSkin.wear(teto, TetolingSkin.another(), 210, 716, 343);
		visible = true;
		// los renglones, partidos de antemano: ninguna palabra salta mientras se escribe
		body.text = text;
		full = [for (i in 0...body.textField.numLines) StringTools.rtrim(body.textField.getLineText(i))].join('\n');
		body.text = '';
		shown = letters = 0;
		timer = 0;
		finished = false;
	}

	public function finish()
	{
		shown = full.length;
		body.text = full;
		finished = true;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		blink += elapsed;
		mark.visible = visible && finished && UndertaleUI.blink(blink);
		if (finished) return;

		timer -= Math.min(elapsed, 0.1);
		var before:Int = shown;
		while (timer <= 0 && shown < full.length)
		{
			timer += RaymondDialogue.pause(full, shown, LETTER);
			if (RaymondDialogue.isLetter(full.charCodeAt(shown)) && letters++ % every == 0)
				FlxG.sound.play(Paths.sound(FlxG.random.getObject(voices)), 0.7);
			shown++;
		}
		if (shown != before) body.text = full.substr(0, shown);
		if (shown >= full.length) finished = true;
	}
}
