package states;

import backend.DanmakuData;
import backend.InputFormatter;
import backend.OverworldData;
import backend.OverworldData.OverworldFile;
import backend.OverworldData.OverworldNodeFile;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import objects.danmaku.DmBullet;
import objects.danmaku.DmEnemy;
import objects.danmaku.DmPattern;
import objects.danmaku.DmPattern.DmEngine;
import objects.danmaku.DmPlayer;
import objects.danmaku.DmSprite;
import objects.danmaku.DmSprite.DmTarget;
import openfl.display.BlendMode;

typedef DmLine =
{
	var boss:Bool;
	var face:String;
	var text:String;
}

/** Un enemigo por salir. `warned`: ya se ha avisado de que sube desde abajo. */
typedef DmSpawn =
{
	var at:Float;
	var wave:Dynamic;
	var x:Float;
	var y:Float;
	var warned:Bool;
}

/**
 * El danmaku de los castillos: un nivel corto de balas con Reimu o Marisa (DanmakuSelectState), sus oleadas, un dialogo y un jefe. Desde
 * el 19/12/2026 (decision del usuario) las jugables, los enemigos, los jefes, los patrones y los fondos son los de Touhou Tales of
 * Danmaku (Nyux, MIT; docs/CREDITS.md). La primera vez que se entra a un castillo con `danmaku` en su nodo hay que ganarlo antes de su
 * cancion; despues se puede jugar siempre desde Extras (ExtrasState).
 *
 * Pantalla interna de 640x360 escalada x2 (pixel art): el marco y el panel en `camBack`, el campo de 320x352 en
 * `camField` (recorta lo que se sale) y los textos a resolucion completa en `camHUD`.
 * Datos de cada nivel: data/danmaku/<id>.json (backend/DanmakuData.hx). Arte y patrones: tools/build_danmaku.py. Las piezas (balas,
 * patrones, enemigos y jugables), en objects/danmaku/.
 */
class DanmakuState extends MusicBeatState
{
	public static inline final FIELD_W:Int = 320;
	public static inline final FIELD_H:Int = 352;
	static inline final FIELD_X:Int = 8; // posicion del campo en la pantalla de 640x360
	static inline final FIELD_Y:Int = 4;
	static inline final K:Float = DmPlayer.K; // de los pixeles de ToD a los nuestros
	static inline final MAX_BULLETS:Int = 1500;

	static inline final GRAZE_RADIUS:Float = 14;
	static inline final HITBOX_RADIUS:Float = 1; // ToD: PLAYER.HITBOX_RADIUS (choca si la distancia <= 1 + radio de la bala)
	static inline final DEATHBOMB_TIME:Float = 0.15; // margen tras el golpe para salvarse con una bomba (deathbomb)
	static inline final COLLECT_LINE:Float = 90; // por encima de esta altura los objetos van solos hacia ella
	static inline final MAX_POWER:Float = DmPlayer.MAX_POWER;
	static inline final MAX_LIVES:Int = 5;
	static inline final START_LIVES:Int = 3;
	static inline final START_BOMBS:Int = 3;
	// objetos, los de ToD: poder y puntos (pequenos y grandes), bomba y vida
	static inline final ITEM_POWER:Int = 0;
	static inline final ITEM_POINT:Int = 1;
	static inline final ITEM_BIG_POWER:Int = 2;
	static inline final ITEM_BIG_POINT:Int = 3;
	static inline final ITEM_BOMB:Int = 4;
	static inline final ITEM_LIFE:Int = 5;
	static final ITEM_NAMES:Array<String> = ['powermini', 'pointmini', 'power', 'point', 'bomb', 'life'];
	static inline final POWER_SMALL:Float = 0.05; // ToD: 0,02 y 0,2 (aqui hay menos enemigos por nivel)
	static inline final POWER_BIG:Float = 0.25;
	static inline final DEATH_POWER:Float = 0.5; // lo que cuesta morir (se suelta en objetos que se pueden recoger)
	static inline final ITEM_FALL:Float = 48; // caen despacio y a velocidad fija (ToD: 40)
	static inline final ITEM_GRAVITY:Float = 220; // mientras salen lanzados hacia arriba (ToD: LAUNCH_GRAVITY)
	// mandragoras (ShockwaveBullet.ts) y avisos de lo que sube desde abajo (EnemyManager.ts)
	static inline final RING_RADIUS:Float = 162.5; // 130 de ToD
	static inline final RING_GROW:Float = 0.7;
	static inline final RING_TIME:Float = 0.8;
	static inline final WARNING_TIME:Float = 1.5;
	// Fantasy Seal (Reimu): los sellos crecen, giran alrededor de ella y salen de uno en uno a por lo que haya mas cerca
	static inline final SEALS:Int = 12;
	static inline final SEAL_ORBIT:Float = 1.3;
	static inline final SEAL_EVERY:Float = 0.22;
	static inline final SEAL_RADIUS:Float = 37.5;
	static inline final SEAL_SPEED:Float = 420;
	static inline final SEAL_DAMAGE:Float = 20;
	static inline final SEAL_REACH:Float = 24; // borra las balas a esa distancia
	// Master Spark (Marisa): 4 s de rayo que la frena
	static inline final SPARK_TIME:Float = 4;
	static inline final SPARK_HALF:Float = 72.5;
	static inline final SPARK_DPS:Float = 50;
	static inline final SPARK_SLOW:Float = 0.3;
	static inline final SPARK_MARGIN:Int = 40; // lo que sobresale el brillo en masterspark.png

	// interfaz con el diseno de Touhou Tales of Danmaku (tools/ports/tales_of_danmaku.py): Sburbits para los rotulos y
	// Press Start 2P para las cifras; nitidas a multiplos de 16 y de 8 (32 y 16 = cada pixel de la fuente a 2 de pantalla)
	static inline final FONT_LABEL:String = 'sburbits.ttf';
	static inline final FONT_VALUE:String = 'PressStart2P-Regular.ttf';
	static inline final GOLD:FlxColor = 0xFFFFD700;
	// fondo de las cartas de hechizo (SpellcardBackground.ts de ToD)
	static inline final SPELL_FADE:Float = 1.8;
	static inline final SPELL_ROT_1:Float = 0.22; // rad/s
	static inline final SPELL_ROT_2:Float = -0.38;
	static inline final SPELL_FLASH_DECAY:Float = 3.0;
	static inline final SPELL_DIM:FlxColor = 0xFFB8B8B8; // el dibujo tal cual, algo mas oscuro para que se lean las balas

	// arranques de depuracion (Main: -danmaku <nivel> [-dm-god] [-dm-bot] [-dm-attack <n>] [-dm-from <s>] [-dm-power <p>] [-dm-bomb <s>])
	public static var godMode:Bool = false;
	public static var bot:Bool = false;
	public static var startAttackIndex:Int = -1;
	public static var startAt:Float = 0;
	public static var startPower:Float = 1;
	public static var bombAt:Float = -1;
	public static var debugMenu:String = null; // Main -dm-menu (solo debug): 'pause', 'over' o 'clear'
	public static var debugMenuAt:Float = 0;
	/** Arranque directo (Main -danmaku): no apunta nada en la partida (ni visto, ni vencido, ni record). */
	public static var noSave:Bool = false;

	var levelId:String;
	var fromMap:Bool;
	var who:String;
	var outfit:String;
	var data:Dynamic;

	var camBack:FlxCamera;
	var camField:FlxCamera;
	var camHUD:FlxCamera;
	var atlas:FlxAtlasFrames;

	// campo
	var fieldBg:FlxBackdrop;
	var boss:DmTarget;
	var enemies:FlxTypedGroup<DmEnemy>;
	var items:FlxTypedGroup<DmItem>;
	var bullets:FlxTypedGroup<DmBullet>;
	var rings:FlxTypedGroup<DmRing>;
	var seals:FlxTypedGroup<DmSeal>;
	var booms:FlxTypedGroup<FlxSprite>;
	var warnings:FlxTypedGroup<DmSprite>;
	var beam:FlxSprite;
	var chargeFx:FlxSprite; // efectos del jefe de ToD: carga y golpe
	var hurtFx:FlxSprite;
	var effects:FlxTypedGroup<FlxSprite>;
	var player:DmPlayer;
	var hpBar:FlxSprite;
	var hpBack:FlxSprite;
	var spellBg1:FlxSprite;
	var spellBg2:FlxSprite;
	var spellVignette:FlxSprite;
	var spellFlash:FlxSprite;
	var spellBgAlpha:Float = 0;
	var spellBgFade:Int = 0; // 1 aparece, -1 se va
	var spellFlashAlpha:Float = 0;

	// estado de la partida
	var lives:Int = START_LIVES;
	var bombs:Int = START_BOMBS;
	var score:Float = 0;
	var hiScore:Float = 0;
	var graze:Int = 0;
	var points:Int = 0;
	var invuln:Float = 0;
	var dying:Float = 0; // > 0: ha recibido el golpe y aun puede salvarse con una bomba
	var bombTime:Float = -1; // segundos que lleva la bomba; -1 = ninguna
	var sparkSound:FlxSound;
	var deaths:Int = 0;
	var bombsUsed:Int = 0;
	var bulletSoundTimer:Float = 0;
	var bulletCount:Int = 0;
	var bubbleCount:Int = 0;
	var grazeSoundTimer:Float = 0;
	var damageSoundTimer:Float = 0;

	var phase:String = 'waves'; // waves, enter, talk, attack, break, dying, clear, over
	var stageTime:Float = 0;
	var spawns:Array<DmSpawn> = [];
	var bossAt:Float = 0;
	var patternClock:Float = 0; // lo que falta por repartir en pasos de 1/60 (DmEngine.STEP)

	static inline final BOSS_Y:Float = 75; // 60 de ToD
	var bossFromX:Float = 0;
	var bossFromY:Float = 0;
	var bossToX:Float = FIELD_W / 2;
	var bossToY:Float = BOSS_Y;
	var bossMoveTime:Float = 0;
	var bossMoveLength:Float = 0;
	var bossMoveTimer:Float = 0;
	var phaseTimer:Float = 0;

	var attacks:Array<Dynamic> = [];
	var attackIndex:Int = -1;
	var attack:Dynamic;
	var attackTime:Float = 0;
	var attackLimit:Float = 30;
	var engines:Array<DmEngine> = [];
	var isSpell:Bool = false;
	var captured:Bool = true;
	var spellBonus:Float = 0;
	var lastTick:Int = -1;

	// dialogo
	static inline final TALK_SPEED:Float = 35; // letras por segundo
	static inline final TALK_PLAYER_Y:Float = 236; // mientras hablan sube hasta aqui, por encima del cuadro
	var talkLines:Array<DmLine> = [];
	var talkIndex:Int = -1;
	var talkShown:Float = 0;
	var talkWait:Float = 0;
	var talkParts:Array<FlxSprite> = [];
	var talkBar:FlxSprite;
	var talkFace:FlxSprite;
	var talkName:FlxText;
	var talkText:FlxText;
	var talkArrow:FlxSprite;

	// HUD
	var scoreText:FlxText;
	var hiText:FlxText;
	var powerText:FlxText;
	var grazeText:FlxText;
	var pointText:FlxText;
	var lifeGems:Array<FlxSprite> = [];
	var bombGems:Array<FlxSprite> = [];
	var bossName:FlxText;
	var timerText:FlxText;
	var spellText:FlxText; // el nombre de la carta, pequeno arriba a la derecha
	var spellBig:FlxText; // el mismo, grande en el centro al declararla
	var bonusText:FlxText;
	var centerBand:FlxSprite;
	var centerLine:FlxSprite;
	var centerLabel:FlxText;
	var centerText:FlxText;
	var subText:FlxText;
	var centerParts:Array<FlxSprite> = [];
	var centerAlphas:Array<Float> = [];

	/** Victoria: segundos desde que salen los resultados (ella sube y se va); -1 = no ha empezado. */
	var outroTime:Float = -1;
	var outroFading:Bool = false;

	// menus (pausa y game over; la victoria no tiene menu)
	var paused:Bool = false;
	var menuMode:String = null;
	var menuParts:Array<FlxSprite> = []; // piezas del menu abierto (se crean al abrirlo y se destruyen al cerrarlo)
	var menuBase:Array<Array<Float>> = []; // x, y y alfa de cada pieza cuando ha terminado de entrar
	var menuButtons:Array<FlxText> = [];
	var menuTime:Float = 0; // segundos desde que se abrio
	var menuClosing:Float = -1; // segundos desde que empezo a cerrarse; -1 = no se esta cerrando
	var menuAfter:Void->Void = null; // lo que se hace al terminar de cerrarse
	var clearParts:Array<FlxSprite> = []; // rotulo STAGE CLEAR y su tarjeta de resultados
	var clearBase:Array<Array<Float>> = [];
	var clearTitle:FlxText;
	var clearCardFrom:Int = 1; // las piezas desde esta son la tarjeta (entra mas tarde)
	var clearLeaving:Float = -1;
	var menuOptions:Array<String> = [];
	var menuSel:Int = 0;
	var leaving:Bool = false;

