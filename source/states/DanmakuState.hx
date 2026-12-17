package states;

import backend.DanmakuData;
import backend.InputFormatter;
import backend.OverworldData;
import backend.OverworldData.OverworldFile;
import backend.OverworldData.OverworldNodeFile;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.transition.FlxTransitionableState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;

/**
 * Minijuego danmaku de los castillos (diseno propio, en el genero de los shoot'em up de balas): BF del mapa contra
 * el jefe de cada castillo. La primera vez que se entra a un castillo con `danmaku` en su nodo hay que pasarlo
 * antes de su cancion; despues se puede jugar siempre desde Extras (ExtrasState).
 *
 * Pantalla interna de 640x360 escalada x2 (pixel art): el marco y el panel en `camBack`, el campo de 320x352 en
 * `camField` (recorta lo que se sale) y los textos a resolucion completa en `camHUD`.
 * Datos de cada jefe: data/danmaku/<id>.json (backend/DanmakuData.hx). Arte: tools/build_danmaku.py.
 */
class DanmakuState extends MusicBeatState
{
	// el campo, lo mas grande que cabe a x2 (pedido el 05/12/2026): toda la altura menos el borde y media pantalla de ancho
	public static inline final FIELD_W:Int = 320;
	public static inline final FIELD_H:Int = 352;
	static inline final FIELD_X:Int = 8; // posicion del campo en la pantalla de 640x360
	static inline final FIELD_Y:Int = 4;
	/** Ancho del campo para el que estan escritas las `x` de las oleadas en data/danmaku/*.json (se escalan al de ahora). */
	static inline final DATA_W:Float = 260;
	static inline final MAX_BULLETS:Int = 1500;

	static inline final PLAYER_SPEED:Float = 150;
	static inline final FOCUS_SPEED:Float = 62;
	static inline final GRAZE_RADIUS:Float = 11;
	static inline final HITBOX_RADIUS:Float = 1; // ToD: PLAYER.HITBOX_RADIUS (choca si la distancia <= 1 + radio de la bala)
	static inline final DEATHBOMB_TIME:Float = 0.15; // margen tras el golpe para salvarse con una bomba (deathbomb)
	static inline final COLLECT_LINE:Float = 90; // por encima de esta altura los objetos van solos hacia BF
	static inline final MAX_POWER:Float = 4;
	// punto de impacto dentro del BF del mapa ('overworld bf climb', 25x30): la esquina de pixel en el eje del cuerpo
	// (gorra y camiseta van de la columna 10-11 a la 16-17 en los dos fotogramas) y a media altura de lo que se ve
	// (filas 11 a 26). Es una esquina, no un pixel, para que el punto quede justo en medio del dibujo (06/12/2026).
	static inline final BF_AXIS_X:Int = 14;
	static inline final BF_AXIS_Y:Int = 19;
	static inline final MAX_LIVES:Int = 5;
	static inline final START_LIVES:Int = 3;
	static inline final START_BOMBS:Int = 3;
	// objetos (06/12/2026, los de ToD): poder y puntos, pequenos y grandes
	static inline final ITEM_POWER:Int = 0;
	static inline final ITEM_POINT:Int = 1;
	static inline final ITEM_BIG_POWER:Int = 2;
	static inline final ITEM_BIG_POINT:Int = 3;
	static final ITEM_FRAMES:Array<String> = ['item_power', 'item_point', 'item_bigpower', 'item_bigpoint'];
	static inline final POWER_SMALL:Float = 0.05; // ToD: 0,02 y 0,2 (aqui hay menos enemigos por nivel)
	static inline final POWER_BIG:Float = 0.25;
	static inline final DEATH_POWER:Float = 0.5; // lo que cuesta morir (se suelta en objetos que se pueden recoger)
	static inline final ITEM_FALL:Float = 48; // caen despacio y a velocidad fija (ToD: 40)
	static inline final ITEM_GRAVITY:Float = 220; // mientras salen lanzados hacia arriba (ToD: LAUNCH_GRAVITY)
	// enemigos con el estilo de ToD: no se tinen y van a 10 fps (los de piezas de ToD y los antiguos redibujados)
	static final TOD_ENEMIES:Array<String> = ['moth', 'frost', 'shade', 'sprout', 'vortex', 'eighth', 'drone', 'bat', 'wisp'];
	static inline final NOTE_FRAMES:Int = 4; // notas musicales de ToD
	static inline final NOTE_FRAME_TIME:Float = 0.22;
	static inline final LASER_LENGTH:Float = 520; // los rayos cruzan todo el campo
	static inline final SKIP_AFTER:Int = 3; // derrotas seguidas que hacen falta para poder saltarlo (desde el mapa)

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

	public static final COLOR_NAMES:Array<String> = ['red', 'pink', 'purple', 'blue', 'cyan', 'green', 'yellow', 'orange', 'white'];
	static final LANE_COLORS:Array<String> = ['purple', 'cyan', 'green', 'red']; // izquierda, abajo, arriba, derecha
	static final LANE_ANGLES:Array<Float> = [180, 90, 270, 0];

	// arranques de depuracion (Main: -danmaku <jefe> [-dm-god] [-dm-bot] [-dm-attack <n>])
	public static var godMode:Bool = false;
	public static var bot:Bool = false;
	public static var startAttackIndex:Int = -1;
	public static var debugMenu:String = null; // Main -dm-menu (solo debug): 'pause', 'over' o 'clear'
	public static var debugMenuAt:Float = 0;
	/** Arranque directo (Main -danmaku): no apunta nada en la partida (ni visto, ni vencido, ni record). */
	public static var noSave:Bool = false;

	static var fails:Map<String, Int> = [];

	var bossId:String;
	var fromMap:Bool;
	var data:Dynamic;

	var camBack:FlxCamera;
	var camField:FlxCamera;
	var camHUD:FlxCamera;
	var atlas:FlxAtlasFrames;

	// campo
	var fieldBg:FlxBackdrop;
	var circle:FlxSprite;
	var boss:FlxSprite;
	var enemies:FlxTypedGroup<DmEnemy>;
	var items:FlxTypedGroup<DmItem>;
	var shots:FlxTypedGroup<DmShot>;
	var bullets:FlxTypedGroup<DmBullet>;
	var lasers:FlxTypedGroup<DmLaser>;
	var splits:Array<Dynamic> = []; // balas que se parten este fotograma: [x, y, emisor hijo]
	var chargeFx:FlxSprite; // efectos del jefe de ToD: carga, golpe y explosion final
	var hurtFx:FlxSprite;
	var boomFx:FlxSprite;
	var bossCharged:Bool = false; // ya hizo la carga de llegada
	var effects:FlxTypedGroup<FlxSprite>;
	var player:FlxSprite;
	var mics:Array<FlxSprite> = [];
	var focusRing:FlxSprite;
	var hitbox:FlxSprite;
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
	var px:Float = FIELD_W / 2;
	var hitX:Int = Std.int(FIELD_W / 2); // punto de impacto: esquina de pixel en el centro de BF (placePlayer)
	var hitY:Int = FIELD_H - 40;
	var py:Float = FIELD_H - 40;
	var lives:Int = START_LIVES;
	var bombs:Int = START_BOMBS;
	var power:Float = 1;
	var score:Float = 0;
	var hiScore:Float = 0;
	var graze:Int = 0;
	var notes:Int = 0;
	var invuln:Float = 0;
	var dying:Float = 0; // > 0: BF ha recibido el golpe y aun puede salvarse con una bomba
	var bombTime:Float = 0;
	var shotTimer:Float = 0;
	var shotSoundToggle:Bool = false;
	var focused:Bool = false;
	var deaths:Int = 0;
	var bombsUsed:Int = 0;
	var bulletSoundTimer:Float = 0;
	var bulletCount:Int = 0;
	var grazeSoundTimer:Float = 0;
	var damageSoundTimer:Float = 0;

	var phase:String = 'waves'; // waves, enter, attack, break, dying, clear, over
	var stageTime:Float = 0;
	var waves:Array<Dynamic> = [];
	var waveIndex:Int = 0;
	var bossAt:Float = 0;

	var bossX:Float = FIELD_W / 2;
	var bossY:Float = -40;
	var bossFromX:Float = 0;
	var bossFromY:Float = 0;
	var bossToX:Float = FIELD_W / 2;
	var bossToY:Float = 80;
	var bossMoveTime:Float = 0;
	var bossMoveLength:Float = 0;
	var bossMoveTimer:Float = 0;
	var phaseTimer:Float = 0;

	var attacks:Array<Dynamic> = [];
	var attackIndex:Int = -1;
	var attack:Dynamic;
	var attackHp:Float = 0;
	var attackMaxHp:Float = 1;
	var attackTime:Float = 0;
	var attackLimit:Float = 30;
	var attackMove:Float = 0;
	var emitters:Array<DmEmitter> = [];
	var isSpell:Bool = false;
	var captured:Bool = true;
	var spellBonus:Float = 0;
	var lastTick:Int = -1;

	// HUD
	var scoreText:FlxText;
	var hiText:FlxText;
	var powerText:FlxText;
	var grazeText:FlxText;
	var notesText:FlxText;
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

