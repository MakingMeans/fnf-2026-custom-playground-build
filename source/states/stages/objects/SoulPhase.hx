package states.stages.objects;

import flixel.math.FlxRandom;
import flixel.math.FlxRect;
import openfl.geom.Point;
import flixel.text.FlxText.FlxTextFormat;
import flixel.text.FlxText.FlxTextFormatMarkerPair;
import openfl.geom.Rectangle;
import states.stages.HeatwaveStage.HeatwaveBattleBox;

/**
 * La fase del alma de Undertale de Cat Patella (21/12/2026, respuesta del usuario P4: esquivar cuando no canta BF, como en Heatwave). Heatwave (HeatwaveStage) lleva su batalla dentro de un escenario de 1.900 lineas con camaras propias; esto es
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
 *  - Los ataques: un patron cada dos pulsos o mas (`every`), siempre telegrafiados (se ven entrar antes de tocar el alma).
 *  - Un golpe (alma dentro del hueso, con una zona de choque de 12x12) quita `damage` de vida y deja 0,7 s de invulnerabilidad con el alma
 *    parpadeando. Cuenta en `play.attackHits` (misiones 'nohit' y 'dodge'). **Ninguna carta ayuda** (decision del usuario, 24/12/2026).
 *    Desde el 25/12/2026 (suyo) quita el doble: un cuarto de la barra, 20 % en Cat Patella y 30 % en las tres mas duras.
 *  - Se mueve con sus propias teclas (`soul_*`, 25/12/2026, suyo): Options > Controls, SOUL.
 * El escenario llama a `update(elapsed)` cada fotograma.
 *
 * 24/12/2026: la usan tambien The Uprising, Thermal Shock, Blackened y Cataclysm.
 *
 * 24/12/2026 (PLAN_CORRECCIONES_24-12, seccion 6): cinco modos, como en Undertale, cada cancion con los suyos (`forSong`):
 *  - 'red', libre. Ademas de los blancos, ataques celestes (no moverse) y naranjas (no pararse): `SoulAttack.kind`.
 *  - 'blue', con gravedad: se salta con la direccion contraria al suelo (mas alto si se mantiene), y el suelo puede cambiar de pared ('slam'; desde el
 *    30/12/2026, suyo, avisa medio segundo antes, apaga lo que este cruzando y no le pueden dar nada mas caer).
 *  - 'green', quieta en una caja pequena: un escudo hacia uno de los cuatro lados para las lanzas; las amarillas cambian de lado al final.
 *  - 'yellow', boca abajo y libre: dispara hacia arriba con `soul_shoot` (ESPACIO).
 *  - 'purple', por tres hilos: arriba y abajo cambian de hilo.
 * Los dibujos y sonidos, de Undertale (tools/build_soul_art.py); los patrones, nuestros. Con el bot, el alma esquiva sola mirando un segundo adelante
 * (`think`), que es como se comprueba que todo se puede esquivar; con -nododge se queda quieta.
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
	static inline final BONES:String = 'gorefield/stages/patella/soul/';
	/** Los huesos se dibujan al doble: 10 px de dibujo, 20 en pantalla (la caña, 12). */
	static inline final BONE_SCALE:Int = 2;
	static inline final BONE_W:Int = 20;
	/** Alto del hueco por el que pasa el alma (antes de crecer). */
	static inline final GAP:Float = 82;
	/** Los huecos para el alma: lo que hace falta de silencio del jugador (s) y el margen de cada lado. */
	static inline final MIN_GAP:Float = 6.5;
	static inline final MARGIN:Float = 1.2;
	static inline final ART:String = 'soul/';
	/** Alma azul (px/s y px/s2): el impulso del salto, a lo que cae al soltar y la gravedad. Con esto sube unos 130 px y tarda 1,07 s en caer. */
	static inline final JUMP:Float = 484;
	static inline final CUT:Float = 150;
	static inline final GRAVITY:Float = 900;
	/** Los empujones, justos (el usuario, 30/12/2026): lo que avisan antes de lanzarla y lo que esta sin que le puedan dar al caer. */
	static inline final PUSH_WARN:Float = 0.5;
	static inline final LANDING:Float = 0.35;
	static inline final DOWN:Int = 0;
	static inline final LEFT:Int = 1;
	static inline final UP:Int = 2;
	static inline final RIGHT:Int = 3;
	/** Alma verde: lado de la caja, distancia del escudo y velocidad de las lanzas. */
	static inline final GREEN_BOX:Int = 150;
	static inline final SHIELD:Float = 38;
	static inline final SPEAR_SPEED:Float = 330;
	static inline final BULLET_SPEED:Float = 720;
	static inline final RELOAD:Float = 0.22;
	/** Lo que se explica encima de la caja la primera vez que sale cada modo, por el orden de `soul_help` (game_lines.json); la ultima, los colores de los huesos. */
	static final HELP:Array<String> = ['red', 'blue', 'green', 'yellow', 'purple'];

	static function rules():String
		return backend.GameLines.at('soul_help', HELP.length);

	/** Lo minimo entre patron y patron (s); se redondea a pulsos hacia arriba. */
	static final PACE:Map<String, Float> = ['red' => 1, 'blue' => 1.3, 'green' => 0.42, 'yellow' => 1.5, 'purple' => 0.75];
	/** Los huesos solo salen pasado este segundo de cancion (el paso 640 a 120 BPM). */
	static inline final FROM:Float = 80;

	/** Los huecos [inicio, fin] en segundos de cancion (se buscan en el primer fotograma, cuando ya estan los bloques «!»). */
	public var windows:Array<Array<Float>>;

	/** Lo que quita un golpe (la barra entera es 2). */
	public var damage:Float = 0.5;
	/** Si sus golpes cuentan para la mision de no dejarse dar. */
	public var counts:Bool = true;
	/** Como de rapido van los ataques. */
	public var speed:Float = 1;
	/** Lo que tarda en salir el primer patron, lo que se deja al final sin ninguno y el ritmo de cada modo si la cancion no quiere el de siempre (Choma: huecos de 5 s). */
	public var lead:Float = 1.2;
	public var tail:Float = 1.8;
	public var paces:Map<String, Float> = [];
	/** Cada hueco sigue con los patrones donde lo dejo el anterior, en vez de empezar siempre por el primero (The Uprising: caben dos o tres en cada uno). */
	public var carriesOn:Bool = false;
	/** El modo de cada hueco, en orden (si hay mas huecos que modos, se repiten), y los patrones de cada modo. */
	public var modes:Array<String> = ['red'];
	public var patterns:Map<String, Array<String>> = [
		'red' => ['wallR', 'wallL', 'fallWall', 'low', 'riseWall', 'double'],
		'blue' => ['hop', 'gate', 'slam', 'twin', 'gate', 'slam'],
		'yellow' => ['lie'],
		'purple' => ['two', 'both', 'croissant', 'two', 'train', 'donut']
	];
	/** Lo que dicen las mentiras del modo amarillo. */
	public var lies:Array<String> = ['I DID NOTHING'];
	/** Hay una fase abierta. */
	public var isOpen(get, never):Bool;
	inline function get_isOpen():Bool return current > -1;
	var help:FlxText;
	static var hurtTest:Bool = Sys.args().contains('-nododge');

	var play:PlayState;
	var cam:FlxCamera;
	var box:HeatwaveBattleBox;
	/** El angulo y el tamano a los que va la caja (entra de 50x50 girada 90 grados y sale igual). */
	var boxAlpha:Float = 0;
	var dim:Float = 0;
	/** La cancion apaga el HUD a mitad del cuadro (pasos 694 a 768) y con el se iba la oscuridad: lo que le falte lo pone este negro, en la
		camara del cuadro y por debajo de el. */
	var shade:FlxSprite;
	var soul:FlxSprite;
	var attacks:Array<SoulAttack> = [];
	var mode:String = 'red';
	/** Medidas de la caja en este modo. */
	var boxW:Float = BOX_W;
	var boxH:Float = BOX_H;
	var seen:Array<String> = [];
	var help2:FlxText;
	/** Se ha movido en este fotograma (los celestes y los naranjas lo miran). */
	var moving:Bool = false;
	/** Alma azul: donde esta el suelo, la velocidad con la que se aleja de el y si va lanzada contra la pared. */
	var ground:Int = DOWN;
	var rise:Float = 0;
	var thrown:Bool = false;
	/** La pared a la que la van a lanzar (-1, ninguna), lo que falta y lo que le queda de no llevarse golpes tras caer. */
	var pushTo:Int = -1;
	var pushIn:Float = 0;
	var landed:Float = 0;
	/** Alma verde: el escudo, hacia que lado mira y cuando llega la siguiente lanza. */
	var shield:FlxSprite;
	var facing:Int = UP;
	var nextSpear:Float = 0;
	var lastSide:Int = -1;
	/** Alma amarilla: sus balas. */
	var bullets:Array<FlxSprite> = [];
	var reload:Float = 0;
	/** Alma morada: los tres hilos y en cual esta. */
	var strings:Array<FlxSprite> = [];
	var string:Int = 1;
	/** El bot: lo que ha decidido, y los golpes que se ha llevado (para las pruebas). */
	var botX:Int = 0;
	var botY:Int = 0;
	var botHold:Float = 0;
	var botHits:Int = 0;
	#if debug public static var botTotal:Int = 0; #end // los de toda la cancion: los apunta SongTester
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
		soul = new FlxSprite().loadGraphic(Paths.image(ART + 'hearts'), true, 16, 16);
		for (i => mode in ['red', 'blue', 'green', 'yellow', 'purple', 'cyan', 'orange']) soul.animation.add(mode, [i]);
		soul.scale.set(SOUL_SIZE / soul.frameWidth, SOUL_SIZE / soul.frameHeight);
		soul.updateHitbox();
		soul.antialiasing = false;
		shield = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		strings = [for (i in 0...3) new FlxSprite().makeGraphic(1, 1, 0xFF9A3BC4)];
		for (spr in [(box : FlxSprite)].concat(strings).concat([soul, shield]))
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			play.add(spr);
		}
		help = new FlxText(0, box.y, FlxG.width, '', 30);
		help.setFormat(Paths.font('vcr.ttf'), 30, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.scrollFactor.set();
		help.cameras = [cam];
		help.visible = false;
		play.add(help);
		help2 = new FlxText(0, y + BOX_H + 14, FlxG.width, '', 26);
		help2.setFormat(Paths.font('vcr.ttf'), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help2.borderSize = 3;
		help2.scrollFactor.set();
		help2.cameras = [cam];
		help2.applyMarkup(rules(), [new FlxTextFormatMarkerPair(new FlxTextFormat(SoulAttack.COLORS[1]), '@'), new FlxTextFormatMarkerPair(new FlxTextFormat(SoulAttack.COLORS[2]), '#')]);
		help2.visible = false;
		play.add(help2);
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
		box.bWidth = FlxMath.lerp(box.bWidth, open ? boxW : 40, k);
		box.bHeight = FlxMath.lerp(box.bHeight, open ? boxH : 40, k);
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

	/** Con las teclas (o los botones del mando) que tenga puestas para el alma. */
	function helpText(mode:String):String
		return backend.GameLines.at('soul_help', HELP.indexOf(mode), ['MOVE' => backend.DanmakuKeys.move('soul'), 'SHOOT' => backend.InputFormatter.actionName('soul_shoot').toUpperCase()]);

	function open(start:Float)
	{
		raise();
		// se entra a mitad (la jeringa de Return by Death o un punto de control): los ataques, desde ahora, no todos los atrasados de golpe
		var now:Float = Conductor.songPosition / 1000;
		if (now - start > 0.5) start = now;
		play.sawMechanic('soul');
		active = play.phase = true;
		mode = modes[current % modes.length];
		boxW = mode == 'green' ? GREEN_BOX : BOX_W;
		boxH = mode == 'green' ? GREEN_BOX : BOX_H;
		innerRect.set((FlxG.width - boxW) / 2 + BORDER, (FlxG.height - boxH) / 2 + BORDER, boxW - BORDER * 2, boxH - BORDER * 2);
		if (!carriesOn) patternIndex = 0;
		nextPattern = start + lead;
		invis = reload = rise = botHold = landed = 0;
		pushTo = -1;
		ground = DOWN;
		facing = UP;
		string = 1;
		lastSide = -1;
		thrown = false;
		botHits = 0;
		soul.setPosition(innerRect.x + (innerRect.width - SOUL_SIZE) / 2, innerRect.y + (innerRect.height - SOUL_SIZE) / 2);
		soul.animation.play(mode);
		turnSoul();
		box.bWidth = box.bHeight = 50;
		box.angle = 90;
		for (i => line in strings)
		{
			line.setGraphicSize(Std.int(innerRect.width), 3);
			line.updateHitbox();
			line.setPosition(innerRect.x, stringY(i) + SOUL_SIZE / 2 - 1);
		}
		if (mode == 'green')
		{
			var every:Float = pace();
			var change = Conductor.getBPMFromSeconds((start + 1) * 1000);
			nextSpear = change.songTime / 1000 + Math.ceil((start + 1.9 - change.songTime / 1000) / every) * every; // llegan a tiempo con la musica
		}
		var first:Bool = !seen.contains(mode);
		if (first) seen.push(mode);
		help.visible = help2.visible = first;
		if (first)
		{
			help.applyMarkup(helpText(mode), [new FlxTextFormatMarkerPair(new FlxTextFormat(0xFFFFE34A), '~')]);
			// en la verde las lanzas llegan de los cuatro lados: el texto, a la izquierda y por encima de la que viene de ahi
			help.fieldWidth = mode == 'green' ? 470 : FlxG.width;
			help.x = mode == 'green' ? 60 : 0;
			help.y = mode == 'green' ? 208 : innerRect.y - BORDER - 16 - help.height;
			help2.visible = colored(mode);
		}
		forceGhost(true);
		FlxG.sound.play(Paths.sound('dustin/soul_transformation'), 0.4);
	}

	/** La caja, el alma y sus textos, por encima de todo lo que se haya puesto despues de crearlos: la segunda cinematica de Cataclysm es un
		video a pantalla completa en esta camara, que se carga a mitad de cancion y dejaba la seccion entera sin verse (25/12/2026). El negro de
		`shade` queda entre el video y la caja. */
	function raise()
	{
		for (spr in [shade, (box : FlxSprite)].concat(strings).concat([soul, shield, help, help2]))
		{
			play.remove(spr, true);
			play.add(spr);
		}
	}

	/** Ese modo lleva ataques celestes o naranjas en esta cancion. */
	function colored(mode:String):Bool
	{
		for (name in patterns[mode] ?? [])
			if (['cyanR', 'orangeL', 'cyanOrange', 'iceRow', 'fireRow', 'iceFire', 'blastCyan', 'blastOrange', 'tall'].contains(name)) return true;
		return false;
	}

	function close()
	{
		active = play.phase = false;
		// lo que quede dentro se apaga con la caja, no de golpe (30/12/2026)
		for (attack in attacks)
		{
			attack.solid = false;
			FlxTween.cancelTweensOf(attack.spr);
			FlxTween.tween(attack.spr, {alpha: 0}, 0.16, {onComplete: _ -> drop(attack)});
		}
		attacks = [];
		for (bullet in bullets)
			FlxTween.tween(bullet, {alpha: 0}, 0.16, {onComplete: function(_)
			{
				play.remove(bullet, true);
				bullet.destroy();
			}});
		bullets = [];
		soul.angle = 0;
		forceGhost(false);
		#if debug
		trace('ALMA $mode: patrones $patternIndex, golpes ${play.attackHits}, del bot $botHits');
		#end
	}

	function drop(attack:SoulAttack)
	{
		FlxTween.cancelTweensOf(attack.spr); // el destello de una placa a medio romper
		play.remove(attack.spr, true);
		attack.spr.destroy();
	}

	/** Cada cuantos segundos sale un patron en este modo: pulsos enteros. */
	function pace():Float
	{
		var beat:Float = Conductor.crochet / 1000;
		var least:Float = paces.exists(mode) ? paces[mode] : PACE[mode];
		for (name in patterns[mode] ?? [])
			if (name.startsWith('blast') || name == 'beam') least = Math.max(least, 1.4);
			else if (name == 'birds') least = 2.6;
		return Math.ceil(least / beat - 0.05) * beat;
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
		soul.angle = 0;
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
		var oldX:Float = soul.x, oldY:Float = soul.y;
		var bot:Bool = play.autoMechanics;
		if (bot) hurtTest ? {botX = botY = 0; botHold = 0;} : think(elapsed);
		var c:Controls = Controls.instance;
		var dx:Int = bot ? botX : (c.pressed('soul_right') ? 1 : 0) - (c.pressed('soul_left') ? 1 : 0);
		var dy:Int = bot ? botY : (c.pressed('soul_down') ? 1 : 0) - (c.pressed('soul_up') ? 1 : 0);
		switch (mode)
		{
			case 'blue': moveBlue(elapsed, dx, dy, bot);
			case 'green': turnShield(c, bot);
			case 'purple': movePurple(elapsed, dx, c, bot);
			default:
				if (!moveOwn(elapsed, dx, dy)) moveFree(elapsed, dx, dy);
		}
		moving = Math.abs(soul.x - oldX) + Math.abs(soul.y - oldY) > 0.01;
		if (mode == 'yellow') shoot(elapsed, bot || c.pressed('soul_shoot'));

		// los patrones, y ninguno en el ultimo segundo y medio
		if (mode == 'green') while (nextSpear - 1.2 <= t && nextSpear < w[1] - 0.5)
		{
			spear(t, (nextSpear - w[0]) / (w[1] - w[0]) > 0.45);
			patternIndex++;
			nextSpear += pace();
		}
		else while (t >= nextPattern && nextPattern < w[1] - tail)
		{
			var list:Array<String> = patterns[mode];
			var pattern:String = list[patternIndex % list.length];
			spawn(pattern);
			patternIndex++;
			nextPattern += pace();
			if (pattern == 'slam') // el aviso va aparte: lo siguiente no llega con los pinchos fuera
			{
				var beat:Float = Conductor.crochet / 1000;
				nextPattern += Math.ceil(PUSH_WARN / beat - 0.05) * beat;
			}
		}
		if (pushTo > -1 && (pushIn -= elapsed) <= 0) push();

		invis -= elapsed;
		landed -= elapsed;
		var edge:Float = (SOUL_SIZE - SOUL_HIT) / 2;
		var i:Int = attacks.length;
		while (i-- > 0)
		{
			var attack:SoulAttack = attacks[i];
			attack.move(elapsed);
			if (mode == 'green') guard(attack);
			var out:Bool = isOut(attack);
			if (out && !attack.dead && attack.onEscape != null) attack.onEscape(attack);
			if (out || attack.dead || attack.age > attack.life)
			{
				attacks.splice(i, 1);
				drop(attack);
				continue;
			}
			if (attack.clips) clip(attack.spr);
			// lanzada contra una pared no se maneja: ahi no le dan (26/12/2026), ni nada mas caer (30/12/2026)
			if (invis <= 0 && landed <= 0 && !thrown && attack.hits(soul.x + edge, soul.y + edge, SOUL_HIT, moving, 0, innerRect))
			{
				#if debug
				if (backend.BetaTester.on) trace('GOLPE ${Math.round(t * 100) / 100} suelo $ground alma ${Math.round(soul.x - innerRect.x)},${Math.round(soul.y - innerRect.y)} lanzada $thrown sube ${Math.round(rise)} ataque '
					+ '${Math.round(attack.spr.x - innerRect.x)},${Math.round(attack.spr.y - innerRect.y)} ${Math.round(attack.spr.width)}x${Math.round(attack.spr.height)} v ${Math.round(attack.vx)},${Math.round(attack.vy)} edad ${Math.round(attack.age * 100) / 100} de ${attack.from}');
				#end
				hurt();
			}
		}
		// parpadeo mientras dura la invulnerabilidad
		soul.alpha = invis > 0 ? (Std.int(invis * 16) % 2 == 0 ? 0.35 : 1) : 1;
	}

	/** Libre por la caja (roja, amarilla). */
	function moveFree(elapsed:Float, dx:Int, dy:Int)
	{
		var k:Float = dx != 0 && dy != 0 ? 0.7071 : 1;
		soul.x = FlxMath.bound(soul.x + dx * k * SOUL_SPEED * SX * elapsed, innerRect.x, innerRect.right - SOUL_SIZE);
		soul.y = FlxMath.bound(soul.y + dy * k * SOUL_SPEED * SY * elapsed, innerRect.y, innerRect.bottom - SOUL_SIZE);
	}

	/** Las almas propias de una cancion (la naranja de Choma, que no se para): true si ya se ha movido, o si el bot ya ha decidido. */
	function moveOwn(elapsed:Float, dx:Int, dy:Int):Bool return false;
	function thinkOwn():Bool return false;

	/** Fuera: ha pasado la caja en el sentido en que va. Los que aun no han llegado (el segundo muro y el segundo hueso bajo salen mas
		lejos) se quedan; antes se borraban nada mas salir. */
	inline function isOut(attack:SoulAttack):Bool
		return attack.clips && ((attack.vx < 0 && attack.spr.x + attack.spr.width < innerRect.x) || (attack.vx > 0 && attack.spr.x > innerRect.right)
			|| (attack.vy < 0 && attack.spr.y + attack.spr.height < innerRect.y) || (attack.vy > 0 && attack.spr.y > innerRect.bottom));

	// ------------------------------------------------------------------ alma azul

	/** La punta del corazon mira al suelo que haya, como en Undertale (se gira de golpe al lanzarla; visto por el usuario, 26/12/2026). Gira por su
		centro: la caja de golpe no cambia. Los suelos van en el sentido del reloj desde abajo, asi que son 90 grados cada uno. */
	inline function turnSoul() soul.angle = mode == 'blue' ? ground * 90 : 0;

	inline function sideways():Bool return ground == LEFT || ground == RIGHT;

	/** Lo que hay del suelo al alma. */
	function height():Float
		return switch (ground)
		{
			case LEFT: soul.x - innerRect.x;
			case UP: soul.y - innerRect.y;
			case RIGHT: innerRect.right - SOUL_SIZE - soul.x;
			default: innerRect.bottom - SOUL_SIZE - soul.y;
		}

	/** El sitio de pantalla de un cuadro de `w` (a lo largo del suelo) por `h` (hacia arriba), a `u` de la esquina y `v` del suelo (el de `side`; sin decir
		nada, el que haya). */
	function place(u:Float, v:Float, h:Float, ?side:Null<Int>):FlxPoint
		return switch (side == null ? ground : side)
		{
			case LEFT: FlxPoint.get(innerRect.x + v, innerRect.y + u);
			case UP: FlxPoint.get(innerRect.x + u, innerRect.y + v);
			case RIGHT: FlxPoint.get(innerRect.right - v - h, innerRect.y + u);
			default: FlxPoint.get(innerRect.x + u, innerRect.bottom - v - h);
		}

	function moveBlue(elapsed:Float, dx:Int, dy:Int, bot:Bool)
	{
		var run:Int = sideways() ? dy : dx;
		var jump:Bool = bot ? botHold > 0 : switch (ground)
		{
			case LEFT: dx > 0;
			case UP: dy > 0;
			case RIGHT: dx < 0;
			default: dy < 0;
		}
		if (bot && botHold > 0) botHold -= elapsed;
		var length:Float = (sideways() ? innerRect.height : innerRect.width) - SOUL_SIZE;
		var roof:Float = (sideways() ? innerRect.width : innerRect.height) - SOUL_SIZE;
		var u:Float = FlxMath.bound((sideways() ? soul.y - innerRect.y : soul.x - innerRect.x) + (thrown ? 0 : run * SOUL_SPEED * SX * elapsed), 0, length);
		var h:Float = height();
		if (!thrown && jump && h <= 0.5 && rise <= 0) rise = JUMP;
		if (!jump && rise > CUT) rise = CUT;
		rise -= GRAVITY * elapsed;
		h += rise * elapsed;
		if (h <= 0)
		{
			h = rise = 0;
			if (thrown)
			{
				thrown = false;
				landed = LANDING;
				FlxG.sound.play(Paths.sound('soul/impact'), 0.6);
				if (ClientPrefs.data.flashing) cam.shake(0.004, 0.12);
			}
		}
		else if (h >= roof)
		{
			h = roof;
			rise = Math.min(rise, 0);
		}
		var at:FlxPoint = place(u, h, SOUL_SIZE);
		soul.setPosition(at.x, at.y);
		at.put();
	}

	/** Un hueso de pie en el suelo que haya ahora, que corre a lo largo de el. */
	function floorBone(u:Float, v:Float, length:Float, run:Float, kind:Int = 0):SoulAttack
	{
		var at:FlxPoint = place(u, v, length);
		var made:SoulAttack = bone(at.x, at.y, length, sideways(), sideways() ? 0 : run, sideways() ? run : 0, kind);
		at.put();
		return made;
	}

	/** El suelo va a cambiar de pared: medio segundo antes se marca en azul, con flechas hacia ella y su aviso (el usuario, 30/12/2026: antes la lanzaba de
		golpe, con los huesos del patron de antes a medio cruzar). */
	function slam()
	{
		pushTo = [LEFT, RIGHT, UP, DOWN].filter(side -> side != ground)[random.int(0, 2)];
		pushIn = PUSH_WARN;
		FlxG.sound.play(Paths.sound('dustin/undertale/snd_b'), 0.6);
		var flat:Bool = pushTo == LEFT || pushTo == RIGHT;
		var reach:Float = 46;
		var length:Float = flat ? innerRect.height : innerRect.width;
		var at:FlxPoint = place(0, 0, reach, pushTo);
		var mark:SoulAttack = plain(at.x, at.y, flat ? reach : length, flat ? length : reach, 0xFF2E7BFF);
		at.put();
		mark.solid = false;
		mark.life = PUSH_WARN;
		mark.step = (a, _) -> a.spr.alpha = 0.3 + 0.25 * Math.abs(Math.cos(a.age * 12));
		var count:Int = flat ? 3 : 4;
		for (i in 0...count)
		{
			var tip:SoulAttack = add(new SoulAttack(new FlxSprite().loadGraphic(chevron())));
			tip.clips = tip.solid = false;
			tip.life = PUSH_WARN;
			tip.spr.angle = pushTo * 90;
			var u:Float = length * (i + 0.5) / count, side:Int = pushTo;
			tip.step = function(a, _) // resbalan hacia la pared, dos veces
			{
				var way:Float = (a.age / PUSH_WARN * 2) % 1;
				var spot:FlxPoint = place(u, 40 - 26 * way, 0, side);
				a.spr.setPosition(spot.x - a.spr.width / 2, spot.y - a.spr.height / 2);
				a.spr.alpha = Math.min(1, (1 - way) * 3);
				spot.put();
			};
			tip.step(tip, 0);
		}
	}

	/** Una flecha que apunta hacia abajo (de 20x12, al doble), para marcar la pared. */
	static function chevron():flixel.graphics.FlxGraphic
	{
		var made:FlxSprite = new FlxSprite().makeGraphic(40, 24, FlxColor.TRANSPARENT, false, 'soul-chevron');
		for (i in 0...10)
		{
			made.pixels.fillRect(new Rectangle(i * 2, i * 2, 2, 6), FlxColor.WHITE);
			made.pixels.fillRect(new Rectangle(38 - i * 2, i * 2, 2, 6), FlxColor.WHITE);
		}
		var graphic:flixel.graphics.FlxGraphic = made.graphic;
		graphic.destroyOnNoUse = false;
		made.destroy();
		return graphic;
	}

	/** El empujon: lo que estuviera cruzando se apaga y ya no hace dano, el alma sale lanzada a la pared marcada y, tras otro aviso, asoman huesos. */
	function push()
	{
		var off:Int = 0;
		for (attack in attacks)
		{
			if (!attack.solid) continue;
			off++;
			attack.solid = false;
			if (!attack.clips) continue;
			var from:Float = attack.age, own:SoulAttack->Float->Void = attack.step;
			attack.life = Math.min(attack.life, from + 0.16);
			attack.step = function(a, elapsed)
			{
				if (own != null) own(a, elapsed);
				a.spr.alpha = 1 - (a.age - from) / 0.16;
			};
		}
		#if debug
		trace('ALMA empujon de $ground a $pushTo a los ${Math.round(Conductor.songPosition / 10) / 100}: $off ataques apagados');
		#end
		ground = pushTo;
		pushTo = -1;
		turnSoul();
		thrown = true;
		rise = -900;
		FlxG.sound.play(Paths.sound('dustin/undertale/snd_noise'), 0.5);
		var reach:Float = 40;
		var length:Float = sideways() ? innerRect.height : innerRect.width;
		var at:FlxPoint = place(0, 0, reach);
		var warn:SoulAttack = plain(at.x, at.y, sideways() ? reach : length, sideways() ? length : reach, 0xFFFF2020);
		at.put();
		warn.solid = false;
		warn.life = 0.8;
		warn.step = (a, _) -> a.spr.alpha = Std.int(a.age * 14) % 2 == 0 ? 0.4 : 0.15;
		var n:Int = Std.int(length / 26);
		for (i in 0...n)
		{
			var spike:SoulAttack = floorBone(3 + i * 26, 0, reach, 0);
			if (spike == null) continue;
			var home:FlxPoint = FlxPoint.get(spike.spr.x, spike.spr.y);
			var side:Int = ground;
			spike.from = 0.8;
			spike.until = 1.22;
			spike.life = 1.4;
			spike.step = function(a, _)
			{
				// sale y se vuelve a meter
				var hid:Float = reach * (1 - FlxMath.bound(Math.min((a.age - 0.75) / 0.06, (1.36 - a.age) / 0.12), 0, 1));
				a.spr.x = home.x + (side == LEFT ? -hid : side == RIGHT ? hid : 0);
				a.spr.y = home.y + (side == UP ? -hid : side == DOWN ? hid : 0);
				a.outX = home.x - a.spr.x;
				a.outY = home.y - a.spr.y;
			};
		}
	}

	// ------------------------------------------------------------------ alma verde

	function turnShield(c:Controls, bot:Bool)
	{
		if (bot)
		{
			var next:SoulAttack = nextArrow();
			if (next != null && !hurtTest) facing = next.turns ? (next.side + 2) % 4 : next.side;
		}
		else for (i => key in ['soul_down', 'soul_left', 'soul_up', 'soul_right'])
			if (c.justPressed(key)) facing = i;
		var x:Float = FlxG.width / 2, y:Float = FlxG.height / 2;
		shield.setGraphicSize(facing == LEFT || facing == RIGHT ? 6 : 64, facing == LEFT || facing == RIGHT ? 64 : 6);
		shield.updateHitbox();
		shield.x = x - shield.width / 2 + (facing == LEFT ? -SHIELD : facing == RIGHT ? SHIELD : 0);
		shield.y = y - shield.height / 2 + (facing == UP ? -SHIELD : facing == DOWN ? SHIELD : 0);
		shield.color = FlxColor.interpolate(shield.color, 0xFF2E7BFF, 0.12);
	}

	/** La lanza que llega antes (es la roja). */
	function nextArrow():SoulAttack
	{
		var best:SoulAttack = null;
		for (attack in attacks)
			if (best == null || attack.arrive - attack.age < best.arrive - best.age) best = attack;
		return best;
	}

	/** Una lanza que llega al escudo justo en `nextSpear`. Las amarillas (`turns`) dan media vuelta alrededor antes de llegar. */
	function spear(t:Float, late:Bool)
	{
		var side:Int = random.int(0, 3);
		if (side == lastSide) side = (side + random.int(1, 3)) % 4;
		var spr:FlxSprite = sprite(0, 0, 'arrow', 28, 24, 1.5);
		spr.animation.add('blue', [0]);
		spr.animation.add('red', [1]);
		spr.animation.add('yellow', [2]);
		var attack:SoulAttack = add(new SoulAttack(spr));
		attack.clips = false;
		attack.solid = false; // lo mira `guard`
		attack.side = side;
		attack.turns = late && random.bool(35);
		lastSide = attack.turns ? (side + 2) % 4 : side;
		attack.arrive = nextSpear - t;
		attack.step = function(a, _)
		{
			var left:Float = a.arrive - a.age;
			var away:Float = SHIELD + 10 + left * SPEAR_SPEED * speed;
			// la vuelta, entre 0,62 y 0,32 s antes de llegar
			var turn:Float = a.turns ? FlxEase.quadInOut(FlxMath.bound((0.62 - left) / 0.3, 0, 1)) * Math.PI : 0;
			var angle:Float = Math.PI / 2 + side * Math.PI / 2 + turn; // abajo, izquierda, arriba, derecha
			a.spr.x = FlxG.width / 2 + Math.cos(angle) * away - a.spr.width / 2;
			a.spr.y = FlxG.height / 2 + Math.sin(angle) * away - a.spr.height / 2;
			a.spr.angle = angle * 180 / Math.PI + 180;
			a.spr.alpha = Math.min(1, a.age / 0.15);
			a.spr.animation.play(a.turns ? 'yellow' : nextArrow() == a ? 'red' : 'blue');
		};
		attack.step(attack, 0);
	}

	function guard(attack:SoulAttack)
	{
		var left:Float = attack.arrive - attack.age;
		if (attack.dead || left > 0) return;
		var from:Int = attack.turns ? (attack.side + 2) % 4 : attack.side;
		if (left > -0.03 && facing == from || left <= -0.03 && left > -0.08 && facing == from) // un pelo de margen: llega al escudo y tarda en llegar al alma
		{
			attack.dead = true;
			shield.color = 0xFFFF5050;
			FlxG.sound.play(Paths.sound('soul/bell'), 0.45);
		}
		else if (left <= -0.08)
		{
			attack.dead = true;
			hurt();
		}
	}

	// ------------------------------------------------------------------ alma amarilla

	function shoot(elapsed:Float, fire:Bool)
	{
		reload -= elapsed;
		if (fire && reload <= 0)
		{
			reload = RELOAD;
			var bullet:FlxSprite = new FlxSprite();
			bullet.frames = Paths.getSparrowAtlas('dustin/undertale/spr_yellowbullet_pl');
			bullet.animation.addByPrefix('shot', 'spr_yellowbullet_pl', 20, false);
			bullet.animation.play('shot');
			bullet.scale.set(1.5, 1.5);
			bullet.updateHitbox();
			bullet.antialiasing = false;
			bullet.scrollFactor.set();
			bullet.cameras = [cam];
			bullet.setPosition(soul.x + (SOUL_SIZE - bullet.width) / 2, soul.y - bullet.height + 4);
			play.insert(play.members.indexOf(soul), bullet);
			bullets.push(bullet);
			FlxG.sound.play(Paths.sound('dustin/undertale/snd_heartshot'), 0.35);
		}
		var i:Int = bullets.length;
		while (i-- > 0)
		{
			var bullet:FlxSprite = bullets[i];
			bullet.y -= BULLET_SPEED * elapsed;
			var gone:Bool = bullet.y < innerRect.y;
			for (attack in attacks)
				if (!gone && attack.hp > 0 && !attack.dead && attack.age > 0.1 && bullet.x + bullet.width > attack.spr.x && bullet.x < attack.spr.x + attack.spr.width
					&& bullet.y < attack.spr.y + attack.spr.height && bullet.y + bullet.height > attack.spr.y && attack.spr.y + attack.spr.height > innerRect.y + 6)
				{
					gone = true;
					attack.hp--;
					attack.dead = attack.hp < 1;
					FlxG.sound.play(Paths.sound(attack.dead ? 'soul/break1' : 'dustin/undertale/snd_damage_c'), attack.dead ? 0.5 : 0.3);
					if (attack.dead) shatter(attack.spr);
					else
					{
						attack.spr.color = 0xFFFF6060;
						FlxTween.cancelTweensOf(attack.spr);
						FlxTween.color(attack.spr, 0.15, 0xFFFF6060, FlxColor.WHITE);
					}
				}
			if (!gone) continue;
			bullets.splice(i, 1);
			play.remove(bullet, true);
			bullet.destroy();
		}
	}

	/** Lo que se rompe a tiros deja unos trozos que caen. */
	function shatter(from:FlxSprite)
	{
		for (i in 0...6)
		{
			var bit:SoulAttack = plain(from.x + from.width * (i % 3 + 0.5) / 3 - 4, from.y + from.height * (i < 3 ? 0.25 : 0.7) - 4, 8, 8, FlxColor.WHITE);
			bit.solid = false;
			bit.life = 0.5;
			var push:Float = (i % 3 - 1) * 90 + FlxG.random.float(-30, 30);
			var up:Float = -120;
			bit.step = function(a, elapsed)
			{
				up += 700 * elapsed;
				a.spr.x += push * elapsed;
				a.spr.y += up * elapsed;
				a.spr.alpha = 1 - a.age / 0.5;
			};
		}
	}

	/** Una placa con una mentira: se rompe con tres tiros; si llega abajo, cuenta como golpe. */
	function lie()
	{
		var text:FlxText = new FlxText(0, 0, 146, lies[patternIndex % lies.length], 20);
		text.setFormat(Paths.font('vcr.ttf'), 20, 0xFFFF7A8A, CENTER);
		text.antialiasing = false;
		var h:Int = Std.int(text.height + 14);
		var spr:FlxSprite = new FlxSprite().makeGraphic(160, h, 0xFFFFFFFF, true);
		spr.pixels.fillRect(new Rectangle(3, 3, 154, h - 6), 0xFF1A0008);
		spr.stamp(text, 7, 7);
		text.destroy();
		var half:Float = (innerRect.width - 160) / 2;
		var x:Float = patternIndex % 2 == 0 ? random.float(0, half * 0.8) : random.float(half * 1.2, half * 2);
		spr.setPosition(innerRect.x + x, innerRect.y - h - 2);
		var attack:SoulAttack = add(new SoulAttack(spr, 0, 66 * speed)).inset(4, 4);
		attack.hp = 3;
		attack.onEscape = function(_) if (invis <= 0) hurt();
	}

	/** Una bandada: tres pajaros que cruzan por arriba y sueltan huevos. Se van solos por el otro lado. */
	function birds()
	{
		var right:Bool = patternIndex % 2 == 0;
		var way:Int = right ? 1 : -1;
		var top:Float = innerRect.y + random.float(16, 46);
		for (i in 0...3)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.frames = Paths.getSparrowAtlas('birdbrain/birds');
			spr.animation.addByPrefix('fly', ['green', 'red', 'blue', 'yellow'][(patternIndex + i) % 4], 12);
			spr.animation.play('fly', true, false, i);
			spr.scale.set(4, 4);
			spr.updateHitbox();
			spr.antialiasing = false;
			spr.flipX = right;
			spr.setPosition(right ? innerRect.x - 34 - i * 74 : innerRect.right + 2 + i * 74, top);
			var attack:SoulAttack = add(new SoulAttack(spr, way * 118 * speed)).inset(5, 5);
			attack.hp = 1;
			var wait:Float = random.float(0.9, 1.5) + i * 0.6;
			var phase:Float = i * 1.1;
			attack.step = function(a, elapsed)
			{
				a.spr.y = top + Math.sin(a.age * 4 + phase) * 12;
				wait -= elapsed;
				if (wait > 0 || a.spr.x < innerRect.x || a.spr.x + a.spr.width > innerRect.right) return;
				wait = random.float(1.1, 1.7);
				var egg:SoulAttack = add(new SoulAttack(sprite(a.spr.x + a.spr.width / 2 - 8, a.spr.y + 26, 'egg', 8, 10, 2), 0, 175 * speed)).inset(3, 3);
				egg.paint(0);
			};
		}
	}

	// ------------------------------------------------------------------ alma morada

	inline function stringY(i:Int):Float
		return innerRect.y + innerRect.height * (i + 1) / 4 - SOUL_SIZE / 2;

	function movePurple(elapsed:Float, dx:Int, c:Controls, bot:Bool)
	{
		if (bot) string = Std.int(FlxMath.bound(string + botY, 0, 2));
		else string = Std.int(FlxMath.bound(string + (c.justPressed('soul_down') ? 1 : 0) - (c.justPressed('soul_up') ? 1 : 0), 0, 2));
		soul.x = FlxMath.bound(soul.x + dx * SOUL_SPEED * SX * elapsed, innerRect.x, innerRect.right - SOUL_SIZE);
		var to:Float = stringY(string);
		var most:Float = 900 * elapsed;
		soul.y += FlxMath.bound(to - soul.y, -most, most);
	}

	/** Algo que corre por un hilo. */
	function runner(line:Int, right:Bool, away:Float, speed:Float, art:String):SoulAttack
	{
		var spr:FlxSprite = sprite(0, 0, art, 24, 24, 1.25);
		spr.setPosition(right ? innerRect.x - spr.width - 2 - away : innerRect.right + 2 + away, stringY(line) + (SOUL_SIZE - spr.height) / 2);
		return add(new SoulAttack(spr, (right ? speed : -speed) * this.speed)).inset(5, 5);
	}

	// ------------------------------------------------------------------ el bot

	/** Ese sitio del alma tendra algo encima dentro de `later` segundos (con 2 px de margen). */
	function danger(x:Float, y:Float, moving:Bool, later:Float):Bool
	{
		var edge:Float = (SOUL_SIZE - SOUL_HIT) / 2 - 2;
		for (attack in attacks)
			if (attack.hits(x + edge, y + edge, SOUL_HIT + 4, moving, later, innerRect)) return true;
		return false;
	}

	/** Prueba lo que puede hacer, mira un segundo adelante y se queda con lo que tarde mas en salir mal (y, a igualdad, con lo mas centrado). */
	function think(elapsed:Float)
	{
		var best:Float = -999;
		var x0:Float = soul.x, y0:Float = soul.y;
		var goalX:Float = innerRect.x + (innerRect.width - SOUL_SIZE) / 2, goalY:Float = innerRect.y + (innerRect.height - SOUL_SIZE) / 2;
		var step:Float = 0.05;
		inline function score(hit:Float, x:Float, y:Float, cost:Float):Float
			return hit * 10 - (Math.abs(x - goalX) + Math.abs(y - goalY)) * 0.002 - cost;
		switch (mode)
		{
			case 'green':
			case 'blue':
				var length:Float = (sideways() ? innerRect.height : innerRect.width) - SOUL_SIZE;
				var u0:Float = sideways() ? soul.y - innerRect.y : soul.x - innerRect.x;
				var h0:Float = height();
				var keep:Float = botHold;
				for (run in [0, -1, 1]) for (hold in [0, 0.06, 0.2, 0.4])
				{
					if (hold > 0 && h0 > 0.5) continue;
					var u:Float = u0, h:Float = h0, up:Float = rise, left:Float = h0 > 0.5 ? keep : hold, at:Float = 0;
					var x:Float = x0, y:Float = y0;
					while (at < 1.4)
					{
						at += step;
						var oldU:Float = u, oldH:Float = h;
						if (left > 0 && h <= 0.5 && up <= 0) up = JUMP;
						if (left <= 0 && up > CUT) up = CUT;
						left -= step;
						up -= GRAVITY * step;
						h += up * step;
						if (h <= 0) h = up = 0;
						u = FlxMath.bound(u + run * SOUL_SPEED * SX * step, 0, length);
						var p:FlxPoint = place(u, h, SOUL_SIZE);
						x = p.x;
						y = p.y;
						p.put();
						if (!(thrown && at < 0.2) && at > landed && danger(x, y, Math.abs(u - oldU) + Math.abs(h - oldH) > 0.01, at)) break;
					}
					var middle:Float = Math.abs(u - length / 2) * 0.002;
					var value:Float = at * 10 - middle - (run != 0 ? 0.02 : 0) - (hold > 0 ? 0.05 + hold * 0.1 : 0);
					if (value <= best) continue;
					best = value;
					botX = botY = run;
					botHold = h0 > 0.5 ? keep : hold;
				}
			case 'purple':
				botY = 0;
				for (line in 0...3) for (dx in [0, -1, 1])
				{
					var at:Float = 0, x:Float = x0;
					while (at < 1)
					{
						at += step;
						x = FlxMath.bound(x + dx * SOUL_SPEED * SX * step, innerRect.x, innerRect.right - SOUL_SIZE);
						var y:Float = stringY(line);
						y = y0 + FlxMath.bound(y - y0, -900 * at, 900 * at);
						if (danger(x, y, true, at)) break;
					}
					var value:Float = score(at, x, goalY, line == string ? 0 : 0.03);
					if (value <= best) continue;
					best = value;
					botX = dx;
					botY = line > string ? 1 : line < string ? -1 : 0;
				}
			default:
				if (thinkOwn()) return;
				if (mode == 'yellow')
				{
					goalY = innerRect.bottom - SOUL_SIZE - 40;
					var low:SoulAttack = null;
					for (attack in attacks)
						if (attack.hp > 0 && (low == null || attack.spr.y > low.spr.y)) low = attack;
					if (low != null) goalX = low.spr.x + low.spr.width / 2 - SOUL_SIZE / 2 + low.vx * 0.25;
				}
				// si quedarse sale mal, sigue por donde ya iba: sin esto, a cada fotograma le salia mejor el lado contrario y no se movia del centro
				var wasX:Int = botX, wasY:Int = botY, stuck:Bool = false;
				for (dx in [0, -1, 1]) for (dy in [0, -1, 1]) for (time in (dx == 0 && dy == 0 ? [0.0] : [0.12, 0.3, 0.7]))
				{
					var k:Float = dx != 0 && dy != 0 ? 0.7071 : 1;
					var at:Float = 0, x:Float = x0, y:Float = y0;
					var now:Float = danger(x, y, dx != 0 || dy != 0, 0) ? 5 : 0; // ahora mismo (en un rayo naranja no vale pararse)
					while (at < 1)
					{
						at += step;
						var go:Bool = at <= time + 0.01;
						var nx:Float = go ? FlxMath.bound(x + dx * k * SOUL_SPEED * SX * step, innerRect.x, innerRect.right - SOUL_SIZE) : x;
						var ny:Float = go ? FlxMath.bound(y + dy * k * SOUL_SPEED * SY * step, innerRect.y, innerRect.bottom - SOUL_SIZE) : y;
						var moves:Bool = nx != x || ny != y;
						x = nx;
						y = ny;
						if (danger(x, y, moves, at)) break;
					}
					if (dx == 0 && dy == 0) stuck = at < 0.99 || now > 0;
					var value:Float = score(at, x, y, dx != 0 || dy != 0 ? 0.02 : 0) - now;
					if (stuck && (dx != 0 || dy != 0) && dx == wasX && dy == wasY) value += 0.12;
					if (value <= best) continue;
					best = value;
					botX = dx;
					botY = dy;
				}
		}
	}

	/** Lo que sale de la caja no se pinta (clipRect en pixeles del dibujo, que va al doble). */
	function clip(spr:FlxSprite)
	{
		var l:Float = Math.max(0, innerRect.x - spr.x);
		var r:Float = Math.min(spr.width, innerRect.right - spr.x);
		var tp:Float = Math.max(0, innerRect.y - spr.y);
		var b:Float = Math.min(spr.height, innerRect.bottom - spr.y);
		spr.visible = shown > 0.05 && r > l && b > tp;
		if (!spr.visible || spr.angle != 0) return;
		var sx:Float = spr.scale.x, sy:Float = spr.scale.y;
		if (spr.flipX) // el recorte va sobre el dibujo sin girar
		{
			var old:Float = l;
			l = spr.width - r;
			r = spr.width - old;
		}
		spr.clipRect = new FlxRect(l / sx, tp / sy, (r - l) / sx, (b - tp) / sy);
	}

	function hurt()
	{
		invis = INVIS;
		hurtSound.play(true);
		if (play.cpuControlled && !hurtTest) // al bot no le cuesta (con -nododge, si)
		{
			botHits++;
			#if debug botTotal++; #end
			return;
		}
		if (counts) play.attackHits++;
		play.health -= damage * play.healthLoss; // sin cartas que valgan
	}

	// ------------------------------------------------------------------ los patrones
	function spawn(pattern:String)
	{
		var ix:Float = innerRect.x, iy:Float = innerRect.y, iw:Float = innerRect.width, ih:Float = innerRect.height;
		var speed:Float = 215 * SX * this.speed; // de lado a lado
		var fall:Float = 215 * 0.85 * SY * this.speed; // de arriba abajo
		var side:Bool = random.bool();
		switch (pattern)
		{
			// ------------------------------ roja: huesos
			case 'wallR': wallX(ix + iw + 4, -speed);
			case 'wallL': wallX(ix - BONE_W - 4, speed);
			case 'fallWall': wallY(iy - BONE_W - 4, fall);
			case 'low': // huesos bajos, de la derecha: se esquivan subiendo
				for (k in 0...2) bone(ix + iw + 4 + k * 105 * SX, iy + ih - 62 * SY, 62 * SY, false, -speed * 0.9, 0);
			case 'riseWall': wallY(iy + ih + 4, -fall);
			case 'double': // dos muros, uno de cada lado, con los huecos a distinta altura
				wallX(ix + iw + 4, -speed * 0.9);
				wallX(ix - BONE_W - 4 - 110 * SX, speed * 0.9);
			case 'cyanR': bone(ix + iw + 4, iy, ih, false, -speed * 0.85, 0, SoulAttack.CYAN);
			case 'orangeL': bone(ix - BONE_W - 4, iy, ih, false, speed * 0.85, 0, SoulAttack.ORANGE);
			case 'cyanOrange': // quieto y, casi seguido, en marcha
				bone(ix + iw + 4, iy, ih, false, -speed * 0.85, 0, SoulAttack.CYAN);
				bone(ix + iw + 4 + 150 * SX, iy, ih, false, -speed * 0.85, 0, SoulAttack.ORANGE);
			// ------------------------------ roja: fuego y hielo
			case 'rain': // fuego que cae menos por dos columnas
				var gap:Int = random.int(0, 5);
				for (k in 0...8)
				{
					if (k == gap || k == gap + 1) continue;
					var x:Float = ix + iw * (k + 0.5) / 8 - 16;
					var ball:SoulAttack = fire(x, iy - 36 - random.float(0, 70), 0, 185 * this.speed);
					var phase:Float = k;
					ball.step = (a, _) -> a.spr.x = x + Math.sin(a.age * 5 + phase) * 9;
				}
			case 'ring': // un aro que se cierra: se sale por el hueco
				var open:Float = side ? 0 : Math.PI;
				var cx:Float = ix + iw / 2, cy:Float = iy + ih / 2;
				for (k in 0...18)
				{
					var angle:Float = k * Math.PI / 9;
					if (Math.cos(angle - open) > 0.62) continue;
					var ball:SoulAttack = fire(0, 0, 0, 0);
					ball.life = 2.05;
					ball.step = function(a, _)
					{
						var r:Float = 215 - 105 * a.age;
						a.spr.x = cx + Math.cos(angle + a.age * 0.25) * r - 16;
						a.spr.y = cy + Math.sin(angle + a.age * 0.25) * r - 16;
						a.spr.alpha = a.age > 1.85 ? 0.3 * FlxMath.bound((2.05 - a.age) / 0.2, 0, 1) : Math.min(1, a.age / 0.2);
						a.solid = a.age <= 1.85;
					};
					ball.step(ball, 0);
				}
			case 'snake': // dos filas que entran ondulando, una por cada lado
				var lane:Float = iy + ih * random.float(0.3, 0.7);
				for (k in 0...9)
				{
					var ball:SoulAttack = fire(side ? ix - 36 - k * 34 : ix + iw + 4 + k * 34, lane, (side ? 235 : -235) * this.speed, 0);
					ball.step = (a, _) -> a.spr.y = lane - 16 + Math.sin(a.spr.x * 0.022) * 78;
				}
			case 'fireRow': column(ix - 40, 235 * this.speed, 'fire', SoulAttack.ORANGE);
			case 'iceRow': column(ix + iw + 4, -235 * this.speed, 'ice', SoulAttack.CYAN);
			case 'iceFire':
				column(ix + iw + 4, -235 * this.speed, 'ice', SoulAttack.CYAN);
				column(ix + iw + 4 + 200, -235 * this.speed, 'fire', SoulAttack.ORANGE);
			// ------------------------------ blasters
			case 'blast': blaster(random.int(0, 3), 76, 0);
			case 'cross':
				blaster(side ? LEFT : RIGHT, 76, 0);
				blaster(random.bool() ? UP : DOWN, 76, 0);
			case 'blastCyan': blaster(side ? LEFT : RIGHT, 0, SoulAttack.CYAN);
			case 'blastOrange': blaster(side ? LEFT : RIGHT, 0, SoulAttack.ORANGE);
			// ------------------------------ azul
			case 'hop': // bajos y seguidos
				var from:Float = sideways() ? ih : iw;
				for (k in 0...2) floorBone(side ? from + 4 + k * 200 : -BONE_W - 4 - k * 200, 0, random.float(38, 62), (side ? -230 : 230) * this.speed);
			case 'gate': // uno abajo y otro arriba: se pasa por en medio
				var from:Float = sideways() ? ih : iw;
				var roof:Float = sideways() ? iw : ih;
				var low:Float = random.float(30, 66);
				for (k in 0...2)
				{
					var u:Float = side ? from + 4 + k * (BONE_W + 4) : -BONE_W - 4 - k * (BONE_W + 4);
					floorBone(u, 0, low, (side ? -215 : 215) * this.speed);
					floorBone(u, low + 108, roof - low - 108, (side ? -215 : 215) * this.speed);
				}
			case 'twin': // uno por cada lado, y otro mas tarde
				var from:Float = sideways() ? ih : iw;
				floorBone(from + 4, 0, 48, -220 * this.speed);
				floorBone(-BONE_W - 4 - 150, 0, 48, 220 * this.speed);
			case 'tall': floorBone(side ? (sideways() ? ih : iw) + 124 : -BONE_W - 124, 0, sideways() ? iw : ih, side ? -190 : 190, SoulAttack.CYAN);
			case 'beam': blaster(sideways() ? (side ? LEFT : RIGHT) : UP, 96, 0, true);
			case 'slam': slam();
			// ------------------------------ amarilla
			case 'lie': lie();
			case 'birds': birds();
			// ------------------------------ morada
			case 'two': // dos hilos ocupados
				var free:Int = random.int(0, 2);
				for (line in 0...3) if (line != free) runner(line, side, line * 12, 250, 'spider');
			case 'both': // uno por cada lado
				var free:Int = random.int(0, 2);
				runner((free + 1) % 3, true, 0, 230, 'spider');
				runner((free + 2) % 3, false, 0, 230, 'spider');
			case 'train': // una fila en un hilo y otra suelta detras
				var line:Int = random.int(0, 2);
				for (k in 0...3) runner(line, side, k * 44, 245, 'spider');
				runner((line + (side ? 1 : 2)) % 3, side, 170, 245, 'spider');
			case 'croissant': // va, frena y vuelve
				var line:Int = random.int(0, 2);
				var back:SoulAttack = runner(line, side, 0, 430, 'croissant');
				var push:Float = back.vx;
				back.step = (a, elapsed) -> a.vx -= push * 0.62 * elapsed;
				runner((line + 1) % 3, !side, 60, 210, 'spider');
			case 'donut': // cruza rebotando arriba y abajo
				var ring:SoulAttack = runner(1, side, 0, 165, 'donut');
				ring.spr.y = random.bool() ? iy + 6 : iy + ih - 36;
				var way:Float = ring.spr.y < iy + ih / 2 ? 190 : -190;
				ring.step = function(a, elapsed)
				{
					a.spr.y += way * elapsed;
					if (a.spr.y < iy + 2) way = Math.abs(way);
					if (a.spr.y + a.spr.height > iy + ih - 2) way = -Math.abs(way);
				};
		}
	}

	/** Una columna entera de fuego (naranja) o de hielo (celeste) que cruza la caja. */
	function column(x:Float, vx:Float, art:String, kind:Int)
	{
		var n:Int = 8;
		for (i in 0...n)
		{
			var y:Float = innerRect.y + innerRect.height * (i + 0.5) / n;
			var spr:FlxSprite = art == 'ice' ? sprite(x, y - 18, 'ice', 10, 18, 2) : sprite(x, y - 19, 'fire', 16, 16, 2.4);
			add(new SoulAttack(spr, vx)).inset(3, 0).paint(kind);
		}
	}

	function fire(x:Float, y:Float, vx:Float, vy:Float):SoulAttack
		return add(new SoulAttack(sprite(x, y, 'fire', 16, 16, 2), vx, vy)).inset(9, 9);

	/**
	 * Un Gaster Blaster fuera de la caja que apunta y dispara, animado como en Undertale (objects/SoulBlaster, 29/12/2026): los blancos, una franja de
	 * `size` px a la altura del alma (con la azul, donde este); los de color, tres en fila que cogen la caja entera. `side` es de donde dispara.
	 */
	function blaster(side:Int, size:Float, kind:Int, slow:Bool = false)
	{
		var flat:Bool = side == LEFT || side == RIGHT;
		var full:Float = flat ? innerRect.height : innerRect.width;
		var whole:Bool = size <= 0 || size >= full;
		if (whole) size = full;
		var charge:Float = slow ? 0.95 : 0.8;
		var lane:Float = (flat ? soul.y - innerRect.y : soul.x - innerRect.x) + SOUL_SIZE / 2;
		lane = whole ? full / 2 : FlxMath.bound(lane, size / 2, full - size / 2);
		var x:Float = flat ? innerRect.x : innerRect.x + lane - size / 2, y:Float = flat ? innerRect.y + lane - size / 2 : innerRect.y;
		var w:Float = flat ? innerRect.width : size, h:Float = flat ? size : innerRect.height;
		// el aviso, que en Undertale no lo hay: muy flojo
		var warn:SoulAttack = plain(x, y, w, h, SoulAttack.COLORS[kind]);
		warn.solid = false;
		warn.life = charge;
		warn.step = (a, _) -> a.spr.alpha = 0.05 + 0.08 * Math.abs(Math.sin(a.age * 14));
		// lo que hace dano; el rayo lo dibuja la cabeza
		var beam:SoulAttack = plain(x, y, w, h, FlxColor.WHITE);
		beam.kind = kind;
		beam.from = charge + 0.034;
		beam.until = beam.life = charge + 0.32;
		beam.inset(flat ? 0 : 6, flat ? 6 : 0);
		beam.spr.visible = false;

		var count:Int = whole ? Math.round(full / 101) : 1;
		var dirX:Int = side == LEFT ? 1 : side == RIGHT ? -1 : 0, dirY:Int = side == UP ? 1 : side == DOWN ? -1 : 0;
		var far:Bool = FlxG.random.bool();
		for (i in 0...count)
		{
			var at:Float = whole ? full * (i + 0.5) / count : lane;
			var away:Float = 84 + (count > 1 && i % 2 == 1 ? 60 : 0); // la de en medio, mas atras
			var aimX:Float = flat ? (side == LEFT ? innerRect.x - away : innerRect.right + away) : innerRect.x + at;
			var aimY:Float = flat ? innerRect.y + at : (side == UP ? innerRect.y - away - 8 : innerRect.bottom + away + 8);
			var fromX:Float = flat ? (side == LEFT ? -90 : FlxG.width + 90) : aimX + (far ? 300 : -300);
			var fromY:Float = flat ? (far ? -60 : FlxG.height + 60) : (side == UP ? -130 : FlxG.height + 130);
			var head:SoulBlaster = new SoulBlaster(aimX, aimY, fromX, fromY, dirX, dirY, size >= 90 ? 2 : 1.5, charge, whole);
			head.color = SoulAttack.COLORS[kind];
			var skull:SoulAttack = add(new SoulAttack(head));
			skull.clips = skull.solid = false;
			skull.life = charge + SoulBlaster.SHOT;
			skull.step = (a, _) -> head.advance(a.age);
			if (i > 0) continue;
			head.onFire = function()
			{
				FlxG.sound.play(Paths.sound('dustin/undertale/mus_sfx_rainbowbeam_1'), 0.45);
				if (ClientPrefs.data.flashing) cam.shake(0.004, 0.17);
			};
			if (!whole) beam.step = function(a, _) // crece y se afina con el
				if (a.age >= charge)
				{
					var gone:Float = Math.max(6, (size - head.beam) / 2);
					beam.inset(flat ? 0 : gone, flat ? gone : 0);
					if (flat) beam.growY = gone - 6; else beam.growX = gone - 6;
				};
		}
		FlxG.sound.play(Paths.sound('dustin/undertale/mus_sfx_segapower'), 0.3);
	}

	/** Un dibujo de images/soul/, con sus fotogramas en fila. */
	function sprite(x:Float, y:Float, art:String, w:Int, h:Int, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(ART + art), true, w, h);
		if (art == 'fire') // las llamas se mueven; los demas eligen su fotograma
		{
			spr.animation.add('burn', [0, 1], 10);
			spr.animation.play('burn', true, false, -1);
		}
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		return spr;
	}

	/** Un rectangulo liso. */
	function plain(x:Float, y:Float, w:Float, h:Float, color:FlxColor):SoulAttack
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
		spr.scale.set(w, h);
		spr.updateHitbox();
		spr.color = color;
		var attack:SoulAttack = add(new SoulAttack(spr));
		attack.clips = false;
		return attack;
	}

	/** Lo pone en pantalla, por debajo del alma. */
	function add(attack:SoulAttack):SoulAttack
	{
		var spr:FlxSprite = attack.spr;
		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.cameras = [cam];
		if (attack.clips && (attack.vx != 0 || attack.vy != 0)) spr.visible = false; // entra ya recortado
		play.insert(play.members.indexOf(soul), spr);
		attacks.push(attack);
		return attack;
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
	function bone(x:Float, y:Float, length:Float, across:Bool, vx:Float, vy:Float, kind:Int = 0):SoulAttack
	{
		var n:Int = Std.int(Math.round(length / BONE_SCALE));
		if (n < 12) return null;
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(boneGraphic(n, across));
		spr.scale.set(BONE_SCALE, BONE_SCALE);
		spr.updateHitbox();
		return add(new SoulAttack(spr, vx, vy)).inset(across ? 0 : 4, across ? 4 : 0).paint(kind);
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
		shield.visible = mode == 'green' && soul.visible;
		shield.alpha = shown;
		for (line in strings)
		{
			line.visible = mode == 'purple' && shown > 0.02;
			line.alpha = shown;
		}
		help.alpha = help2.alpha = shown;
		if (shown <= 0.02 && current < 0) help.visible = help2.visible = false;
	}

	/**
	 * La seccion de alma de una cancion: los huecos salen de `soul` en data/song_extras.json (tools/song_extras.py); el modo de cada uno, los patrones y
	 * lo que quita un golpe, de aqui.
	 */
	public static function forSong(play:PlayState, cam:FlxCamera, song:String):SoulPhase
	{
		var soul:SoulPhase = new SoulPhase(play, cam);
		soul.windows = states.stages.extras.SongExtras.zones(song, 'soul').map(z -> [z[0] / 1000, z[1] / 1000]);
		switch (song)
		{
			case 'the-uprising':
				// cuatro huecos desde el 30/12/2026 (el usuario), con mas tiempo para reaccionar: los huesos, un 15 % mas despacio y mas separados
				soul.modes = ['blue'];
				soul.patterns['blue'] = ['hop', 'gate', 'slam', 'twin', 'slam'];
				soul.carriesOn = true;
				soul.speed = 0.85;
				soul.paces['blue'] = 1.7;
			case 'thermal-shock':
				soul.damage = 0.6;
				soul.patterns['red'] = ['iceRow', 'fireRow', 'rain', 'iceFire', 'ring', 'fireRow', 'iceRow', 'rain'];
			case 'blackened':
				soul.damage = 0.6;
				soul.modes = ['yellow'];
				soul.lies = backend.GameLines.list('blackened_soul'); // memes de Among Us (el usuario, 30/12/2026)
			case 'cataclysm':
				soul.damage = 0.6;
				soul.modes = ['red', 'blue', 'green', 'red'];
				soul.patterns['red'] = ['blast', 'cross', 'blastCyan', 'blast', 'blastOrange', 'cross']; // solo Gaster Blasters (el usuario, 30/12/2026)
				soul.patterns['blue'] = ['hop', 'gate', 'slam', 'twin'];
			case 'cornered': soul.modes = ['green'];
			case 'kinemorto':
				soul.modes = ['blue'];
				soul.patterns['blue'] = ['hop', 'beam', 'gate', 'tall', 'twin', 'beam', 'slam'];
			case 'world-of-chaos': soul.modes = ['purple'];
			case 'birdbrain':
				soul.modes = ['yellow'];
				soul.patterns['yellow'] = ['birds'];
			case 'perseverance':
				soul.counts = false; // su mision es la del Blaster
				soul.patterns['red'] = ['rain', 'snake', 'ring', 'rain', 'snake'];
			case 'mondaylovania': soul.patterns['red'] = ['blast', 'blastCyan', 'blast', 'blastOrange', 'cross'];
		}
		return soul;
	}

	public function destroy()
	{
		ClientPrefs.data.ghostTapping = oldGhost;
		if (play != null && play.camHUD != null) play.camHUD.bgColor = FlxColor.TRANSPARENT;
		innerRect.put();
		play = null;
	}
}