	public function new(levelId:String, fromMap:Bool = false, ?who:String, ?outfit:String)
	{
		super();
		this.levelId = levelId;
		this.fromMap = fromMap;
		this.who = who != null ? who : DanmakuData.lastCharacter();
		this.outfit = outfit != null ? outfit : DanmakuData.lastOutfit(this.who);
	}

	override function create()
	{
		persistentUpdate = true;
		// el campo llega a la esquina de arriba: el contador de FPS taparia el tiempo (vuelve en destroy)
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		data = DanmakuData.load(levelId);
		if (data != null && !noSave) DanmakuData.markSeen(levelId);
		hiScore = DanmakuData.hiScore(levelId);

		// camaras propias: MusicBeatState.create() pondria su PsychCamera encima (reset) si no se lo impidiera esto
		_psychCameraInitialized = true;
		camBack = new FlxCamera(0, 0, 640, 360, 2);
		camBack.bgColor = FlxColor.BLACK;
		camBack.pixelPerfectRender = true;
		camField = new FlxCamera(FIELD_X * 2, FIELD_Y * 2, FIELD_W, FIELD_H, 2);
		camField.bgColor = FlxColor.BLACK;
		camField.pixelPerfectRender = true;
		camHUD = new FlxCamera();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.reset(camBack);
		FlxG.cameras.add(camField, false);
		FlxG.cameras.add(camHUD, false);

		atlas = Paths.getSparrowAtlas('danmaku/sprites');
		var frame:FlxSprite = new FlxSprite().loadGraphic(Paths.image(data == null ? 'danmaku/frame' : 'danmaku/frames/$levelId'));
		frame.antialiasing = false;
		frame.cameras = [camBack];
		add(frame);

		if (data == null)
		{
			// sin datos no hay partida: aviso y salida
			centerText = hudText(0, 330, 1280, 'Danmaku "$levelId" has no data (data/danmaku/$levelId.json)', 24, FlxColor.WHITE, CENTER, 'vcr.ttf', 1);
			super.create();
			new FlxTimer().start(2.5, function(_) finish());
			leaving = true;
			return;
		}

		buildField();
		buildHUD();
		buildTalk();
		loadWaves();
		attacks = DanmakuData.list(data, 'phases');

		#if debug
		player.power = startPower;
		if (startAt > 0)
		{
			stageTime = startAt;
			spawns = [for (s in spawns) if (s.at >= startAt) s];
		}
		if (startAttackIndex > -1)
		{
			spawns = [];
			talkLines = [];
			bossAt = 0.5;
		}
		#end

		super.create();

		FlxG.sound.playMusic(Paths.music(DanmakuData.str(data, 'music', 'freakyMenu')), 0.8);
		showCenter(DanmakuData.str(data, 'place', ''), DanmakuData.str(data, 'intro', ''), 2.2, DanmakuData.str(data, 'castle', '').toUpperCase());

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Castle danmaku', DanmakuData.str(data, 'place', levelId));
		#end
	}

	/** Las oleadas, enemigo a enemigo y por orden: `x` va de su primer valor al segundo a lo largo de la oleada e `y` los alterna. */
	function loadWaves()
	{
		for (w in DanmakuData.list(data, 'waves'))
		{
			var count:Int = Std.int(DanmakuData.num(w, 'count', 1));
			var xs:Array<Dynamic> = DanmakuData.list(w, 'x');
			var ys:Array<Dynamic> = DanmakuData.list(w, 'y');
			var from:Float = xs.length > 0 ? xs[0] : 128;
			var to:Float = xs.length > 1 ? xs[1] : from;
			for (i in 0...count)
				spawns.push({
					at: DanmakuData.num(w, 'at', 0) + DanmakuData.num(w, 'gap', 0.5) * i,
					wave: w,
					x: count > 1 ? from + (to - from) * i / (count - 1) : from,
					y: ys.length > 0 ? ys[i % ys.length] : DanmakuData.num(w, 'y', -16),
					warned: false
				});
		}
		spawns.sort(function(a, b) return a.at < b.at ? -1 : (a.at > b.at ? 1 : 0));
		bossAt = DanmakuData.num(data, 'bossAt', spawns.length > 0 ? spawns[spawns.length - 1].at + 6 : 1);

		for (l in DanmakuData.list(Reflect.field(data, 'dialogue'), who))
			talkLines.push({boss: DanmakuData.str(l, 'who', 'boss') == 'boss', face: DanmakuData.str(l, 'face', 'neutral'), text: DanmakuData.str(l, 'text', '')});
	}

	// ------------------------------------------------------------------------------------------- construccion
	function bossFx(image:String, size:Int, count:Int, fps:Float):FlxSprite
	{
		var fx:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/effects/' + image), true, size, size);
		fx.animation.add('play', [for (i in 0...count) i], Std.int(Math.round(fps)), false);
		fx.animation.finishCallback = function(_) fx.visible = false;
		fx.antialiasing = false;
		fx.visible = false;
		addToField(fx);
		return fx;
	}

	function playFx(fx:FlxSprite)
	{
		fx.visible = true;
		fx.animation.play('play', true);
		fx.setPosition(boss.cx - fx.width / 2, boss.cy - fx.height / 2);
	}

	function bossColor():FlxColor
	{
		var c:Null<FlxColor> = FlxColor.fromString(DanmakuData.str(data, 'color', '#FF78C8'));
		return c == null ? FlxColor.PINK : c;
	}

	/** Un grupo del campo. Casi todos se mueven a mano (`active` = false). */
	function fieldGroup<T:flixel.FlxBasic>(active:Bool = false):FlxTypedGroup<T>
	{
		var group:FlxTypedGroup<T> = new FlxTypedGroup<T>();
		group.cameras = [camField];
		group.active = active;
		add(group);
		return group;
	}

	function addToField(spr:FlxSprite)
	{
		spr.cameras = [camField];
		add(spr);
	}

	function buildField()
	{
		fieldBg = new FlxBackdrop(Paths.image('danmaku/fields/$levelId'), FlxAxes.Y);
		fieldBg.velocity.y = 20;
		fieldBg.antialiasing = false;
		addToField(fieldBg);

		// cartas de hechizo: la imagen gira en dos capas en sentidos contrarios, con vineta y un destello al declararla
		var size:Int = Math.ceil(Math.sqrt(FIELD_W * FIELD_W + FIELD_H * FIELD_H) * 1.15);
		spellBg1 = spellLayer('danmaku/spells/$levelId', size);
		spellBg2 = spellLayer('danmaku/spells/$levelId', size);
		spellVignette = new FlxSprite().loadGraphic(Paths.image('danmaku/spell_vignette'));
		spellVignette.antialiasing = false;
		spellVignette.visible = false;
		addToField(spellVignette);
		spellFlash = new FlxSprite().makeGraphic(FIELD_W, FIELD_H, FlxColor.WHITE);
		spellFlash.visible = false;
		addToField(spellFlash);

		items = fieldGroup();
		player = new DmPlayer(atlas, who, outfit);
		player.x = FIELD_W / 2;
		player.y = FIELD_H - 50;
		player.shots.cameras = [camField];
		add(player.shots);
		enemies = fieldGroup();

		var id:String = DanmakuData.str(data, 'boss', levelId);
		boss = new DmTarget(atlas);
		boss.animation.addByPrefix('idle', 'boss_${id}_', 8, true);
		boss.animation.addByPrefix('move', 'bossmove_${id}_', 8, true);
		boss.animation.play('idle');
		boss.updateHitbox();
		boss.cx = FIELD_W / 2;
		boss.cy = -40;
		boss.open = boss.visible = false;
		addToField(boss);
		chargeFx = bossFx('bosscharge', 64, 9, 1 / 0.07);
		hurtFx = bossFx('bosshurt', 48, 7, 1 / 0.08);

		rings = fieldGroup();
		for (orb in player.options) addToField(orb);
		addToField(player.body);
		addToField(player.ring);
		bullets = fieldGroup();
		seals = fieldGroup();
		beam = new FlxSprite().loadGraphic(Paths.image('danmaku/masterspark'));
		beam.blend = BlendMode.ADD;
		beam.visible = false;
		addToField(beam);
		booms = fieldGroup(true);
		effects = fieldGroup(true);
		warnings = fieldGroup();
		addToField(player.hitbox); // por encima de las balas, como en el genero

		// barra del jefe de ToD: 4 px a lo ancho de todo el campo, roja (morada en las cartas) sobre granate oscuro
		hpBack = new FlxSprite(0, 3).makeGraphic(1, 1, FlxColor.WHITE);
		hpBack.setGraphicSize(FIELD_W, 4);
		hpBack.updateHitbox();
		hpBack.color = 0xFF140000;
		hpBack.alpha = 0.85;
		hpBack.visible = false;
		addToField(hpBack);
		hpBar = new FlxSprite(0, 3).makeGraphic(1, 1, FlxColor.WHITE);
		hpBar.color = 0xFFFF4444;
		hpBar.visible = false;
		addToField(hpBar);
		player.place(0);
	}

	function spellLayer(image:String, size:Int):FlxSprite
	{
		var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		s.antialiasing = false;
		s.setGraphicSize(size, size);
		s.updateHitbox();
		s.setPosition((FIELD_W - s.width) / 2, (FIELD_H - s.height) / 2);
		s.color = SPELL_DIM;
		s.visible = false;
		addToField(s);
		return s;
	}

