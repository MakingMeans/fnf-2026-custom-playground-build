package objects;

import backend.Cards;
import backend.OverworldData;
import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;
import lime.media.openal.AL;

/** Lo que tenia un dibujo antes de darle la vuelta (ver `turn`). */
private typedef Turned = {spr:FlxSprite, y:Float, flip:Bool, angle:Float}

/**
 * Las maldiciones de Raymond que hacen algo durante la cancion (backend/Curses, docs/specs/curses.md): el veneno, el tajo, la EXP por
 * fallo y las flechas que cambian de lado. Tambien las enumera al empezar, abajo a la derecha. Lo crea PlayState si hay alguna activa.
 */
class CurseEffects extends FlxSpriteGroup
{
	static inline final SCALE:Int = 2;
	static inline final SHOW:Float = 5;
	/** El tajo: lo que tarda en dar, la vida que deja (la barra entera es 2) y cuanto dura el respiro de despues. */
	static inline final SLASH_HIT:Float = 0.25;
	static inline final SLASH_LEFT:Float = 0.1;
	static inline final SLASH_REST:Float = 1.5;
	/** Cuando puede caer el tajo y cuando se dan la vuelta las flechas (parte de la cancion), y el hueco sin notas que se busca (s). */
	static final SLASH_WHEN:Array<Float> = [0.3, 0.8];
	static final TURN_WHEN:Array<Float> = [0.35, 0.65];
	static inline final MIN_GAP:Float = 1.5;
	/** La vuelta: cuanto antes avisa y lo que tarda. */
	static inline final TURN_WARNING:Float = 1.6;
	static inline final TURN_TIME:Float = 0.6;

	var play:PlayState;
	var time:Float = SHOW;
	var slide:Float = 0;
	var list:FlxSpriteGroup;

	public function new(play:PlayState)
	{
		super();
		this.play = play;
		scrollFactor.set();
		add(list = new FlxSpriteGroup());
		var rows:Array<String> = Curses.active.filter(id -> Curses.info(id) != null);
		for (i => id in rows)
		{
			var y:Float = FlxG.height - 14 - (rows.length - i) * 38;
			var name:FlxText = UndertaleUI.text(0, y, 0, Curses.info(id).name, FlxColor.WHITE, LEFT, 32);
			name.x = FlxG.width - name.width - 18;
			var back:FlxSprite = new FlxSprite(name.x - 48, y).makeGraphic(1, 1, 0xC0000000);
			back.scale.set(name.width + 60, 36);
			back.updateHitbox();
			for (spr in [back, icon(name.x - 40, y + 2, id, SCALE), name]) list.add(spr);
		}
		list.visible = false;
		if (Curses.on('blind'))
		{
			// de verdad sin nada: tampoco la carta, los objetos, los anillos ni la piedra (25/12/2026)
			play.uiGroup.visible = false;
			if (play.cardHud != null) play.cardHud.exists = false;
			if (play.special != null) play.special.visible = false;
		}
		wall = Curses.on('deaf') && !hasVoices();
		if (Curses.on('sick')) play.iconP1.color = SICK_COLOR;
		plan();
	}

	public static final SICK_COLOR:FlxColor = 0xFFA8E890;

