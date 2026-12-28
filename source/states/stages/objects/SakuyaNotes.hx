package states.stages.objects;

import lime.media.openal.AL;
import lime.media.openal.ALFilter;
import objects.Character;
import objects.Note;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.TimeStopShader;

/** Un cuchillo colocado con el tiempo parado: su nota y donde espera, alrededor de BF. */
private typedef Thrown =
{
	var note:Note;
	var spr:FlxSprite;
	var x:Float;
	var y:Float;
	var shown:Bool;
}

/** Un cuchillo que Sakuya lanza a BF: cuando llega, de dónde sale y adónde va. */
private typedef Shot =
{
	var time:Float;
	var spr:FlxSprite;
	var x0:Float;
	var y0:Float;
	var x1:Float;
	var y1:Float;
}

/**
 * Las notas de Sakuya, iguales en sus cuatro canciones (Lunadial, Flowering Night, Night of Nights y la Classic). Los cuchillos y lo de frenar las flechas son de
 * Touhou Funkin'; la parada del tiempo, del 26/12/2026 (la maqueta la eligio el usuario):
 *  - Cuchillo (y el rojo): hay que darle. Acertarlo cura y BF esquiva; fallarlo quita `hurt` de vida.
 *    Con los de cuchillo, Sakuya le lanza uno que llega justo con la flecha y pasa de largo (28/12/2026).
 *  - `look`: el parón solo a la vista, sin tocar las flechas (los "Invert" de Flowering Night y Night of Nights, 28/12/2026).
 *  - Reloj: hay que darle. Fallarlo para el tiempo: los colores del reves salen de Sakuya, el escenario se queda gris y quieto (solo ella se mueve) y la musica,
 *    apagada. Mientras tanto coloca KNIVES cuchillos alrededor de BF, que son las siguientes flechas normales: cada uno sale hacia el cuando llega su nota.
 *    Ademas, como en el mod, las flechas bajan a 0,6 de velocidad hasta que se le da a otro reloj. Darle a uno con el tiempo parado lo echa a andar.
 *  - Carta roja: ni relojes ni cuchillos especiales; el tiempo no se para.
 * Todo va por la hora de la cancion, asi que la pausa lo para sin mas. Las flechas van en camHUD: siguen a color y moviendose.
 */
@:access(states.PlayState)
class SakuyaNotes
{
	static inline final KEY:String = 'touhou-funkin';
	public static inline final KNIVES:Int = 4;
	/** Las fases, en ms: la esfera sale, vuelve, el gris, y el color de vuelta. */
	static inline final OUT:Float = 550;
	static inline final BACK:Float = 350;
	static inline final STILL:Float = 1200;
	static inline final RESUME:Float = 400;
	/** Hasta donde llega la esfera, en alturas de pantalla (tapa la esquina mas lejana). */
	static inline final FAR:Float = 1.95;
	/** Lo que tarda un cuchillo colocado en llegar a BF, en ms. */
	static inline final FLIGHT:Float = 260;

	var play:PlayState;
	/** Lo que se queda quieto del escenario, ademas de BF y GF. */
	var scenery:Array<FlxSprite>;
	var hurt:Float;
	var heal:Float;

	var shader:TimeStopShader;
	var filter:ShaderFilter;
	var started:Float = Math.NEGATIVE_INFINITY; // la hora de la cancion en que se paro
	var resumed:Float = Math.NEGATIVE_INFINITY; // y en la que vuelve a andar
	var effect:Bool = false;
	var still:Array<FlxSprite> = [];
	var thrown:Array<Thrown> = [];
	var lowpass:ALFilter;
	/** Las flechas de cuchillo del chart, por hora (las que se vuelven cuchillo al parar el tiempo ya tienen el suyo). */
	var incoming:Array<Note> = [];
	var next:Int = 0;
	var shots:Array<Shot> = [];
	var spares:Array<FlxSprite> = [];
	var lastShot:Float = Math.NEGATIVE_INFINITY;
	/** El parón solo a la vista, en marcha. */
	var held:Bool = false;

