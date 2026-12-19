package states.stages.objects;

import objects.Note;

/**
 * Como se ven los splashes de una cancion (una entrada de specialSplashes en noteSplashGlobal.lua).
 * Las listas de animaciones llevan una por carril (4) o una sola para todos.
 */
typedef SonicSplashStyle =
{
	/** Imagen de los splashes (en sonic_exe/splashes/) y la de las fundas (en sonic_exe/splashes/holds/). */
	var skin:String;
	var holdSkin:String;
	/** Animacion del splash; "{KEY}" se cambia por 1 o 2 al azar (las dos variantes). */
	var anims:Array<String>;
	/** Donde sale respecto a la flecha, su escala y cuanto dura (el mod lo cortaba ahi). */
	var offsetX:Float;
	var offsetY:Float;
	var scale:Float;
	var life:Float;
	/** La funda de las notas largas: escala, sitio respecto a la flecha y animaciones de inicio, bucle y final. */
	var holdScale:Float;
	var holdOffsetX:Float;
	var holdOffsetY:Float;
	var holdStart:Array<String>;
	var holdLoop:Array<String>;
	var holdEnd:Array<String>;
	/** Opcionales: fotogramas por segundo (24) y suavizado (el de las opciones; false para pixel art). */
	@:optional var fps:Int;
	@:optional var antialiasing:Bool;
	/** Opcional: solo estos fotogramas de la animacion (los splashes de Sunky: 0-11). */
	@:optional var indices:Array<Int>;
}

/**
 * Los splashes de Vs Sonic.exe (port de su scripts/noteSplashGlobal.lua), en lugar de los de Psych:
 *  - Un splash corto en cada nota "sick" del jugador.
 *  - Una "funda" por carril (8: rival y jugador) mientras se mantiene una nota larga: animacion de
 *    inicio, bucle, y la de final si es del jugador. Se esconde si pasa 1,5 pasos sin acertar trozos
 *    (al soltarla) o si la flecha de su carril no se ve.
 * Dos estilos del mod: `classic` (chaos, endless-us, endless-jp: "note impact" de colores, dos variantes al
 * azar, 0,18 s) y `blood` (el de por defecto, para las canciones que no estan en su lista, como found-you:
 * "Squirt" igual para todas las flechas, 0,5 s, fundas BloodSplashHOLD a 0.9).
 * `changeSkin` cambia las texturas (endless-us lo hace con su evento changenoteSkin).
 */
@:access(states.PlayState)
class SonicSplashes
{
	public static inline final PATH:String = 'sonic_exe/splashes/';
	static final COLORS:Array<String> = ['purple', 'blue', 'green', 'red'];
	static final END_COLORS:Array<String> = ['purp', 'blue', 'green', 'red'];

	var play:PlayState;
	var style:SonicSplashStyle;
	var splashes:FlxTypedGroup<SonicSplash>;
	var holds:Array<FlxSprite> = [];
	var holdTimers:Array<Float> = [];
	/** Momento en que acaba la nota larga de cada carril (-1 = ninguna). */
	var holdEnds:Array<Float> = [];

	/** El splash normal del mod (su primera entrada de specialSplashes) con estas texturas. */
	public static function classic(skin:String, holdSkin:String):SonicSplashStyle
	{
		return {
			skin: skin,
			holdSkin: holdSkin,
			anims: [for (color in COLORS) 'note impact {KEY} $color'],
			offsetX: -75,
			offsetY: -100,
			scale: 1,
			life: 0.18,
			holdScale: 1,
			holdOffsetX: -77,
			holdOffsetY: -55,
			holdStart: [for (color in COLORS) 'sustain cover start $color'],
			holdLoop: [for (color in COLORS) 'sustain cover loop $color'],
			holdEnd: [for (color in END_COLORS) 'sustain cover end $color']
		};
	}

	/** El de por defecto del mod (currentSkin 'BloodSplash' y holdSplashConf de noteSplashGlobal.lua). */
	public static function blood():SonicSplashStyle
	{
		return {
			skin: 'BloodSplash',
			holdSkin: 'BloodSplashHOLD',
			anims: ['Squirt'],
			offsetX: -70,
			offsetY: -30,
			scale: 1,
			life: 0.5,
			holdScale: 0.9,
			holdOffsetX: -85,
			holdOffsetY: -62,
			holdStart: ['sustain cover intro'],
			holdLoop: ['sustain cover loop'],
			holdEnd: ['sustain cover end']
		};
	}

	/** Con `style` null, el estilo normal (`classic`) con esas texturas. */
	public function new(play:PlayState, skin:String, holdSkin:String, ?style:SonicSplashStyle)
	{
		this.play = play;
		this.style = style != null ? style : classic(skin, holdSkin);

		// los splashes de Psych no salen; el mod respetaba las notas que los tenian desactivados
		for (note in play.unspawnNotes)
		{
			note.extraData.set('exeSplash', !note.noteSplashData.disabled);
			note.noteSplashData.disabled = true;
		}

		splashes = new FlxTypedGroup<SonicSplash>();
		play.noteGroup.insert(play.noteGroup.members.indexOf(play.strumLineNotes) + 1, splashes);
		for (lane in 0...8)
		{
			var hold:FlxSprite = new FlxSprite();
			hold.antialiasing = smooth();
			hold.visible = false;
			holds.push(hold);
			holdTimers.push(0);
			holdEnds.push(-1);
			play.noteGroup.add(hold);
		}
		loadHolds();
		Paths.getSparrowAtlas(PATH + this.style.skin); // precarga (this: el parametro `style` puede ser null)
	}

	public static function precache(skin:String, holdSkin:String)
	{
		Paths.getSparrowAtlas(PATH + skin);
		Paths.getSparrowAtlas(PATH + 'holds/' + holdSkin);
	}

