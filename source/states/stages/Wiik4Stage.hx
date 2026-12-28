package states.stages;

import flixel.text.FlxText;
import objects.Note;
import states.stages.objects.SakuyaNotes;

/**
 * Night of Nights (Classic) (FNF 2024 Copy-Paste, Psych 0.7.2h; tools/ports/copy_paste.py), escenario "wiik4": Sakuya sobre
 * unas rocas que flotan en el mar de noche. Las capas van en stages/wiik4.json; aqui, lo que hacian sus scripts:
 *  - wiik4.lua y aaa.lua: las dos rocas sueltas suben y bajan 100 px, y cada nota de Sakuya quita vida (0,009 si queda mas
 *    de 0,1 y otros 0,003 si queda mas de 0,4).
 *  - INTRO.lua: el rotulo "A classic - Night Of Nights" entra por la derecha al empezar la musica y se va a los 5 s.
 *  - Evento badapplelol (fondo blanco y todos en negro).
 *  - Los relojes de Sakuya (26/12/2026, pedidos por el usuario; en el mod no los hay): diez de las flechas del chart, y la parada del
 *    tiempo de las otras tres (objects/SakuyaNotes). Aqui el cuchillo quita menos, que la vida ya anda baja por lo que quita ella.
 *  - El texto del combo y los eventos Set Cam Zoom y Cinematics son los de CopyPasteStage.
 * Cambio respecto al mod: al volver de badapplelol, la barra de vida recupera sus dos colores (en el mod se quedaba blanca
 * entera hasta el final, porque tenia de blanco las dos mitades).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class Wiik4Stage extends CopyPasteStage
{
	static inline final KEY:String = 'copy-paste';
	static inline final KNIFE_HURT:Float = 0.4;

	var rocks:Array<FlxSprite>;
	var rocksY:Array<Float>;
	var white:FlxSprite;
	var banner:FlxSprite;
	var bannerText:FlxText;
	var tints:Array<FlxTween>;
	var sakuya:SakuyaNotes;
	/** Lo que llevan las rocas de retraso por el tiempo parado, en ms. */
	var lost:Float;

	override function create()
	{
		super.create();
		tints = [];
		play.songCard = false; // el rotulo es el del mod
		lost = 0;
		substates.GameOverSubstate.endSoundName = 'touhou-funkin/retry'; // Sakuya da la vuelta al reloj, como en las otras tres
		useCinematics();
	}

	override function createPost()
	{
		super.createPost();
		sakuya = new SakuyaNotes([], KNIFE_HURT, 0.08);
		rocks = [for (name in ['rightrock', 'leftrock']) play.variables.get(name)];
		// en el JSON van recortadas: lo que suman a la y del mod (600)
		rocksY = [for (rock in rocks) rock.y - 600];
		moveRocks();

		white = new FlxSprite(-100, -100).makeGraphic(1, 1, FlxColor.WHITE);
		white.scale.set(5000, 5000);
		white.updateHitbox();
		white.scrollFactor.set();
		white.alpha = 0;
		insert(members.indexOf(gfGroup), white);

		banner = new FlxSprite(1400, 450).loadGraphic(Paths.image('$KEY/musicBar'));
		bannerText = new FlxText(1400, 450, 0, 'A classic - Night Of Nights', 40);
		bannerText.setFormat(Paths.font('copypaste-comic.ttf'), 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		bannerText.borderSize = 2;
		for (spr in [banner, bannerText])
		{
			spr.alpha = 0.7;
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [camOther];
			add(spr);
		}

		useComboText();
	}

	override function startSong()
	{
		super.startSong();
		slideBanner(550, 1);
		new FlxTimer().start(5, function(_) slideBanner(1300, 1.5));
	}

	function slideBanner(x:Float, time:Float)
	{
		FlxTween.tween(banner, {x: x}, time, {ease: FlxEase.circInOut});
		FlxTween.tween(bannerText, {x: x + 80}, time, {ease: FlxEase.circInOut});
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		sakuya.update();
		if (play.paused) return;
		if (sakuya.stopped) lost += elapsed * 1000;
		else moveRocks();
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		sakuya.hit(note);
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		sakuya.miss(note);
	}

	override function destroy()
	{
		if (sakuya != null) sakuya.destroy();
		super.destroy();
	}

	function moveRocks()
	{
		var beat:Float = (Conductor.songPosition - lost) / 5000 * (Conductor.bpm / 60);
		for (i => rock in rocks) rock.y = rocksY[i] + 200 + 100 * Math.sin(beat * Math.PI);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName == 'badapplelol') silhouettes(value1 == 'a', flValue2 == null ? 0.5 : flValue2);
	}

	function silhouettes(on:Bool, time:Float)
	{
		for (tween in tints) tween.cancel();
		tints = [FlxTween.tween(white, {alpha: on ? 1 : 0}, time)];
		for (spr in ([boyfriend, dad, gf, play.iconP1, play.iconP2] : Array<FlxSprite>))
			if (spr != null) tint(spr, on ? FlxColor.BLACK : FlxColor.WHITE, time);
		// la barra lleva los colores de los dos en sus mitades
		tint(play.healthBar.leftBar, on ? FlxColor.BLACK : barColor(dad), time);
		tint(play.healthBar.rightBar, on ? FlxColor.BLACK : barColor(boyfriend), time);
	}

	function tint(spr:FlxSprite, to:FlxColor, time:Float)
		tints.push(FlxTween.color(spr, time, spr.color, to));

	static inline function barColor(char:objects.Character):FlxColor
		return FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);

	override function opponentNoteHit(note:Note)
	{
		if (play.health > 0.4) play.drainHealth(0.003);
		if (play.health > 0.1) play.drainHealth(0.009);
	}
}