	/** Victoria: segundos desde que salen los resultados (BF sube y se va); -1 = no ha empezado. */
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

	public function new(bossId:String, fromMap:Bool = false)
	{
		super();
		this.bossId = bossId;
		this.fromMap = fromMap;
	}

	override function create()
	{
		persistentUpdate = true;
		// el campo llega a la esquina de arriba: el contador de FPS taparia el tiempo (vuelve en destroy)
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		data = DanmakuData.load(bossId);
		if (data != null && !noSave) DanmakuData.markSeen(bossId);
		hiScore = DanmakuData.hiScore(bossId);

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
		var frame:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/frame'));
		frame.antialiasing = false;
		frame.cameras = [camBack];
		add(frame);

		if (data == null)
		{
			// sin datos no hay partida: aviso y salida
			centerText = hudText(0, 330, 1280, 'Danmaku "$bossId" has no data (data/danmaku/$bossId.json)', 24, FlxColor.WHITE, CENTER, 'vcr.ttf', 1);
			super.create();
			new FlxTimer().start(2.5, function(_) finish(false));
			leaving = true;
			return;
		}

		buildField();
		buildHUD();

		waves = DanmakuData.list(data, 'waves').copy();
		waves.sort(function(a, b) return Std.int(DanmakuData.num(a, 'at', 0) * 1000 - DanmakuData.num(b, 'at', 0) * 1000));
		var lastWave:Float = waves.length > 0 ? DanmakuData.num(waves[waves.length - 1], 'at', 0) : 0;
		bossAt = DanmakuData.num(data, 'bossAt', lastWave + 6);
		attacks = DanmakuData.list(data, 'attacks');

		#if debug
		if (startAttackIndex > -1)
		{
			waves = [];
			bossAt = 0.5;
		}
		#end

		super.create();

		FlxG.sound.playMusic(Paths.music(DanmakuData.str(data, 'music', 'freakyMenu')), 0.8);
		showCenter(DanmakuData.str(data, 'place', ''), DanmakuData.str(data, 'musicTitle', ''), 2.6, DanmakuData.str(data, 'castle', '').toUpperCase());

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Castle danmaku', DanmakuData.str(data, 'name', bossId));
		#end
	}

	// ------------------------------------------------------------------------------------------- construccion
	function bossFx(image:String, size:Int, count:Int, fps:Float):FlxSprite
	{
		var fx:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/effects/' + image), true, size, size);
		fx.animation.add('play', [for (i in 0...count) i], Std.int(Math.round(fps)), false);
		fx.animation.finishCallback = function(_) fx.visible = false;
		fx.antialiasing = false;
		fx.cameras = [camField];
		fx.visible = false;
		add(fx);
		return fx;
	}

	function playFx(fx:FlxSprite)
	{
		fx.visible = true;
		fx.animation.play('play', true);
		fx.setPosition(bossX - fx.width / 2, bossY - fx.height / 2);
	}

	function atlasSprite(name:String, cam:FlxCamera):FlxSprite
	{
		var s:FlxSprite = new FlxSprite();
		s.frames = atlas;
		s.animation.frameName = name;
		s.updateHitbox();
		s.antialiasing = false;
		s.cameras = [cam];
		return s;
	}

	function bossColor():FlxColor
	{
		var c:Null<FlxColor> = FlxColor.fromString(DanmakuData.str(data, 'color', '#FF78C8'));
		return c == null ? FlxColor.PINK : c;
	}

	function buildField()
	{
		var field:String = DanmakuData.str(data, 'field', 'bowser');
		fieldBg = new FlxBackdrop(Paths.image('danmaku/fields/' + field), FlxAxes.Y);
		fieldBg.velocity.y = 20;
		fieldBg.antialiasing = false;
		fieldBg.cameras = [camField];
		add(fieldBg);
		var shade:FlxSprite = new FlxSprite().makeGraphic(FIELD_W, FIELD_H, FlxColor.BLACK);
		shade.alpha = DanmakuData.num(data, 'shade', 0.35);
		shade.cameras = [camField];
		add(shade);

		// cartas de hechizo: la imagen gira en dos capas en sentidos contrarios, con vineta y un destello al declararla
		var size:Int = Math.ceil(Math.sqrt(FIELD_W * FIELD_W + FIELD_H * FIELD_H) * 1.15);
		spellBg1 = spellLayer('danmaku/spells/' + field, size);
		spellBg2 = spellLayer('danmaku/spells/' + field, size);
		spellVignette = new FlxSprite().loadGraphic(Paths.image('danmaku/spell_vignette'));
		spellVignette.antialiasing = false;
		spellVignette.cameras = [camField];
		spellVignette.visible = false;
		add(spellVignette);
		spellFlash = new FlxSprite().makeGraphic(FIELD_W, FIELD_H, FlxColor.WHITE);
		spellFlash.cameras = [camField];
		spellFlash.visible = false;
		add(spellFlash);

		circle = atlasSprite('circle', camField);
		circle.color = bossColor();
		circle.alpha = 0;
		circle.angularVelocity = 40;
		add(circle);

		boss = new FlxSprite();
		boss.frames = atlas;
		boss.animation.addByPrefix('idle', 'boss_$bossId', 6, true); // 4 fotogramas (tools/danmaku_pixel.py)
		boss.animation.play('idle');
		boss.updateHitbox();
		boss.antialiasing = false;
		boss.cameras = [camField];
		boss.visible = false;
		add(boss);
		// efectos del jefe de ToD (hojas en fila): carga, golpe al acabar un ataque y explosion al morir
		chargeFx = bossFx('bosscharge', 64, 9, 1 / 0.07);
		hurtFx = bossFx('bosshurt', 48, 7, 1 / 0.08);
		boomFx = bossFx('destruction', 80, 8, 1 / 0.05);

		enemies = new FlxTypedGroup<DmEnemy>();
		enemies.cameras = [camField];
		enemies.active = false;
		add(enemies);
		items = new FlxTypedGroup<DmItem>();
		items.cameras = [camField];
		items.active = false;
		add(items);
		shots = new FlxTypedGroup<DmShot>();
		shots.cameras = [camField];
		shots.active = false;
		add(shots);

		for (i in 0...2)
		{
			var mic:FlxSprite = atlasSprite('mic', camField);
			mics.push(mic);
			add(mic);
		}
		// el BF del mapa trepando (de espaldas): la animacion solo avanza mientras se mueve
		player = new FlxSprite();
		player.frames = Paths.getSparrowAtlas('overworld/overworld_bf');
		player.animation.addByPrefix('climb', 'overworld bf climb', 6, true);
		player.animation.play('climb');
		player.updateHitbox();
		player.antialiasing = false;
		player.cameras = [camField];
		add(player);
		focusRing = atlasSprite('focus_ring', camField); // las 4 aspas cian de ToD (no giran)
		add(focusRing);

		lasers = new FlxTypedGroup<DmLaser>();
		lasers.cameras = [camField];
		lasers.active = false;
		add(lasers);
		bullets = new FlxTypedGroup<DmBullet>();
		bullets.cameras = [camField];
		bullets.active = false;
		add(bullets);
		effects = new FlxTypedGroup<FlxSprite>();
		effects.cameras = [camField];
		add(effects);

		hitbox = atlasSprite('hitbox', camField); // por encima de las balas, como en el genero
		add(hitbox);

		// barra del jefe de ToD: 4 px a lo ancho de todo el campo, roja (morada en las cartas) sobre granate oscuro
		hpBack = new FlxSprite(0, 3).makeGraphic(1, 1, FlxColor.WHITE);
		hpBack.setGraphicSize(FIELD_W, 4);
		hpBack.updateHitbox();
		hpBack.color = 0xFF140000;
		hpBack.alpha = 0.85;
		hpBack.cameras = [camField];
		hpBack.visible = false;
		add(hpBack);
		hpBar = new FlxSprite(0, 3).makeGraphic(1, 1, FlxColor.WHITE);
		hpBar.color = 0xFFFF4444;
		hpBar.cameras = [camField];
		hpBar.visible = false;
		add(hpBar);
	}

	function spellLayer(image:String, size:Int):FlxSprite
	{
		var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		s.antialiasing = false;
		s.setGraphicSize(size, size);
		s.updateHitbox();
		s.setPosition((FIELD_W - s.width) / 2, (FIELD_H - s.height) / 2);
		s.cameras = [camField];
		s.visible = false;
		add(s);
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
			['Power', 0xFFFF3838, 326], ['Notes', 0xFF4854FF, 362], ['Graze', 0xFFB8B8B8, 398]
		];
		for (r in rows) hudText(left, r[2], 200, r[0], 32, r[1]);
		hiText = valueText(right, 146);
		scoreText = valueText(right, 182);
		powerText = valueText(right, 326);
		notesText = valueText(right, 362);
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
		hudText(left, 662, right - left, 'Music:
' + DanmakuData.str(data, 'musicTitle', ''), 16, 0xFF8C8CAA, null, null, 1);

		// dentro del campo (en pixeles de la ventana): tiempo arriba a la izquierda, carta y bonus a la derecha
		var fx:Float = FIELD_X * 2;
		var fy:Float = FIELD_Y * 2;
		var fw:Float = FIELD_W * 2;
		timerText = hudText(fx + 8, fy + 16, 120, '', 16, GOLD, null, FONT_VALUE);
		timerText.visible = false;
		bossName = hudText(fx + 8, fy + 34, 300, DanmakuData.str(data, 'name', bossId), 32, FlxColor.WHITE);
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
		if (controls.justPressed('pause') && phase != 'clear' #if debug && !bot #end)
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
					player.visible = false;
					for (m in mics) m.visible = false;
					phase = 'over';
					openMenu('over');
					return;
				case 'clear': // como si cayera el ultimo ataque (hace falta estar en un ataque: -dm-attack)
					attackIndex = attacks.length - 1;
					endAttack(true);
			}
		}
		#end
		var dt:Float = Math.min(elapsed, 1 / 30); // a tirones no se atraviesan balas
		stageTime += dt;
		bulletSoundTimer -= dt;
		grazeSoundTimer -= dt;
		damageSoundTimer -= dt;

