package states.stages.objects;

import backend.Raymond;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.RaymondDialogue;
import objects.RaymondFace;
import objects.UndertaleUI;

/**
 * Raymond se mete en Unbeatable (el usuario, 30/12/2026): en el solo de BF, a un minuto del final, asoma por la izquierda con su cuadro de texto, se burla y va
 * echando encima las mecanicas del final, una por frase (el cuarto dato de cada frase de script.json: `static`, `ducks` y `drain`; UnbeatableExtra las enciende).
 * Las frases pasan solas, a la vez que la cancion: las manos estan en las flechas. No tapa las tuyas, que en ese tramo van en el centro.
 * Que grupo de frases toca lo sabe `pick`: la primera vez, si la ultima acabo mal, si ya se gano, o una de las de repetir.
 */
class RaymondTaunt extends FlxGroup
{
	static inline final BOX_X:Int = 22;
	static inline final BOX_Y:Int = 446;
	static inline final BOX_WIDTH:Int = 384;
	static inline final BOX_HEIGHT:Int = 184;
	static inline final HER_SCALE:Float = 0.62;
	static inline final FACE_AT:Float = 214;
	static inline final OUT:Float = -480;
	/** Lo que tarda en entrar antes de hablar. */
	static inline final ENTER:Float = 700;
	static inline final TAG_TIME:Float = 1.5;

	var play:PlayState;
	var lines:Array<RaymondLine>;
	var times:Array<Float>;
	var leaveAt:Float;
	var act:String->Void;

	var her:FlxSprite;
	var talk:RaymondDialogue;
	var said:Int = 0;
	var slide:Float = OUT;
	var gone:Float = -1;
	var clock:Float = 0;
	var tag:FlxText;
	var tagTime:Float = -1;

	/** `times`: cuando dice cada frase (ms de la cancion). `leave`: cuando se va. `act`: lo que manda cada una. */
	public function new(play:PlayState, lines:Array<RaymondLine>, times:Array<Float>, leave:Float, act:String->Void)
	{
		super();
		this.play = play;
		this.lines = lines;
		this.times = times;
		this.leaveAt = leave;
		this.act = act;
		cameras = [play.camOther];
		add(her = new FlxSprite());
		her.antialiasing = ClientPrefs.data.antialiasing;
		her.scrollFactor.set();
		add(talk = new RaymondDialogue(BOX_X, BOX_Y, BOX_WIDTH, BOX_HEIGHT, true, 32));
		talk.arrow = false; // no hay nada que pulsar
		talk.x = OUT;
		add(tag = UndertaleUI.text(0, 0, 0, '', UndertaleUI.YELLOW, CENTER, 64));
		tag.setBorderStyle(OUTLINE, FlxColor.BLACK, 4);
		tag.visible = false;
		for (line in lines) if (line.face != '') Paths.image('raymond/${line.face}');
		face(lines[0].face);
		place();
	}

	function face(name:String)
	{
		if (name == null || name == '') return;
		her.loadGraphic(Paths.image('raymond/$name'));
		var low:Array<Float> = RaymondFace.LOW.get(name);
		var size:Float = HER_SCALE * (low != null ? low[0] : 1);
		her.origin.set(0, 0);
		her.scale.set(size, size);
		faceX = RaymondFace.faceX(name) * size;
		herY = BOX_Y - 300;
		herY += RaymondFace.drop(name, herY, size, BOX_Y);
	}

	var faceX:Float = 0;
	var herY:Float = 0;

	function place()
	{
		her.setPosition(FACE_AT - faceX + slide, herY + Math.sin(clock * 2.2) * 2);
		talk.x = slide;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateTag(elapsed);
		if (!talk.exists) return;
		clock += elapsed;
		var now:Float = Conductor.songPosition;
		if (gone < 0)
		{
			if (now >= times[0] - ENTER) slide = FlxMath.lerp(0, slide, Math.exp(-elapsed * 9));
			if (said < lines.length && now >= times[said]) next();
			if (now >= leaveAt || play.endingSong)
			{
				gone = 0;
				talk.finish();
			}
		}
		else
		{
			// primero se borra ella y casi detras se va el cuadro, que siempre le tapa el corte
			gone += elapsed;
			her.alpha = Math.max(0, 1 - gone / 0.25);
			her.visible = her.alpha > 0;
			if (gone > 0.35) slide = OUT * FlxEase.backIn(Math.min(1, (gone - 0.35) / 0.35));
			if (gone > 0.75) talk.exists = her.exists = false;
		}
		place();
	}

	function next()
	{
		var line:RaymondLine = lines[said++];
		face(line.face);
		talk.say(Raymond.fill(line.text), line.tone);
		if (line.act != null && line.act != '') act(line.act);
	}

	/** Lo que acaba de encender, en grande sobre tus flechas: entra de golpe hacia dentro y se va subiendo. */
	public function announce(text:String, x:Float, y:Float)
	{
		tag.text = text;
		tag.setPosition(x - tag.width / 2, y);
		tag.visible = true;
		tagTime = 0;
		tagY = y;
		FlxG.sound.play(Paths.sound('raymond/snd_power'), 0.45);
	}

	var tagY:Float = 0;

	function updateTag(elapsed:Float)
	{
		if (tagTime < 0) return;
		tagTime += elapsed;
		var into:Float = Math.min(1, tagTime / 0.18), out:Float = FlxMath.bound((TAG_TIME - tagTime) / 0.3, 0, 1);
		var size:Float = 1.7 - 0.7 * FlxEase.quadOut(into);
		tag.scale.set(size, size);
		tag.alpha = Math.min(into, out);
		tag.y = tagY - 26 * (1 - out);
		if (tagTime < TAG_TIME) return;
		tagTime = -1;
		tag.visible = false;
	}

	// ------------------------------------------------------------------ que dice esta vez

	/** Como acabo la ultima vez que hablo aqui: `lost`, `won` o `left`; null, nunca ha hablado. */
	static function last():String
		return FlxG.save.data.raymondTaunt;

	/** Las frases de esta vez. */
	public static function pick():Array<RaymondLine>
	{
		var key:String = 'taunt_first';
		#if debug
		var args:Array<String> = Sys.args();
		if (args.contains('-taunt')) return Raymond.lines('taunt_' + args[args.indexOf('-taunt') + 1]);
		#end
		var times:Int = FlxG.save.data.raymondTaunts != null ? FlxG.save.data.raymondTaunts : 0;
		if (last() == 'won') key = 'taunt_won';
		else if (last() == 'lost') key = 'taunt_lost_' + (times % 2 + 1);
		else if (last() != null) key = 'taunt_again';
		return Raymond.lines(key);
	}

	/** Se apunta: al empezar a hablar, `left`; al morir despues, `lost`; al ganar, `won` (y ya se queda asi). */
	public static function remember(how:String)
	{
		if (Main.isTestRun()) return;
		if (how == 'left') FlxG.save.data.raymondTaunts = (FlxG.save.data.raymondTaunts != null ? FlxG.save.data.raymondTaunts : 0) + 1;
		if (last() != 'won') FlxG.save.data.raymondTaunt = how;
		FlxG.save.flush();
	}
}