	function hudText(x:Float, y:Float, w:Float, text:String, size:Int, color:FlxColor, ?align:FlxTextAlign, ?font:String, border:Int = 2):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, text, size);
		t.setFormat(Paths.font(font == null ? FONT_LABEL : font), size, color, align == null ? FlxTextAlign.LEFT : align, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.borderSize = border;
		t.antialiasing = false;
		t.cameras = [camHUD];
		add(t);
		return t;
	}

	/** Las teclas configuradas para una accion (Opciones > Controles > DANMAKU), p. ej. "Z / J". */
	function keyNames(action:String):String
	{
		var keys:Array<FlxKey> = ClientPrefs.keyBinds.get(action);
		var names:Array<String> = [];
		if (keys != null) for (k in keys) if (k != FlxKey.NONE) names.push(InputFormatter.getKeyName(k));
		return names.length > 0 ? names.join(' / ') : '---';
	}

	/** Las cuatro direcciones por juego de teclas: "Arrows", "WASD" o las cuatro teclas sueltas. */
	function moveNames():String
	{
		var dirs:Array<String> = ['dm_up', 'dm_left', 'dm_down', 'dm_right'];
		var sets:Array<String> = [];
		for (slot in 0...2)
		{
			var keys:Array<FlxKey> = [];
			for (d in dirs)
			{
				var binds:Array<FlxKey> = ClientPrefs.keyBinds.get(d);
				keys.push(binds != null && binds.length > slot ? binds[slot] : FlxKey.NONE);
			}
			if (keys.contains(FlxKey.NONE)) continue;
			if (keys[0] == FlxKey.UP && keys[1] == FlxKey.LEFT && keys[2] == FlxKey.DOWN && keys[3] == FlxKey.RIGHT) sets.push('Arrows');
			else if (keys[0] == FlxKey.W && keys[1] == FlxKey.A && keys[2] == FlxKey.S && keys[3] == FlxKey.D) sets.push('WASD');
			else sets.push([for (k in keys) InputFormatter.getKeyName(k)].join(' '));
		}
		return sets.length > 0 ? sets.join(' / ') : '---';
	}

	function buildHUD()
	{
		// panel de la derecha como el de ToD: rotulos de colores en Sburbits a la izquierda y cifras en Press Start 2P
		// a la derecha; vidas y bombas con sus gemas
		var left:Float = (FIELD_X + FIELD_W) * 2 + 34;
		var right:Float = 1252;
		var mid:Float = ((FIELD_X + FIELD_W) * 2 + 1280) / 2;
		hudText(mid - 300, 26, 600, DanmakuData.str(data, 'castle', '').toUpperCase(), 48, GOLD, CENTER);
		hudText(mid - 300, 82, 600, DanmakuData.str(data, 'place', ''), 32, 0xFFC8C8DC, CENTER);

		var rows:Array<Array<Dynamic>> = [
			['Hi-Score', 0xFFFFF200, 146], ['Score', 0xFFB8B8B8, 182], ['Life', 0xFFD561FF, 236], ['Bomb', 0xFF82FF58, 272],
			['Power', 0xFFFF3838, 326], ['Point', 0xFF4854FF, 362], ['Graze', 0xFFB8B8B8, 398]
		];
		for (r in rows) hudText(left, r[2], 200, r[0], 32, r[1]);
		hiText = valueText(right, 146);
		scoreText = valueText(right, 182);
		powerText = valueText(right, 326);
		pointText = valueText(right, 362);
		grazeText = valueText(right, 398);
		for (i in 0...MAX_LIVES)
		{
			lifeGems.push(gem('life', left + 120 + i * 30, 240));
			bombGems.push(gem('bomb', left + 120 + i * 30, 276));
		}

		// lo que hay configurado en Opciones > Controles (seccion DANMAKU)
		var labels:Array<String> = ['Move', 'Shoot', 'Bomb', 'Focus', 'Pause'];
		var values:Array<String> = [moveNames(), keyNames('dm_shoot'), keyNames('dm_bomb'), keyNames('dm_focus') + ' (hitbox)', keyNames('pause')];
		for (i in 0...labels.length)
		{
			hudText(left, 470 + i * 32, 160, labels[i], 32, 0xFF8C8CAA);
			hudText(left + 140, 478 + i * 32, 460, values[i].toUpperCase(), 16, 0xFFB4B4D2, null, FONT_VALUE);
		}
		hudText(left, 662, right - left, 'Music:\n' + DanmakuData.str(data, 'musicTitle', ''), 16, 0xFF8C8CAA, null, null, 1);

		// dentro del campo (en pixeles de la ventana): tiempo arriba a la izquierda, carta y bonus a la derecha
		var fx:Float = FIELD_X * 2;
		var fy:Float = FIELD_Y * 2;
		var fw:Float = FIELD_W * 2;
		timerText = hudText(fx + 8, fy + 16, 120, '', 16, GOLD, null, FONT_VALUE);
		timerText.visible = false;
		bossName = hudText(fx + 8, fy + 34, 300, DanmakuData.str(data, 'name', levelId), 32, FlxColor.WHITE);
		bossName.visible = false;
		spellText = hudText(fx + 8, fy + 14, fw - 16, '', 16, GOLD, RIGHT, null, 1);
		spellText.visible = false;
		bonusText = hudText(fx + 8, fy + 34, fw - 16, '', 16, 0xFFFFE066, RIGHT, null, 1);
		bonusText.visible = false;

		// rotulo del centro (la "stage card" de ToD): franja oscura, etiqueta, raya dorada, nombre y descripcion
		centerBand = new FlxSprite(fx, 0).makeGraphic(1, 1, FlxColor.BLACK);
		centerBand.cameras = [camHUD];
		add(centerBand);
		centerLabel = hudText(fx, 0, fw, '', 16, 0xFFC8A060, CENTER, FONT_VALUE);
		centerLine = new FlxSprite(fx + fw * 0.225, 0).makeGraphic(Std.int(fw * 0.55), 2, 0xFFC8A060);
		centerLine.cameras = [camHUD];
		add(centerLine);
		centerText = hudText(fx + 16, 0, fw - 32, '', 32, FlxColor.WHITE, CENTER);
		subText = hudText(fx + 16, 0, fw - 32, '', 16, 0xFFC8C8DC, CENTER, null, 1);
		centerParts = [centerBand, centerLabel, centerLine, centerText, subText];
		centerAlphas = [0.7, 1, 0.55, 1, 1];
		for (o in centerParts) o.alpha = 0;

		spellBig = hudText(fx + 16, 0, fw - 32, '', 32, GOLD, CENTER);
		spellBig.visible = false;
	}

	function valueText(right:Float, y:Float):FlxText
	{
		return hudText(right - 400, y + 8, 400, '', 16, FlxColor.WHITE, RIGHT, FONT_VALUE);
	}

	function gem(kind:String, x:Float, y:Float):FlxSprite
	{
		var g:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/gems/' + kind));
		g.antialiasing = false;
		g.scale.set(2, 2);
		g.updateHitbox();
		g.setPosition(x, y);
		g.cameras = [camHUD];
		add(g);
		return g;
	}

	// ------------------------------------------------------------------------------------------- dialogo
	/** Cuadro de dialogo al pie del campo: la cara, el nombre con su color y el texto letra a letra. */
	function buildTalk()
	{
		function part(spr:FlxSprite):FlxSprite
		{
			spr.cameras = [camHUD];
			spr.visible = false;
			add(spr);
			talkParts.push(spr);
			return spr;
		}
		part(new FlxSprite(16, 554).makeGraphic(640, 158, FlxColor.BLACK));
		part(new FlxSprite(16, 554).makeGraphic(640, 2, 0xFF969696));
		talkBar = part(new FlxSprite(16, 556).makeGraphic(4, 156, FlxColor.WHITE));
		part(new FlxSprite(29, 565).makeGraphic(138, 138, 0xFFAAAAAA));
		part(new FlxSprite(31, 567).makeGraphic(134, 134, 0xFF0E0E14));
		talkFace = part(new FlxSprite(31, 567));
		part(new FlxSprite(182, 600).makeGraphic(459, 2, 0xFF3C4858));
		talkName = cast part(hudText(182, 562, 460, '', 32, FlxColor.WHITE));
		talkText = cast part(hudText(182, 608, 466, '', 32, FlxColor.WHITE));
		// el triangulo de "sigue"
		talkArrow = new FlxSprite(634, 694).makeGraphic(14, 8, FlxColor.TRANSPARENT, true);
		for (row in 0...4) talkArrow.pixels.fillRect(new openfl.geom.Rectangle(row * 2, row * 2, 14 - row * 4, 2), FlxColor.WHITE);
		part(talkArrow);
	}

	function startTalk()
	{
		phase = 'talk';
		clearBullets(false);
		for (o in talkParts) o.visible = true;
		nextLine();
	}

	function nextLine()
	{
		talkIndex++;
		if (talkIndex >= talkLines.length)
		{
			for (o in talkParts) o.visible = false;
			startFight();
			return;
		}
		var line:DmLine = talkLines[talkIndex];
		var color:FlxColor = line.boss ? bossColor() : player.style.color;
		talkShown = talkWait = 0;
		talkText.text = '';
		talkName.text = line.boss ? DanmakuData.str(data, 'name', '') : DanmakuData.fullName(who);
		talkName.color = talkBar.color = color;
		talkFace.loadGraphic(Paths.image('danmaku/portraits/' + (line.boss ? DanmakuData.str(data, 'boss', '') : '${who}_${outfit}_${line.face}')));
		talkFace.antialiasing = false;
		talkFace.scale.set(2, 2);
		talkFace.updateHitbox();
	}

	function updateTalk(dt:Float)
	{
		var full:String = talkLines[talkIndex].text;
		var before:Int = Std.int(talkShown);
		talkShown = Math.min(full.length, talkShown + TALK_SPEED * dt);
		var now:Int = Std.int(talkShown);
		if (now != before)
		{
			talkText.text = full.substr(0, now);
			if (now % 2 == 0) FlxG.sound.play(Paths.sound('danmaku/letter'), 0.3);
		}
		var done:Bool = now >= full.length;
		talkWait = done ? talkWait + dt : 0;
		talkArrow.visible = done && Std.int(talkWait * 2.5) % 2 == 0;
		var next:Bool = controls.justPressed('dm_shoot') || controls.ACCEPT;
		#if debug
		if (bot) next = talkWait > 0.8;
		#end
		if (!next) return;
		if (done) nextLine();
		else talkShown = full.length - 0.001;
	}

	// ------------------------------------------------------------------------------------------- bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (data == null) return;

		if (menuMode != null)
		{
			updateMenu(elapsed);
			return;
		}
		if (leaving) return;

		// el bot de pruebas no hace caso del teclado (si el juego coge el foco, las teclas de quien use el PC no le llegan)
		if (controls.justPressed('pause') && phase != 'clear' && !(phase == 'talk' && controls.ACCEPT) #if debug && !bot #end)
		{
			openMenu('pause');
			return;
		}

		#if debug
		if (debugMenu != null && stageTime >= debugMenuAt && phase != 'clear' && phase != 'over')
		{
			var mode:String = debugMenu;
			debugMenu = null;
			switch (mode)
			{
				case 'pause':
					openMenu('pause');
					return;
				case 'over':
					phase = 'over';
					updatePlayer(0);
					openMenu('over');
					return;
				case 'clear': // como si cayera el ultimo ataque (hace falta estar en un ataque: -dm-attack)
					attackIndex = attacks.length - 1;
					endAttack(true);
			}
		}
		#end
		#if debug
		if (bombAt >= 0 && stageTime >= bombAt && bombTime < 0 && phase != 'talk')
		{
			bombAt = -1;
			useBomb();
		}
		#end
		var dt:Float = Math.min(elapsed, 1 / 30); // a tirones no se atraviesan balas
		if (phase != 'talk') stageTime += dt;
		bulletSoundTimer -= dt;
		grazeSoundTimer -= dt;
		damageSoundTimer -= dt;

		// los patrones van a pasos de 1/60 (los de ToD); lo que sobra queda para el fotograma siguiente
		patternClock += dt;
		var steps:Int = 0;
		while (patternClock >= DmEngine.STEP)
		{
			patternClock -= DmEngine.STEP;
			steps++;
		}

		updatePlayer(dt);
		updateStage(dt, steps);
		updateEnemies(dt, steps);
		updateBomb(dt);
		updateBullets(dt);
		updateRings(dt);
		updateItems(dt);
		updateSpellBg(dt);
		updateHUD();
	}

	// ------------------------------------------------------------------------------------------- jugador
	function updatePlayer(dt:Float)
	{
		if (outroTime >= 0)
		{
			updateOutro(dt);
			return;
		}
		// game over: ya no vuelve a salir (06/12/2026)
		if (phase == 'over')
		{
			player.visible = false;
			player.place(dt);
			return;
		}
		// deathbomb: tras el golpe se queda quieta DEATHBOMB_TIME; si bombardea en ese margen, no muere
		player.body.color = dying > 0 ? 0xFFFF8080 : FlxColor.WHITE;
		if (dying > 0)
		{
			dying -= dt;
			if (phase == 'clear') dying = 0; // el jefe ha caido mientras tanto: se salva
			else if ((controls.justPressed('dm_bomb') #if debug && !bot || bot #end) && bombs > 0)
			{
				dying = 0;
				useBomb();
			}
			else if (dying <= 0) die();
			player.place(dt);
			return;
		}
		if (phase == 'talk')
		{
			var k:Float = Math.min(1, dt * 3);
			player.x += (FIELD_W / 2 - player.x) * k;
			player.y += (TALK_PLAYER_Y - player.y) * k;
			player.focused = false;
			player.visible = true;
			player.place(dt);
			player.step(dt, false, targets(), hitTarget);
			return;
		}

		var dx:Float = 0;
		var dy:Float = 0;
		var shooting:Bool = controls.pressed('dm_shoot');
		player.focused = controls.pressed('dm_focus');
		if (controls.pressed('dm_left')) dx -= 1;
		if (controls.pressed('dm_right')) dx += 1;
		if (controls.pressed('dm_up')) dy -= 1;
		if (controls.pressed('dm_down')) dy += 1;

		#if debug
		if (bot)
		{
			think(dt);
			dx = botX;
			dy = botY;
			player.focused = botFocus;
			shooting = true;
		}
		#end

		var bombing:Bool = bombTime >= 0;
		if (phase == 'clear' || phase == 'dying') shooting = false;
		var speed:Float = player.speed() * (bombing && who == 'marisa' ? SPARK_SLOW : 1);
		if (dx != 0 && dy != 0) speed *= 0.7071;
		player.x = FlxMath.bound(player.x + dx * speed * dt, 8, FIELD_W - 8);
		player.y = FlxMath.bound(player.y + dy * speed * dt, 16, FIELD_H - 12);

		if (invuln > 0) invuln -= dt;
		if (controls.justPressed('dm_bomb') #if debug && !bot #end && bombs > 0 && !bombing && phase != 'clear' && phase != 'dying') useBomb();

		// parpadea al volver a salir, no durante la bomba
		player.visible = invuln <= 0 || bombing || Std.int(invuln * 16) % 2 == 0;
		player.place(dt);
		// mientras dura el Master Spark no dispara
		player.step(dt, shooting && !(bombing && who == 'marisa'), targets(), hitTarget);
	}

	var targetList:Array<DmTarget> = [];

	/** Todo lo que se puede disparar ahora: enemigos, el jefe y las burbujas. */
	function targets():Array<DmTarget>
	{
		targetList.resize(0);
		for (e in enemies.members) if (e != null && e.exists && e.open) targetList.push(e);
		if (boss.open) targetList.push(boss);
		if (bubbleCount > 0)
			for (b in bullets.members) if (b != null && b.exists && b.bubble > 0) targetList.push(b);
		return targetList;
	}

	function hitTarget(t:DmTarget, amount:Float)
	{
		if (Std.isOfType(t, DmBullet))
		{
			hitBubble(cast t, amount);
			return;
		}
		score += 10;
		if (t == boss)
		{
			damageBoss(amount);
			hitSound(boss.hp < boss.maxHp * 0.2 ? 'danmaku/boss_hit_low' : 'danmaku/damage');
		}
		else damageEnemy(cast t, amount);
	}

	function hitSound(name:String)
	{
		if (damageSoundTimer > 0) return;
		damageSoundTimer = 0.07;
		FlxG.sound.play(Paths.sound(name), 0.3);
	}

	// ------------------------------------------------------------------------------------------- bombas
	function useBomb()
	{
		bombs--;
		bombsUsed++;
		bombTime = 0;
		captured = false;
		clearBullets(false);
		camField.shake(0.006, 0.6);
		if (who == 'marisa')
		{
			invuln = Math.max(invuln, SPARK_TIME + 0.6);
			sparkSound = FlxG.sound.play(Paths.sound('danmaku/masterspark'), 0.7);
			return;
		}
		invuln = Math.max(invuln, SEAL_ORBIT + SEALS * SEAL_EVERY + 1);
		FlxG.sound.play(Paths.sound('danmaku/bomb'), 0.6);
		for (i in 0...SEALS)
		{
			var s:DmSeal = seals.recycle(DmSeal, function() return new DmSeal(atlas));
			s.frameTo('seal_' + ['red', 'blue', 'green'][i % 3]);
			s.turn = i / SEALS * Math.PI * 2;
			s.launchAt = SEAL_ORBIT + i * SEAL_EVERY;
			s.flying = false;
		}
	}

	function updateBomb(dt:Float)
	{
		if (bombTime < 0) return;
		bombTime += dt;
		if (who == 'marisa') updateSpark(dt);
		else updateSeals(dt);
	}

	/** Master Spark: todo lo que tenga delante recibe dano y las balas que toca desaparecen. */
	function updateSpark(dt:Float)
	{
		if (bombTime >= SPARK_TIME || phase == 'clear' || phase == 'over')
		{
			stopBomb();
			return;
		}
		beam.visible = true;
		beam.alpha = FlxMath.bound(Math.min(bombTime / 0.2, (SPARK_TIME - bombTime) / 0.3), 0, 1)
			* (ClientPrefs.data.flashing ? 0.85 + 0.15 * Math.sin(bombTime * 24) : 0.9);
		beam.setPosition(player.hitX - beam.width / 2, player.hitY - 5 + SPARK_MARGIN - beam.height);
		for (t in targets().copy())
			if (t.exists && t.open && Math.abs(t.cx - player.x) < SPARK_HALF && t.cy < player.y) hitTarget(t, SPARK_DPS * dt);
		for (b in bullets.members)
			if (b != null && b.exists && Math.abs(b.cx - player.x) < SPARK_HALF + b.radius && b.cy < player.y + 20) b.kill();
	}

	/** Fantasy Seal: los sellos barren las balas que tocan y, al llegar a su blanco, estallan. */
	function updateSeals(dt:Float)
	{
		var left:Int = 0;
		var grown:Float = Math.max(0.05, Math.min(1, bombTime / 0.35));
		for (s in seals.members)
		{
			if (s == null || !s.exists) continue;
			left++;
			s.scale.set(grown, grown);
			if (bombTime < s.launchAt)
			{
				s.turn += 2.6 * dt;
				s.cx = player.x + Math.cos(s.turn) * SEAL_RADIUS * grown;
				s.cy = player.y + Math.sin(s.turn) * SEAL_RADIUS * grown;
			}
			else
			{
				if (!s.flying)
				{
					s.flying = true;
					FlxG.sound.play(Paths.sound('danmaku/seal'), 0.45);
				}
				var t:DmTarget = DmPlayer.nearest(targets(), s.cx, s.cy);
				var dx:Float = t != null ? t.cx - s.cx : 0;
				var dy:Float = t != null ? t.cy - s.cy : -100;
				var d:Float = Math.sqrt(dx * dx + dy * dy) + 0.01;
				if (t != null && d < 12)
				{
					s.kill();
					boom(s.cx + FlxG.random.float(-14, 14), s.cy + FlxG.random.float(-14, 14));
					score += 20000;
					hitTarget(t, SEAL_DAMAGE);
					continue;
				}
				s.cx += dx / d * Math.min(d, SEAL_SPEED * dt);
				s.cy += dy / d * Math.min(d, SEAL_SPEED * dt);
				if (s.cy < -40)
				{
					s.kill();
					continue;
				}
			}
			s.place();
			for (b in bullets.members)
				if (b != null && b.exists && b.bubble == 0 && dist2(b.cx, b.cy, s.cx, s.cy) < SEAL_REACH * SEAL_REACH) b.kill();
		}
		if (left == 0 || phase == 'over') stopBomb();
	}

	function stopBomb()
	{
		bombTime = -1;
		beam.visible = false;
		invuln = Math.max(invuln, 0.5);
		if (sparkSound != null && sparkSound.playing) sparkSound.fadeOut(0.3, 0);
		sparkSound = null;
		for (s in seals.members) if (s != null && s.exists) s.kill();
	}

	/** Golpe: suena ya (como en el genero) y empieza el margen del deathbomb; si no bombardea, die(). 06/12/2026. */
	function hitPlayer()
	{
		#if debug
		botHits++;
		if (bot) trace('bot: golpe $botHits, segundo ${Math.round(stageTime)}, ataque $attackIndex');
		if (godMode)
		{
			invuln = 1;
			return;
		}
		#end
		if (dying > 0 || phase == 'over') return;
		dying = DEATHBOMB_TIME;
		FlxG.sound.play(Paths.sound('danmaku/death'), 0.8);
	}

	function die()
	{
		#if debug
		if (bot) trace('bot: muerte, vidas $lives');
		#end
		deaths++;
		captured = false;
		burst(player.x, player.y, player.style.color, 14);
		camField.shake(0.01, 0.3);
		// las vidas son las que quedan de reserva: con 0 se sigue jugando y el siguiente golpe es el game over
		if (lives <= 0)
		{
			player.visible = false;
			phase = 'over';
			new FlxTimer().start(1, function(_) openMenu('over'));
			return;
		}
		lives--;
		bombs = Std.int(Math.max(bombs, START_BOMBS));
		// como en ToD: el poder perdido sale disparado en objetos (grandes y pequenos) que se pueden recuperar
		var lost:Float = Math.max(0, Math.min(DEATH_POWER, player.power - 1));
		player.power -= lost;
		var bigs:Int = Std.int(lost / POWER_BIG + 0.001);
		var smalls:Int = Math.round((lost - bigs * POWER_BIG) / POWER_SMALL);
		for (i in 0...bigs + smalls)
			spawnItem(player.x, player.y, i < bigs ? ITEM_BIG_POWER : ITEM_POWER, -(i < bigs ? 180 + FlxG.random.float(0, 60) : 140 + FlxG.random.float(0, 80)),
				FlxG.random.float(-0.5, 0.5) * (i < bigs ? 60 : 100));
		clearBullets(false);
		invuln = 3;
		player.x = FIELD_W / 2;
		player.y = FIELD_H - 30;
	}

	#if debug
	// ------------------------------------------------------------------------------------------- el bot de las pruebas
	var botHits:Int = 0;
	var botX:Float = 0;
	var botY:Float = 0;
	var botFocus:Bool = false;
	var botTimer:Float = 0;
	static final BOT_TIMES:Array<Float> = [0.06, 0.14, 0.24, 0.36, 0.5, 0.65];

	/** De los nueve rumbos, con y sin FOCUS, elige el que la deja mas lejos de las balas y cerca de debajo de su blanco. */
	function think(dt:Float)
	{
		botTimer -= dt;
		if (botTimer > 0) return;
		botTimer = 0.05;
		var target:Float = FIELD_W / 2;
		if (boss.open) target = boss.cx;
		else
		{
			var best:Float = 1e9;
			for (e in enemies.members)
				if (e != null && e.exists && e.open && Math.abs(e.cx - player.x) < best)
				{
					best = Math.abs(e.cx - player.x);
					target = e.cx;
				}
		}
		var bestItem:Float = 60;
		for (it in items.members)
			if (it != null && it.exists && !it.attract && !it.launching && it.cy > FIELD_H * 0.45 && Math.abs(it.cx - player.x) < bestItem)
			{
				bestItem = Math.abs(it.cx - player.x);
				target = it.cx;
			}

		var near:Array<DmBullet> = [
			for (b in bullets.members) if (b != null && b.exists && Math.abs(b.cx - player.x) < 110 && Math.abs(b.cy - player.y) < 130) b
		];
		var bestCost:Float = 1e9;
		var lastX:Float = botX;
		var lastY:Float = botY;
		for (focus in [false, true])
		{
			var v:Float = (focus ? player.style.focusSpeed : player.style.speed) * K;
			for (dx in -1...2)
				for (dy in -1...2)
				{
					var n:Float = dx != 0 && dy != 0 ? 0.7071 : 1;
					var cost:Float = (focus ? 0.4 : 0) + (Math.abs(dx - lastX) + Math.abs(dy - lastY)) * 0.25;
					var x:Float = 0;
					var y:Float = 0;
					for (t in BOT_TIMES)
					{
						var m:Float = v * n * Math.min(t, 0.3);
						x = FlxMath.bound(player.x + dx * m, 12, FIELD_W - 12);
						y = FlxMath.bound(player.y + dy * m, 150, FIELD_H - 16);
						for (b in near)
						{
							var s:Float = b.velocityNow() * t;
							var d:Float = Math.sqrt(dist2(b.cx + Math.cos(b.dir) * s, b.cy + Math.sin(b.dir) * s, x, y)) - b.radius;
							if (d < 4) cost += 80 * (1.2 - t);
							else if (d < 26) cost += 26 / (d + 3) * (1.2 - t);
						}
						for (e in enemies.members)
							if (e != null && e.exists && dist2(e.cx, e.cy, x, y) < 30 * 30) cost += 60;
					}
					cost += Math.abs(x - target) * (who == 'reimu' ? 0.035 : 0.05) + Math.abs(y - 296) * 0.05;
					if (cost >= bestCost) continue;
					bestCost = cost;
					botX = dx;
					botY = dy;
					botFocus = focus;
				}
		}
	}
	#end

	// ------------------------------------------------------------------------------------------- fases
	function updateStage(dt:Float, steps:Int)
	{
		switch (phase)
		{
			case 'waves':
				for (s in spawns)
				{
					if (s.at - stageTime > WARNING_TIME) break;
					if (!s.warned)
					{
						s.warned = true;
						if (s.y > 280) warn(s);
					}
				}
				while (spawns.length > 0 && spawns[0].at <= stageTime)
				{
					var s:DmSpawn = spawns.shift();
					enemies.recycle(DmEnemy, function() return new DmEnemy(atlas)).start(s.wave, s.x, s.y);
				}
				if (stageTime >= bossAt && (enemiesLeft() == 0 || stageTime >= bossAt + 8)) bossEnter();

			case 'enter':
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0)
				{
					if (talkLines.length > 0) startTalk();
					else startFight();
				}

			case 'talk':
				updateTalk(dt);

			case 'attack':
				attackTime += dt;
				moveBoss(dt);
				// cada `every` segundos se va a un lado o vuelve al centro, y los patrones empiezan otra vez (Daiyousei.ts)
				var drift:Float = DanmakuData.num(attack, 'drift', 0) * K;
				if (drift > 0)
				{
					bossMoveTimer += dt;
					if (bossMoveTimer >= DanmakuData.num(attack, 'every', 8))
					{
						bossMoveTimer = 0;
						var centered:Bool = Math.abs(bossToX - FIELD_W / 2) < 5;
						moveBossTo(FIELD_W / 2 + (centered ? FlxG.random.sign() * drift : 0), BOSS_Y, 1.2);
						for (e in engines) e.reset();
					}
				}
				for (i in 0...steps) runEngines(engines, boss.cx, boss.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
				if (isSpell)
				{
					var left:Float = Math.max(0, 1 - attackTime / attackLimit);
					spellBonus = Math.floor(baseBonus() * (0.3 + 0.7 * left) / 10) * 10;
				}
				var remain:Int = Math.ceil(attackLimit - attackTime);
				if (remain <= 5 && remain != lastTick && remain > 0)
				{
					lastTick = remain;
					FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.5);
				}
				if (attackTime >= attackLimit) endAttack(false);

			case 'break':
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0) startAttack(attackIndex + 1);

			case 'dying':
				phaseTimer -= dt;
				boss.visible = Std.int(phaseTimer * 20) % 2 == 0;
				if (FlxG.random.bool(30)) burst(boss.cx + FlxG.random.float(-20, 20), boss.cy + FlxG.random.float(-20, 20), bossColor(), 2);
				if (phaseTimer <= 0)
				{
					boss.visible = false;
					burst(boss.cx, boss.cy, FlxColor.WHITE, 30);
					boom(boss.cx, boss.cy);
					phase = 'clear';
					new FlxTimer().start(1.6, function(_) win());
				}
		}

		for (fx in [chargeFx, hurtFx])
			if (fx.visible) fx.setPosition(boss.cx - fx.width / 2, boss.cy - fx.height / 2);
		boss.blink(dt);
		// la misma pose de ToD al moverse, mirando hacia donde va
		var moving:Bool = bossMoveLength > 0 && Math.abs(bossToX - bossFromX) > 4;
		var anim:String = moving ? 'move' : 'idle';
		if (boss.animation.curAnim.name != anim) boss.animation.play(anim);
		boss.flipX = moving && bossToX < bossFromX;
		boss.place();

		for (w in warnings.members)
		{
			if (w == null || !w.exists) continue;
			w.health -= dt; // lo que le queda
			w.visible = Std.int(w.health / 0.15) % 2 == 0;
			if (w.health <= 0) w.kill();
		}
	}

	/** Aviso al pie del campo: por ahi va a subir un enemigo. */
	function warn(s:DmSpawn)
	{
		var w:DmSprite = warnings.recycle(DmSprite, function()
		{
			var spr:DmSprite = new DmSprite(atlas);
			spr.frameTo('warning');
			return spr;
		});
		w.cx = s.x * K;
		w.cy = FIELD_H - 18;
		w.health = s.at - stageTime;
		w.place();
	}

	function enemiesLeft():Int
	{
		var n:Int = 0;
		for (e in enemies.members) if (e != null && e.exists) n++;
		return n;
	}

	function bossEnter()
	{
		phase = 'enter';
		for (e in enemies.members) if (e != null && e.exists) killEnemy(e, false);
		clearBullets(true);
		for (it in items.members) if (it != null && it.exists) it.attract = true;
		boss.visible = true;
		boss.cx = FIELD_W / 2;
		boss.cy = -40;
		moveBossTo(FIELD_W / 2, BOSS_Y, 1.4);
		phaseTimer = 1.8;
	}

	function startFight()
	{
		bossName.visible = true;
		startAttack(#if debug startAttackIndex > -1 ? Std.int(Math.min(startAttackIndex, attacks.length - 1)) : #end 0);
	}

	function moveBossTo(x:Float, y:Float, time:Float)
	{
		bossFromX = boss.cx;
		bossFromY = boss.cy;
		bossToX = x;
		bossToY = y;
		bossMoveTime = 0;
		bossMoveLength = time;
	}

	function moveBoss(dt:Float)
	{
		if (bossMoveLength <= 0) return;
		bossMoveTime = Math.min(bossMoveLength, bossMoveTime + dt);
		var t:Float = FlxEase.quadInOut(bossMoveTime / bossMoveLength);
		boss.cx = bossFromX + (bossToX - bossFromX) * t;
		boss.cy = bossFromY + (bossToY - bossFromY) * t;
		if (bossMoveTime >= bossMoveLength) bossMoveLength = 0;
	}

	function baseBonus():Float
		return 1000000 + 500000 * attackIndex;

	function startAttack(index:Int)
	{
		attackIndex = index;
		attack = attacks[index];
		#if debug
		if (bot) trace('bot: ataque $index, poder ${Math.round(player.power * 100) / 100}, segundo ${Math.round(stageTime)}, golpes $botHits, canales de sonido ${@:privateAccess openfl.media.SoundMixer.__soundChannels.length}, vidas $lives, bombas $bombs');
		#end
		phase = 'attack';
		attackTime = 0;
		boss.hp = boss.maxHp = DanmakuData.num(attack, 'hp', 600);
		boss.open = true;
		attackLimit = DanmakuData.num(attack, 'time', 30);
		bossMoveTimer = 0;
		lastTick = -1;
		engines = [for (name in DanmakuData.list(attack, 'patterns')) if (DanmakuData.pattern(name) != null) new DmEngine(DanmakuData.pattern(name))];
		var name:String = DanmakuData.str(attack, 'name', '');
		isSpell = name.length > 0;
		// como en ToD: el jefe se carga al empezar y al declarar cada carta
		playFx(chargeFx);
		FlxG.sound.play(Paths.sound('danmaku/boss_charge'), 0.6);
		captured = bombTime < 0;
		hpBack.visible = hpBar.visible = true;
		hpBar.color = isSpell ? 0xFF8844FF : 0xFFFF4444;
		timerText.visible = true;
		for (o in [spellText, spellBig, bonusText]) FlxTween.cancelTweensOf(o);
		if (isSpell)
		{
			FlxG.sound.play(Paths.sound('danmaku/spell'), 0.7);
			declareSpell(name);
			spellBonus = baseBonus();
		}
		else spellText.visible = spellBig.visible = bonusText.visible = false;
	}

	function endAttack(killed:Bool)
	{
		boss.open = false;
		clearBullets(true);
		playFx(hurtFx);
		if (killed) FlxG.sound.play(Paths.sound('danmaku/kill'), 0.7);
		// lo que dice `drops` de la fase; si se acaba el tiempo, solo el poder. Todo va solo hacia ella
		var drops:Dynamic = Reflect.field(attack, 'drops');
		for (kind => name in ITEM_NAMES)
			if (killed || kind == ITEM_POWER || kind == ITEM_BIG_POWER)
				for (i in 0...Std.int(DanmakuData.num(drops, name, 0))) dropItem(boss.cx, boss.cy, kind, 24);
		if (isSpell)
		{
			if (killed && captured)
			{
				score += spellBonus;
				FlxG.sound.play(Paths.sound('danmaku/capture'), 0.7);
				showCenter('Spell Card Bonus!', '+' + formatScore(spellBonus, false), 2, '', 0xFFFFE066);
			}
			else showCenter('Bonus Failed...', '', 1.6, '', 0xFF888888);
		}
		for (it in items.members) if (it != null && it.exists) it.attract = true;
		spellText.visible = spellBig.visible = bonusText.visible = false;
		if (isSpell) spellBgFade = -1;
		engines = [];

		if (attackIndex >= attacks.length - 1)
		{
			phase = 'dying';
			phaseTimer = 1.6;
			hpBack.visible = hpBar.visible = timerText.visible = bossName.visible = false;
			FlxG.sound.play(Paths.sound('danmaku/boss_die'), 0.8);
			camField.shake(0.012, 1.6);
			return;
		}
		phase = 'break';
		phaseTimer = 1.6;
		moveBossTo(FIELD_W / 2, BOSS_Y, 1.2);
	}

	function damageBoss(amount:Float)
	{
		if (phase != 'attack') return;
		// la barra no baja durante el primer segundo de cada ataque (en el genero el jefe es invulnerable al declarar)
		if (attackTime < 1) return;
		boss.damage(amount);
		if (boss.hp > 0) return;
		boss.hp = 0;
		endAttack(true);
	}

	// ------------------------------------------------------------------------------------------- enemigos
	function updateEnemies(dt:Float, steps:Int)
	{
		for (e in enemies.members)
		{
			if (e == null || !e.exists) continue;
			e.animation.update(dt);
			e.blink(dt);
			if (e.walk(dt))
			{
				FlxG.sound.play(Paths.sound('danmaku/mandragora'), 0.6);
				var ring:DmRing = rings.recycle(DmRing, function() return new DmRing());
				ring.start(e.cx, e.cy);
			}
			if (e.gone(FIELD_W, FIELD_H))
			{
				e.kill();
				continue;
			}
			e.open = e.cy > -6 && e.cy < FIELD_H + 6 && e.cx > -6 && e.cx < FIELD_W + 6;
			if (phase == 'waves' && e.cy > 4 && e.cy < FIELD_H * 0.8 && e.cx > -8 && e.cx < FIELD_W + 8)
				for (i in 0...steps) runEngines(e.engines, e.cx, e.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
			if (vulnerable() && dist2(e.cx, e.cy, player.x, player.y) < 64) hitPlayer();
		}
	}

	function damageEnemy(e:DmEnemy, amount:Float)
	{
		e.damage(amount);
		if (e.hp > 0)
		{
			hitSound('danmaku/damage');
			return;
		}
		killEnemy(e, true);
	}

	function killEnemy(e:DmEnemy, drop:Bool)
	{
		e.kill();
		boom(e.cx, e.cy);
		if (!drop) return;
		score += Math.round(e.maxHp * 100);
		FlxG.sound.play(Paths.sound('danmaku/kill'), 0.45);
		var names:Array<String> = DmEnemy.DROPS.get(e.kind);
		if (names != null) for (name in names) dropItem(e.cx, e.cy, ITEM_NAMES.indexOf(name), 10);
	}

	// ------------------------------------------------------------------------------------------- balas
	/** Un paso de 1/60 de los patrones de (x, y). `late`: lo que hace que toco ese paso, para que las balas salgan ya en su sitio. */
	function runEngines(list:Array<DmEngine>, x:Float, y:Float, late:Float)
	{
		var aim:Float = Math.atan2(player.y - y, player.x - x);
		var fired:Bool = false;
		for (e in list)
			if (e.step(aim, function(p:DmPattern, angle:Float, speed:Float) spawnBullet(p, x, y, angle, speed, late))) fired = true;
		if (!fired || bulletSoundTimer > 0) return;
		bulletSoundTimer = 0.09;
		FlxG.sound.play(Paths.sound('danmaku/bullet'), 0.22);
	}

	function spawnBullet(p:DmPattern, x:Float, y:Float, angle:Float, speed:Float, late:Float = 0):DmBullet
	{
		if (bulletCount >= MAX_BULLETS) return null;
		bulletCount++;
		var b:DmBullet = bullets.recycle(DmBullet, function() return new DmBullet(atlas));
		b.start(p, x, y, angle, speed);
		if (b.bubble > 0) bubbleCount++;
		if (late > 0) b.fly(late, FIELD_W);
		return b;
	}

	/** Las burbujas se parten a disparos: de la grande salen dos medianas y de cada una, dos pequenas (BubbleBullet.ts). */
	function hitBubble(b:DmBullet, amount:Float)
	{
		if (!b.exists) return;
		b.hp -= amount;
		if (b.hp > 0) return;
		b.kill();
		spark(b.cx, b.cy, 0xFFA0E0FF);
		if (b.bubble < 2) return;
		for (side in [-0.3, 0.3])
		{
			var child:DmBullet = spawnBullet(b.pattern, b.cx, b.cy, b.dir + side, b.speed);
			if (child != null) child.setBubble(b.bubble - 1);
		}
	}

	function vulnerable():Bool
		return invuln <= 0 && dying <= 0 && phase != 'talk' && phase != 'clear' && phase != 'over' && phase != 'dying';

	function updateBullets(dt:Float)
	{
		bulletCount = bubbleCount = 0;
		var turned:Array<DmBullet> = null;
		for (b in bullets.members)
		{
			if (b == null || !b.exists) continue;
			bulletCount++;
			if (b.bubble > 0) bubbleCount++;
			b.fly(dt, FIELD_W);
			if (b.pattern.morph != null && b.age >= b.pattern.morphDelay)
			{
				if (turned == null) turned = [];
				turned.push(b);
				continue;
			}
			if (b.cx < -40 || b.cx > FIELD_W + 40 || b.cy < -50 || b.cy > FIELD_H + 40)
			{
				b.kill();
				continue;
			}

			if (!vulnerable()) continue;
			var d2:Float = dist2(b.cx, b.cy, player.hitX, player.hitY);
			// como en ToD: el punto de impacto (radio 1) contra el circulo de choque de la bala
			var hitR:Float = HITBOX_RADIUS + b.radius;
			if (d2 <= hitR * hitR)
			{
				b.kill();
				hitPlayer();
				continue;
			}
			var grazeR:Float = b.radius + GRAZE_RADIUS;
			if (!b.grazed && d2 < grazeR * grazeR)
			{
				b.grazed = true;
				graze++;
				score += 500;
				if (grazeSoundTimer <= 0)
				{
					grazeSoundTimer = 0.05;
					FlxG.sound.play(Paths.sound('danmaku/graze'), 0.35);
					var sp:FlxSprite = spark(player.x + FlxG.random.float(-4, 4), player.y + FlxG.random.float(-4, 4), FlxColor.WHITE);
					sp.velocity.set(FlxG.random.float(-60, 60), FlxG.random.float(-60, 60));
				}
			}
		}
		// las que se convierten en otra, ya apuntada (fuera del bucle: reaprovecha los sprites)
		if (turned == null) return;
		for (b in turned)
		{
			var next:DmPattern = b.pattern.morph;
			b.kill();
			spawnBullet(next, b.cx, b.cy, Math.atan2(player.y - b.cy, player.x - b.cx), next.speed);
		}
	}

	/** El grito de las mandragoras: la onda crece hasta RING_RADIUS y golpea al pasar (ShockwaveBullet.ts). */
	function updateRings(dt:Float)
	{
		for (r in rings.members)
		{
			if (r == null || !r.exists) continue;
			r.time += dt;
			if (r.time >= RING_TIME)
			{
				r.kill();
				continue;
			}
			var grown:Float = Math.min(1, r.time / RING_GROW);
			var radius:Float = (1 - (1 - grown) * (1 - grown)) * RING_RADIUS;
			r.grow(radius / RING_RADIUS, 1 - r.time / RING_TIME * 0.7);
			var d:Float = Math.sqrt(dist2(r.cx, r.cy, player.hitX, player.hitY));
			if (vulnerable() && d + HITBOX_RADIUS >= radius - 6 && d - HITBOX_RADIUS <= radius) hitPlayer();
		}
	}

	/** Borra las balas (con una chispita); `toItems` las convierte en puntos que van solos hacia ella. */
	function clearBullets(toItems:Bool)
	{
		var n:Int = 0;
		for (b in bullets.members)
		{
			if (b == null || !b.exists) continue;
			if (toItems && n++ % 4 == 0)
			{
				var it:DmItem = spawnItem(b.cx, b.cy, ITEM_POINT, 0);
				if (it != null) it.attract = true;
			}
			else if (FlxG.random.bool(20)) spark(b.cx, b.cy, FlxColor.WHITE);
			b.kill();
		}
		for (r in rings.members) if (r != null && r.exists) r.kill();
		bubbleCount = 0;
	}

	// ------------------------------------------------------------------------------------------- objetos
	/** Suelta un objeto que salta un poco hacia arriba. Con el poder al maximo, los de poder salen de puntos. */
	function dropItem(x:Float, y:Float, kind:Int, spread:Float)
	{
		if (player.power >= MAX_POWER && kind == ITEM_POWER) kind = ITEM_POINT;
		else if (player.power >= MAX_POWER && kind == ITEM_BIG_POWER) kind = ITEM_BIG_POINT;
		spawnItem(x + FlxG.random.float(-spread, spread), y + FlxG.random.float(-spread, spread) * 0.5, kind, -(70 + FlxG.random.float(0, 50)),
			FlxG.random.float(-25, 25));
	}

	/**
	 * Un objeto. Con `vy` negativa sale lanzado hacia arriba girando (Item.ts de ToD) hasta que empieza a caer; luego cae
	 * despacio y recto, o va hacia ella si esta atraido.
	 */
	function spawnItem(x:Float, y:Float, kind:Int, vy:Float, vx:Float = 0):DmItem
	{
		if (items.countLiving() > 300) return null;
		var it:DmItem = items.recycle(DmItem, function() return new DmItem(atlas));
		it.kind = kind;
		it.frameTo('item_' + ITEM_NAMES[kind]);
		it.cx = Math.max(6, Math.min(FIELD_W - 6, x));
		it.cy = y;
		it.vx = vx;
		it.vy = vy;
		it.launching = vy < 0;
		it.spin = it.launching ? FlxG.random.sign() * FlxG.random.float(690, 1150) : 0;
		it.angle = 0;
		it.attract = false;
		it.place();
		return it;
	}

	function updateItems(dt:Float)
	{
		var autoCollect:Bool = player.y < COLLECT_LINE && phase != 'over';
		for (it in items.members)
		{
			if (it == null || !it.exists) continue;
			if (autoCollect) it.attract = true;
			if (it.launching)
			{
				it.vy += ITEM_GRAVITY * dt;
				it.cx = Math.max(6, Math.min(FIELD_W - 6, it.cx + it.vx * dt));
				it.cy += it.vy * dt;
				it.angle += it.spin * dt;
				if (it.vy >= 0)
				{
					it.launching = false;
					it.angle = 0;
				}
			}
			else if (it.attract && phase != 'over')
			{
				var a:Float = Math.atan2(player.y - it.cy, player.x - it.cx);
				it.cx += Math.cos(a) * 320 * dt;
				it.cy += Math.sin(a) * 320 * dt;
			}
			else it.cy += ITEM_FALL * dt;
			it.place();
			if (it.cy > FIELD_H + 12)
			{
				it.kill();
				continue;
			}
			var d2:Float = dist2(it.cx, it.cy, player.x, player.y);
			// de cerca ya van solos hacia ella
			if (!it.launching && d2 < 40 * 40) it.attract = true;
			if (phase != 'over' && d2 < 15 * 15)
			{
				it.kill();
				collect(it);
			}
		}
	}

	/** Poder: +0,05 o +0,25 (con el maximo, puntos fijos). Puntos: mas cuanto mas arriba (los grandes, 5 veces mas). */
	function collect(it:DmItem)
	{
		switch (it.kind)
		{
			case ITEM_LIFE:
				lives = Std.int(Math.min(MAX_LIVES, lives + 1));
				FlxG.sound.play(Paths.sound('danmaku/bomblife'), 0.6);
			case ITEM_BOMB:
				bombs = Std.int(Math.min(MAX_LIVES, bombs + 1));
				FlxG.sound.play(Paths.sound('danmaku/bomblife'), 0.6);
			case ITEM_POWER, ITEM_BIG_POWER:
				var big:Bool = it.kind == ITEM_BIG_POWER;
				var before:Int = Std.int(player.power);
				score += player.power < MAX_POWER ? (big ? 1000 : 100) : (big ? 5000 : 1000);
				// en centesimas: sumando 0,05 se quedaria en 3,9999
				player.power = Math.min(MAX_POWER, Math.round((player.power + (big ? POWER_BIG : POWER_SMALL)) * 100) / 100);
				if (Std.int(player.power) > before) FlxG.sound.play(Paths.sound('danmaku/power'), 0.5);
				else FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
			default:
				points++;
				var value:Float = it.attract || player.y < COLLECT_LINE ? 10000 : Math.round(3000 + 7000 * (1 - player.y / FIELD_H));
				score += Std.int(value * (it.kind == ITEM_BIG_POINT ? 5 : 1));
				FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
		}
	}

	// ------------------------------------------------------------------------------------------- efectos
	/** La explosion de ToD (80x80), en enemigos, sellos y el jefe. */
	function boom(x:Float, y:Float)
	{
		var fx:FlxSprite = booms.recycle(FlxSprite, function()
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/effects/destruction'), true, 80, 80);
			spr.animation.add('play', [for (i in 0...8) i], 20, false);
			spr.animation.finishCallback = function(_) spr.kill();
			spr.antialiasing = false;
			return spr;
		});
		fx.animation.play('play', true);
		fx.setPosition(Math.round(x - 40), Math.round(y - 40));
	}

	function spark(x:Float, y:Float, color:FlxColor):FlxSprite
	{
		var s:FlxSprite = effects.recycle(FlxSprite, function()
		{
			var sp:FlxSprite = new FlxSprite();
			sp.frames = atlas;
			sp.animation.frameName = 'spark';
			sp.updateHitbox();
			sp.antialiasing = false;
			return sp;
		});
		s.animation.frameName = 'spark';
		s.scale.set(1, 1);
		s.updateHitbox();
		s.setPosition(x - 2, y - 2);
		s.color = color;
		s.alpha = 1;
		s.velocity.set(0, 0);
		FlxTween.cancelTweensOf(s);
		FlxTween.tween(s, {alpha: 0}, 0.35, {onComplete: function(_) s.kill()});
		return s;
	}

	function burst(x:Float, y:Float, color:FlxColor, count:Int)
	{
		for (i in 0...count)
		{
			var s:FlxSprite = spark(x, y, color);
			var a:Float = FlxG.random.float(0, Math.PI * 2);
			var sp:Float = FlxG.random.float(40, 140);
			s.velocity.set(Math.cos(a) * sp, Math.sin(a) * sp);
			s.scale.set(1.5, 1.5);
		}
	}

	/** El rotulo del centro: `label` (pequeno, dorado) y la raya solo si hay etiqueta; `sub` debajo del nombre. */
	function showCenter(title:String, sub:String, time:Float, label:String = '', titleColor:FlxColor = FlxColor.WHITE)
	{
		centerLabel.text = label;
		centerText.text = title;
		centerText.color = titleColor;
		subText.text = sub;

		// todo apilado y centrado en el campo, con la franja detras
		var parts:Array<FlxSprite> = [];
		var gaps:Array<Float> = [];
		if (label.length > 0)
		{
			parts.push(centerLabel);
			gaps.push(10);
			parts.push(centerLine);
			gaps.push(8);
		}
		parts.push(centerText);
		gaps.push(4);
		if (sub.length > 0)
		{
			parts.push(subText);
			gaps.push(0);
		}
		var total:Float = 0;
		for (i in 0...parts.length) total += parts[i].height + (i < parts.length - 1 ? gaps[i] : 0);
		var y:Float = FIELD_Y * 2 + FIELD_H - total / 2;
		centerBand.setGraphicSize(FIELD_W * 2, Std.int(total + 48));
		centerBand.updateHitbox();
		centerBand.y = y - 24;
		for (i in 0...parts.length)
		{
			parts[i].y = y;
			y += parts[i].height + gaps[i];
		}

		for (i in 0...centerParts.length)
		{
			var o:FlxSprite = centerParts[i];
			FlxTween.cancelTweensOf(o);
			o.visible = o == centerBand || parts.contains(o);
			o.alpha = 0;
			FlxTween.tween(o, {alpha: centerAlphas[i]}, 0.25);
			FlxTween.tween(o, {alpha: 0}, 0.5, {startDelay: time});
		}
	}

	/**
	 * Declarar una carta como en ToD: su nombre aparece grande en el centro, se queda 1,5 s y sube a la esquina de
	 * arriba, donde se queda en pequeno; el fondo de la carta aparece con un destello blanco.
	 */
	function declareSpell(name:String)
	{
		for (o in centerParts)
		{
			FlxTween.cancelTweensOf(o);
			o.alpha = 0;
		}
		spellText.text = name;
		spellText.visible = true;
		spellText.alpha = 0;
		spellBig.text = name;
		spellBig.visible = true;
		spellBig.alpha = 0;
		spellBig.y = FIELD_Y * 2 + FIELD_H - spellBig.height / 2;
		FlxTween.tween(spellBig, {alpha: 1}, 0.5);
		FlxTween.tween(spellBig, {y: FIELD_Y * 2 + 8, alpha: 0}, 0.8, {startDelay: 2, ease: FlxEase.quadIn});
		FlxTween.tween(spellText, {alpha: 1}, 0.4, {startDelay: 2.5});
		bonusText.visible = true;
		bonusText.alpha = 0;
		FlxTween.tween(bonusText, {alpha: 1}, 0.4, {startDelay: 2.5});

		spellBgFade = 1;
		spellFlashAlpha = 0.7;
	}

	function updateSpellBg(dt:Float)
	{
		if (spellFlashAlpha > 0) spellFlashAlpha = Math.max(0, spellFlashAlpha - SPELL_FLASH_DECAY * dt);
		spellFlash.visible = spellFlashAlpha > 0;
		spellFlash.alpha = spellFlashAlpha;
		if (spellBgFade != 0)
		{
			spellBgAlpha = FlxMath.bound(spellBgAlpha + spellBgFade * SPELL_FADE * dt, 0, 1);
			if (spellBgAlpha <= 0 || spellBgAlpha >= 1) spellBgFade = 0;
		}
		var on:Bool = spellBgAlpha > 0;
		spellBg1.visible = spellBg2.visible = spellVignette.visible = on;
		if (!on) return;
		spellBg1.angle += SPELL_ROT_1 * dt * 180 / Math.PI;
		spellBg2.angle += SPELL_ROT_2 * dt * 180 / Math.PI;
		spellBg1.alpha = spellBgAlpha;
		spellBg2.alpha = spellBgAlpha * 0.55;
		spellVignette.alpha = spellBgAlpha;
	}

	// ------------------------------------------------------------------------------------------- HUD
	static function formatScore(v:Float, pad:Bool = true):String
	{
		var s:String = Std.string(Std.int(Math.min(v, 999999999)));
		if (pad) while (s.length < 9) s = '0' + s;
		var out:String = '';
		var n:Int = 0;
		var i:Int = s.length - 1;
		while (i >= 0)
		{
			out = s.charAt(i) + out;
			if (++n % 3 == 0 && i > 0) out = ',' + out;
			i--;
		}
		return out;
	}

	function updateHUD()
	{
		scoreText.text = formatScore(score);
		hiText.text = formatScore(Math.max(hiScore, score));
		var cents:Int = Math.round(player.power * 100);
		powerText.text = Std.int(cents / 100) + '.' + StringTools.lpad(Std.string(cents % 100), '0', 2) + ' / 4.00';
		grazeText.text = formatScore(graze, false);
		pointText.text = formatScore(points, false);
		for (i in 0...MAX_LIVES)
		{
			lifeGems[i].visible = i < lives;
			bombGems[i].visible = i < bombs;
		}
		if (phase == 'attack')
		{
			hpBar.setGraphicSize(Std.int(Math.max(1, FIELD_W * boss.hp / boss.maxHp)), 4);
			hpBar.updateHitbox();
			hpBar.setPosition(0, 3);
			var remain:Float = Math.max(0, attackLimit - attackTime);
			timerText.text = StringTools.lpad(Std.string(Math.ceil(remain)), '0', 2);
			timerText.color = remain <= 5 ? 0xFFFF4444 : GOLD;
			if (isSpell)
			{
				bonusText.text = captured ? 'Bonus ' + formatScore(spellBonus, false) : 'Bonus Failed';
				bonusText.color = captured ? 0xFFFFE066 : 0xFF888888;
			}
		}
	}

	inline function dist2(ax:Float, ay:Float, bx:Float, by:Float):Float
	{
		return (ax - bx) * (ax - bx) + (ay - by) * (ay - by);
	}

	// ------------------------------------------------------------------------------------------- menus
	/*
	 * Pausa, game over y STAGE CLEAR como los de Touhou Tales of Danmaku (PauseMenu.ts, GameOverMenu.ts,
	 * StageClearMenu.ts y su game.css), pedido del 06/12/2026. Van dentro del campo; 1 px de ToD = 2 px de la ventana,
	 * como el resto del HUD. Las animaciones van a mano (en pausa los tweens estan parados).
	 */
	static inline final TOD_GOLD:FlxColor = 0xFFC8A060; // titulos (#c8a060)
	static inline final TOD_SELECTED:FlxColor = 0xFFFFD700; // opcion elegida, con borde #7a3e00
	static inline final TOD_SELECTED_EDGE:FlxColor = 0xFF7A3E00;
	static inline final TOD_LABEL:FlxColor = 0xFFC8C8C8; // rotulos de los resultados, al 65 %
	static inline final TOD_CLEAR:FlxColor = 0xFF60C880; // STAGE CLEAR
	static inline final TOD_CLEAR_VALUE:FlxColor = 0xFFA0F0B8;

	function openMenu(mode:String)
	{
		closeMenuNow();
		menuMode = mode;
		menuSel = 0;
		menuTime = 0;
		menuClosing = -1;
		paused = true;
		pauseTweens(true);
		switch (mode)
		{
			case 'pause':
				menuOptions = ['RESUME', backLabel(), 'RESTART'];
				if (FlxG.sound.music != null) FlxG.sound.music.pause();
				FlxG.sound.play(Paths.sound('danmaku/menu_pause'), 0.6);
				buildPause();
			case 'over':
				// no se puede saltar: hay que ganarlo (decision del usuario, 19/12/2026)
				menuOptions = ['RESTART', 'CHANGE CHARACTER', backLabel()];
				if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(1, 0.2);
				FlxG.sound.play(Paths.sound('danmaku/gameover'), 0.7);
				buildGameOver();
		}
		refreshMenu();
		animateMenu(0);
	}

	inline function backLabel():String
		return fromMap ? 'BACK TO MAP' : 'BACK TO EXTRAS';

	/** Un texto del menu en Sburbits (la fuente de los botones de ToD); `spacing` = letter-spacing en px de la ventana. */
	function menuText(text:String, size:Int, color:FlxColor, alpha:Float = 1, spacing:Float = 0, outline:Bool = false):FlxText
	{
		var t:FlxText = new FlxText(0, 0, 0, '', size);
		t.setFormat(Paths.font(FONT_LABEL), size, color, LEFT, outline ? FlxTextBorderStyle.OUTLINE : FlxTextBorderStyle.NONE, FlxColor.BLACK);
		t.borderSize = 2;
		if (spacing > 0)
			@:privateAccess {
				t._defaultFormat.letterSpacing = spacing;
				t.updateDefaultFormat();
			}
		t.text = text;
		t.antialiasing = false;
		t.cameras = [camHUD];
		add(t);
		menuParts.push(t);
		menuBase.push([0, 0, alpha]);
		return t;
	}

	/** Un recuadro: relleno y, si se da, un borde de 2 px (colores ya mezclados como los pinta el navegador). */
	function menuBox(x:Float, y:Float, w:Float, h:Float, fill:FlxColor, ?edge:FlxColor, ?parts:Array<FlxSprite>,
			?base:Array<Array<Float>>):FlxSprite
	{
		if (parts == null) parts = menuParts;
		if (base == null) base = menuBase;
		var iw:Int = Std.int(w);
		var ih:Int = Std.int(h);
		var box:FlxSprite = new FlxSprite(Std.int(x), Std.int(y)).makeGraphic(iw, ih, edge != null ? edge : fill, true);
		if (edge != null) box.graphic.bitmap.fillRect(new openfl.geom.Rectangle(2, 2, iw - 4, ih - 4), fill);
		box.cameras = [camHUD];
		// debajo de los textos que ya existan
		var at:Int = parts.length > 0 ? members.indexOf(parts[0]) : -1;
		if (at >= 0) insert(at, box) else add(box);
		parts.unshift(box);
		base.unshift([box.x, box.y, 1]);
		return box;
	}

	/** Guarda donde ha quedado cada pieza (las cajas ya lo guardaron al crearse). */
	function settleParts(parts:Array<FlxSprite>, base:Array<Array<Float>>)
	{
		for (i in 0...parts.length)
		{
			base[i][0] = parts[i].x;
			base[i][1] = parts[i].y;
		}
	}

	/** PauseMenu de ToD: recuadro abajo a la izquierda del campo, PAUSED y las opciones a la izquierda. */
	function buildPause()
	{
		var title:FlxText = menuText('PAUSED', 32, TOD_GOLD, 1, 4);
		for (o in menuOptions) menuButtons.push(menuText(o, 24, FlxColor.WHITE));
		// padding 10/14/10/10, gap 9, margen de 2 bajo el titulo, botones con 3 arriba y abajo (x2)
		var w:Float = title.width;
		var h:Float = 20 + title.height + 4 + 20;
		for (b in menuButtons)
		{
			w = Math.max(w, b.width);
			h += 18 + 6 + b.height + 6;
		}
		w += 20 + 28;
		var x:Float = FIELD_X * 2 + 20;
		var y:Float = FIELD_Y * 2 + FIELD_H * 2 - 20 - h;
		title.setPosition(x + 20, y + 20);
		var cy:Float = title.y + title.height + 4;
		for (b in menuButtons)
		{
			b.setPosition(x + 20, cy + 18 + 6);
			cy = b.y + b.height + 6;
		}
		settleParts(menuParts, menuBase);
		menuBox(x, y, w, h, 0xC7000000, 0xD8473922); // rgba(0,0,0,.78) con borde rgba(200,160,96,.3)
	}

	/** GameOverMenu de ToD: el campo oscurecido, GAME OVER, los resultados, una raya y las opciones centradas. */
	function buildGameOver()
	{
		var fx:Float = FIELD_X * 2;
		var fw:Float = FIELD_W * 2;
		var cw:Float = fw - 56; // padding 16/14
		var title:FlxText = menuText('GAME OVER', 32, TOD_GOLD, 1, 6);
		var rows:Array<Array<FlxText>> = [];
		for (r in resultRows()) rows.push([menuText(r[0], 16, TOD_LABEL, 0.65), menuText(r[1], 16, FlxColor.WHITE)]);
		var line:FlxSprite = new FlxSprite().makeGraphic(Std.int(cw * 0.8), 2, TOD_GOLD);
		line.cameras = [camHUD];
		add(line);
		menuParts.push(line);
		menuBase.push([0, 0, 0.3]);
		for (o in menuOptions) menuButtons.push(menuText(o, 24, FlxColor.WHITE));

		// columna centrada en vertical con gap 10: titulo (+3 de margen), resultados (gap 6), raya (margen 4), botones (gap 8)
		var rowH:Float = rows[0][0].height;
		var buttonsH:Float = 0;
		for (b in menuButtons) buttonsH += b.height + 12;
		buttonsH += (menuButtons.length - 1) * 16;
		var total:Float = title.height + 12 + 20 + rows.length * rowH + (rows.length - 1) * 12 + 20 + 2 + 16 + 20 + buttonsH;
		var y:Float = FIELD_Y * 2 + (FIELD_H * 2 - total) / 2;
		title.setPosition(fx + (fw - title.width) / 2, y);
		y += title.height + 12 + 20;
		for (r in rows)
		{
			r[0].setPosition(fx + 28, y);
			r[1].setPosition(fx + 28 + cw - r[1].width, y);
			y += rowH + 12;
		}
		y += 20 - 12 + 8;
		line.setPosition(fx + (fw - line.width) / 2, y);
		y += 2 + 8 + 20;
		for (b in menuButtons)
		{
			b.setPosition(fx + (fw - b.width) / 2, y + 6);
			y += b.height + 12 + 16;
		}
		settleParts(menuParts, menuBase);
		menuBox(fx, FIELD_Y * 2, fw, FIELD_H * 2, 0xE0000000); // rgba(0,0,0,.88)
	}

	/** Las filas de resultados de ToD (sin DIFFICULTY: aqui solo hay una). */
	function resultRows():Array<Array<String>>
	{
		var secs:Int = Std.int(stageTime);
		var time:String = StringTools.lpad(Std.string(Std.int(secs / 60)), '0', 2) + ':' + StringTools.lpad(Std.string(secs % 60), '0', 2);
		return [
			['OBTAINED SCORE', StringTools.lpad(Std.string(Math.ffloor(score)), '0', 11)],
			['PLAYING TIME', time],
			['NO OF MISSES', Std.string(deaths)],
			['NO OF BOMBS USED', Std.string(bombsUsed)]
		];
	}

	static function stepped(t:Float, steps:Int):Float
		return Math.min(1, Math.floor(Math.min(1, t) * steps) / steps);

	/** Entrada y salida a saltos como en ToD: pausa 0,2 s en 6 pasos desde 10 px a la izquierda (sale en 0,15 s y 4);
	 * game over 0,4 s en 12 (sale en 0,25 s y 8). */
	function animateMenu(elapsed:Float)
	{
		var isPause:Bool = menuMode == 'pause';
		var k:Float;
		if (menuClosing >= 0)
		{
			menuClosing += elapsed;
			k = 1 - (isPause ? stepped(menuClosing / 0.15, 4) : stepped(menuClosing / 0.25, 8));
		}
		else
		{
			menuTime += elapsed;
			k = isPause ? stepped(menuTime / 0.2, 6) : stepped(menuTime / 0.4, 12);
		}
		var dx:Float = isPause ? -20 * (1 - k) : 0;
		for (i in 0...menuParts.length)
		{
			menuParts[i].x = menuBase[i][0] + dx;
			menuParts[i].alpha = menuBase[i][2] * k;
		}
		if (menuClosing >= (isPause ? 0.15 : 0.25))
		{
			var after:Void->Void = menuAfter;
			closeMenuNow();
			if (after != null) after();
		}
	}

	function closeMenu(after:Void->Void)
	{
		menuClosing = 0;
		menuAfter = after;
	}

	function closeMenuNow()
	{
		for (o in menuParts)
		{
			remove(o, true);
			o.destroy();
		}
		menuParts = [];
		menuBase = [];
		menuButtons = [];
		menuMode = null;
		menuClosing = -1;
		menuAfter = null;
	}

	function refreshMenu()
	{
		for (i in 0...menuButtons.length)
		{
			var sel:Bool = i == menuSel;
			menuButtons[i].color = sel ? TOD_SELECTED : FlxColor.WHITE;
			menuButtons[i].setBorderStyle(sel ? FlxTextBorderStyle.OUTLINE : FlxTextBorderStyle.NONE, TOD_SELECTED_EDGE, 2);
		}
	}

	/** En pausa no corre nada: ni los temporizadores ni las animaciones de los textos. */
	function pauseTweens(pause:Bool)
	{
		FlxTimer.globalManager.active = !pause;
		FlxTween.globalManager.active = !pause;
		fieldBg.active = !pause;
		for (c in [boss, player.body, chargeFx, hurtFx]) c.active = !pause;
		effects.active = booms.active = !pause;
		if (sparkSound != null) pause ? sparkSound.pause() : sparkSound.resume();
	}

	function updateMenu(elapsed:Float)
	{
		animateMenu(elapsed);
		if (leaving || menuMode == null || menuClosing >= 0) return;
		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			menuSel = FlxMath.wrap(menuSel + (controls.UI_UP_P ? -1 : 1), 0, menuOptions.length - 1);
			FlxG.sound.play(Paths.sound('danmaku/menu_move'), 0.5);
			refreshMenu();
		}
		if (menuMode == 'pause' && (controls.BACK || controls.justPressed('pause')) && !controls.ACCEPT)
		{
			FlxG.sound.play(Paths.sound('danmaku/menu_select'), 0.6);
			closeMenu(resume);
			return;
		}
		if (!controls.ACCEPT) return;
		FlxG.sound.play(Paths.sound('danmaku/menu_select'), 0.6);
		var choice:String = menuOptions[menuSel];
		closeMenu(function()
		{
			switch (choice)
			{
				case 'RESUME':
					resume();
				case 'RESTART':
					pauseTweens(false);
					leaving = true;
					MusicBeatState.switchState(new DanmakuState(levelId, fromMap, who, outfit));
				case 'CHANGE CHARACTER':
					pauseTweens(false);
					leaving = true;
					if (FlxG.sound.music != null) FlxG.sound.music.stop();
					MusicBeatState.switchState(new DanmakuSelectState(levelId, fromMap));
				default: // BACK TO MAP / BACK TO EXTRAS
					pauseTweens(false);
					finish();
			}
		});
	}

	/** Al cambiar de ventana se pausa (no en las pruebas directas, que corren sin foco). */
	override function onFocusLost()
	{
		super.onFocusLost();
		if (!noSave && data != null && menuMode == null && !leaving && phase != 'clear' && phase != 'over') openMenu('pause');
	}

	function resume()
	{
		closeMenuNow();
		paused = false;
		pauseTweens(false);
		if (FlxG.sound.music != null) FlxG.sound.music.resume();
	}

	/**
	 * Victoria sin menu ni confirmacion (05/12/2026) con el STAGE CLEAR de ToD (06/12/2026): sale el rotulo, a los
	 * 1,4 s la tarjeta de resultados, mientras ella sube hasta salirse por arriba; a los 3,4 s todo se desvanece
	 * y se funde a negro; luego la cancion (desde el mapa) o Extras.
	 */
	function win()
	{
		var best:Bool = score > hiScore;
		#if debug
		if (bot) trace('bot: victoria con $who, golpes $botHits, muertes $deaths, bombas $bombsUsed, poder ${Math.round(player.power * 100) / 100}, segundo ${Math.round(stageTime)}');
		#end
		buildStageClear(best);
		outroTime = 0;
		invuln = dying = 0;
		player.body.color = FlxColor.WHITE;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(CLEAR_SHOW + CLEAR_LEAVE + CLEAR_BLACKOUT, 0);
		if (noSave) return;
		#if ACHIEVEMENTS_ALLOWED
		// el danmaku del castillo de un mundo (castle<N>): sin que te den y sin bombas (20/12/2026)
		if (!bot && !godMode && levelId.startsWith('castle'))
		{
			var world:String = 'world' + levelId.substr('castle'.length);
			if (deaths == 0 && Achievements.exists('${world}_nohit')) Achievements.unlock('${world}_nohit');
			if (bombsUsed == 0 && Achievements.exists('${world}_nobomb')) Achievements.unlock('${world}_nobomb');
		}
		#end
		DanmakuData.markCleared(levelId);
		if (fromMap) DanmakuData.markDone(levelId);
		DanmakuData.setHiScore(levelId, score);
	}

	static inline final OUTRO_WAIT:Float = 0.9; // espera quieta antes de subir
	static inline final CLEAR_SHOW:Float = 3.4; // StageClearMenu de ToD: DISPLAY_DURATION
	static inline final CLEAR_LEAVE:Float = 0.5; // se desvanece (sc-leave)
	static inline final CLEAR_BLACKOUT:Float = 0.5; // y se funde a negro (stage-blackout)
	static inline final CLEAR_CARD_AT:Float = 1.4; // la tarjeta entra con retraso (sc-stats-enter)

	/** STAGE CLEAR de ToD: rotulo verde con borde negro y debajo la tarjeta negra de resultados, centrados en el campo. */
	function buildStageClear(best:Bool)
	{
		var fx:Float = FIELD_X * 2;
		var fw:Float = FIELD_W * 2;
		var cardW:Float = (fw - 56) * 0.9;
		var cardX:Float = fx + (fw - cardW) / 2;
		// se crean con menuText (al menu) y se pasan a clearParts
		clearTitle = menuText('STAGE CLEAR', 32, TOD_CLEAR, 1, 8, true);
		var rows:Array<Array<FlxText>> = [];
		var values:Array<Array<String>> = resultRows();
		for (i in 0...values.length)
			rows.push([
				menuText(values[i][0], 16, TOD_LABEL, 0.65),
				menuText(values[i][1], 16, i == 0 && best ? GOLD : TOD_CLEAR_VALUE)
			]);
		var line:FlxSprite = new FlxSprite().makeGraphic(Std.int(cardW - 48), 2, TOD_CLEAR);
		line.cameras = [camHUD];
		add(line);
		menuParts.push(line);
		menuBase.push([0, 0, 0.3]);
		clearParts = menuParts;
		clearBase = menuBase;
		menuParts = [];
		menuBase = [];

		// tarjeta: padding 10/12, gap 6, raya arriba con 4 de margen; entre rotulo y tarjeta, gap 10
		var rowH:Float = rows[0][0].height;
		var cardH:Float = 20 + 2 + 8 + rows.length * rowH + (rows.length - 1) * 12 + 20;
		var y:Float = FIELD_Y * 2 + (FIELD_H * 2 - (clearTitle.height + 20 + cardH)) / 2;
		clearTitle.setPosition(fx + (fw - clearTitle.width) / 2, y);
		y += clearTitle.height + 20;
		var cardY:Float = y;
		line.setPosition(cardX + 24, y + 20);
		y += 20 + 2 + 8;
		for (r in rows)
		{
			r[0].setPosition(cardX + 24, y);
			r[1].setPosition(cardX + cardW - 24 - r[1].width, y);
			y += rowH + 12;
		}
		settleParts(clearParts, clearBase);
		// rgba(0,0,0,.82) con borde rgba(96,200,128,.25)
		menuBox(cardX, cardY, cardW, cardH, 0xD1000000, 0xDD1C3A25, clearParts, clearBase);
		// el titulo va el primero; todo lo demas es la tarjeta
		var ti:Int = clearParts.indexOf(clearTitle);
		var titleBase:Array<Float> = clearBase[ti];
		clearParts.splice(ti, 1);
		clearBase.splice(ti, 1);
		clearParts.unshift(clearTitle);
		clearBase.unshift(titleBase);
		clearCardFrom = 1;
		clearTitle.centerOrigin();
		clearLeaving = -1;
		animateClear();
	}

	/** El rotulo entra en 0,36 s (sc-title-enter: de 1,3 a 1 de escala); la tarjeta sube 6 px al entrar. */
	function animateClear()
	{
		var leave:Float = clearLeaving >= 0 ? 1 - Math.min(1, clearLeaving / CLEAR_LEAVE) : 1;
		for (i in 0...clearParts.length)
		{
			var k:Float;
			var dy:Float = 0;
			if (i < clearCardFrom)
			{
				k = easeOut(Math.min(1, outroTime / 0.36));
				var s:Float = 1.3 - 0.3 * k;
				clearTitle.scale.set(s, s);
			}
			else
			{
				k = easeOut(Math.max(0, Math.min(1, (outroTime - CLEAR_CARD_AT) / 0.4)));
				dy = 12 * (1 - k);
			}
			clearParts[i].y = clearBase[i][1] + dy;
			clearParts[i].alpha = clearBase[i][2] * k * leave;
		}
	}

	/** Mas o menos el `ease` de CSS. */
	static inline function easeOut(t:Float):Float
		return 1 - (1 - t) * (1 - t) * (1 - t);

	function updateOutro(dt:Float)
	{
		outroTime += dt;
		player.focused = false;
		player.visible = true;
		var t:Float = outroTime - OUTRO_WAIT;
		if (t > 0) player.y -= Math.min(260, 30 + t * 170) * dt; // arranca despacio y acelera
		player.place(dt);
		if (clearLeaving >= 0) clearLeaving += dt;
		else if (outroTime >= CLEAR_SHOW && player.y < -40) clearLeaving = 0;
		animateClear();
		if (!outroFading && clearLeaving >= CLEAR_LEAVE)
		{
			outroFading = true;
			leaving = true;
			camHUD.fade(FlxColor.BLACK, CLEAR_BLACKOUT, false, function() {
				if (fromMap) goToSong(true) else finish();
			}, true);
		}
	}

	/** Del mapa a la cancion del castillo, como si se hubiera entrado al nivel (`faded`: la pantalla ya esta en negro). */
	function goToSong(faded:Bool = false)
	{
		leaving = true;
		var world:OverworldFile = OverworldData.loadCached(OverworldState.curWorld);
		var node:OverworldNodeFile = null;
		if (world != null) for (n in world.nodes) if (n.id == OverworldState.curNodeId) node = n;
		if (node == null || OverworldState.prepareSong(node) != null)
		{
			finish();
			return;
		}
		// prueba directa (Main -danmaku ... -dm-map): la cancion no cuenta para el mapa de la partida
		if (noSave) OverworldState.fromOverworld = false;
		if (faded) OverworldState.goToSong();
		else camHUD.fade(FlxColor.BLACK, 0.5, false, function() OverworldState.goToSong(), true);
	}

	/** Salir: al mapa (sin superar el castillo) o a Extras. */
	function finish()
	{
		leaving = true;
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		if (fromMap) MusicBeatState.switchState(new OverworldState());
		else MusicBeatState.switchState(new ExtrasState(levelId));
	}

	override function destroy()
	{
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		Paths.freeOnNextMenu = true; // el mapa o los extras sueltan lo del danmaku (16/12/2026)
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		super.destroy();
	}
}

// ----------------------------------------------------------------------------------------------- piezas
class DmItem extends DmSprite
{
	public var kind:Int = 0; // DanmakuState.ITEM_NAMES
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var launching:Bool = false; // saliendo disparado hacia arriba (gira)
	public var spin:Float = 0; // grados por segundo mientras sale disparado
	public var attract:Bool = false;
}

/** Un sello de Fantasy Seal. */
class DmSeal extends DmSprite
{
	public var turn:Float = 0;
	public var launchAt:Float = 0;
	public var flying:Bool = false;
}

/** La onda del grito de una mandragora (images/danmaku/wave.png, a su tamano final). */
class DmRing extends FlxSprite
{
	public var cx:Float = 0;
	public var cy:Float = 0;
	public var time:Float = 0;

	public function new()
	{
		super();
		loadGraphic(Paths.image('danmaku/wave'));
		antialiasing = false;
		moves = false;
	}

	public function start(x:Float, y:Float)
	{
		cx = x;
		cy = y;
		time = 0;
		grow(0.01, 1);
		setPosition(x - width / 2, y - height / 2);
	}

	public function grow(size:Float, alpha:Float)
	{
		scale.set(size, size);
		this.alpha = alpha;
	}
}
