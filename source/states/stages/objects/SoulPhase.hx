package states.stages.objects;

import backend.CardLife;
import flixel.math.FlxRandom;
import flixel.math.FlxRect;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.stages.HeatwaveStage.HeatwaveBattleBox;

/**
 * La fase del alma de Undertale de Cat Patella (21/12/2026, respuesta del usuario P4: «karma y alma, esquivar cuando no canta BF,
 * como en Heatwave»). Heatwave (HeatwaveStage) lleva su batalla dentro de un escenario de 1.900 lineas con camaras propias; esto es
 * una version corta y sin camaras nuevas: una caja de Undertale en el centro de la pantalla (camOther, que no se apaga con el HUD),
 * el alma roja que se mueve con las cuatro flechas y huesos que cruzan la caja con un hueco por donde pasar.
 *
 * 23/12/2026 (correcciones suyas): caja de 460x320 con borde 8 y alma de 24 px (como en Heatwave), el fondo se oscurece a la mitad
 * (`camHUD.bgColor`), la caja entra creciendo y girando como la de Heatwave (`HeatwaveBattleBox`) y los huesos son los de Undertale
 * (`gorefield/stages/patella/soul/`, de Giaxeri/Determination-Battle-Simulator). La caja crecio 1,345 de ancho y 1,6 de alto por
 * dentro: las velocidades y los huecos crecen igual (`SX`, `SY`), para que cueste lo mismo que antes.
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
 *
 * 24/12/2026: la usan tambien The Uprising, Thermal Shock, Blackened y Cataclysm. Con `damage` puesto, un golpe quita esa vida de una vez (sin karma) y
 * **ninguna carta ayuda** (decision del usuario): ni la roja. Los golpes van igual a `attackHits` (mision 'dodge').
 */
@:access(states.PlayState)
class SoulPhase
{
	static inline final BOX_W:Int = 460;
	static inline final BOX_H:Int = 320;
	static inline final BORDER:Int = 8;
	/** Lo que crecio el interior de la caja respecto a la primera (330x190): velocidades y huecos, por estos. */
	static inline final SX:Float = 444 / 330;
	static inline final SY:Float = 304 / 190;
	static inline final SOUL_SIZE:Int = 24;
	/** Lado del cuadrado de choque, en el centro del alma. */
	static inline final SOUL_HIT:Int = 12;
	static inline final SOUL_SPEED:Float = 210;
	static inline final INVIS:Float = 0.7;
	/** El karma que da un golpe (un fallo normal, 0,16). */
	static inline final HIT_KARMA:Float = 0.12;
	static inline final BONES:String = 'gorefield/stages/patella/soul/';
	/** Los huesos se dibujan al doble: 10 px de dibujo, 20 en pantalla (la caña, 12). */
	static inline final BONE_SCALE:Int = 2;
	static inline final BONE_W:Int = 20;
	/** Alto del hueco por el que pasa el alma (antes de crecer). */
	static inline final GAP:Float = 82;
	/** Los huecos para el alma: lo que hace falta de silencio del jugador (s) y el margen de cada lado. */
	static inline final MIN_GAP:Float = 6.5;
	static inline final MARGIN:Float = 1.2;
	/** Los huesos solo salen pasado este segundo de cancion (el paso 640 a 120 BPM). */
	static inline final FROM:Float = 80;

	/** Los huecos [inicio, fin] en segundos de cancion (se buscan en el primer fotograma, cuando ya estan los bloques «!»). */
	public var windows:Array<Array<Float>>;

	/** Mas de 0: lo que quita un golpe (la barra entera es 2), en vez de dar karma. */
	public var damage:Float = 0;
	/** Cada cuantos segundos sale un patron (0: cada dos pulsos), y como de rapido van. */
	public var period:Float = 0;
	public var speed:Float = 1;
	/** El color de los huesos y las formas que salen (ver `spawn`), en orden. */
	public var boneColor:FlxColor = FlxColor.WHITE;
	public var patterns:Array<Int> = [0, 1, 2, 3, 4, 5];
	/** Hay una fase abierta. */
	public var isOpen(get, never):Bool;
	inline function get_isOpen():Bool return current > -1;
	var help:FlxText;
	static var hurtTest:Bool = Sys.args().contains('-nododge');