		updatePlayer(dt);
		updateStage(dt);
		updateShots(dt);
		updateEnemies(dt);
		updateBullets(dt);
		runSplits();
		updateLasers(dt);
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
		// game over: BF ya no vuelve a salir (06/12/2026)
		if (phase == 'over')
		{
			player.visible = focusRing.visible = hitbox.visible = false;
			for (m in mics) m.visible = false;
			return;
		}
		// deathbomb: tras el golpe BF se queda quieto DEATHBOMB_TIME; si bombardea en ese margen, no muere
		player.color = dying > 0 ? 0xFFFF8080 : FlxColor.WHITE;
		if (dying > 0)
		{
			dying -= dt;
			if (phase == 'clear') dying = 0; // el jefe ha caido mientras tanto: se salva
			else if ((controls.justPressed('dm_bomb') #if debug && !bot || bot #end) && bombs > 0)
			{
				#if debug
				if (bot) trace('bot: deathbomb, bombas ' + (bombs - 1));
				#end
				dying = 0;
				useBomb();
			}
			else if (dying <= 0) die();
			placePlayer();
			return;
		}
		var dx:Float = 0;
		var dy:Float = 0;
		var shooting:Bool = controls.pressed('dm_shoot');
		focused = controls.pressed('dm_focus');
		if (controls.pressed('dm_left')) dx -= 1;
		if (controls.pressed('dm_right')) dx += 1;
		if (controls.pressed('dm_up')) dy -= 1;
		if (controls.pressed('dm_down')) dy += 1;

		#if debug
		if (bot)
		{
			shooting = true;
			var target:Float = boss.visible ? bossX : nearestEnemyX();
			// va a por los objetos que caen a su alcance (para comprobar que se llega al poder maximo)
			var bestItem:Float = 9999;
			for (it in items.members)
				if (it != null && it.exists && !it.attract && !it.launching && it.cy > FIELD_H * 0.35 && it.cy < py
					&& Math.abs(it.cx - px) < bestItem)
				{
					bestItem = Math.abs(it.cx - px);
					target = it.cx;
				}
			dx = Math.abs(target - px) > 6 ? (target > px ? 1 : -1) : 0;
			dy = py < FIELD_H - 50 ? 1 : (py > FIELD_H - 30 ? -1 : 0);
			var pushX:Float = 0;
			var pushY:Float = 0;
			for (b in bullets.members)
			{
				if (b == null || !b.exists) continue;
				var ox:Float = px - b.cx;
				var oy:Float = py - b.cy;
				var d2:Float = ox * ox + oy * oy;
				if (d2 < 20 * 20 && d2 > 0.01)
				{
					pushX += ox / d2;
					pushY += oy / d2;
				}
			}
			// se concentra solo para esquivar (y asi se ve el punto de impacto en las capturas)
			focused = Math.abs(pushX) + Math.abs(pushY) > 0.02;
			if (focused)
			{
				dx = pushX > 0 ? 1 : -1;
				dy = pushY > 0 ? 1 : -1;
			}
		}
		#end

		if (phase == 'clear' || phase == 'over') shooting = false;
		var speed:Float = focused ? FOCUS_SPEED : PLAYER_SPEED;
		if (dx != 0 && dy != 0) speed *= 0.7071;
		px = Math.max(8, Math.min(FIELD_W - 8, px + dx * speed * dt));
		py = Math.max(16, Math.min(FIELD_H - 12, py + dy * speed * dt));

		if (invuln > 0) invuln -= dt;
		if (bombTime > 0)
		{
			bombTime -= dt;
			clearBullets(false);
			for (e in enemies.members) if (e != null && e.exists) damageEnemy(e, 60 * dt);
			if (phase == 'attack') damageBoss(30 * dt);
		}

		if (controls.justPressed('dm_bomb') #if debug && !bot #end && bombs > 0 && bombTime <= 0 && phase != 'clear') useBomb();

		placePlayer();
		player.visible = invuln <= 0 || Std.int(invuln * 16) % 2 == 0;
		player.animation.curAnim.paused = dx == 0 && dy == 0;
		focusRing.visible = focused;
		hitbox.visible = focused;

		var micOn:Bool = placeMics();

		shotTimer -= dt;
		if (shooting && shotTimer <= 0)
		{
			shotTimer = 1 / 15;
			fireShots(micOn);
		}
	}

	/** Los microfonos (con 2 de poder o mas) a los lados de BF; en modo lento, mas juntos y por encima. */
	function placeMics():Bool
	{
		var micOn:Bool = power >= 2;
		for (i in 0...2)
		{
			var side:Float = i == 0 ? -1 : 1;
			var mic:FlxSprite = mics[i];
			mic.visible = micOn && player.visible;
			mic.setPosition(px + side * (focused ? 9 : 15) - mic.width / 2, py - (focused ? 14 : 6) - mic.height / 2);
		}
		return micOn;
	}

	function nearestEnemyX():Float
	{
		var best:Float = FIELD_W / 2;
		var bestDy:Float = 9999;
		for (e in enemies.members)
		{
			if (e == null || !e.exists || e.cy < 0) continue;
			if (py - e.cy < bestDy)
			{
				bestDy = py - e.cy;
				best = e.cx;
			}
		}
		return best;
	}

	function fireShots(micOn:Bool)
	{
		addShot(px - 4, py - 12, 0, 'shot', 1.2);
		addShot(px + 4, py - 12, 0, 'shot', 1.2);
		if (power >= MAX_POWER) addShot(px, py - 16, 0, 'shot', 1.2);
		if (micOn)
		{
			for (i in 0...2)
			{
				var side:Float = i == 0 ? -1 : 1;
				var mx:Float = mics[i].x + mics[i].width / 2;
				var my:Float = mics[i].y;
				var spread:Float = focused ? 0 : 9;
				addShot(mx, my, side * spread, 'shot_opt', 0.7);
				if (power >= 3) addShot(mx, my, side * (spread + (focused ? 3 : 14)), 'shot_opt', 0.7);
			}
		}
		shotSoundToggle = !shotSoundToggle;
		if (shotSoundToggle) FlxG.sound.play(Paths.sound('danmaku/shot'), 0.25);
	}

	function addShot(x:Float, y:Float, angle:Float, frame:String, damage:Float)
	{
		var s:DmShot = shots.recycle(DmShot, function() return new DmShot(atlas));
		s.animation.frameName = frame;
		s.updateHitbox();
		var rad:Float = (angle - 90) * Math.PI / 180;
		s.vx = Math.cos(rad) * 520;
		s.vy = Math.sin(rad) * 520;
		s.angle = angle;
		s.cx = x;
		s.cy = y;
		s.damage = damage;
		s.place();
	}

	function useBomb()
	{
		bombs--;
		bombsUsed++;
		bombTime = 2.5;
		invuln = Math.max(invuln, 3.2);
		captured = false;
		FlxG.sound.play(Paths.sound('danmaku/bomb'), 0.7);
		if (ClientPrefs.data.flashing) camField.flash(0x80FFFFFF, 0.4);
		camField.shake(0.006, 0.6);
		for (i in 0...3)
		{
			var ring:FlxSprite = atlasSprite('bomb_ring', camField);
			ring.setPosition(px - ring.width / 2, py - ring.height / 2);
			ring.scale.set(0.2, 0.2);
			ring.color = i == 1 ? 0xFF78FFA0 : FlxColor.WHITE;
			add(ring);
			FlxTween.tween(ring.scale, {x: 4.5, y: 4.5}, 1.1, {startDelay: i * 0.25, ease: FlxEase.quadOut});
			FlxTween.tween(ring, {alpha: 0}, 1.1, {startDelay: i * 0.25, onComplete: function(_)
			{
				remove(ring, true);
				ring.destroy();
			}});
		}
	}

	/** Golpe: suena ya (como en el genero) y empieza el margen del deathbomb; si no bombardea, die(). 06/12/2026. */
	function hitPlayer()
	{
		#if debug
		if (godMode) return;
		#end
		if (dying > 0 || phase == 'over') return;
		dying = DEATHBOMB_TIME;
		FlxG.sound.play(Paths.sound('danmaku/death'), 0.8);
	}

	function die()
	{
		#if debug
		if (bot) trace('bot: muerte, vidas ' + lives);
		#end
		deaths++;
		captured = false;
		burst(px, py, 0xFFFF78C8, 14);
		camField.shake(0.01, 0.3);
		// las vidas son las que quedan de reserva: con 0 se sigue jugando y el siguiente golpe es el game over
		if (lives <= 0)
		{
			player.visible = false;
			for (m in mics) m.visible = false;
			phase = 'over';
			new FlxTimer().start(1, function(_) openMenu('over'));
			return;
		}
		lives--;
		bombs = Std.int(Math.max(bombs, START_BOMBS));
		// como en ToD: el poder perdido sale disparado en objetos (grandes y pequenos) que se pueden recuperar
		var lost:Float = Math.min(DEATH_POWER, power - 1);
		power -= lost;
		var bigs:Int = Std.int(lost / POWER_BIG + 0.001);
		var smalls:Int = Math.round((lost - bigs * POWER_BIG) / POWER_SMALL);
		for (i in 0...bigs + smalls)
			spawnItem(px, py, i < bigs ? ITEM_BIG_POWER : ITEM_POWER, -(i < bigs ? 180 + FlxG.random.float(0, 60) : 140 + FlxG.random.float(0, 80)),
				FlxG.random.float(-0.5, 0.5) * (i < bigs ? 60 : 100));
		clearBullets(false);
		invuln = 3;
		px = FIELD_W / 2;
		py = FIELD_H - 30;
	}

	// ------------------------------------------------------------------------------------------- fases
	function updateStage(dt:Float)
	{
		switch (phase)
		{
			case 'waves':
				while (waveIndex < waves.length && DanmakuData.num(waves[waveIndex], 'at', 0) <= stageTime)
				{
					spawnWave(waves[waveIndex]);
					waveIndex++;
				}
				if (stageTime >= bossAt && enemiesLeft() == 0 || stageTime >= bossAt + 8) bossEnter();

			case 'enter':
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0)
				{
					var first:Int = #if debug startAttackIndex > -1 ? Std.int(Math.min(startAttackIndex, attacks.length - 1)) : #end 0;
					startAttack(first);
				}

			case 'attack':
				attackTime += dt;
				moveBoss(dt);
				if (attackMove > 0)
				{
					bossMoveTimer -= dt;
					if (bossMoveTimer <= 0)
					{
						bossMoveTimer = attackMove;
						moveBossTo(FlxG.random.float(60, FIELD_W - 60), FlxG.random.float(55, 105), 1.1);
					}
				}
				for (e in emitters) runEmitter(e, dt, bossX + e.ox, bossY + e.oy, attackTime);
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
				if (FlxG.random.bool(40)) burst(bossX + FlxG.random.float(-20, 20), bossY + FlxG.random.float(-20, 20), bossColor(), 2);
				if (phaseTimer <= 0)
				{
					boss.visible = false;
					circle.visible = false;
					burst(bossX, bossY, FlxColor.WHITE, 30);
					playFx(boomFx);
					phase = 'clear';
					new FlxTimer().start(1.6, function(_) win());
				}
		}

		for (fx in [chargeFx, hurtFx, boomFx])
			if (fx.visible) fx.setPosition(bossX - fx.width / 2, bossY - fx.height / 2);
		if (boss.visible || phase == 'dying')
		{
			boss.setPosition(bossX - boss.width / 2, bossY - boss.height / 2);
			circle.setPosition(bossX - circle.width / 2, bossY - circle.height / 2);
		}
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
		boss.visible = true;
		bossX = FIELD_W / 2;
		bossY = -40;
		moveBossTo(FIELD_W / 2, 80, 1.4);
		phaseTimer = 1.8;
		bossName.visible = true;
		showCenter(DanmakuData.str(data, 'name', bossId), DanmakuData.str(data, 'title', ''), 2.2, 'BOSS');
	}

	function moveBossTo(x:Float, y:Float, time:Float)
	{
		bossFromX = bossX;
		bossFromY = bossY;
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
		bossX = bossFromX + (bossToX - bossFromX) * t;
		bossY = bossFromY + (bossToY - bossFromY) * t;
		if (bossMoveTime >= bossMoveLength) bossMoveLength = 0;
	}

	function baseBonus():Float
	{
		return 1000000 + 500000 * attackIndex;
	}

	function startAttack(index:Int)
	{
		attackIndex = index;
		attack = attacks[index];
		#if debug
		if (bot) trace('bot: ataque $index, poder ' + Math.round(power * 100) / 100 + ', tiempo ' + Math.round(stageTime));
		#end
		phase = 'attack';
		attackTime = 0;
		attackMaxHp = DanmakuData.num(attack, 'hp', 1000);
		attackHp = attackMaxHp;
		attackLimit = DanmakuData.num(attack, 'time', 30);
		attackMove = DanmakuData.num(attack, 'move', 0);
		bossMoveTimer = attackMove;
		lastTick = -1;
		emitters = [for (d in DanmakuData.list(attack, 'emitters')) new DmEmitter(d)];
		var name:String = DanmakuData.str(attack, 'name', '');
		isSpell = name.length > 0;
		// como en ToD: el jefe se carga al llegar y al declarar cada carta
		if (!bossCharged || isSpell)
		{
			bossCharged = true;
			playFx(chargeFx);
			FlxG.sound.play(Paths.sound('danmaku/boss_charge'), 0.6);
		}
		captured = true;
		hpBack.visible = hpBar.visible = true;
		hpBar.color = isSpell ? 0xFF8844FF : 0xFFFF4444;
		timerText.visible = true;
		circle.visible = true;
		FlxTween.cancelTweensOf(circle);
		FlxTween.tween(circle, {alpha: isSpell ? 0.75 : 0.35}, 0.6);
		for (o in [spellText, spellBig, bonusText]) FlxTween.cancelTweensOf(o);
		if (isSpell)
		{
			FlxG.sound.play(Paths.sound('danmaku/spell'), 0.7);
			declareSpell(name);
			spellBonus = baseBonus();
			circle.scale.set(2.5, 2.5);
			FlxTween.tween(circle.scale, {x: 1, y: 1}, 0.7, {ease: FlxEase.quadOut});
		}
		else
		{
			spellText.visible = spellBig.visible = bonusText.visible = false;
		}
	}

	function endAttack(killed:Bool)
	{
		clearBullets(true);
		playFx(hurtFx);
		// cada ataque superado suelta 2 poderes grandes (3 en las cartas) y 3 pequenos, aunque se acabe el tiempo; los
		// puntos, solo si se derriba. Todo va solo hacia BF (asi se puede llegar al poder maximo en cada nivel)
		if (killed) FlxG.sound.play(Paths.sound('danmaku/kill'), 0.7);
		dropItems(bossX, bossY, 3, isSpell ? 3 : 2, killed ? 4 : 0, killed && isSpell && captured ? 1 : 0, 24);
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
		emitters = [];

		if (attackIndex >= attacks.length - 1)
		{
			phase = 'dying';
			phaseTimer = 1.6;
			hpBack.visible = hpBar.visible = timerText.visible = false;
			bossName.visible = false;
			FlxG.sound.play(Paths.sound('danmaku/boss_die'), 0.8);
			camField.shake(0.012, 1.6);
			return;
		}
		phase = 'break';
		phaseTimer = 1.6;
		moveBossTo(FIELD_W / 2, 80, 1.2);
	}

	function damageBoss(amount:Float)
	{
		if (phase != 'attack') return;
		// la barra no baja durante el primer segundo de cada ataque (en el genero el jefe es invulnerable al declarar)
		if (attackTime < 1) return;
		attackHp -= amount;
		if (attackHp <= 0)
		{
			attackHp = 0;
			endAttack(true);
		}
	}

	// ------------------------------------------------------------------------------------------- oleadas y enemigos
	function spawnWave(w:Dynamic)
	{
		var count:Int = Std.int(DanmakuData.num(w, 'count', 1));
		var gap:Float = DanmakuData.num(w, 'gap', 0.3);
		var xs:Array<Dynamic> = DanmakuData.list(w, 'x');
		for (i in 0...count)
		{
			var xPos:Float = FIELD_W / 2;
			if (xs.length >= 2)
			{
				var a:Float = dataX(xs[0]);
				var b:Float = dataX(xs[1]);
				xPos = count > 1 ? a + (b - a) * i / (count - 1) : (a + b) / 2;
			}
			else if (xs.length == 1) xPos = dataX(xs[0]);
			new FlxTimer().start(Math.max(0.001, gap * i), function(_) spawnEnemy(w, xPos, i));
		}
	}

	inline function dataX(v:Dynamic):Float
	{
		return Std.parseFloat(Std.string(v)) * FIELD_W / DATA_W;
	}

	function spawnEnemy(w:Dynamic, xPos:Float, index:Int)
	{
		if (phase != 'waves' && phase != 'enter') return;
		var e:DmEnemy = enemies.recycle(DmEnemy, function() return new DmEnemy(atlas));
		var kind:String = DanmakuData.str(w, 'enemy', 'eighth');
		e.animation.destroyAnimations();
		var todKind:Bool = TOD_ENEMIES.contains(kind);
		e.animation.addByPrefix('fly', 'enemy_$kind', todKind ? 10 : 6, true);
		e.animation.play('fly');
		e.updateHitbox();
		// los de ToD ya traen sus colores: no se tinen
		var tint:String = todKind ? '' : DanmakuData.str(w, 'tint', DanmakuData.str(data, 'enemyTint', ''));
		var c:Null<FlxColor> = tint.length > 0 ? FlxColor.fromString(tint) : null;
		e.color = c == null ? FlxColor.WHITE : c;
		e.hp = DanmakuData.num(w, 'hp', 6);
		e.maxHp = e.hp;
		e.route = DanmakuData.str(w, 'path', 'dive');
		e.t = 0;
		e.targetY = DanmakuData.num(w, 'y', 70);
		e.stay = DanmakuData.num(w, 'stay', 2);
		e.speed = DanmakuData.num(w, 'speed', 60);
		var side:String = DanmakuData.str(w, 'side', index % 2 == 0 ? 'left' : 'right');
		e.dirX = side == 'left' ? 1 : -1;
		var shoot:Dynamic = Reflect.field(w, 'shoot');
		e.emitter = shoot != null ? new DmEmitter(shoot) : null;
		if (e.emitter != null) e.emitter.timer = FlxG.random.float(0.3, 0.9);
		e.drop = Reflect.field(w, 'drop');
		switch (e.route)
		{
			case 'cross':
				e.cx = e.dirX > 0 ? -12 : FIELD_W + 12;
				e.cy = e.targetY;
			default:
				e.cx = xPos;
				e.cy = -12;
		}
		e.x0 = e.cx;
		e.place();
	}

	function updateEnemies(dt:Float)
	{
		for (e in enemies.members)
		{
			if (e == null || !e.exists) continue;
			e.t += dt;
			e.animation.update(dt);
			switch (e.route)
			{
				case 'fall':
					e.cy += e.speed * dt;
				case 'cross':
					e.cx += e.dirX * e.speed * dt;
					e.cy = e.targetY + 10 * Math.sin(e.t * 3);
				case 'sine': // baja despacio haciendo eses
					e.cy += e.speed * dt;
					e.cx = e.x0 + 40 * e.dirX * Math.sin(e.t * 2.2);
				case 'swoop': // entra por arriba, baja hasta `y` y se va en curva hacia el otro lado
					var k:Float = Math.min(1, e.t / 1.2);
					e.cy = -12 + (e.targetY + 12) * Math.sin(k * Math.PI / 2) - Math.max(0, e.t - 1.2) * e.speed * 0.6;
					e.cx = e.x0 + e.dirX * e.speed * e.t * 0.9;
				default: // dive: baja, se queda disparando y se va por arriba
					if (e.t < 1) e.cy = -12 + (e.targetY + 12) * FlxEase.quadOut(e.t);
					else if (e.t > 1 + e.stay)
					{
						var k:Float = e.t - 1 - e.stay;
						e.cy -= 80 * k * dt * 2;
						e.cx += (e.cx < FIELD_W / 2 ? -1 : 1) * 40 * dt;
					}
			}
			e.place();
			if (e.t > 1.5 && (e.cx < -30 || e.cx > FIELD_W + 30 || e.cy < -30 || e.cy > FIELD_H + 30))
			{
				e.kill();
				continue;
			}
			if (e.emitter != null && e.cy > 4 && e.cy < FIELD_H * 0.7) runEmitter(e.emitter, dt, e.cx, e.cy, e.t);
			if (vulnerable() && dist2(e.cx, e.cy, px, py) < 64) hitPlayer();
			if (e.flash > 0)
			{
				e.flash -= dt;
				e.alpha = e.flash > 0 ? 0.6 : 1;
			}
		}
	}

	function damageEnemy(e:DmEnemy, amount:Float)
	{
		e.hp -= amount;
		e.flash = 0.05;
		if (e.hp > 0) return;
		e.kill();
		score += Math.round(e.maxHp * 100);
		FlxG.sound.play(Paths.sound('danmaku/kill'), 0.45);
		burst(e.cx, e.cy, e.color == FlxColor.WHITE ? bossColor() : e.color, 6);
		// lo que suelta: lo que diga la oleada (`drop`) o, si no, segun lo duro que era
		var d:Dynamic = e.drop;
		if (d != null)
			dropItems(e.cx, e.cy, Std.int(DanmakuData.num(d, 'power', 0)), Std.int(DanmakuData.num(d, 'bigpower', 0)),
				Std.int(DanmakuData.num(d, 'point', 0)), Std.int(DanmakuData.num(d, 'bigpoint', 0)), 10);
		else if (e.maxHp >= 20) dropItems(e.cx, e.cy, 0, 1, 3, 1, 12);
		else if (e.maxHp >= 8) dropItems(e.cx, e.cy, 2, 0, 1, 0, 8);
		else dropItems(e.cx, e.cy, 1, 0, FlxG.random.bool(40) ? 1 : 0, 0, 6);
	}

	/** Suelta objetos de golpe, saltando un poco hacia arriba. Con el poder al maximo, los de poder salen de puntos. */
	function dropItems(x:Float, y:Float, smallPower:Int, bigPower:Int, smallPoints:Int, bigPoints:Int, spread:Float)
	{
		var full:Bool = power >= MAX_POWER;
		var kinds:Array<Int> = [];
		for (i in 0...bigPower) kinds.push(full ? ITEM_BIG_POINT : ITEM_BIG_POWER);
		for (i in 0...bigPoints) kinds.push(ITEM_BIG_POINT);
		for (i in 0...smallPower) kinds.push(full ? ITEM_POINT : ITEM_POWER);
		for (i in 0...smallPoints) kinds.push(ITEM_POINT);
		for (k in kinds)
			spawnItem(x + FlxG.random.float(-spread, spread), y + FlxG.random.float(-spread, spread) * 0.5, k,
				-(70 + FlxG.random.float(0, 50)), FlxG.random.float(-25, 25));
	}

	// ------------------------------------------------------------------------------------------- disparos de BF
	function updateShots(dt:Float)
	{
		for (s in shots.members)
		{
			if (s == null || !s.exists) continue;
			s.cx += s.vx * dt;
			s.cy += s.vy * dt;
			s.place();
			if (s.cy < -16 || s.cx < -10 || s.cx > FIELD_W + 10)
			{
				s.kill();
				continue;
			}
			if (boss.visible && phase == 'attack' && Math.abs(s.cx - bossX) < 18 && Math.abs(s.cy - bossY) < 18)
			{
				s.kill();
				score += 10;
				damageBoss(s.damage);
				if (damageSoundTimer <= 0)
				{
					damageSoundTimer = 0.07;
					FlxG.sound.play(Paths.sound(attackHp < attackMaxHp * 0.2 ? 'danmaku/boss_hit_low' : 'danmaku/damage'), 0.3);
				}
				continue;
			}
			for (e in enemies.members)
			{
				if (e == null || !e.exists) continue;
				if (Math.abs(s.cx - e.cx) < Math.max(9, e.frameWidth * 0.32) && Math.abs(s.cy - e.cy) < Math.max(10, e.frameHeight * 0.32))
				{
					s.kill();
					score += 10;
					damageEnemy(e, s.damage);
					break;
				}
			}
		}
	}

	// ------------------------------------------------------------------------------------------- balas
	function runEmitter(e:DmEmitter, dt:Float, sx:Float, sy:Float, t:Float)
	{
		if (t < e.delay || (e.until > 0 && t > e.until)) return;
		e.timer -= dt;
		var guard:Int = 0;
		while (e.timer <= 0 && guard++ < 8)
		{
			e.timer += Math.max(0.02, e.every);
			fire(e, sx, sy, t);
			e.shots++;
		}
	}

	function fire(e:DmEmitter, sx:Float, sy:Float, t:Float)
	{
		var base:Float = e.aim ? Math.atan2(py - sy, px - sx) * 180 / Math.PI : e.angle;
		if (e.sweep != 0) base += e.sweep * Math.sin((t * e.sweepHz + e.sweepPhase) * Math.PI * 2);
		var spin:Float = e.spin;
		if (e.spinFlip > 0 && Std.int(t / e.spinFlip) % 2 == 1) spin = -spin;
		e.rot += spin;
		base += e.rot;

		var layers:Int = Std.int(Math.max(1, e.layers));
		switch (e.type)
		{
			case 'fan':
				for (l in 0...layers)
				{
					var sp:Float = layers > 1 ? e.speed + (e.speed2 - e.speed) * l / (layers - 1) : e.speed;
					for (i in 0...e.count)
					{
						var a:Float = base + (e.count > 1 ? -e.spread / 2 + e.spread * i / (e.count - 1) : 0);
						spawnBullet(e, sx, sy, a + jitter(e), sp, i);
					}
				}

			case 'rain':
				for (i in 0...e.count)
					spawnBullet(e, FlxG.random.float(4, FIELD_W - 4), -6, 90 + FlxG.random.float(-e.spread / 2, e.spread / 2),
						FlxG.random.float(e.speed, Math.max(e.speed, e.speed2)), i);

			case 'rise':
				for (i in 0...e.count)
					spawnBullet(e, FlxG.random.float(4, FIELD_W - 4), FIELD_H + 6, -90 + FlxG.random.float(-e.spread / 2, e.spread / 2),
						FlxG.random.float(e.speed, Math.max(e.speed, e.speed2)), i);

			case 'sides':
				for (i in 0...e.count)
				{
					var left:Bool = (e.shots + i) % 2 == 0;
					var y:Float = FlxG.random.float(10, FIELD_H * 0.6);
					var a:Float = (left ? 0 : 180) + FlxG.random.float(-e.spread / 2, e.spread / 2);
					spawnBullet(e, left ? -6 : FIELD_W + 6, y, a, e.speed, i);
				}

			case 'lanes':
				// flechas de nota que caen por carriles, como en una cancion
				var lanes:Array<Int> = [for (l in 0...8) l];
				FlxG.random.shuffle(lanes);
				for (i in 0...Std.int(Math.min(e.count, 8)))
				{
					var lane:Int = lanes[i];
					var b:DmBullet = spawnBullet(e, (lane + 0.5) * FIELD_W / 8, -8, 90, e.speed, lane % 4);
					if (b != null)
					{
						b.turn = false;
						b.angle = LANE_ANGLES[lane % 4];
					}
				}

			case 'laser':
				// rayos desde el jefe: aviso fino `warn` s, luego `duration` s a `width` px; giran `turn` grados/s
				for (i in 0...e.count)
				{
					// apuntados: en abanico de `spread`; si no, repartidos en circulo
					var a:Float = e.aim ? (e.count > 1 ? base - e.spread / 2 + e.spread * i / (e.count - 1) : base) : base + 360 * i / e.count;
					spawnLaser(e, sx, sy, a, i);
				}

			default: // ring, spiral, stopaim
				for (l in 0...layers)
				{
					var sp:Float = layers > 1 && e.type != 'stopaim' ? e.speed + (e.speed2 - e.speed) * l / (layers - 1) : e.speed;
					for (i in 0...e.count)
						spawnBullet(e, sx, sy, base + 360 * i / Math.max(1, e.count) + jitter(e), sp, i);
				}
		}
		if (e.sound && bulletSoundTimer <= 0)
		{
			bulletSoundTimer = 0.09;
			FlxG.sound.play(Paths.sound('danmaku/bullet'), 0.22);
		}
	}

	inline function jitter(e:DmEmitter):Float
	{
		return e.jitter > 0 ? FlxG.random.float(-e.jitter, e.jitter) : 0;
	}

	function bulletFrame(e:DmEmitter, index:Int):String
	{
		var color:String = e.color;
		if (e.bullet == 'arrow' && e.type == 'lanes') return 'arrow_' + (index % 4);
		if (e.bullet == 'arrow')
		{
			var lane:Int = switch (color)
			{
				case 'lane': index % 4;
				case 'cycle': e.shots % 4;
				case 'cyan', 'blue': 1;
				case 'green': 2;
				case 'red', 'orange': 3;
				default: 0;
			};
			return 'arrow_$lane';
		}
		if (color == 'cycle') color = COLOR_NAMES[e.shots % COLOR_NAMES.length];
		else if (color == 'rainbow') color = COLOR_NAMES[index % COLOR_NAMES.length];
		else if (color == 'lane') color = LANE_COLORS[index % 4];
		else if (!COLOR_NAMES.contains(color)) color = 'white';
		if (e.bullet == 'note') return 'note_' + color + '_' + (index % NOTE_FRAMES);
		return e.bullet + '_' + color;
	}

	function spawnBullet(e:DmEmitter, x:Float, y:Float, angleDeg:Float, speed:Float, index:Int):DmBullet
	{
		if (bulletCount >= MAX_BULLETS) return null;
		bulletCount++;
		var b:DmBullet = bullets.recycle(DmBullet, function() return new DmBullet(atlas));
		var frame:String = bulletFrame(e, index);
		b.animation.frameName = frame;
		b.updateHitbox();
		// las notas de ToD se animan (4 fotogramas); cada una empieza en uno distinto
		b.noteBase = e.bullet == 'note' ? frame.substr(0, frame.length - 1) : null;
		b.noteFrame = index % NOTE_FRAMES;
		b.cx = x;
		b.cy = y;
		b.dir = angleDeg * Math.PI / 180;
		b.speed = speed;
		b.accel = e.accel;
		b.curve = e.curve * Math.PI / 180 * (e.alternate && index % 2 == 1 ? -1 : 1);
		b.minSpeed = e.minSpeed;
		b.maxSpeed = e.maxSpeed;
		// radio de choque de cada bala en ToD (mitad del lado menor - 2, o el suyo propio); sirve tambien para el roce
		b.radius = switch (e.bullet)
		{
			case 'big': 10;
			case 'rice': 2;
			case 'orb': 4;
			case 'note': 9;
			case 'bean': 3;
			case 'dart': 4;
			case 'star': 6;
			default: 3;
		};
		b.turn = e.bullet == 'rice' || e.bullet == 'arrow' || e.bullet == 'bean' || e.bullet == 'dart';
		b.spinRate = e.bullet == 'star' ? 300 : 0; // las estrellas de ToD giran
		b.gravity = e.gravity;
		b.bounces = e.bounce;
		b.child = e.child;
		b.splitAt = e.child != null ? e.splitAt : -1;
		b.angle = b.turn ? angleDeg : 0;
		b.grazed = false;
		b.age = 0;
		b.phase = 0;
		b.stopAt = -1;
		if (e.type == 'stopaim' && e.stop > 0)
		{
			b.accel = -speed / e.stop;
			b.minSpeed = 0;
			b.stopAt = e.stop;
			b.waitFor = e.wait;
			b.resume = e.speed2 > 0 ? e.speed2 : speed;
		}
		b.alpha = 1;
		b.place();
		return b;
	}

	/**
	 * BF, su punto de impacto y las aspas del modo lento, en pixeles enteros y centrados en la misma esquina de pixel
	 * (hitX, hitY), que es tambien el centro del choque: el punto (20x20) y las aspas (32x32) tienen su centro en una
	 * esquina, y BF se coloca con su eje en ella (BF_AXIS_X/Y). 06/12/2026.
	 */
	function placePlayer()
	{
		hitX = Math.round(px);
		hitY = Math.round(py);
		player.setPosition(hitX - BF_AXIS_X, hitY - BF_AXIS_Y);
		hitbox.setPosition(hitX - Std.int(hitbox.frameWidth / 2), hitY - Std.int(hitbox.frameHeight / 2));
		focusRing.setPosition(hitX - Std.int(focusRing.frameWidth / 2), hitY - Std.int(focusRing.frameHeight / 2));
	}

	function vulnerable():Bool
		return invuln <= 0 && dying <= 0;

	function updateBullets(dt:Float)
	{
		var hitR:Float = 0;
		bulletCount = 0;
		for (b in bullets.members)
		{
			if (b == null || !b.exists) continue;
			bulletCount++;
			b.age += dt;
			if (b.phase == 0)
			{
				b.speed = Math.max(b.minSpeed, Math.min(b.maxSpeed, b.speed + b.accel * dt));
				if (b.stopAt >= 0 && b.age >= b.stopAt)
				{
					b.phase = 1;
					b.speed = 0;
				}
			}
			else if (b.phase == 1 && b.age >= b.stopAt + b.waitFor)
			{
				b.phase = 2;
				b.dir = Math.atan2(py - b.cy, px - b.cx);
				b.speed = b.resume;
				b.accel = 0;
			}
			if (b.curve != 0) b.dir += b.curve * dt;
			if (b.gravity != 0)
			{
				var vx:Float = Math.cos(b.dir) * b.speed;
				var vy:Float = Math.sin(b.dir) * b.speed + b.gravity * dt;
				b.speed = Math.sqrt(vx * vx + vy * vy);
				b.dir = Math.atan2(vy, vx);
			}
			b.cx += Math.cos(b.dir) * b.speed * dt;
			b.cy += Math.sin(b.dir) * b.speed * dt;
			// rebote en los lados y arriba (no abajo), las veces que diga el emisor
			if (b.bounces > 0)
			{
				var cos:Float = Math.cos(b.dir);
				if ((b.cx < 0 && cos < 0) || (b.cx > FIELD_W && cos > 0))
				{
					b.dir = Math.PI - b.dir;
					b.cx = b.cx < 0 ? 0 : FIELD_W;
					b.bounces--;
				}
				else if (b.cy < 0 && Math.sin(b.dir) < 0)
				{
					b.dir = -b.dir;
					b.cy = 0;
					b.bounces--;
				}
			}
			if (b.turn) b.angle = b.dir * 180 / Math.PI;
			else if (b.spinRate != 0) b.angle += b.spinRate * dt;
			if (b.splitAt >= 0 && b.age >= b.splitAt)
			{
				splits.push([b.cx, b.cy, b.child]);
				b.kill();
				continue;
			}
			if (b.noteBase != null)
			{
				var f:Int = (b.noteFrame + Std.int(b.age / NOTE_FRAME_TIME)) % NOTE_FRAMES;
				var name:String = b.noteBase + f;
				if (b.animation.frameName != name) b.animation.frameName = name;
			}
			if (b.cx < -40 || b.cx > FIELD_W + 40 || b.cy < -50 || b.cy > FIELD_H + 40)
			{
				b.kill();
				continue;
			}
			b.place();

			if (phase == 'over' || phase == 'clear') continue;
			var d2:Float = dist2(b.cx, b.cy, hitX, hitY);
			// como en ToD: el punto de impacto (radio 1) contra el circulo de choque de la bala (b.radius)
			hitR = HITBOX_RADIUS + b.radius;
			if (d2 <= hitR * hitR)
			{
				if (vulnerable())
				{
					b.kill();
					hitPlayer();
				}
				continue;
			}
			var grazeR:Float = b.radius + GRAZE_RADIUS;
			if (!b.grazed && vulnerable() && d2 < grazeR * grazeR)
			{
				b.grazed = true;
				graze++;
				score += 200;
				if (grazeSoundTimer <= 0)
				{
					grazeSoundTimer = 0.05;
					FlxG.sound.play(Paths.sound('danmaku/graze'), 0.35);
					var sp:FlxSprite = spark(px + FlxG.random.float(-4, 4), py + FlxG.random.float(-4, 4), FlxColor.WHITE);
					sp.velocity.set(FlxG.random.float(-60, 60), FlxG.random.float(-60, 60));
				}
			}
		}
	}

	/** Las balas que se han partido este fotograma sueltan su emisor hijo (despues del bucle de balas). */
	function runSplits()
	{
		var list:Array<Dynamic> = splits;
		splits = [];
		for (sp in list)
		{
			var child:DmEmitter = sp[2];
			fire(child, sp[0], sp[1], stageTime);
			child.shots++;
		}
	}

	// ------------------------------------------------------------------------------------------- lasers
	function spawnLaser(e:DmEmitter, x:Float, y:Float, angleDeg:Float, index:Int)
	{
		var l:DmLaser = lasers.recycle(DmLaser, function() return new DmLaser(atlas));
		l.animation.frameName = bulletFrame(e, index);
		// al reciclarlo trae la escala del rayo anterior: sin esto updateHitbox lo desplaza cientos de px
		l.scale.set(1, 1);
		l.updateHitbox();
		l.offset.set(0, 0);
		l.origin.set(l.frameWidth / 2, 0);
		l.ox = x;
		l.oy = y;
		l.dir = angleDeg * Math.PI / 180;
		l.turn = e.turn * Math.PI / 180 * (e.alternate && index % 2 == 1 ? -1 : 1);
		l.warn = e.warn;
		l.duration = e.duration;
		l.thick = e.width;
		l.age = 0;
		l.grazeTimer = 0;
		l.alpha = 0;
	}

	/** Aviso fino que parpadea, se abre en 0,1 s, dura `duration` y se cierra en 0,15 s. Choque: el punto de impacto a
	 * menos de un tercio del ancho del eje del rayo (el borde naranja no cuenta, como el halo de las balas). */
	function updateLasers(dt:Float)
	{
		for (l in lasers.members)
		{
			if (l == null || !l.exists) continue;
			l.age += dt;
			l.dir += l.turn * dt;
			var on:Float = l.age - l.warn;
			var w:Float;
			if (on < 0)
			{
				w = 2;
				l.alpha = Std.int(l.age * 12) % 2 == 0 ? 0.7 : 0.35;
			}
			else if (on < l.duration)
			{
				w = l.thick * Math.min(1, on / 0.1);
				l.alpha = 1;
			}
			else if (on < l.duration + 0.15)
			{
				w = l.thick * (1 - (on - l.duration) / 0.15);
				l.alpha = 1;
			}
			else
			{
				l.kill();
				continue;
			}
			l.scale.set(w / l.frameWidth, LASER_LENGTH / l.frameHeight);
			l.angle = l.dir * 180 / Math.PI - 90;
			l.setPosition(l.ox - l.frameWidth / 2, l.oy);

			if (on < 0 || on >= l.duration || phase == 'over' || phase == 'clear') continue;
			var rx:Float = hitX - l.ox;
			var ry:Float = hitY - l.oy;
			var along:Float = rx * Math.cos(l.dir) + ry * Math.sin(l.dir);
			if (along < 0) continue;
			var across:Float = Math.abs(-rx * Math.sin(l.dir) + ry * Math.cos(l.dir));
			if (across < w / 3 + HITBOX_RADIUS)
			{
				if (vulnerable()) hitPlayer();
				continue;
			}
			l.grazeTimer -= dt;
			if (vulnerable() && across < w / 2 + GRAZE_RADIUS && l.grazeTimer <= 0)
			{
				l.grazeTimer = 0.15;
				graze++;
				score += 200;
				if (grazeSoundTimer <= 0)
				{
					grazeSoundTimer = 0.05;
					FlxG.sound.play(Paths.sound('danmaku/graze'), 0.35);
				}
			}
		}
	}

	/** Borra las balas (con una chispita); `toItems` las convierte en notas que van solas hacia BF. */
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
		for (l in lasers.members) if (l != null && l.exists) l.kill();
		splits = [];
	}