	/** El dibujo de una maldicion, de 16x16 sin ampliar (images/raymond/curses.png, en el orden de Curses.ALL). */
	public static function icon(x:Float, y:Float, id:String, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('raymond/curses'), true, 16, 16);
		spr.antialiasing = false;
		spr.scrollFactor.set();
		setIcon(spr, id);
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		return spr;
	}

	public static function setIcon(spr:FlxSprite, id:String)
		spr.animation.frameIndex = Std.int(Math.max(0, Lambda.findIndex(Curses.ALL, curse -> curse.id == id)));

	// ------------------------------------------------------------------ sordo donde la voz va dentro de la musica
	/** Esas canciones suenan apagadas, como tras una pared (25/12/2026, decision del usuario): un filtro de graves sobre la musica. */
	var wall:Bool = false;
	var filter:lime.media.openal.ALFilter;
	/** El canal que ya lo lleva: al parar y seguir, flixel hace otro (y OpenAL reutiliza los numeros de fuente, no valen para compararlo). */
	var filtered:openfl.media.SoundChannel;

	/** Si la cancion trae la voz en su propio archivo (Voices, Voices-Player...). */
	static function hasVoices():Bool
	{
		var song:String = Paths.formatToSongPath(PlayState.SONG.song);
		var folder:String = haxe.io.Path.directory(Paths.getPath('$song/Inst.${Paths.SOUND_EXT}', SOUND, 'songs'));
		if (!sys.FileSystem.exists(folder)) return true;
		return Lambda.exists(sys.FileSystem.readDirectory(folder), name -> name.startsWith('Voices'));
	}

	@:access(flixel.sound.FlxSound)
	@:access(openfl.media.SoundChannel)
	@:access(lime.media.AudioSource)
	@:access(lime._internal.backend.native.NativeAudioSource)
	function muffle()
	{
		var channel = FlxG.sound.music != null ? FlxG.sound.music._channel : null; // `play.inst` solo la carga: la que suena es esta
		var source = channel != null && channel.__audioSource != null ? channel.__audioSource.__backend : null;
		if (source == null || source.handle == null || channel == filtered) return;
		if (filter == null)
		{
			filter = AL.createFilter();
			AL.filteri(filter, AL.FILTER_TYPE, AL.FILTER_LOWPASS);
			AL.filterf(filter, AL.LOWPASS_GAIN, 0.85);
			AL.filterf(filter, AL.LOWPASS_GAINHF, 0.06);
		}
		filtered = channel;
		AL.sourcei(source.handle, AL.DIRECT_FILTER, filter);
		#if debug trace('Curse: musica apagada (error ${AL.getError()})'); #end
	}

	// ------------------------------------------------------------------ cuando pasa cada cosa (s de cancion)
	var slashAt:Float = Math.POSITIVE_INFINITY;
	var turnAt:Float = Math.POSITIVE_INFINITY;

	/** Busca los huecos sin notas del jugador: el tajo y la vuelta caen en ellos, nunca en medio de una racha. */
	function plan()
	{
		var back = substates.RewindSubState.curse; // rebobinando, a la misma hora que antes, y el tajo no cae dos veces
		substates.RewindSubState.curse = null;
		var start:Float = states.PlayState.startOnTime / 1000;
		if (back != null)
		{
			slashAt = back.slashAt;
			turnAt = back.turnAt;
			debt = back.debt;
		}
		else schedule();
		if (start <= 0) return;
		if (slashAt <= start) slashAt = Math.POSITIVE_INFINITY;
		if (turnAt > start) return;
		turnShare = 1; // se empieza despues de la vuelta: ya estan del reves
		warned = true;
	}

	function schedule()
	{
		if (play.inst == null || play.inst.length < 20000) return;
		if (Curses.on('wicked') && !Cards.on('purple')) turnAt = gap(TURN_WHEN[0], TURN_WHEN[1], true); // carta morada: las flechas no se mueven
		if (Curses.on('injured')) slashAt = gap(SLASH_WHEN[0], SLASH_WHEN[1], false);
		#if debug
		// -curseat <segundo>: el tajo y la vuelta, en ese segundo (para verlos sin esperar)
		var at:Int = Sys.args().indexOf('-curseat');
		if (at > -1 && at + 1 < Sys.args().length)
		{
			if (Curses.on('wicked')) turnAt = Std.parseFloat(Sys.args()[at + 1]);
			if (Curses.on('injured')) slashAt = Std.parseFloat(Sys.args()[at + 1]) + (Curses.on('wicked') ? 3 : 0);
		}
		#end
	}

	/** El principio de un hueco entre esos dos puntos de la cancion: el mas largo o, si no, uno al azar de los que llegan a MIN_GAP. */
	function gap(from:Float, to:Float, longest:Bool):Float
	{
		var length:Float = play.inst.length / 1000;
		var last:Float = 0;
		var good:Array<Float> = [];
		var best:Float = length * (from + to) / 2;
		var size:Float = 0;
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || note.ignoreNote) continue;
			var at:Float = note.strumTime / 1000;
			var quiet:Float = at - last;
			var begins:Float = last;
			last = at;
			if (begins < length * from || begins > length * to || Math.abs(begins - turnAt) < 4) continue;
			if (quiet >= MIN_GAP) good.push(begins + 0.15);
			if (quiet > size)
			{
				size = quiet;
				best = begins + 0.1;
			}
		}
		return longest || good.length < 1 ? best : FlxG.random.getObject(good);
	}

	// ------------------------------------------------------------------ la cancion
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (play.startingSong) return;
		if (wall) muffle();
		time -= elapsed;
		slide = FlxMath.bound(slide + (time > 0 ? elapsed : -elapsed) / 0.3, 0, 1);
		list.visible = slide > 0;
		list.x = Math.round((1 - FlxEase.quadOut(slide)) * 420);
		updateDebt(elapsed);
		if (play.endingSong || play.isDead || play.paused) return;

		var now:Float = Conductor.songPosition / 1000;
		if (Curses.on('sick') && !play.ownLife)
		{
			var floor:Float = Math.max(play.noHealing ? 0.8 : Curses.POISON_FLOOR, play.lifeFloor > 0 ? play.lifeFloor + 0.2 : 0); // donde no se cura, se para en el 40 %
			if (play.health > floor) play.drainHealth(Math.min(play.health - floor, Curses.POISON * elapsed * play.playbackRate));
		}
		if (now >= slashAt) play.phase ? slashAt = now + 1 : slash(); // con un alma o un dibujo en marcha, espera
		if (now >= turnAt - TURN_WARNING && !warned) play.phase ? turnAt = now + TURN_WARNING + 1 : warn();
		if (now >= turnAt) turnShare = Math.min(1, turnShare + elapsed / TURN_TIME);
	}

	/** El tajo de TR-BK: la vida, al minimo, sin matar. Donde no se puede curar, la mitad de lo que quede. */
	function slash()
	{
		#if debug trace('Curse: tajo a los ${Conductor.songPosition / 1000}'); #end
		slashAt = Math.POSITIVE_INFINITY;
		if (play.ownLife) return;
		var target:FlxSprite = play.iconP1;
		var cut:FlxSprite = Curses.on('blind') || !target.visible || target.alpha < 0.1
			? UndertaleUI.slash(FlxG.width / 2, FlxG.height * 0.6, 3)
			: UndertaleUI.slash(target.x + target.width / 2, target.y + target.height / 2 + 30, 3);
		add(cut);
		new FlxTimer().start(SLASH_HIT, function(_)
		{
			if (play.isDead || play.endingSong) return;
			FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'));
			play.camHUD.shake(0.012, 0.35);
			FlxTween.color(target, 0.8, FlxColor.RED, Curses.on('sick') ? SICK_COLOR : FlxColor.WHITE);
			var left:Float = play.noHealing ? play.health / 2 : play.lifeFloor + SLASH_LEFT;
			if (play.health > left) play.health = left;
			play.rest(SLASH_REST);
		});
	}

	// ------------------------------------------------------------------ la EXP de cada fallo
	var debt:Int = 0;
	var shownDebt:Int = 0;
	var debtText:FlxText;
	var debtTime:Float = 0;

	/** PlayState: un fallo que no se ha comido ningun objeto. Se cobra al acabar o al salir (`pay`). */
	public function missed()
	{
		if (!Curses.on('indebted')) return;
		debt += Curses.MISS_PRICE;
		if (debtText == null) add(debtText = UndertaleUI.text(FlxG.width - 300, 0, 280, '', 0xFFFF5050, RIGHT, 32));
		if (debtTime <= 0) shownDebt = 0;
		shownDebt += Curses.MISS_PRICE;
		debtText.text = '-$shownDebt EXP';
		debtTime = 1.4;
	}

	function updateDebt(elapsed:Float)
	{
		if (debtText == null) return;
		debtTime -= elapsed;
		debtText.visible = debtTime > 0;
		debtText.alpha = FlxMath.bound(debtTime / 0.4, 0, 1);
		debtText.y = FlxG.height * 0.62 - 14 * FlxMath.bound(1.4 - debtTime, 0, 0.3) / 0.3;
	}

	/** Lo debido, fuera de la partida (nunca por debajo de cero). */
	public function pay()
	{
		#if debug if (Curses.on('indebted')) trace('Curse: se cobran $debt EXP'); #end
		if (debt > 0) OverworldData.addXP(-debt);
		debt = 0;
	}

	// ------------------------------------------------------------------ las flechas cambian de lado
	/** 0: como siempre; 1: del reves (de arriba abajo o de abajo arriba). */
	public var turnShare(default, null):Float = 0;

	var warned:Bool = false;
	final turned:Array<Turned> = [];

	function warn()
	{
		warned = true;
		#if debug trace('Curse: aviso de la vuelta a los ${Conductor.songPosition / 1000}'); #end
		var sign:FlxSprite = icon(0, 0, 'wicked', 8);
		sign.screenCenter();
		add(sign);
		FlxG.sound.play(Paths.sound('raymond/snd_bell'), 0.8);
		sign.angle = 0;
		FlxTween.tween(sign, {angle: 180}, 0.4, {ease: FlxEase.backInOut, startDelay: 0.5});
		FlxTween.tween(sign, {alpha: 0}, 0.4, {startDelay: 1.4, onComplete: function(_) remove(sign, true).destroy()});
	}

	/**
	 * Antes de dibujar: todo lo de las flechas, en espejo. Solo cambia donde se dibuja, asi que las notas se aciertan igual y vale con
	 * cualquier cancion, lleve los movimientos que lleve. La barra de vida y lo demas del HUD pasan al otro lado para no taparlas.
	 */
	public function turn()
	{
		walk(play.noteGroup, true);
		walk(play.uiGroup, false);
		walk(play.comboGroup, false);
		if (play.phase) return;
		for (basic in play.members)
		{
			if (basic == null || basic == play.uiGroup || basic == play.noteGroup || basic == play.comboGroup || !basic.exists || !basic.visible || play.stays.contains(basic)) continue;
			if (basic.cameras.length == 1 && basic.cameras[0] == play.camHUD) walk(basic, play.mirrored.contains(basic));
		}
	}

	/** Despues de dibujar: cada cosa, a su sitio. */
	public function turnBack()
	{
		for (old in turned)
		{
			old.spr.y = old.y;
			old.spr.flipY = old.flip;
			old.spr.angle = old.angle;
		}
		turned.resize(0);
	}

	function walk(basic:FlxBasic, arrows:Bool)
	{
		if (basic == null || !basic.exists || !basic.visible) return;
		if (Std.isOfType(basic, FlxTypedSpriteGroup))
		{
			for (part in (cast basic : FlxSpriteGroup).members) walk(part, arrows);
			return;
		}
		if (Std.isOfType(basic, FlxTypedGroup))
		{
			for (part in (cast basic : FlxTypedGroup<FlxBasic>).members) walk(part, arrows);
			return;
		}
		if (!Std.isOfType(basic, FlxSprite)) return;
		var spr:FlxSprite = cast basic;
		var middle:Float = spr.frameHeight > 0 ? spr.y - spr.offset.y + spr.origin.y + (spr.frameHeight / 2 - spr.origin.y) * spr.scale.y : spr.y + spr.height / 2;
		var move:Float = FlxG.height - 2 * middle;
		if (!arrows)
		{
			var tall:Float = spr.frameHeight * Math.abs(spr.scale.y);
			if (tall > FlxG.height / 2 || (middle > FlxG.height * 0.3 && middle < FlxG.height * 0.7)) return; // lo del centro no estorba
			if (middle > FlxG.height / 2) move = -FlxG.height * 0.75; // lo de abajo sube entero, sin cambiar de orden
		}
		turned.push({spr: spr, y: spr.y, flip: spr.flipY, angle: spr.angle});
		spr.y += move * FlxEase.quadInOut(turnShare);
		if (!arrows || turnShare < 0.5 || !Std.isOfType(spr, Note) || !(cast spr : Note).isSustainNote) return;
		spr.flipY = !spr.flipY;
		spr.angle = -spr.angle;
	}
}