	var play:PlayState;
	var cam:FlxCamera;
	var cards:CardLife;
	var box:HeatwaveBattleBox;
	/** El angulo y el tamano a los que va la caja (entra de 50x50 girada 90 grados y sale igual). */
	var boxAlpha:Float = 0;
	var dim:Float = 0;
	/** La cancion apaga el HUD a mitad del cuadro (pasos 694 a 768) y con el se iba la oscuridad: lo que le falte lo pone este negro, en la
		camara del cuadro y por debajo de el. */
	var shade:FlxSprite;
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
		innerRect = FlxRect.get(x + BORDER, y + BORDER, BOX_W - BORDER * 2, BOX_H - BORDER * 2);
		shade = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		shade.scale.set(FlxG.width * 2, FlxG.height * 2);
		shade.updateHitbox();
		shade.screenCenter();
		shade.scrollFactor.set();
		shade.cameras = [cam];
		shade.visible = false;
		play.add(shade);
		box = new HeatwaveBattleBox(50, 50, BORDER);
		soul = new FlxSprite().loadGraphic(Paths.image('dustin/undertale/spr_heart_0'));
		soul.scale.set(SOUL_SIZE / soul.frameWidth, SOUL_SIZE / soul.frameHeight);
		soul.updateHitbox();
		soul.color = 0xFFFF0000;
		soul.antialiasing = false;
		for (spr in [box, soul])
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			play.add(spr);
		}
		help = new FlxText(0, box.y, FlxG.width, 'MOVE THE SOUL WITH YOUR NOTE KEYS!', 30);
		help.setFormat(Paths.font('vcr.ttf'), 30, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.scrollFactor.set();
		help.cameras = [cam];
		help.y = y - 52;
		help.visible = false;
		play.add(help);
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
		animateBox(elapsed, at > -1);
		if (active && at > -1) tick(elapsed, t, windows[at]);
		draw();
	}

	/** La caja crece girando al entrar y se encoge girando al salir (como `boxOpen` y `boxClose` de Heatwave), y el juego de detras se
		oscurece a la mitad mientras dura. */
	function animateBox(elapsed:Float, open:Bool)
	{
		var k:Float = 1 - Math.pow(5 / 6, elapsed * 60);
		box.bWidth = FlxMath.lerp(box.bWidth, open ? BOX_W : 40, k);
		box.bHeight = FlxMath.lerp(box.bHeight, open ? BOX_H : 40, k);
		box.angle = FlxMath.lerp(box.angle, open ? 0 : 90, k);
		box.x = (FlxG.width - box.bWidth) / 2;
		box.y = (FlxG.height - box.bHeight) / 2;
		// al cerrar, primero se encoge y luego se apaga
		if (open) boxAlpha = 1;
		else if (box.bWidth < 90) boxAlpha = Math.max(0, boxAlpha - elapsed * 4);
		shown = open ? Math.min(1, shown + elapsed * 2.5) : Math.max(0, shown - elapsed * 4);
		var next:Float = open ? Math.min(0.5, dim + elapsed * 0.8) : Math.max(0, dim - elapsed * 1.2);
		if (next != dim)
		{
			dim = next;
			play.camHUD.bgColor = FlxColor.fromRGBFloat(0, 0, 0, dim);
		}
	}

	function open(start:Float)
	{
		active = true;
		patternIndex = 0;
		nextPattern = start + 1.2;
		invis = 0;
		soul.setPosition(innerRect.x + (innerRect.width - SOUL_SIZE) / 2, innerRect.y + (innerRect.height - SOUL_SIZE) / 2);
		box.bWidth = box.bHeight = 50;
		box.angle = 90;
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

	/** Al morir con la caja abierta: el oscurecido va en el fondo de camHUD, que se dibuja encima del game over. */
	public function onDeath()
	{
		dim = 0;
		play.camHUD.bgColor = FlxColor.TRANSPARENT;
	}

	/** Se abre un subestado: la pausa o la muerte. */
	public function onSubState(state:flixel.FlxSubState)
	{
		onPause(true);
		if (Std.isOfType(state, substates.GameOverSubstate)) onDeath();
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
			soul.x = FlxMath.bound(soul.x + dx * SOUL_SPEED * SX * elapsed, innerRect.x, innerRect.right - SOUL_SIZE);
			soul.y = FlxMath.bound(soul.y + dy * SOUL_SPEED * SY * elapsed, innerRect.y, innerRect.bottom - SOUL_SIZE);
		}
		// los patrones, uno cada dos pulsos, y ninguno en el ultimo segundo y medio
		var every:Float = period > 0 ? period : Conductor.crochet * 2 / 1000;
		while (t >= nextPattern && nextPattern < w[1] - 1.8)
		{
			spawn(patterns[patternIndex % patterns.length]);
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
			if (isOut(bone))
			{
				bones.splice(i, 1);
				play.remove(bone.spr, true);
				bone.spr.destroy();
				continue;
			}
			clip(bone.spr);
			if (invis <= 0 && bone.spr.visible && touches(bone)) hurt();
		}
		// parpadeo mientras dura la invulnerabilidad
		soul.alpha = invis > 0 ? (Std.int(invis * 16) % 2 == 0 ? 0.35 : 1) : 1;
	}

	/** Fuera: ha pasado la caja en el sentido en que va. Los que aun no han llegado (el segundo muro y el segundo hueso bajo salen mas
		lejos) se quedan; antes se borraban nada mas salir. */
	inline function isOut(bone:Bone):Bool
		return (bone.vx < 0 && bone.spr.x + bone.spr.width < innerRect.x) || (bone.vx > 0 && bone.spr.x > innerRect.right)
			|| (bone.vy < 0 && bone.spr.y + bone.spr.height < innerRect.y) || (bone.vy > 0 && bone.spr.y > innerRect.bottom);

	/** Lo que sale de la caja no se pinta (clipRect en pixeles del dibujo, que va al doble). */
	function clip(spr:FlxSprite)
	{
		var l:Float = Math.max(0, innerRect.x - spr.x);
		var r:Float = Math.min(spr.width, innerRect.right - spr.x);
		var tp:Float = Math.max(0, innerRect.y - spr.y);
		var b:Float = Math.min(spr.height, innerRect.bottom - spr.y);
		spr.visible = shown > 0.05 && r > l && b > tp;
		if (spr.visible) spr.clipRect = new FlxRect(l / BONE_SCALE, tp / BONE_SCALE, (r - l) / BONE_SCALE, (b - tp) / BONE_SCALE);
	}

	/** Zona de choque del alma (un cuadrado en el centro) contra la caña del hueso (sin los 4 px de cada lado de las puntas) dentro de la caja. */
	function touches(bone:Bone):Bool
	{
		var spr:FlxSprite = bone.spr;
		var edge:Float = (SOUL_SIZE - SOUL_HIT) / 2;
		var sx:Float = soul.x + edge, sy:Float = soul.y + edge;
		var ix:Float = bone.across ? 0 : 4, iy:Float = bone.across ? 4 : 0;
		var l:Float = Math.max(spr.x + ix, innerRect.x), r:Float = Math.min(spr.x + spr.width - ix, innerRect.right);
		var tp:Float = Math.max(spr.y + iy, innerRect.y), b:Float = Math.min(spr.y + spr.height - iy, innerRect.bottom);
		return sx + SOUL_HIT > l && sx < r && sy + SOUL_HIT > tp && sy < b;
	}

	function hurt()
	{
		invis = INVIS;
		hurtSound.play(true);
		if (play.cpuControlled && !hurtTest) return; // el bot no mueve el alma: sin dano en las pruebas (con -nododge, si)
		if (damage > 0) // sin cartas que valgan
		{
			play.attackHits++;
			play.health -= damage * play.healthLoss;
			return;
		}
		if (cards.poison(1) == 0) return; // carta roja: lo que no hay que tocar no hace nada
		play.attackHits++;
		play.addKarma(HIT_KARMA * play.healthLoss);
	}

	// ------------------------------------------------------------------ los patrones
	function spawn(pattern:Int)
	{
		var ix:Float = innerRect.x, iy:Float = innerRect.y, iw:Float = innerRect.width, ih:Float = innerRect.height;
		var speed:Float = 215 * SX * this.speed; // de lado a lado
		var fall:Float = 215 * 0.85 * SY * this.speed; // de arriba abajo
		switch (pattern)
		{
			case 0: wallX(ix + iw + 4, -speed);
			case 1: wallX(ix - BONE_W - 4, speed);
			case 2: wallY(iy - BONE_W - 4, fall);
			case 3: // huesos bajos, de la derecha: se esquivan subiendo
				for (k in 0...2) bone(ix + iw + 4 + k * 105 * SX, iy + ih - 62 * SY, 62 * SY, false, -speed * 0.9, 0);
			case 4: wallY(iy + ih + 4, -fall);
			case 5: // dos muros, uno de cada lado, con los huecos a distinta altura
				wallX(ix + iw + 4, -speed * 0.9);
				wallX(ix - BONE_W - 4 - 110 * SX, speed * 0.9);
		}
	}

	/** Un muro de huesos de arriba abajo con un hueco, que cruza la caja en horizontal. */
	function wallX(x:Float, vx:Float)
	{
		var gap:Float = GAP * SY;
		var gapY:Float = random.float(innerRect.y + 22 * SY + gap / 2, innerRect.bottom - 22 * SY - gap / 2);
		bone(x, innerRect.y, gapY - gap / 2 - innerRect.y, false, vx, 0);
		bone(x, gapY + gap / 2, innerRect.bottom - gapY - gap / 2, false, vx, 0);
	}

	/** Un muro de huesos de lado a lado con un hueco, que cruza la caja en vertical. */
	function wallY(y:Float, vy:Float)
	{
		var gap:Float = GAP * SX;
		var gapX:Float = random.float(innerRect.x + 30 * SX + gap / 2, innerRect.right - 30 * SX - gap / 2);
		bone(innerRect.x, y, gapX - gap / 2 - innerRect.x, true, 0, vy);
		bone(gapX + gap / 2, y, innerRect.right - gapX - gap / 2, true, 0, vy);
	}

	/** Un hueso de `length` px en pantalla, tumbado (`across`) o de pie: las dos puntas del dibujo y la caña repetida hasta esa medida. */
	function bone(x:Float, y:Float, length:Float, across:Bool, vx:Float, vy:Float)
	{
		var n:Int = Std.int(Math.round(length / BONE_SCALE));
		if (n < 12) return;
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(boneGraphic(n, across));
		spr.scale.set(BONE_SCALE, BONE_SCALE);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.antialiasing = false;
		spr.color = boneColor;
		spr.visible = false;
		play.insert(play.members.indexOf(soul), spr); // el alma, siempre encima
		bones.push({spr: spr, vx: vx, vy: vy, across: across});
	}

	/** El dibujo de un hueso de `n` px (guardado por medida): 6 px de cada punta del hueso largo y, en medio, una linea de su caña. */
	static function boneGraphic(n:Int, across:Bool):flixel.graphics.FlxGraphic
	{
		var key:String = 'soul-bone-' + (across ? 'h' : 'v') + n;
		var cached:flixel.graphics.FlxGraphic = FlxG.bitmap.get(key);
		if (cached != null) return cached;
		var source:FlxSprite = new FlxSprite().loadGraphic(Paths.image(BONES + (across ? 'spr_s_bonewall_wide_0' : 'spr_s_bonewall_tall_0'), null, false));
		var from = source.pixels;
		var made:FlxSprite = new FlxSprite().makeGraphic(across ? n : 10, across ? 10 : n, FlxColor.TRANSPARENT, true, key);
		var to = made.pixels;
		if (across)
		{
			to.copyPixels(from, new Rectangle(0, 0, 6, 10), new Point(0, 0));
			for (i in 6...n - 6) to.copyPixels(from, new Rectangle(100, 0, 1, 10), new Point(i, 0));
			to.copyPixels(from, new Rectangle(from.width - 6, 0, 6, 10), new Point(n - 6, 0));
		}
		else
		{
			to.copyPixels(from, new Rectangle(0, 0, 10, 6), new Point(0, 0));
			for (i in 6...n - 6) to.copyPixels(from, new Rectangle(0, 100, 10, 1), new Point(0, i));
			to.copyPixels(from, new Rectangle(0, from.height - 6, 10, 6), new Point(0, n - 6));
		}
		var graphic:flixel.graphics.FlxGraphic = made.graphic;
		graphic.destroyOnNoUse = false;
		source.destroy();
		made.destroy();
		return graphic;
	}

	/** La caja y el alma con su transparencia. */
	function draw()
	{
		shade.alpha = dim * (1 - FlxMath.bound(play.camHUD.alpha, 0, 1));
		shade.visible = shade.alpha > 0.01;
		box.visible = boxAlpha > 0.02;
		box.alpha = boxAlpha;
		soul.visible = shown > 0.02;
		if (soul.visible && invis <= 0) soul.alpha = shown;
		help.visible = damage > 0 && current > -1 && windows[current] == windows[0] && shown > 0.1;
		if (help.visible) help.alpha = shown;
	}

	public function destroy()
	{
		ClientPrefs.data.ghostTapping = oldGhost;
		if (play != null && play.camHUD != null) play.camHUD.bgColor = FlxColor.TRANSPARENT;
		innerRect.put();
		play = null;
	}
}

private typedef Bone =
{
	var spr:FlxSprite;
	var vx:Float;
	var vy:Float;
	var across:Bool;
}
