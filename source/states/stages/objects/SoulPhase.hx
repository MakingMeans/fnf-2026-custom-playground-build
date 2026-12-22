package states.stages.objects;

import backend.CardLife;
import flixel.math.FlxRandom;
import flixel.math.FlxRect;

/**
 * La fase del alma de Undertale de Cat Patella (21/12/2026, respuesta del usuario P4: «karma y alma, esquivar cuando no canta BF,
 * como en Heatwave»). Heatwave (HeatwaveStage) lleva su batalla dentro de un escenario de 1.900 lineas con camaras propias; esto es
 * una version corta y sin camaras nuevas: una caja de Undertale en el centro de la pantalla (camOther, que no se apaga con el HUD),
 * el alma roja que se mueve con las cuatro flechas y huesos que cruzan la caja con un hueco por donde pasar.
 *
 *  - Cuando sale: en los huecos de mas de 5 s en que el jugador no tiene notas (`windows`, de `findWindows`), pasado el paso 640
 *    (la parte del escenario de Sans). Con la caja puesta, las flechas valen para mover el alma, no para cantar: se fuerza el
 *    ghost tapping (como Heatwave) y se restaura al acabar o al salir del juego.
 *  - Los huesos: un patron cada dos pulsos, en seis formas (muros que cruzan de un lado a otro con un hueco al azar, barridos de
 *    arriba y abajo y huesos bajos), siempre telegrafiados (se ven entrar antes de tocar el alma).
 *  - Un golpe (alma dentro del hueso, con una zona de choque de 8x8) da karma (`play.addKarma`), no quita vida de golpe, y deja
 *    0,7 s de invulnerabilidad con el alma parpadeando. Cuenta en `play.attackHits` (mision 'nohit'). La carta roja los anula
 *    (`CardLife.poison`, como en Heatwave). Con el bot el alma no se mueve, y los golpes suenan pero no dan nada.
 * El escenario llama a `update(elapsed)` cada fotograma.
 */
@:access(states.PlayState)
class SoulPhase
{
	static inline final BOX_W:Int = 340;
	static inline final BOX_H:Int = 200;
	static inline final BORDER:Int = 5;
	static inline final SOUL_SIZE:Int = 16;
	static inline final SOUL_SPEED:Float = 210;
	static inline final INVIS:Float = 0.7;
	/** El karma que da un golpe (un fallo normal, 0,16). */
	static inline final HIT_KARMA:Float = 0.12;
	static inline final BONE_W:Int = 12;
	/** Alto del hueco por el que pasa el alma. */
	static inline final GAP:Float = 82;
	/** Los huecos para el alma: lo que hace falta de silencio del jugador (s) y el margen de cada lado. */
	static inline final MIN_GAP:Float = 6.5;
	static inline final MARGIN:Float = 1.2;
	/** Los huesos solo salen pasado este segundo de cancion (el paso 640 a 120 BPM). */
	static inline final FROM:Float = 80;

	/** Los huecos [inicio, fin] en segundos de cancion (se buscan en el primer fotograma, cuando ya estan los bloques «!»). */
	public var windows:Array<Array<Float>>;

	var play:PlayState;
	var cam:FlxCamera;
	var cards:CardLife;
	var outer:FlxSprite;
	var inner:FlxSprite;
	var soul:FlxSprite;
	var bones:Array<Bone> = [];
	var innerRect:FlxRect;
	var hurtSound:flixel.sound.FlxSound;

	var active:Bool = false;
	var shown:Float = 0;
	var current:Int = -1;
	var patternIndex:Int = 0;
	var nextPattern:Float = 0;
	var invis:Float = 0;
	var oldGhost:Bool;
	var ghostForced:Bool = false;
	var random:FlxRandom;

