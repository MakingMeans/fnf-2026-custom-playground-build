package objects;

import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;

/**
 * Lo que dice Raymond, letra a letra y con su pitido (24/12/2026): en un cuadro de Undertale con su nombre en una pestana o, sin cuadro,
 * en medio de lo negro. Tres tonos: normal, 'laugh' (rapido y agudo) y 'creepy' (lento y grave). Lo usan RaymondState y el game over
 * de Killbind. Los textos, en data/raymond/script.json.
 */
class RaymondDialogue extends FlxSpriteGroup
{
	public static inline final NAME_COLOR:FlxColor = 0xFFC4A0FF;
	static inline final SIZE:Int = 48;
	static inline final LINE_HEIGHT:Int = 52;
	static inline final VOLUME:Float = 0.9;

	/** La frase ya esta entera. */
	public var finished(default, null):Bool = true;
	/** El triangulo de «sigue», al acabar la frase. */
	public var arrow:Bool = true;

	/** Sin cuadro: el texto, pegado a la izquierda y arriba de su zona (bajo las vinetas de los finales); si no, en el centro. */
	public var corner:Bool = false;

	/** Mas aguda o mas grave que la de ella (las almas, cada una con la suya). */
	public var pitch:Float = 1;
	/** Otra voz: el sonido, desde que numero, hasta cual y el volumen (objects/FileActor.VOICES); null, la suya. */
	public var samples:Array<Dynamic> = null;

	var framed:Bool;
	var tab:FlxSprite;
	var tabText:FlxText;
	var star:FlxText;
	var body:FlxText;
	var arrowMark:FlxSprite;
	/** Su pitido, por turnos: uno nuevo no corta al anterior (como en Undertale). */
	var voices:Array<FlxSound> = [];
	var nextVoice:Int = 0;

	var left:Float;
	var top:Float;
	var boxHeight:Float;

	var full:String = '';
	var shown:Int = 0;
	var timer:Float = 0;
	var letters:Int = 0;
	var tone:String = '';
	var blink:Float = 0;

	/** `framed` false: sin cuadro, con el texto centrado en esa zona. `size`: la letra; con la pequena (32), el texto va mas pegado al marco. */
	public function new(x:Float, y:Float, width:Int, height:Int, framed:Bool = true, size:Int = SIZE)
	{
		super();
		this.framed = framed;
		left = x;
		top = y;
		boxHeight = height;
		scrollFactor.set();
		var small:Bool = size < SIZE;

		if (framed)
		{
			add(tab = new FlxSprite());
			add(tabText = UndertaleUI.text(x + 24, y - 44, 0, '', NAME_COLOR));
			add(UndertaleUI.box(x, y, width, height));
			add(star = UndertaleUI.text(x + (small ? 20 : 34), y + (small ? 18 : 24), 0, '*', FlxColor.WHITE, LEFT, size));
			setName('Raymond');
		}
		add(body = UndertaleUI.text(x + (!framed ? 0 : small ? 44 : 72), y + (small ? 18 : 24), width - (!framed ? 0 : small ? 62 : 108), '', FlxColor.WHITE, LEFT, size));

		// sin cuadro, debajo y en el centro, como el texto
		add(arrowMark = framed ? UndertaleUI.arrow(x + width - 46, y + height - 36) : UndertaleUI.arrow(x + width / 2 - 10, y + height + 24));

		for (i in 0...3)
		{
			var voice:FlxSound = new FlxSound().loadEmbedded(Paths.sound('raymond/talk'));
			voice.volume = VOLUME;
			voices.push(voice);
			FlxG.sound.list.add(voice);
		}
		empty();
	}

	/** El nombre de la pestana ('???' hasta que se presenta). */
	public function setName(name:String, color:FlxColor = NAME_COLOR)
	{
		tabText.text = name;
		tabText.color = color;
		var width:Int = Std.int(tabText.width) + 44;
		tab.loadGraphic(UndertaleUI.box(0, 0, width, 52).graphic);
		tab.setPosition(left, top - 46);
	}

