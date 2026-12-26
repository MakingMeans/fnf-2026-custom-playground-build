package states.stages;

import flixel.text.FlxText;
import objects.Note;
import openfl.display.BlendMode;
import substates.GameOverSubstate;
import substates.PauseSubState;

/**
 * Touhou Funkin' (mod de Psych 0.5.2h, carpeta mods/flowering), escenario "touhou-mansion": Lunadial, Flowering Night,
 * Night of Nights y Scarlet. El escenario en si (la mansion, la barandilla y los cuatro que bailan) va en
 * stages/touhou-mansion.json ("objects"); aqui va lo que hacian sus scripts (tools/ports/touhou_funkin.py):
 *  - Middlescroll: su script.lua lo activaba en las opciones y lo devolvia al salir. Aqui se pone solo mientras
 *    existe la cancion (create/destroy) y nunca se guarda: al salir, al reintentar o al abrir las opciones desde la
 *    pausa, PlayState se destruye antes y las opciones vuelven a lo que tenia el jugador.
 *  - Notas del mod (custom_notetypes): Knife (si se falla, -0,85 de vida y BF dolido; si se acierta, +0,16, +100 y BF
 *    esquiva), Red (igual, sin animacion de BF), Clock (si se falla, la velocidad baja a 0,6 en 2 s; si se acierta,
 *    vuelve a 1) y Flandre (no tocarla: si se toca, un fallo, -700, -0,85 y BF dolido). Con sus texturas y sonidos.
 *  - Evento Invert: personajes en modo ADD y BF congelado (idle "-frozen", que no existe) hasta el siguiente. El
 *    destello del mod es 'fffff' (5 cifras): Psych 0.5 lo leia como 0x0FFFFFFF, casi transparente; se deja igual.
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

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var savedMiddleScroll:Null<Bool>;
	var inverted:Bool;
	var deathPlayed:Bool;
	/** xx, yy (rival) y xx2, yy2 (BF) de su script.lua. */
	var focus:Array<Float>;
	var message:String;
	var engine:String;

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
		PauseSubState.songName = '$KEY/tea-time';
		for (snd in ['death', 'graze', 'knife', 'shot', 'timestop']) Paths.sound('$KEY/$snd');
	}

	override function createPost()
	{
		for (note in play.unspawnNotes)
			if (note.mustPress && (note.noteType == 'Knife Note' || note.noteType == 'Red Note')) play.attackHits = 0; // los cuchillos fallados (mision 'dodge')
		for (note in play.unspawnNotes)
		{
			switch (note.noteType)
			{
				case 'Knife Note' | 'Red Note':
					setTexture(note, 'NOTE_knife');
					note.ignoreNote = false;
					if (note.noteType == 'Red Note') note.noAnimation = true;
				case 'Clock Note':
					setTexture(note, 'NOTE_clock');
					note.ignoreNote = false;
				case 'Flandre Note':
					setTexture(note, 'NOTE_flandre');
					if (note.mustPress) note.ignoreNote = note.badNote = true;
			}
		}

		// makeLuaText de su script.lua: ancho 500, Psych 0.5 (vcr 16, borde negro de 2), alineado a la izquierda
		var down:Bool = ClientPrefs.data.downScroll;
		addText(message, down ? 50 : 680);
		addText(engine, down ? 30 : 660);
	}

	function setTexture(note:Note, image:String)
	{
		note.texture = '$KEY/$image';
		note.rgbShader.enabled = false; // las del mod ya traen su color (Psych 0.5 no tenia RGB)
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

	function changeScore(score:Int, misses:Int = 0)
	{
		play.songScore += score;
		play.songMisses += misses;
		play.RecalculateRating();
	}

	override function goodNoteHit(note:Note)
	{
		switch (note.noteType)
		{
			case 'Knife Note':
				sound('graze', 0.8);
				boyfriend.playAnim('dodge', false);
				play.health += 0.16;
				changeScore(100);
			case 'Red Note':
				sound('graze');
				play.health += 0.16;
				changeScore(100);
			case 'Clock Note':
				sound('graze');
				play.triggerEvent('Change Scroll Speed', '1', '1', Conductor.songPosition);
				play.health += 0.16;
				changeScore(100);
			case 'Flandre Note':
				changeScore(-700, 1);
				camGame.flash(0xFFF20000, 0.6, null, true);
				camGame.shake(0.01, 0.3);
				sound('shot');
				boyfriend.playAnim('hurt', true);
				play.health -= 0.85;
		}
	}

	override function noteMiss(note:Note)
	{
		switch (note.noteType)
		{
			case 'Knife Note' | 'Red Note':
				sound('knife');
				boyfriend.playAnim('hurt', true);
				// carta roja o un bloque rojo (una de sus cinco): es un fallo normal (24/12/2026). La mision de no fallar ninguno, con la carta
				// lo cuenta igual; con el bloque, no
				if (!backend.Cards.on('red') && play.redBlocks > 0)
				{
					play.redBlocks--;
					return;
				}
				play.attackHits++;
				if (backend.Cards.on('red'))
				{
					if (play.cardHud != null) play.cardHud.use('red');
					return;
				}
				if (play.missSpared) return; // Eraser: el cuchillo no quita vida
				sound('shot');
				play.health -= 0.85;
			case 'Clock Note':
				if (backend.Cards.on('red')) // con la roja, los relojes no frenan
				{
					if (play.cardHud != null) play.cardHud.use('red');
					return;
				}
				sound('timestop');
				camGame.flash(FlxColor.WHITE, 2, null, true);
				camGame.shake(0.01, 0.3);
				play.triggerEvent('Change Scroll Speed', '0.6', '2', Conductor.songPosition);
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName != 'Invert') return;
		inverted = !inverted;
		camGame.flash(0x0FFFFFFF, 0.6, null, true);
		camGame.shake(0.01, 0.3);
		var blend:BlendMode = inverted ? ADD : NORMAL;
		for (char in [boyfriend, dad, gf]) if (char != null) char.blend = blend;
		play.triggerEvent('Alt Idle Animation', 'BF', inverted ? '-frozen' : '', strumTime);
		boyfriend.dance();
	}

	override function updatePost(elapsed:Float)
	{
		if (play.health <= 0 && !deathPlayed && !play.practiceMode)
		{
			deathPlayed = true;
			sound('death', 0.7);
		}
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
		super.destroy();
	}
}
