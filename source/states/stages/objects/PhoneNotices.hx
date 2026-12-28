package states.stages.objects;

import flixel.group.FlxSpriteGroup;

/**
 * Los avisos de movil de Rot for Clout (23/12/2026, W4): caen desde arriba (o desde abajo con downscroll), se quedan unos segundos sobre
 * las notas que llegan y se van. Nunca tapan las flechas. Siempre salen los mismos y a la misma hora; cuanto mas avanza la cancion, mas
 * seguidos y hasta dos a la vez. Con la carta o el bloque verde no sale ninguno (`PlayState.distractionsHidden`).
 */
@:access(states.PlayState)
class PhoneNotices
{
	/** Los textos: `Quien | mensaje`, y salen en ese orden. Los edita el usuario en `dialogos.bat` (24 y 27/12/2026). */
	static inline final FILE:String = 'data/rot_notices.json';
	static inline final STAY:Float = 2.6;
	static inline final FIRST:Float = 26;

	var play:PlayState;
	var cards:Array<Notice> = [];
	var times:Array<Float> = [];
	var next:Int = 0;
	var texts:Array<Array<String>> = [];

	public function new(play:PlayState)
	{
		this.play = play;
		for (line in (cast haxe.Json.parse(Paths.getTextFromFile(FILE)).notices : Array<String>))
		{
			var cut:Int = line.indexOf('|');
			if (cut > 0) texts.push([line.substr(0, cut).trim(), line.substr(cut + 1).trim()]);
		}
		Paths.sound('w4/notice');
		var time:Float = FIRST;
		var gap:Float = 11;
		while (time < 215)
		{
			times.push(time);
			time += gap;
			gap = Math.max(4.2, gap - 0.45);
		}
		for (i in 0...2)
		{
			var group:FlxSpriteGroup = new FlxSpriteGroup();
			group.add(new FlxSprite().loadGraphic(Paths.image('w4/notice')));
			var title:FlxText = new FlxText(84, 14, 390, '', 20);
			title.setFormat(Paths.font('vcr.ttf'), 20, 0xFF5A6070, LEFT);
			group.add(title);
			var body:FlxText = new FlxText(84, 40, 396, '', 22);
			body.setFormat(Paths.font('vcr.ttf'), 22, 0xFF15171F, LEFT);
			group.add(body);
			group.cameras = [play.camOther];
			group.visible = false;
			play.add(group);
			cards.push({group: group, title: title, body: body, time: -1});
		}
	}

	public function update(elapsed:Float)
	{
		var pos:Float = Conductor.songPosition / 1000;
		var hidden:Bool = play.distractionsHidden();
		while (texts.length > 0 && next < times.length && pos >= times[next])
		{
			var text:Array<String> = texts[next % texts.length];
			var card:Notice = cards[next % 2];
			if (!hidden && pos - times[next] < 1 && !play.isDead && !play.endingSong)
			{
				card.time = 0;
				card.title.text = text[0];
				card.body.text = text[1];
				FlxG.sound.play(Paths.sound('w4/notice'), 0.5);
			}
			next++;
		}
		var down:Bool = ClientPrefs.data.downScroll;
		for (i => card in cards)
		{
			card.group.visible = card.time >= 0;
			if (card.time < 0) continue;
			card.time += elapsed;
			if (hidden) card.time = Math.max(card.time, STAY); // el bloque verde los quita
			var slide:Float = card.time < 0.3 ? FlxEase.backOut(card.time / 0.3) : (card.time > STAY ? 1 - FlxEase.quadIn(Math.min(1, (card.time - STAY) / 0.25)) : 1);
			// debajo de las flechas, no encima
			var y:Float = 250 + i * 118;
			var from:Float = -130;
			if (down)
			{
				y = FlxG.height - y - 104;
				from = FlxG.height + 20;
			}
			card.group.setPosition((FlxG.width - 500) / 2, from + (y - from) * slide);
			if (card.time > STAY + 0.25) card.time = -1;
		}
	}
}

private typedef Notice =
{
	var group:FlxSpriteGroup;
	var title:FlxText;
	var body:FlxText;
	var time:Float; // -1: guardado
}