	public function changeSkin(newSkin:String, holdSkin:String)
	{
		style.skin = newSkin;
		style.holdSkin = holdSkin;
		loadHolds();
	}

	inline function smooth():Bool
		return style.antialiasing != null ? style.antialiasing && ClientPrefs.data.antialiasing : ClientPrefs.data.antialiasing;

	inline function framerate():Int
		return style.fps != null ? style.fps : 24;

	/** La animacion de una lista para un carril: una por carril (4) o la misma para todos. */
	static inline function pick(list:Array<String>, lane:Int):String
		return list[list.length > 1 ? lane % list.length : 0];

	function loadHolds()
	{
		for (lane => hold in holds)
		{
			var color:Int = lane % 4;
			hold.frames = Paths.getSparrowAtlas(PATH + 'holds/' + style.holdSkin);
			hold.animation.addByPrefix('start', pick(style.holdStart, color), 24, false);
			hold.animation.addByPrefix('hold', pick(style.holdLoop, color), 24, true);
			hold.animation.addByPrefix('end', pick(style.holdEnd, color), 24, false);
			hold.antialiasing = smooth();
			hold.animation.play('hold', true);
			if (style.holdScale != 1)
			{
				// scaleObject del script (con updateHitbox), con el tamano de sus fotogramas
				hold.scale.set(style.holdScale, style.holdScale);
				hold.updateHitbox();
			}
			hold.visible = false;
			holdTimers[lane] = 0;
			holdEnds[lane] = -1;
		}
	}

	/** Nota acertada (del jugador o del rival). */
	public function noteHit(note:Note)
	{
		var lane:Int = note.noteData + (note.mustPress ? 4 : 0);
		if (lane < 0 || lane >= holds.length) return;
		if (note.isSustainNote)
		{
			holdTimers[lane] = 0;
			return;
		}

		if (note.tail.length > 0)
		{
			holdTimers[lane] = 0;
			holdEnds[lane] = note.strumTime + note.sustainLength;
			var strum = play.strumLineNotes.members[lane];
			if (strum != null && strum.visible)
			{
				holds[lane].visible = true;
				holds[lane].animation.play('start', true);
			}
		}

		if (note.mustPress && note.extraData.get('exeSplash') == true && note.rating == 'sick')
			spawnSplash(note.noteData);
	}

	/** Nota del jugador fallada: si era un trozo de nota larga, fuera su funda. */
	public function noteMiss(note:Note)
	{
		if (!note.isSustainNote) return;
		var lane:Int = note.noteData + 4;
		if (lane < holds.length)
		{
			holds[lane].visible = false;
			holdEnds[lane] = -1;
		}
	}

	function spawnSplash(data:Int)
	{
		var strum = play.playerStrums.members[data];
		if (strum == null) return;
		var anim:String = pick(style.anims, data);
		if (anim.indexOf('{KEY}') > -1) anim = anim.replace('{KEY}', Std.string(FlxG.random.int(1, 2)));
		var splash:SonicSplash = splashes.recycle(SonicSplash);
		splash.start(PATH + style.skin, strum.x + style.offsetX, strum.y + style.offsetY, anim, style.life / play.playbackRate, style.scale,
			framerate(), smooth(), style.indices);
	}

	public function update(elapsed:Float)
	{
		var limit:Float = Conductor.stepCrochet * 1.5 / 1000;
		for (lane => hold in holds)
		{
			var strum = play.strumLineNotes.members[lane];
			if (strum == null) continue;

			// la nota larga ha terminado
			if (holdEnds[lane] >= 0 && Conductor.songPosition >= holdEnds[lane])
			{
				holdEnds[lane] = -1;
				if (lane >= 4) hold.animation.play('end', true);
				else
				{
					hold.visible = false;
					holdTimers[lane] = 0;
				}
			}

			hold.alpha = strum.alpha;
			if (!strum.visible || strum.alpha <= 0) hold.visible = false;
			if (!hold.visible) continue;

			var anim:String = hold.animation.name;
			holdTimers[lane] += elapsed * play.playbackRate;
			if (holdTimers[lane] > limit && anim != 'end') hold.visible = false;
			if (hold.animation.finished)
			{
				if (anim == 'start') hold.animation.play('hold', true);
				else if (anim == 'end')
				{
					hold.visible = false;
					holdTimers[lane] = 0;
				}
			}
			hold.setPosition(strum.x + style.holdOffsetX, strum.y + style.holdOffsetY);
		}
	}
}

/** Un splash: se mata solo al acabar su tiempo (el mod lo cortaba a los 0.18 s, o 0.5 s el de sangre). */
class SonicSplash extends FlxSprite
{
	var life:Float = 0;
	var skin:String;

	public function start(skin:String, x:Float, y:Float, anim:String, life:Float, ?size:Float = 1, ?fps:Int = 24, ?smooth:Bool = true,
		?indices:Array<Int>)
	{
		if (this.skin != skin)
		{
			this.skin = skin;
			// las animaciones guardan indices de fotograma: con otra textura no valen
			animation.destroyAnimations();
			frames = Paths.getSparrowAtlas(skin);
		}
		antialiasing = smooth && ClientPrefs.data.antialiasing;
		if (!animation.exists(anim))
		{
			if (indices != null) animation.addByIndices(anim, anim, indices, '', fps, false);
			else animation.addByPrefix(anim, anim, fps, false);
		}
		animation.play(anim, true);
		if (scale.x != size || scale.y != size)
		{
			scale.set(size, size);
			updateHitbox();
		}
		setPosition(x, y);
		this.life = life;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		life -= elapsed;
		if (life <= 0) kill();
	}
}