	/** Si el tiempo esta parado (para lo que cada escenario mueva por su cuenta). */
	public var stopped(default, null):Bool = false;

	/** `hurt`: la vida que quita un cuchillo fallado (la barra mide 2). `heal`: la que da acertar un cuchillo o un reloj. */
	public function new(scenery:Array<FlxSprite>, hurt:Float = 0.85, heal:Float = 0.16)
	{
		play = PlayState.instance;
		this.scenery = [for (spr in scenery) if (spr != null) spr];
		this.hurt = hurt;
		this.heal = heal;
		for (name in ['graze', 'knife', 'shot', 'timestop']) Paths.sound('$KEY/$name');
		Paths.getSparrowAtlas('$KEY/NOTE_knife');
		if (ClientPrefs.data.shaders)
		{
			shader = new TimeStopShader();
			shaders.ShaderWarmup.one(shader); // compilado ya: el primer reloj fallado no para la cancion de verdad
			filter = new ShaderFilter(shader);
		}
		for (note in play.unspawnNotes)
		{
			if (note.mustPress && isKnife(note)) play.attackHits = 0; // los cuchillos fallados (mision 'dodge')
			dress(note);
			if (note.mustPress && note.noteType == 'Knife Note' && !note.isSustainNote) incoming.push(note);
			#if debug if (note.mustPress && note.noteType == 'Clock Note' && Sys.args().contains('-miss-clocks')) { note.blockHit = true; toMiss.push(note); } #end
		}
		incoming.sort((a, b) -> a.strumTime < b.strumTime ? -1 : a.strumTime > b.strumTime ? 1 : 0);
	}

	#if debug
	/** -miss-clocks: con -botplay, el bot falla los relojes (y solo los relojes). -miss-knives: y los dos primeros cuchillos de cada uno. */
	var toMiss:Array<Note> = [];
	#end

	public static inline function isKnife(note:Note):Bool
		return note.noteType == 'Knife Note' || note.noteType == 'Red Note';

	/** La piel de sus notas: las del mod ya traen su color (Psych 0.5 no tenia RGB). */
	static function dress(note:Note)
	{
		var clock:Bool = note.noteType == 'Clock Note';
		if (!clock && !isKnife(note)) return;
		note.texture = '$KEY/' + (clock ? 'NOTE_clock' : 'NOTE_knife');
		note.rgbShader.enabled = false;
		note.ignoreNote = false;
		if (note.noteType == 'Red Note') note.noAnimation = true;
	}

	inline function sound(name:String, volume:Float = 1)
		FlxG.sound.play(Paths.sound('$KEY/$name'), volume);

	function pose(name:String, force:Bool)
		if (play.boyfriend.hasAnimation(name)) play.boyfriend.playAnim(name, force);

	// ------------------------------------------------------------------ acertar y fallar
	public function hit(note:Note)
	{
		if (note.noteType == 'Knife Note')
		{
			sound('graze', 0.8);
			pose('dodge', false);
		}
		else if (note.noteType == 'Red Note') sound('graze');
		else if (note.noteType == 'Clock Note')
		{
			sound('graze');
			speed(1, 1);
			resume();
		}
		else return;
		play.health += heal;
		play.songScore += 100;
		play.RecalculateRating();
	}

	public function miss(note:Note)
	{
		if (note.noteType == 'Clock Note')
		{
			if (backend.Cards.on('red')) // con la roja, los relojes no hacen nada
			{
				if (play.cardHud != null) play.cardHud.use('red');
				return;
			}
			stop();
			return;
		}
		if (!isKnife(note)) return;
		sound('knife');
		pose('hurt', true);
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
		play.health -= hurt;
	}

	/** La velocidad de las flechas. Se corta la que estuviera cambiando: si no, las dos tiraban a la vez. */
	function speed(value:Float, seconds:Float)
	{
		if (play.songSpeedTween != null)
		{
			play.songSpeedTween.cancel();
			play.songSpeedTween = null;
		}
		play.triggerEvent('Change Scroll Speed', '$value', '$seconds', Conductor.songPosition);
	}

