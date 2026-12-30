package states.stages;

import flixel.text.FlxText;
import objects.Note;
import openfl.display.BlendMode;
import states.stages.objects.CinemaBars;
import states.stages.objects.SakuyaNotes;
import substates.GameOverSubstate;
import substates.PauseSubState;

/**
 * Touhou Funkin' (mod de Psych 0.5.2h, carpeta mods/flowering), escenario "touhou-mansion": Lunadial, Flowering Night,
 * Night of Nights y Scarlet. El escenario en si (la mansion, la barandilla y los cuatro que bailan) va en
 * stages/touhou-mansion.json ("objects"); aqui va lo que hacian sus scripts (tools/ports/touhou_funkin.py):
 *  - Middlescroll: su script.lua lo activaba en las opciones y lo devolvia al salir. Aqui se pone solo mientras
 *    existe la cancion (create/destroy) y nunca se guarda: al salir, al reintentar o al abrir las opciones desde la
 *    pausa, PlayState se destruye antes y las opciones vuelven a lo que tenia el jugador.
 *  - Notas del mod (custom_notetypes): Knife, Red y Clock, y la parada del tiempo, en objects/SakuyaNotes (las comparte con
 *    la Classic). Aqui, la de Flandre (no tocarla: si se toca, un fallo, -700, -0,85 y BF dolido). Con sus texturas y sonidos.
 *  - Evento Invert: personajes en modo ADD y BF congelado (idle "-frozen", que no existe) hasta el siguiente. El
 *    destello del mod es 'fffff' (5 cifras): Psych 0.5 lo leia como 0x0FFFFFFF, casi transparente; se deja igual.
 *  - De la casa (30/12/2026, pedido por el usuario), en Night of Nights: un destello al entrar Flandre (rojo) y al volver
 *    Sakuya (blanco), y barras negras con los colores apagados en los tres tramos tranquilos (CinemaBars), como en Sarvente.
 *  - Camara: siempre en un punto fijo por personaje, que se asoma 20 px hacia la flecha que canta (script.lua).
 *  - Dos textos abajo a la izquierda (arriba con downscroll), el sonido "death" al morir, y la musica del game over
 *    y de la pausa del mod (que en el mod pisaban las del juego).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
class TouhouStage extends BaseStage
{
	static inline final KEY:String = 'touhou-funkin';
	static inline final FOCUS_OFFSET:Float = 20;
	/** Night of Nights, en pulsos (180 por minuto): 0:48 a 1:04, 1:49 a 2:00 (con el tiempo parado del Invert) y 2:12 a 2:20. */
	static final CINEMA:Array<Array<Float>> = [[144, 190], [328, 358], [396, 418]];

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var savedMiddleScroll:Null<Bool>;
	var inverted:Bool;
	var deathPlayed:Bool;
	/** xx, yy (rival) y xx2, yy2 (BF) de su script.lua. */
	var focus:Array<Float>;
	var message:String;
	var engine:String;
	var sakuya:SakuyaNotes;
	var cinema:CinemaBars;

	override function create()
	{
		savedMiddleScroll = ClientPrefs.data.middleScroll;
		ClientPrefs.data.middleScroll = true;
		inverted = deathPlayed = false;

		focus = [600, 520, 920, 520];
		message = engine = '';
		var path:String = Paths.json('${Paths.formatToSongPath(PlayState.SONG.song)}/$KEY');
		var raw:String = #if MODS_ALLOWED sys.FileSystem.exists(path) ? sys.io.File.getContent(path) : #end openfl.utils.Assets.exists(path) ? openfl.utils.Assets.getText(path) : null;
		if (raw != null)
		{
			var data:Dynamic = haxe.Json.parse(raw);
			if (data.camera != null) focus = [for (v in (data.camera : Array<Dynamic>)) Std.parseFloat(Std.string(v))];
			if (data.message != null) message = data.message;
			if (data.engine != null) engine = data.engine;
		}

		GameOverSubstate.loopSoundName = '$KEY/gameOver';
		GameOverSubstate.endSoundName = '$KEY/retry'; // Sakuya da la vuelta al reloj (antes, el de FNF)
		PauseSubState.songName = '$KEY/tea-time';
		for (snd in ['death', 'shot']) Paths.sound('$KEY/$snd');
	}

	override function createPost()
	{
		// solo se mueve ella: los que bailan tambien se quedan quietos con el tiempo parado
		sakuya = new SakuyaNotes([for (name in ['patchybop', 'koabop', 'meilingbop', 'cirnobop']) play.variables.get(name)]);
		if (songName == 'night-of-nights') cinema = new CinemaBars(play, CINEMA);
		for (note in play.unspawnNotes)
			if (note.noteType == 'Flandre Note')
			{
				note.texture = '$KEY/NOTE_flandre';
				note.rgbShader.enabled = false; // la del mod ya trae su color (Psych 0.5 no tenia RGB)
				if (note.mustPress) note.ignoreNote = note.badNote = true;
			}

		// makeLuaText de su script.lua: ancho 500, Psych 0.5 (vcr 16, borde negro de 2), alineado a la izquierda
		var down:Bool = ClientPrefs.data.downScroll;
		addText(message, down ? 50 : 680);
		addText(engine, down ? 30 : 660);
	}

	function addText(text:String, y:Float)
	{
		if (text == null || text.length < 1) return;
		var txt:FlxText = new FlxText(30, y, 500, text, 16);
		txt.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = 2;
		txt.scrollFactor.set();
		txt.cameras = [camHUD];
		txt.antialiasing = ClientPrefs.data.antialiasing;
		add(txt);
	}

	function sound(name:String, volume:Float = 1)
		FlxG.sound.play(Paths.sound('$KEY/$name'), volume);

	override function goodNoteHit(note:Note)
	{
		if (note.noteType != 'Flandre Note')
		{
			sakuya.hit(note);
			return;
		}
		play.songScore -= 700;
		play.songMisses++;
		play.RecalculateRating();
		camGame.flash(0xFFF20000, 0.6, null, true);
		camGame.shake(0.01, 0.3);
		sound('shot');
		boyfriend.playAnim('hurt', true);
		play.health -= 0.85;
	}

	override function noteMiss(note:Note) sakuya.miss(note);

	/** El cambio de Sakuya a Flandre (rojo) y la vuelta (blanco): la pantalla entera se enciende y el cambio pasa debajo. */
	function swapFlash(red:Bool)
	{
		if (songName != 'night-of-nights') return;
		if (ClientPrefs.data.flashing) camGame.flash(red ? 0xFFFF1E3C : FlxColor.WHITE, 0.9, null, true);
		if (red) camGame.shake(0.008, 0.35);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == 'Change Character') swapFlash(value2 == 'touhou-flandre');
		if (eventName != 'Invert') return;
		inverted = !inverted;
		camGame.flash(0x0FFFFFFF, 0.6, null, true);
		camGame.shake(0.01, 0.3);
		var blend:BlendMode = inverted ? ADD : NORMAL;
		for (char in [boyfriend, dad, gf]) if (char != null) char.blend = blend;
		play.triggerEvent('Alt Idle Animation', 'BF', inverted ? '-frozen' : '', strumTime);
		boyfriend.dance();
		sakuya.look(inverted); // el parón de los relojes, solo a la vista (28/12/2026, pedido por el usuario)
	}

	override function updatePost(elapsed:Float)
	{
		if (play.health <= 0 && !deathPlayed && !play.practiceMode)
		{
			deathPlayed = true;
			sound('death', 0.7);
		}
		sakuya.update();
		if (cinema != null) cinema.update();
		updateCamera();
	}

	/** onUpdate de script.lua: "Camera Follow Pos" en el punto del que canta, 20 px hacia su flecha. */
	function updateCamera()
	{
		var section = PlayState.SONG.notes[play.curSection];
		if (section == null || camFollow == null) return;
		var dadTurn:Bool = !section.mustHitSection;
		var anim:String = (dadTurn ? dad : boyfriend).getAnimationName();
		var x:Float = dadTurn ? focus[0] : focus[2];
		var y:Float = dadTurn ? focus[1] : focus[3];
		switch (anim)
		{
			case 'singLEFT': x -= FOCUS_OFFSET;
			case 'singRIGHT': x += FOCUS_OFFSET;
			case 'singUP': y -= FOCUS_OFFSET;
			case 'singDOWN': y += FOCUS_OFFSET;
			case 'singLEFT-alt': x -= FOCUS_OFFSET;
			case 'singRIGHT-alt': x += FOCUS_OFFSET;
			case 'singUP-alt': y -= FOCUS_OFFSET;
			case 'singDOWN-alt': y += FOCUS_OFFSET;
			case 'idle':
			case 'idle-alt' if (dadTurn):
			default: return; // otras animaciones (fallos, esquivar, "hey"...): la camara se queda donde estaba
		}
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(x, y);
	}

	override function destroy()
	{
		if (savedMiddleScroll != null) ClientPrefs.data.middleScroll = savedMiddleScroll;
		savedMiddleScroll = null;
		if (sakuya != null) sakuya.destroy();
		if (cinema != null) cinema.destroy();
		super.destroy();
	}
}