	// ------------------------------------------------------------------------------------------- objetos
	/**
	 * Un objeto. Con `vy` negativa sale lanzado hacia arriba girando (Item.ts de ToD) hasta que empieza a caer; luego cae
	 * despacio y recto, o va hacia BF si esta atraido.
	 */
	function spawnItem(x:Float, y:Float, kind:Int, vy:Float, vx:Float = 0):DmItem
	{
		if (items.countLiving() > 300) return null;
		var it:DmItem = items.recycle(DmItem, function() return new DmItem(atlas));
		it.kind = kind;
		it.animation.frameName = ITEM_FRAMES[kind];
		it.updateHitbox();
		it.cx = Math.max(6, Math.min(FIELD_W - 6, x));
		it.cy = y;
		it.vx = vx;
		it.vy = vy;
		it.launching = vy < 0;
		it.spin = it.launching ? (FlxG.random.bool() ? 1 : -1) * FlxG.random.float(690, 1150) : 0;
		it.angle = 0;
		it.attract = false;
		it.place();
		return it;
	}

	function updateItems(dt:Float)
	{
		var autoCollect:Bool = py < COLLECT_LINE && phase != 'over';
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
				var a:Float = Math.atan2(py - it.cy, px - it.cx);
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
			if (phase != 'over' && dist2(it.cx, it.cy, px, py) < 15 * 15)
			{
				collect(it);
				it.kill();
			}
		}
	}

	/** Poder: +0,05 o +0,25 (con el maximo, puntos fijos). Puntos: mas cuanto mas arriba (los grandes, 5 veces mas). */
	function collect(it:DmItem)
	{
		var big:Bool = it.kind == ITEM_BIG_POWER || it.kind == ITEM_BIG_POINT;
		if (it.kind == ITEM_POWER || it.kind == ITEM_BIG_POWER)
		{
			if (power < MAX_POWER)
			{
				var before:Int = Std.int(power);
				power = Math.min(MAX_POWER, power + (big ? POWER_BIG : POWER_SMALL));
				score += big ? 1000 : 100;
				if (Std.int(power) > before) FlxG.sound.play(Paths.sound('danmaku/power'), 0.5);
				else FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
			}
			else
			{
				score += big ? 5000 : 1000;
				FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
			}
			return;
		}
		notes++;
		var value:Float = it.attract || py < COLLECT_LINE ? 10000 : Math.round(3000 + 7000 * (1 - py / FIELD_H));
		score += Std.int(value * (big ? 5 : 1));
		FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
	}

	// ------------------------------------------------------------------------------------------- efectos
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
		var cents:Int = Math.round(power * 100);
		powerText.text = Std.int(cents / 100) + '.' + StringTools.lpad(Std.string(cents % 100), '0', 2) + ' / 4.00';
		grazeText.text = formatScore(graze, false);
		notesText.text = formatScore(notes, false);
		for (i in 0...MAX_LIVES)
		{
			lifeGems[i].visible = i < lives;
			bombGems[i].visible = i < bombs;
		}
		if (phase == 'attack')
		{
			hpBar.setGraphicSize(Std.int(Math.max(1, FIELD_W * attackHp / attackMaxHp)), 4);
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
				var count:Int = (fails.exists(bossId) ? fails.get(bossId) : 0) + 1;
				fails.set(bossId, count);
				menuOptions = [backLabel(), 'RESTART'];
				// donde ToD pone SAVE SCORE: saltarse el minijuego tras varias derrotas (desde el mapa)
				if (fromMap && count >= SKIP_AFTER) menuOptions.push('SKIP TO THE SONG');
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
		for (c in [circle, boss, player, focusRing, chargeFx, hurtFx, boomFx]) c.active = !pause;
		effects.active = !pause;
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
					MusicBeatState.switchState(new DanmakuState(bossId, fromMap));
				case 'SKIP TO THE SONG':
					pauseTweens(false);
					fails.remove(bossId);
					if (!noSave) DanmakuData.markDone(bossId);
					goToSong();
				default: // BACK TO MAP / BACK TO EXTRAS
					pauseTweens(false);
					finish(false);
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
	 * 1,4 s la tarjeta de resultados, mientras BF sube trepando hasta salirse por arriba; a los 3,4 s todo se desvanece
	 * y se funde a negro; luego la cancion (desde el mapa) o Extras.
	 */
	function win()
	{
		fails.remove(bossId);
		var best:Bool = score > hiScore;
		#if debug
		if (bot) trace('bot: victoria, poder ' + Math.round(power * 100) / 100 + ', tiempo ' + Math.round(stageTime));
		#end
		buildStageClear(best);
		outroTime = 0;
		invuln = 0;
		dying = 0;
		player.color = FlxColor.WHITE;
		bombTime = 0;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(CLEAR_SHOW + CLEAR_LEAVE + CLEAR_BLACKOUT, 0);
		if (noSave) return;
		DanmakuData.markCleared(bossId);
		if (fromMap) DanmakuData.markDone(bossId);
		DanmakuData.setHiScore(bossId, score);
	}

	static inline final OUTRO_WAIT:Float = 0.9; // BF espera quieto antes de subir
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
		focused = false;
		focusRing.visible = hitbox.visible = false;
		player.visible = true;
		var t:Float = outroTime - OUTRO_WAIT;
		player.animation.curAnim.paused = t < 0; // espera quieto y luego sube trepando
		if (t > 0) py -= Math.min(260, 30 + t * 170) * dt; // arranca despacio y acelera
		placePlayer();
		placeMics(); // los microfonos suben con el
		if (clearLeaving >= 0) clearLeaving += dt;
		else if (outroTime >= CLEAR_SHOW && player.y + player.height < 0) clearLeaving = 0;
		animateClear();
		if (!outroFading && clearLeaving >= CLEAR_LEAVE)
		{
			outroFading = true;
			leaving = true;
			camHUD.fade(FlxColor.BLACK, CLEAR_BLACKOUT, false, function() {
				if (fromMap) goToSong(true) else finish(true);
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
			finish(false);
			return;
		}
		// prueba directa (Main -danmaku ... -dm-map): la cancion no cuenta para el mapa de la partida
		if (noSave) OverworldState.fromOverworld = false;
		if (faded) OverworldState.goToSong();
		else camHUD.fade(FlxColor.BLACK, 0.5, false, function() OverworldState.goToSong(), true);
	}

	/** Salir: al mapa (sin superar el castillo) o a Extras. */
	function finish(cleared:Bool)
	{
		leaving = true;
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		if (fromMap) MusicBeatState.switchState(new OverworldState());
		else MusicBeatState.switchState(new ExtrasState(bossId));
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
/** Un emisor de balas: los campos de un emisor del JSON, con sus valores por defecto. */
class DmEmitter
{
	public var type:String;
	public var every:Float;
	public var delay:Float;
	public var until:Float;
	public var count:Int;
	public var layers:Int;
	public var speed:Float;
	public var speed2:Float;
	public var accel:Float;
	public var curve:Float;
	public var alternate:Bool;
	public var spin:Float;
	public var spinFlip:Float;
	public var spread:Float;
	public var angle:Float;
	public var aim:Bool;
	public var bullet:String;
	public var color:String;
	public var ox:Float;
	public var oy:Float;
	public var stop:Float;
	public var wait:Float;
	public var sweep:Float;
	public var sweepHz:Float;
	public var sweepPhase:Float;
	public var jitter:Float;
	public var minSpeed:Float;
	public var maxSpeed:Float;
	public var sound:Bool;
	public var gravity:Float; // px/s2 hacia abajo
	public var bounce:Int; // rebotes en los lados y arriba
	public var splitAt:Float; // segundos hasta partirse en `split` (otro emisor que dispara desde la bala)
	public var child:DmEmitter;
	public var warn:Float; // laser: aviso
	public var duration:Float; // laser: tiempo encendido
	public var width:Float; // laser: ancho
	public var turn:Float; // laser: giro en grados/s

	public var timer:Float = 0;
	public var shots:Int = 0;
	public var rot:Float = 0;

	public function new(d:Dynamic)
	{
		type = DanmakuData.str(d, 'type', 'ring');
		every = DanmakuData.num(d, 'every', 1);
		delay = DanmakuData.num(d, 'delay', 0);
		until = DanmakuData.num(d, 'until', 0);
		count = Std.int(DanmakuData.num(d, 'count', 8));
		layers = Std.int(DanmakuData.num(d, 'layers', 1));
		speed = DanmakuData.num(d, 'speed', 80);
		speed2 = DanmakuData.num(d, 'speed2', speed);
		accel = DanmakuData.num(d, 'accel', 0);
		curve = DanmakuData.num(d, 'curve', 0);
		alternate = DanmakuData.flag(d, 'alternate', false);
		spin = DanmakuData.num(d, 'spin', 0);
		spinFlip = DanmakuData.num(d, 'spinFlip', 0);
		spread = DanmakuData.num(d, 'spread', 30);
		angle = DanmakuData.num(d, 'angle', 90);
		aim = DanmakuData.flag(d, 'aim', false);
		bullet = DanmakuData.str(d, 'bullet', 'orb');
		color = DanmakuData.str(d, 'color', 'white');
		ox = DanmakuData.num(d, 'ox', 0);
		oy = DanmakuData.num(d, 'oy', 0);
		stop = DanmakuData.num(d, 'stop', 0.6);
		wait = DanmakuData.num(d, 'wait', 0.4);
		sweep = DanmakuData.num(d, 'sweep', 0);
		sweepHz = DanmakuData.num(d, 'sweepHz', 0.5);
		sweepPhase = DanmakuData.num(d, 'sweepPhase', 0);
		jitter = DanmakuData.num(d, 'jitter', 0);
		minSpeed = DanmakuData.num(d, 'minSpeed', -400);
		maxSpeed = DanmakuData.num(d, 'maxSpeed', 400);
		sound = DanmakuData.flag(d, 'sound', true);
		gravity = DanmakuData.num(d, 'gravity', 0);
		bounce = Std.int(DanmakuData.num(d, 'bounce', 0));
		splitAt = DanmakuData.num(d, 'splitAt', 1);
		var split:Dynamic = Reflect.field(d, 'split');
		if (split != null)
		{
			if (!Reflect.hasField(split, 'sound')) Reflect.setField(split, 'sound', false);
			child = new DmEmitter(split);
		}
		warn = DanmakuData.num(d, 'warn', 0.8);
		duration = DanmakuData.num(d, 'duration', 1.2);
		width = DanmakuData.num(d, 'width', 12);
		turn = DanmakuData.num(d, 'turn', 0);
		timer = delay > 0 ? 0 : Math.min(0.5, every);
	}
}

/** Sprite del campo colocado por su centro (cx, cy). */
class DmSprite extends FlxSprite
{
	public var cx:Float = 0;
	public var cy:Float = 0;

	public function new(frames:FlxAtlasFrames)
	{
		super();
		this.frames = frames;
		antialiasing = false;
		moves = false;
	}

	public inline function place()
	{
		x = cx - frameWidth / 2;
		y = cy - frameHeight / 2;
	}
}

class DmBullet extends DmSprite
{
	public var speed:Float = 0;
	public var dir:Float = 0; // radianes
	public var accel:Float = 0;
	public var curve:Float = 0; // radianes por segundo
	public var minSpeed:Float = -400;
	public var maxSpeed:Float = 400;
	public var radius:Float = 2.5;
	public var grazed:Bool = false;
	public var turn:Bool = false;
	public var age:Float = 0;
	public var phase:Int = 0; // 0 vuela, 1 parada, 2 relanzada hacia BF
	public var stopAt:Float = -1;
	public var waitFor:Float = 0;
	public var resume:Float = 0;
	public var noteBase:String = null; // "note_<color>_" si es una nota animada
	public var noteFrame:Int = 0;
	public var gravity:Float = 0;
	public var bounces:Int = 0;
	public var spinRate:Float = 0;
	public var splitAt:Float = -1;
	public var child:DmEmitter = null;
}

/** Un rayo laser: sale de (ox, oy) en la direccion `dir` y cruza el campo. */
class DmLaser extends FlxSprite
{
	public var ox:Float = 0;
	public var oy:Float = 0;
	public var dir:Float = 0;
	public var turn:Float = 0;
	public var warn:Float = 0.8;
	public var duration:Float = 1.2;
	public var thick:Float = 12;
	public var age:Float = 0;
	public var grazeTimer:Float = 0;

	public function new(frames:FlxAtlasFrames)
	{
		super();
		this.frames = frames;
		antialiasing = false;
	}
}

class DmShot extends DmSprite
{
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var damage:Float = 1;
}

class DmItem extends DmSprite
{
	public var kind:Int = 0; // 0 poder, 1 puntos, 2 poder grande, 3 puntos grande
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var launching:Bool = false; // saliendo disparado hacia arriba (gira)
	public var spin:Float = 0; // grados por segundo mientras sale disparado
	public var attract:Bool = false;
}

class DmEnemy extends DmSprite
{
	public var hp:Float = 1;
	public var maxHp:Float = 1;
	public var route:String = 'dive';
	public var t:Float = 0;
	public var targetY:Float = 70;
	public var stay:Float = 2;
	public var speed:Float = 60;
	public var dirX:Float = 1;
	public var flash:Float = 0;
	public var emitter:DmEmitter;
	public var drop:Dynamic; // objetos que suelta (`drop` de la oleada) o null: segun la vida
	public var x0:Float = 0; // x de salida (rutas sine y swoop)
}