	// ------------------------------------------------------------------ el tiempo
	function stop()
	{
		var now:Float = Conductor.songPosition;
		if (held) // un reloj fallado dentro de un parón a la vista (no los hay en los charts): manda el de verdad
		{
			held = false;
			release();
			endEffect();
		}
		speed(0.6, 2);
		if (!stopped) started = now; // otro reloj fallado con el tiempo parado: solo dura mas
		resumed = now + OUT + BACK + STILL;
		sound('timestop');
		throwKnives(resumed + 100);
		if (stopped) return;
		stopped = effect = true;
		FlxG.camera.shake(0.01, 0.3);
		for (char in [play.boyfriend, play.gf]) if (char != null) char.frozen = true;
		muffle(true);
		freeze();
	}

	/** Lo que se ve: los que bailan, quietos, y el escenario pasando por el filtro. */
	function freeze()
	{
		still = scenery.filter(spr -> spr.active);
		for (spr in still) spr.active = false;
		if (filter != null) play.camGame.filters = (play.camGame.filters == null ? [] : play.camGame.filters).concat([filter]);
		else play.camGame.color = 0xFF8C98BE; // sin shaders, el escenario se oscurece
	}

	/** El parón solo a la vista: la misma esfera y el mismo gris que con un reloj; las flechas siguen como iban y BF no se toca. */
	public function look(on:Bool)
	{
		if (on == held || stopped) return;
		held = on;
		var now:Float = Conductor.songPosition;
		if (on)
		{
			if (effect) endEffect();
			started = now;
			resumed = Math.POSITIVE_INFINITY;
			effect = true;
			sound('timestop');
			freeze();
		}
		else
		{
			resumed = now; // el color vuelve desde ella
			release();
		}
	}

	function endEffect()
	{
		effect = false;
		if (filter == null) play.camGame.color = FlxColor.WHITE;
		else if (play.camGame.filters != null) play.camGame.filters = play.camGame.filters.filter((one:BitmapFilter) -> one != filter);
	}

	function resume()
	{
		if (!stopped) return;
		stopped = false;
		resumed = Math.min(resumed, Conductor.songPosition);
		release();
	}

	function release()
	{
		for (spr in still) spr.active = true;
		still = [];
		for (char in [play.boyfriend, play.gf]) if (char != null) char.frozen = false;
		muffle(false);
	}

	/** updatePost del escenario. */
	public function update()
	{
		var now:Float = Conductor.songPosition;
		#if debug while (toMiss.length > 0 && toMiss[0].strumTime + 160 < now) miss(toMiss.shift()); #end
		if (stopped && now >= resumed) resume();
		if (effect) draw(now);
		if (thrown.length > 0) fly(now);
		while (next < incoming.length && incoming[next].strumTime - now <= FLIGHT) shoot(incoming[next++], now);
		if (shots.length > 0) flyShots(now);
	}

	/** Sakuya lanza un cuchillo: llega con su flecha, BF lo esquiva y pasa de largo. Con las muy seguidas, uno solo. */
	function shoot(note:Note, now:Float)
	{
		if (note.strumTime - now < FLIGHT / 2 || note.strumTime - lastShot < 90 || play.isDead) return; // saltada (empezar a mitad) o pegada a otra
		lastShot = note.strumTime;
		var anim:String = play.dad.getAnimationName();
		if (anim == null || !anim.startsWith('sing') || anim == 'singRIGHT') // su pose del brazo estirado con los cuchillos; cantando, no se corta
		{
			play.dad.playAnim('singRIGHT', true);
			play.dad.holdTimer = 0;
		}
		var spr:FlxSprite = spares.pop();
		if (spr == null) spr = knifeSprite();
		var from:FlxPoint = play.dad.getMidpoint();
		var to:FlxPoint = play.boyfriend.getGraphicMidpoint();
		var shot:Shot = {
			time: note.strumTime,
			spr: spr,
			x0: from.x + play.dad.width * 0.3,
			y0: from.y - play.dad.height * 0.2,
			x1: to.x,
			y1: to.y + FlxG.random.float(-60, 60)
		};
		from.put();
		to.put();
		spr.angle = Math.atan2(shot.y1 - shot.y0, shot.x1 - shot.x0) * 180 / Math.PI + 180; // el dibujo mira a la izquierda
		spr.alpha = 1;
		spr.setPosition(shot.x0 - spr.width / 2, shot.y0 - spr.height / 2);
		play.add(spr);
		shots.push(shot);
	}