	public function new(play:PlayState, cam:FlxCamera)
	{
		this.play = play;
		this.cam = cam;
		cards = new CardLife();
		random = new FlxRandom(640);
		oldGhost = ClientPrefs.data.ghostTapping;

		var x:Float = Math.round((FlxG.width - BOX_W) / 2);
		var y:Float = Math.round((FlxG.height - BOX_H) / 2);
		outer = new FlxSprite(x, y).makeGraphic(BOX_W, BOX_H, FlxColor.WHITE);
		inner = new FlxSprite(x + BORDER, y + BORDER).makeGraphic(BOX_W - BORDER * 2, BOX_H - BORDER * 2, FlxColor.BLACK);
		innerRect = FlxRect.get(inner.x, inner.y, inner.width, inner.height);
		soul = new FlxSprite().loadGraphic(Paths.image('dustin/undertale/spr_heart_0'));
		soul.color = 0xFFFF0000;
		soul.antialiasing = false;
		for (spr in [outer, inner, soul])
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			play.add(spr);
		}
		if (play.attackHits < 0) play.attackHits = 0; // la cancion tiene golpes (mision 'nohit')
		hurtSound = FlxG.sound.load(Paths.sound('dustin/undertale/snd_hurt1'), 0.8);
		hurtSound.persist = false;
	}

	/** Los huecos entre notas del jugador de mas de MIN_GAP s, pasado FROM, con su margen. */
	public static function findWindows(notes:Array<objects.Note>):Array<Array<Float>>
	{
		var times:Array<Float> = [for (note in notes) if (note.mustPress) note.strumTime / 1000];
		times.sort(function(a:Float, b:Float) return a < b ? -1 : (a > b ? 1 : 0));
		var out:Array<Array<Float>> = [];
		for (i in 0...times.length - 1)
			if (times[i + 1] - times[i] >= MIN_GAP && times[i + 1] > FROM)
			{
				var start:Float = Math.max(FROM, times[i] + MARGIN);
				var end:Float = times[i + 1] - MARGIN;
				if (end - start >= 5) out.push([start, end]);
			}
		return out;
	}

	// ------------------------------------------------------------------ cada fotograma
	public function update(elapsed:Float)
	{
		if (play.paused) return;
		if (windows == null) windows = findWindows(play.unspawnNotes);
		var t:Float = Conductor.songPosition / 1000;
		var at:Int = -1;
		if (play.startedCountdown && !play.endingSong && !play.isDead)
			for (i => w in windows)
				if (t >= w[0] && t <= w[1])
				{
					at = i;
					break;
				}
		if (at != current)
		{
			current = at;
			if (at > -1) open(windows[at][0]);
			else close();
		}
		var target:Float = 0;
		if (at > -1) target = FlxMath.bound(Math.min(t - windows[at][0], windows[at][1] - t) / 0.4, 0, 1);
		shown += (target - shown) * Math.min(1, elapsed * 14);
		if (active && at > -1) tick(elapsed, t, windows[at]);
		draw();
	}

	function open(start:Float)
	{
		active = true;
		patternIndex = 0;
		nextPattern = start + 1.2;
		invis = 0;
		soul.setPosition(innerRect.x + (innerRect.width - SOUL_SIZE) / 2, innerRect.y + (innerRect.height - SOUL_SIZE) / 2);
		forceGhost(true);
		FlxG.sound.play(Paths.sound('dustin/soul_transformation'), 0.4);
	}

	function close()
	{
		active = false;
		for (bone in bones)
		{
			play.remove(bone.spr, true);
			bone.spr.destroy();
		}
		bones = [];
		forceGhost(false);
	}

	function forceGhost(on:Bool)
	{
		if (on == ghostForced) return;
		ghostForced = on;
		ClientPrefs.data.ghostTapping = on ? true : oldGhost;
	}

	/** La pausa ve el ghost tapping de verdad (el de las opciones). */
	public function onPause(open:Bool)
	{
		if (!ghostForced) return;
		ClientPrefs.data.ghostTapping = open ? oldGhost : true;
	}

	function tick(elapsed:Float, t:Float, w:Array<Float>)
	{
		// el alma, con las cuatro flechas (el bot no la mueve)
		if (!play.cpuControlled)
		{
			var c:Controls = Controls.instance;
			var dx:Float = (c.pressed('note_right') ? 1 : 0) - (c.pressed('note_left') ? 1 : 0);
			var dy:Float = (c.pressed('note_down') ? 1 : 0) - (c.pressed('note_up') ? 1 : 0);
			if (dx != 0 && dy != 0) { dx *= 0.7071; dy *= 0.7071; }
			soul.x = FlxMath.bound(soul.x + dx * SOUL_SPEED * elapsed, innerRect.x, innerRect.right - SOUL_SIZE);
			soul.y = FlxMath.bound(soul.y + dy * SOUL_SPEED * elapsed, innerRect.y, innerRect.bottom - SOUL_SIZE);
		}
		// los patrones, uno cada dos pulsos, y ninguno en el ultimo segundo y medio
		var every:Float = Conductor.crochet * 2 / 1000;
		while (t >= nextPattern && nextPattern < w[1] - 1.8)
		{
			spawn(patternIndex % 6);
			patternIndex++;
			nextPattern += every;
		}
		// los huesos
		invis -= elapsed;
		var i:Int = bones.length;
		while (i-- > 0)
		{
			var bone:Bone = bones[i];
			bone.spr.x += bone.vx * elapsed;
			bone.spr.y += bone.vy * elapsed;
			bone.delay -= elapsed;
			if (isOut(bone))
			{
				bones.splice(i, 1);
				play.remove(bone.spr, true);
				bone.spr.destroy();
				continue;
			}
			clip(bone.spr);
			if (invis <= 0 && bone.spr.visible && touches(bone.spr)) hurt();
		}
		// parpadeo mientras dura la invulnerabilidad
		soul.alpha = invis > 0 ? (Std.int(invis * 16) % 2 == 0 ? 0.35 : 1) : 1;
	}

	inline function isOut(bone:Bone):Bool
		return bone.spr.x > innerRect.right + 40 || bone.spr.x + bone.spr.width < innerRect.x - 40
			|| bone.spr.y > innerRect.bottom + 40 || bone.spr.y + bone.spr.height < innerRect.y - 40;

	/** Lo que sale de la caja no se pinta (clipRect en el espacio del dibujo). */
	function clip(spr:FlxSprite)
	{
		var l:Float = Math.max(0, innerRect.x - spr.x);
		var r:Float = Math.min(spr.width, innerRect.right - spr.x);
		var tp:Float = Math.max(0, innerRect.y - spr.y);
		var b:Float = Math.min(spr.height, innerRect.bottom - spr.y);
		spr.visible = shown > 0.05 && r > l && b > tp;
		if (spr.visible) spr.clipRect = new FlxRect(l, tp, r - l, b - tp);
	}

	/** Zona de choque del alma (8x8 en el centro) contra la parte del hueso que cae dentro de la caja. */
	function touches(spr:FlxSprite):Bool
	{
		var sx:Float = soul.x + 4, sy:Float = soul.y + 4;
		var l:Float = Math.max(spr.x, innerRect.x), r:Float = Math.min(spr.x + spr.width, innerRect.right);
		var tp:Float = Math.max(spr.y, innerRect.y), b:Float = Math.min(spr.y + spr.height, innerRect.bottom);
		return sx + 8 > l && sx < r && sy + 8 > tp && sy < b;
	}

	function hurt()
	{
		invis = INVIS;
		hurtSound.play(true);
		if (play.cpuControlled) return; // el bot no mueve el alma: sin dano en las pruebas
		if (cards.poison(1) == 0) return; // carta roja: lo que no hay que tocar no hace nada
		play.attackHits++;
		play.addKarma(HIT_KARMA * play.healthLoss);
	}

	// ------------------------------------------------------------------ los patrones
	function spawn(pattern:Int)
	{
		var ix:Float = innerRect.x, iy:Float = innerRect.y, iw:Float = innerRect.width, ih:Float = innerRect.height;
		var speed:Float = 215;
		switch (pattern)
		{
			case 0: wallX(ix + iw + 4, -speed);
			case 1: wallX(ix - BONE_W - 4, speed);
			case 2: wallY(iy - BONE_W - 4, speed * 0.85);
			case 3: // huesos bajos, de la derecha: se esquivan subiendo
				for (k in 0...2) bone(ix + iw + 4 + k * 105, iy + ih - 62, BONE_W, 62, -speed * 0.9, 0);
			case 4: wallY(iy + ih + 4, -speed * 0.85);
			case 5: // dos muros, uno de cada lado, con los huecos a distinta altura
				wallX(ix + iw + 4, -speed * 0.9);
				wallX(ix - BONE_W - 4 - 110, speed * 0.9);
		}
	}

	/** Un muro de huesos de arriba abajo con un hueco, que cruza la caja en horizontal. */
	function wallX(x:Float, vx:Float)
	{
		var gapY:Float = random.float(innerRect.y + 22 + GAP / 2, innerRect.bottom - 22 - GAP / 2);
		bone(x, innerRect.y, BONE_W, gapY - GAP / 2 - innerRect.y, vx, 0);
		bone(x, gapY + GAP / 2, BONE_W, innerRect.bottom - gapY - GAP / 2, vx, 0);
	}

	/** Un muro de huesos de lado a lado con un hueco, que cruza la caja en vertical. */
	function wallY(y:Float, vy:Float)
	{
		var gapX:Float = random.float(innerRect.x + 30 + GAP / 2, innerRect.right - 30 - GAP / 2);
		bone(innerRect.x, y, gapX - GAP / 2 - innerRect.x, BONE_W, 0, vy);
		bone(gapX + GAP / 2, y, innerRect.right - gapX - GAP / 2, BONE_W, 0, vy);
	}

	function bone(x:Float, y:Float, w:Float, h:Float, vx:Float, vy:Float)
	{
		if (w < 2 || h < 2) return;
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), FlxColor.WHITE);
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.antialiasing = false;
		spr.visible = false;
		play.add(spr);
		bones.push({spr: spr, vx: vx, vy: vy, delay: 0});
	}

	/** Cajas y alma con su transparencia. */
	function draw()
	{
		var show:Bool = shown > 0.02;
		for (spr in [outer, inner, soul])
		{
			spr.visible = show;
			if (spr != soul) spr.alpha = shown;
		}
		if (!show || invis > 0) return;
		soul.alpha = shown;
	}

	public function destroy()
	{
		ClientPrefs.data.ghostTapping = oldGhost;
		innerRect.put();
		play = null;
	}
}

private typedef Bone =
{
	var spr:FlxSprite;
	var vx:Float;
	var vy:Float;
	var delay:Float;
}