	/** Sin decir quien es: ni pestana ni cara, solo su voz y todo del color de su nombre («La luz de casa»). */
	public function hideName()
	{
		for (spr in [tab, tabText]) remove(spr, true).destroy(); // ocultarla no basta: al ensenar el grupo se ve todo
		star.color = body.color = NAME_COLOR;
	}

	public function say(text:String, tone:String = '')
	{
		visible = true;
		this.tone = tone;
		full = wrap(text);
		shown = letters = 0;
		timer = 0;
		finished = false;
		body.text = '';
		if (framed) star.visible = true;
	}

	/** Nada en el cuadro. */
	public function empty()
	{
		full = '';
		body.text = '';
		finished = true;
		if (framed) star.visible = false;
	}

	/** Ensena la frase entera. */
	public function finish()
	{
		shown = full.length;
		body.text = full;
		finished = true;
	}

	/** Parte el texto en renglones de antemano: asi ninguna palabra salta de renglon mientras se escribe. */
	function wrap(text:String):String
	{
		if (!framed) body.x = left;
		body.text = text;
		var lines:Array<String> = [for (i in 0...body.textField.numLines) StringTools.rtrim(body.textField.getLineText(i))];
		if (corner) body.y = top;
		else if (!framed)
		{
			// centrado, pero quieto: las letras salen de izquierda a derecha
			body.x = left + (body.fieldWidth - body.textField.textWidth) / 2;
			body.y = top + (boxHeight - lines.length * LINE_HEIGHT) / 2;
		}
		return lines.join('\n');
	}

	/** Lo que tarda en decirse una frase entera. */
	public function duration():Float
	{
		var total:Float = 0;
		for (i in 0...full.length) total += delay(i);
		return total;
	}

	/** Segundos que pasan tras la letra `i`: mas al acabar una frase y algo mas en las comas. */
	function delay(i:Int):Float
	{
		return pause(full, i, tone == 'laugh' ? 0.032 : tone == 'creepy' ? 0.095 : 0.045);
	}

	/** Lo mismo con cualquier texto y a `letter` segundos por letra (lo usan tambien los cuadros de los eventos del mapa). */
	public static function pause(text:String, i:Int, letter:Float):Float
	{
		var end:Bool = i + 1 >= text.length || text.charAt(i + 1) == ' ' || text.charAt(i + 1) == '\n';
		if (!end) return letter;
		return letter * ('.!?'.indexOf(text.charAt(i)) > -1 ? 8 : text.charAt(i) == ',' ? 4 : 1);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		blink += elapsed;
		arrowMark.visible = arrow && finished && full != '' && UndertaleUI.blink(blink);
		if (finished) return;

		timer -= Math.min(elapsed, 0.1);
		var before:Int = shown;
		while (timer <= 0 && shown < full.length)
		{
			timer += delay(shown);
			if (isLetter(full.charCodeAt(shown)) && letters++ % 2 == 0) blip();
			shown++;
		}
		if (shown != before) body.text = full.substr(0, shown);
		if (shown >= full.length) finished = true;
	}

	public static inline function isLetter(code:Int):Bool
		return code >= 48 && code <= 57 || code >= 65 && code <= 90 || code >= 97 && code <= 122 || code >= 192;

	/** Suena una letra si y otra no. */
	function blip()
	{
		if (samples != null)
		{
			FlxG.sound.play(Paths.sound(samples[0] + FlxG.random.int(samples[1], samples[2])), samples[3]);
			return;
		}
		var voice:FlxSound = voices[nextVoice++ % voices.length];
		voice.pitch = pitch * (tone == 'laugh' ? 1.12 : tone == 'creepy' ? 0.8 : 1);
		voice.play(true);
	}

	override function destroy()
	{
		for (voice in voices)
		{
			FlxG.sound.list.remove(voice, true);
			voice.destroy();
		}
		voices = [];
		super.destroy();
	}
}