	function flyShots(now:Float)
	{
		for (shot in shots.copy())
		{
			var way:Float = 1 - (shot.time - now) / FLIGHT;
			shot.spr.setPosition(shot.x0 + (shot.x1 - shot.x0) * way - shot.spr.width / 2, shot.y0 + (shot.y1 - shot.y0) * way - shot.spr.height / 2);
			shot.spr.alpha = way > 1 ? Math.max(0, 1 - (way - 1) * 2.5) : 1;
			if (way < 1.4) continue;
			shots.remove(shot);
			play.remove(shot.spr, true);
			spares.push(shot.spr);
		}
	}

	function draw(now:Float)
	{
		var t:Float = now - started;
		var after:Float = now - resumed;
		if (after >= RESUME)
		{
			endEffect();
			return;
		}
		if (filter == null)
		{
			if (after > 0) play.camGame.color = FlxColor.interpolate(0xFF8C98BE, FlxColor.WHITE, after / RESUME);
			return;
		}
		var cam:FlxCamera = play.camGame;
		var mid:FlxPoint = play.dad.getGraphicMidpoint();
		shader.center(((mid.x - cam.scroll.x - cam.width / 2) * cam.zoom + cam.width / 2) / cam.width, ((mid.y - cam.scroll.y - cam.height / 2) * cam.zoom + cam.height / 2) / cam.height);
		mid.put();
		if (after > 0) shader.set(FAR * FlxEase.cubeOut(after / RESUME) + 0.12, 0, 1, 0, 0, 0.12); // el color vuelve desde ella
		else if (!ClientPrefs.data.flashing) shader.set(0, 0, Math.min(1, t / OUT), 0, 0); // sin destellos: del color al gris, sin mas
		else if (t < OUT) shader.set(FAR * FlxEase.cubeOut(t / OUT), 1, 0, 0.048, 0.8);
		else if (t < OUT + BACK) shader.set(FAR * (1 - FlxEase.quadIn((t - OUT) / BACK)), 1, 1, 0.033, 0);
		else shader.set(-1, 0, 1, 0, 0);
	}

	/** La musica, como tras una pared mientras dura. Con la maldicion del sordo ya va asi: no se toca. */
	function muffle(on:Bool)
	{
		if (backend.Curses.on('deaf')) return;
		if (lowpass == null)
		{
			lowpass = AL.createFilter();
			AL.filteri(lowpass, AL.FILTER_TYPE, AL.FILTER_LOWPASS);
			AL.filterf(lowpass, AL.LOWPASS_GAIN, 0.85);
			AL.filterf(lowpass, AL.LOWPASS_GAINHF, 0.08);
		}
		for (snd in [FlxG.sound.music, play.vocals, play.opponentVocals])
		{
			var channel = snd == null ? null : @:privateAccess snd._channel;
			var source = channel == null ? null : @:privateAccess channel.__audioSource;
			var backend = source == null ? null : @:privateAccess source.__backend;
			if (backend == null || @:privateAccess backend.handle == null) continue;
			if (on) AL.sourcei(@:privateAccess backend.handle, AL.DIRECT_FILTER, lowpass);
			else AL.removeDirectFilter(@:privateAccess backend.handle);
		}
	}

	// ------------------------------------------------------------------ los cuchillos que coloca
	/** Las primeras flechas sueltas y normales desde `from`, que no vayan pegadas, pasan a ser cuchillos. */
	function throwKnives(from:Float)
	{
		var last:Float = Math.NEGATIVE_INFINITY;
		var found:Array<Note> = [];
		for (list in [play.notes.members, play.unspawnNotes])
			for (note in list)
			{
				if (note == null || !note.exists || note.strumTime < from || !note.mustPress || note.isSustainNote || note.sustainLength > 0 || note.tail.length > 0) continue;
				if (note.noteType != null && note.noteType.length > 0 || note.blockColor.length > 0 || note.ignoreNote || note.blockHit) continue;
				found.push(note);
			}
		found.sort((a, b) -> a.strumTime < b.strumTime ? -1 : a.strumTime > b.strumTime ? 1 : 0);
		var count:Int = 0;
		for (note in found)
		{
			if (note.strumTime - last < 170) continue;
			if (note.strumTime > from + 6000) break; // despues de tanto rato ya no vendrian a cuento
			last = note.strumTime;
			note.noteType = 'Knife Note';
			dress(note);
			place(note, count++);
			#if debug
			if (count < 3 && Sys.args().contains('-miss-knives'))
			{
				note.blockHit = true;
				toMiss.push(note);
				toMiss.sort((a, b) -> a.strumTime < b.strumTime ? -1 : a.strumTime > b.strumTime ? 1 : 0);
			}
			#end
			if (count >= KNIVES) break;
		}
	}

	function knifeSprite():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas('$KEY/NOTE_knife');
		spr.animation.addByPrefix('idle', 'purple0', 24, false);
		spr.animation.play('idle');
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scale.set(1.15, 1.15);
		spr.updateHitbox();
		return spr;
	}

	/** El dibujo del cuchillo, esperando alrededor de BF y apuntandole. */
	function place(note:Note, index:Int)
	{
		var spr:FlxSprite = knifeSprite();
		spr.visible = false;
		var mid:FlxPoint = play.boyfriend.getGraphicMidpoint();
		var angle:Float = [200, 158, 232, 124][index % 4] * Math.PI / 180;
		var x:Float = mid.x + Math.cos(angle) * 430;
		var y:Float = mid.y + Math.sin(angle) * 330;
		spr.angle = Math.atan2(mid.y - y, mid.x - x) * 180 / Math.PI + 180; // el dibujo mira a la izquierda
		spr.setPosition(x - spr.width / 2, y - spr.height / 2);
		mid.put();
		play.add(spr);
		thrown.push({note: note, spr: spr, x: x, y: y, shown: false});
	}

	function fly(now:Float)
	{
		var mid:FlxPoint = play.boyfriend.getGraphicMidpoint();
		for (index => knife in thrown.copy())
		{
			var left:Float = knife.note.strumTime - now;
			// van apareciendo de uno en uno con todo en gris
			if (!knife.shown && (now >= resumed - STILL + 120 + index * 170 || !stopped))
			{
				knife.shown = knife.spr.visible = true;
				sound('graze', 0.35);
			}
			// llega a BF justo con su nota; despues pasa de largo y se apaga
			var way:Float = left > FLIGHT ? 0 : 1 - left / FLIGHT;
			knife.spr.setPosition(knife.x + (mid.x - knife.x) * way - knife.spr.width / 2, knife.y + (mid.y - knife.y) * way - knife.spr.height / 2);
			knife.spr.alpha = way > 1 ? Math.max(0, 1 - (way - 1) * 2.5) : 1;
			if (way < 1.4) continue;
			thrown.remove(knife);
			play.remove(knife.spr, true);
			knife.spr.destroy();
		}
		mid.put();
	}

	public function destroy()
	{
		if (stopped || held) release();
		stopped = effect = held = false;
		thrown = [];
		for (spr in spares) spr.destroy(); // los que estan en el estado se van con el
		spares = [];
		shots = [];
		incoming = [];
	}
}
