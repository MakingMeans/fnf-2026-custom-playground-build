package objects.platform;

import backend.GameLines;
import backend.OverworldMusic;
import backend.Raymond;
import backend.platform.PlatformBoss;
import backend.platform.PlatformLevels;
import backend.platform.PlatformCamera;
import backend.platform.PlatformWorld;
import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import objects.danmaku.DmPortrait.DmCutIn;
import objects.platform.PlatformDuet.DuetLine;
import shaders.ColorSwap;
import states.PlatformState;

/**
 * La pelea contra MariSAD en el Black Switch (27/12/2026, idea suya; docs/PLAN_MARISAD.md, docs/specs/platforming.md): lo que se ve y se oye. Las reglas estan en PlatformBoss.
 * BF llega al interruptor; ella se lo echa a la cabeza, lo tira, y a los lados caen dos pilares de la misma tierra del nivel: no es un cuarto, es ese sitio (el, 27/12/2026).
 * Vencida, vuelve a entrenar: los pilares se van, se va corriendo y el interruptor cae otra vez del cielo. Si pierde BF, se repite la pelea sin la escena.
 * Por la noche pidio para el Black Switch una sala aparte, sin las siluetas del boton y mas ancha (`boss.apart`): ella lo espera dentro con el interruptor en las manos, lo tira
 * hacia la explanada de despues, y los pilares tapan las dos puertas de la sala.
 * **La camara, en la pelea, se queda quieta con la sala entera a la vista** (el, 28/12/2026: «para que la batalla sea visualmente mas comoda»), como con los jefes de Super Mario
 * World: es la unica excepcion a BF en el centro. **Raymond** la mira desde una nube, en una esquina, y se pican (`PlatformDuet`). Sus ataques de Touhou llevan el nombre de su
 * carta abajo a la derecha, y los Master Spark y las estrellas que llueven, ademas, el retrato de Marisa por detras de todo, como en los danmakus (suyo, el mismo dia).
 * Durante las escenas el nivel esta parado (`frozen`), como con PlatformEvent: asi las soluciones de tools/platform_check siguen valiendo.
 */
@:access(states.PlatformState)
class PlatformDuel
{
	public static inline final MUSIC:String = 'platform/marisad_boss';
	static inline final TILE:Int = PlatformWorld.TILE;
	/** Sus cuadros van en una caja de este tamano, con los pies abajo y en medio. */
	static inline final BOX_W:Int = 44;
	static inline final BOX_H:Int = 48;
	/** Los pilares, en casillas: hacia fuera del sitio, y mas altos que la vista. */
	static inline final POST_W:Int = 2;
	static inline final POST_H:Int = 20;
	static inline final SHOTS:Int = 14;
	/** El cielo segun lo que le queda: azul, amarillo y rojo (vueltas de color). Vencida, -1: es otra vez azul, y del rojo se vuelve por el morado y no por el verde. */
	static final SKIES:Array<Float> = [-1, -0.55, -0.55, -0.4, -0.4, -0.4, -0.4, 0, 0, 0, 0];
	static final KINDS:Array<String> = ['egg', 'pumpkin', 'key', 'ball', 'flame', 'star', 'mushroom'];
	static final CRUMBS:Array<FlxColor> = [0xFFF0F0F0, 0xFFF08028, 0xFFF0D060, 0xFFB0B0B8, 0xFFFFA030, 0xFFFFF060, 0xFFE04040];
	/** Los colores de las estrellas y de los orbes de `platform/marisa_shots`. */
	static final STARRY:Array<FlxColor> = [0xFFFFF060, 0xFFFF6060, 0xFF70F080, 0xFF8080FF, 0xFFFF80E0, 0xFF80E8FF];
	static final PLANETS:Array<FlxColor> = [0xFFFF5050, 0xFF50A0FF, 0xFF60E070, 0xFFE8E840];
	/** Sus cartas: el ataque de cada nombre de `marisad_cards` (data/game_lines.json), y con cuales sale el retrato. */
	static final CARDS:Array<Int> = [PlatformBoss.SPARK, PlatformBoss.METEOR, PlatformBoss.FINAL, PlatformBoss.BLAZE, PlatformBoss.DUST, PlatformBoss.RAY, PlatformBoss.BELT, PlatformBoss.ORBS];
	static final PORTRAITS:Array<Int> = [PlatformBoss.SPARK, PlatformBoss.METEOR, PlatformBoss.FINAL, PlatformBoss.DUST];
	/** Las hojas de los Master Spark (tools/build_platform_art.py, `marisa_shots`): largo y grueso. */
	static inline final RAY_LONG:Int = 300;
	static inline final RAY_THICK:Int = 46;
	static inline final FALL_LONG:Int = 150;
	static inline final FALL_THICK:Int = 50;
	/** La vista de la pelea: lo que mira por encima del suelo en las escenas (el cuadro no tapa a nadie) y peleando (tres filas de suelo, y el resto, sala), y lo que tarda en llegar. */
	static inline final STAGE:Float = 33;
	static inline final ARENA:Float = 56;
	static inline final TRAVEL:Float = 0.8;
	/** Lo alto que va la nube de Raymond mientras hablan, y peleando. */
	static inline final NEST_LOW:Float = 98;
	/** Las columnas de Earthlight Ray: las que puede haber a la vez, y su alto en pixeles. */
	static inline final BEAMS:Int = 6;
	static inline final BEAM_HIGH:Int = 240;

	/** Una escena en marcha: el nivel se para. */
	public var frozen(default, null):Bool = false;

	final state:PlatformState;
	final boss:PlatformBoss;
	var her:FlxSprite;
	/** En su sala: el interruptor que tiene en las manos (el de verdad esta fuera, en la explanada). */
	var prop:FlxSprite;
	/** Lo que lleva sobre la cabeza: lo que va a usar, o lo que va a tirar. */
	var held:FlxSprite;
	var shadow:FlxSprite;
	var posts:Array<FlxSprite> = [];
	var shots:Array<FlxSprite> = [];
	var ring:Array<FlxSprite> = [];
	var beams:Array<FlxSprite> = [];
	var known:Array<BossShot> = [];
	/** Cuanto les falta a los pilares para llegar al suelo, en pixeles; negativo, no estan. */
	var lifted:Float = -1;
	/** Ya se ha visto como empieza. */
	var told:Bool = false;
	var lastX:Float = 0;
	var lastY:Float = 0;
	/** Le acaban de dar a BF: parpadea hasta que puedan darle otra vez. */
	var hurt:Bool = false;
	var dusty:Int = 0;
	final sky:ColorSwap = new ColorSwap();
	var hue:Float = 0;
	/** Raymond en su nube, si esta, y lo que le queda de brazo en alto al tirar la seta. */
	var raymond:FlxSprite;
	var cloud:FlxSprite;
	var watching:Bool = false;
	var throwing:Float = 0;
	var nest:Float = NEST_LOW;
	/** La vista va a la sala (o vuelve a BF), y cuanto lleva: de 0 a 1. */
	var roomed:Bool = false;
	var away:Float = 0;
	/** Las estrellas de colores y los orbes. */
	var gems:Array<FlxSprite> = [];
	/** Los Master Spark, por donde van a pasar, y su sonido. */
	var spark:FlxSprite;
	var fall:FlxSprite;
	var aim:FlxSprite;
	var aimLine:FlxSprite;
	var beamSound:FlxSound;
	var loads:Array<FlxSound> = [];
	/** Se le ha estropeado: ni musica ni ambiente. */
	var hushed:Bool = false;
	/** El retrato y las franjas, detras del nivel; y el nombre de la carta, en la pantalla. */
	var cut:DmCutIn;
	var strips:FlxBackdrop;
	var stripsTime:Float = -1;
	var cardLine:FlxSprite;
	var cardText:FlxText;
	var cardTime:Float = -1;
	var cardOut:Float = -1;

	inline function fight():BossState return state.world.state.fight;

	/** Detras de BF: los pilares, su sombra y ella. */
	public function new(state:PlatformState)
	{
		this.state = state;
		boss = state.world.boss;
		var behind:Int = 1 + state.members.indexOf(state.backdrop[state.backdrop.length - 1]);
		state.insert(behind, cut = new DmCutIn(true, PlatformCamera.VIEW_W, PlatformCamera.VIEW_H, 1 / PlatformCamera.ZOOM));
		strips = new FlxBackdrop(Paths.image('danmaku/hud/spell_attack'));
		strips.scale.set(1 / PlatformCamera.ZOOM, 1 / PlatformCamera.ZOOM);
		strips.updateHitbox();
		strips.antialiasing = true;
		strips.moves = strips.visible = false;
		state.insert(behind, strips); // detras del retrato
		var earth = state.cracked(POST_W, POST_H, false);
		for (i in 0...2)
		{
			var post:FlxSprite = new FlxSprite().loadGraphic(earth);
			post.antialiasing = false;
			post.visible = false;
			posts.push(post);
			state.add(post);
		}
		state.add(cloud = state.sprite('platform/celeste', [['cloud', 'cloud', 1]]));
		state.add(raymond = state.sprite('platform/raymond', [['idle', 'idle', 1], ['front', 'front', 1], ['back', 'back', 1], ['up', 'up', 1]]));
		cloud.visible = raymond.visible = false;
		state.add(shadow = new FlxSprite().loadGraphic(ellipse()));
		shadow.antialiasing = false;
		shadow.visible = false;
		her = state.sprite(backend.platform.PlatformLevels.dressed('platform/marisad'), [['idle', 'idle', 1], ['walk', 'walk', 9], ['run', 'run0', 15], ['duck', 'duck', 1], ['jump', 'jump', 1], ['fall', 'fall', 1], ['leap', 'leap', 1],
			['skid', 'skid', 1], ['front', 'front', 1], ['back', 'back', 1], ['point', 'point', 1], ['lift', 'lift0000', 1], ['carry', 'lift', 9], ['throw', 'throw', 1], ['puff', 'puff', 1],
			['hat', 'hat', 7], ['burnt', 'burnt', 3], ['soar', 'soar', 1], ['dive', 'dive', 1], ['glide', 'glide', 7], ['red', 'red0', 1], ['redthrow', 'redthrow', 1]]);
		state.add(her);
		if (boss.apart)
		{
			state.add(prop = state.sprite('cards/switch', [['idle', '${state.info.id}0', 1]]));
			prop.visible = false;
		}
		state.add(held = item());
		for (spr in state.backdrop) spr.shader = sky.shader;
		reset();
	}

	/** Con el traje que le acaban de elegir. */
	public function dress()
		PlatformState.swap(her, backend.platform.PlatformLevels.dressed('platform/marisad'));

	/** Lo que tira, por delante de BF. */
	public function cover()
	{
		words = objects.UndertaleUI.text(0, 0, 0, '', FlxColor.WHITE, CENTER, 32); // en la pantalla, encima de quien lo dice: pegada al nivel salia enorme (el, 28/12/2026)
		words.setBorderStyle(OUTLINE, FlxColor.BLACK, 3);
		words.cameras = [state.hud];
		words.visible = false;
		aim = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		aimLine = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spark = new FlxSprite().loadGraphic(Paths.image('platform/marisa_spark'), true, RAY_LONG, RAY_THICK);
		fall = new FlxSprite().loadGraphic(Paths.image('platform/marisa_spark_down'), true, FALL_THICK, FALL_LONG);
		for (ray in [spark, fall]) ray.animation.add('on', [0, 1, 2, 3], 20);
		for (one in [aim, aimLine, spark, fall])
		{
			one.antialiasing = one.visible = false;
			state.add(one);
		}
		for (ray in [spark, fall]) ray.animation.play('on');
		var light = beamArt();
		for (i in 0...BEAMS)
		{
			var beam:FlxSprite = new FlxSprite().loadGraphic(light);
			beam.antialiasing = false;
			beam.visible = false;
			beam.blend = openfl.display.BlendMode.ADD;
			beams.push(beam);
			state.add(beam);
		}
		for (i in 0...SHOTS)
		{
			shots.push(item());
			gems.push(gem());
			state.add(shots[i]);
			state.add(gems[i]);
		}
		for (i in 0...PlatformBoss.RING)
		{
			ring.push(gem());
			state.add(ring[i]);
		}
		state.add(cardLine = new FlxSprite().loadGraphic(Paths.image('danmaku/hud/spell_line')));
		cardLine.antialiasing = true;
		cardText = new FlxText(0, 0, 0, '', 28);
		cardText.setFormat(Paths.font('touhou-biolinum.otf'), 28, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		cardText.borderSize = 2;
		cardText.antialiasing = true;
		state.add(cardText);
		for (one in [cardLine, cardText])
		{
			one.scrollFactor.set();
			one.cameras = [state.hud];
			one.visible = false;
		}
		state.add(words);
	}

	function gem():FlxSprite
	{
		var kinds:Array<Array<Dynamic>> = [];
		for (k in 0...STARRY.length) kinds.push(['star$k', 'star${k}_', 1]);
		for (k in 0...PLANETS.length) kinds.push(['orb$k', 'orb${k}_', 1]);
		var spr:FlxSprite = state.sprite('platform/marisa_shots', kinds);
		spr.visible = false;
		return spr;
	}

	function item():FlxSprite
	{
		var spr:FlxSprite = state.sprite('platform/marisad', [['egg', 'egg', 1], ['pumpkin', 'pumpkin', 1], ['key', 'key', 1], ['ball', 'ball', 1], ['flame', 'flame', 12], ['star', 'star', 10],
			['mushroom', 'mushroom', 1], ['flower', 'flower', 1], ['feather', 'feather', 1]]);
		spr.visible = false;
		return spr;
	}

	/** La columna de luz: una franja de la textura del Master Spark de Touhou, con lo brillante abajo, y un nucleo blanco. */
	static function beamArt():openfl.display.BitmapData
	{
		var from = Paths.image('danmaku/masterspark', null, false).bitmap;
		var wide:Int = 22, out = new openfl.display.BitmapData(wide, BEAM_HIGH, true, 0);
		var matrix = new openfl.geom.Matrix(wide / 110, 0, 0, -BEAM_HIGH / 360, 0, BEAM_HIGH); // del reves: sube desde el suelo
		out.draw(from, matrix);
		for (y in 0...BEAM_HIGH)
		{
			var alpha:Int = Std.int(230 * Math.min(1, y / 150));
			for (x in 7...15) out.setPixel32(x, y, (alpha << 24) | (x < 9 || x > 12 ? 0xFFF8A0 : 0xFFFFFF));
		}
		return out;
	}

	/** La sombra de cuando va volando: oscura y algo transparente (sin borde claro, como ella: el, 28/12/2026). */
	static function ellipse():openfl.display.BitmapData
	{
		var out = new openfl.display.BitmapData(26, 7, true, 0);
		for (y in 0...7)
			for (x in 0...26)
			{
				var far:Float = Math.pow((x - 12.5) / 13, 2) + Math.pow((y - 3) / 3.5, 2);
				if (far <= 1) out.setPixel32(x, y, far > 0.68 ? 0x70000000 : 0xC0000000);
			}
		return out;
	}

	// ------------------------------------------------------------------ el nivel, paso a paso
	/** Antes de cada paso. */
	public function remember()
	{
		lastX = fight().x / 256;
		lastY = fight().y / 256;
	}

	/** Despues de cada paso de BF. */
	public function follow()
	{
		var s = state.world.state, f:BossState = fight();
		for (what in state.world.heard) hear(what, f);
		if (hurt && f.safe < 1) hurt = false;
		if (state.pose == 'oh' && s.lock < 1 && !s.dead) state.pose = null;
		for (one in known) // lo que se ha roto o ha dado en algo
			if (!f.shots.contains(one))
			{
				if (one.kind == PlatformBoss.PILLAR) {}
				else if (one.kind > PlatformBoss.PILLAR || one.kind == PlatformBoss.DROP) state.fx.burst(one.x / 256, one.y / 256, one.kind == PlatformBoss.ORB ? PLANETS[one.hops % PLANETS.length] : STARRY[one.hops % STARRY.length], 6, 40);
				else if (one.kind == PlatformBoss.STAR || one.kind == PlatformBoss.FLAME) state.fx.burst(one.x / 256, one.y / 256, CRUMBS[one.kind], 5, 36);
				else if (one.kind != PlatformBoss.MUSHROOM) state.fx.debris(one.x / 256 - 5, one.y / 256 - 3, 10, CRUMBS[one.kind], 7);
			}
		known = f.shots.copy();
		if (f.act == PlatformBoss.MET && !told) state.brake();
		effects(f);
		if (s.dead || !boss.ready(s)) return;
		if (f.act == PlatformBoss.MET)
		{
			if (told) music();
			else take();
		}
		else leave();
	}

	function hear(what:String, f:BossState)
	{
		var x:Float = f.x / 256, y:Float = f.y / 256, his:Float = state.feetX(), feet:Float = state.feetY();
		switch (what)
		{
			case 'boss':
				state.hintTime = 0;
				state.facing = true;
				if (told) return;
				state.barsIn();
				OverworldMusic.duck(0, 0.7);
			case 'warn': // lo prestado suena a Super Mario World y lo suyo, a Touhou (el, 28/12/2026)
				switch (f.attack)
				{
					case PlatformBoss.FIRE: PlatformSounds.play('smw_powerup', 0.7);
					case PlatformBoss.CAPE: PlatformSounds.play('smw_feather_get', 0.7);
					case PlatformBoss.BORROW: PlatformSounds.play('smw_item_reserve', 0.7);
					case PlatformBoss.STARS: PlatformSounds.play('smw_item', 0.7);
					default: touhou('spell', 0.7);
				}
				declare(f.attack);
				switch (f.attack)
				{
					case PlatformBoss.FINAL: banter('fight_final', 1.2);
					case PlatformBoss.BLAZE: once('fight_blaze');
					case PlatformBoss.STARS | PlatformBoss.DUST: once('fight_stars');
					case PlatformBoss.ORBS: once('fight_orbs');
					default:
				}
			case 'aimed': touhou('letter', 0.6);
			case 'beam':
				beamSound = FlxG.sound.play(Paths.sound('danmaku/spark'), 0.85);
				if (ClientPrefs.data.flashing) state.cam.flash(0x66FFFFFF, 0.2);
				state.shake(0.01, 0.3);
			case 'spent':
				beamSound?.fadeOut(0.3, 0);
				beamSound = null;
				loads = [];
				state.fx.dust(x, y - 14, 10, 0xFFE8E8F0, 40);
				once(f.attack == PlatformBoss.SPARK ? 'fight_spark' : 'fight_meteor');
			case 'cut': // se le estropea: todo se corta en seco, y suena como se queda sin corriente
				silence();
				hush(true);
				PlatformSounds.play('spark_dies', 0.9);
				state.fx.dust(x + (f.right ? 16 : -16), y - 14, 12, 0xFF606068, 40);
				state.fx.burst(x + (f.right ? 16 : -16), y - 16, 0xFFFFF060, 8, 60);
				retire();
				banter('fight_broken', 1.1);
			case 'buzz':
				PlatformSounds.play('spark_sputter', 0.8);
				state.shake(0.003, 0.3);
				state.fx.burst(x + (f.right ? 14 : -14), y - 18, 0xFFFFF060, 7, 70);
				state.fx.dust(x + (f.right ? 14 : -14), y - 18, 5, 0xFF606068, 30);
			case 'belt': touhou('bullet_ring', 0.6);
			case 'orb': touhou('seal_go', 0.6);
			case 'blaze':
				touhou('beam_sweep', 0.7);
				state.fx.dust(x, floor(), 10, PlatformState.DUSTS.get(state.sounds.ground), 50);
			case 'dust': touhou('charge', 0.6);
			case 'aim': touhou('letter', 0.6);
			case 'ray':
				touhou('spark', 0.4);
				state.shake(0.004, 0.12);
			case 'throw': PlatformSounds.play('smw_kick', 0.6);
			case 'flame': PlatformSounds.play('smw_fireball', 0.6);
			case 'dive': PlatformSounds.play('smw_spinjump', 0.6);
			case 'slam':
				PlatformSounds.play('smw_thud', 0.8);
				state.shake(0.009, 0.25);
				state.fx.dust(x, y, 16, PlatformState.DUSTS.get(state.sounds.ground), 80);
			case 'stars':
				PlatformSounds.play('smw_fireball3', 0.8);
				state.fx.burst(x, y - 18, 0xFFFFF060, 14, 90);
			case 'backfire':
				PlatformSounds.play('smw_boom', 0.9);
				PlatformSounds.play('smw_break_block', 0.7);
				state.shake(0.014, 0.45);
				if (ClientPrefs.data.flashing) state.cam.flash(0x88FFFFFF, 0.3);
				for (color in [0xFFFFF060, 0xFFFFFFFF, 0xFFFFA030]) state.fx.burst(x, y - 16, color, 16, 120);
				state.fx.dust(x, y - 10, 14, 0xFF606068, 60);
				new FlxTimer().start(0.9, _ -> hush(false)); // y al rato, la musica otra vez
			case 'mushroom':
				PlatformSounds.play('smw_powerup_appears', 0.7);
				throwing = 0.5;
				once('fight_food');
			case 'clack': PlatformSounds.play('smw_shell_ricochet', 0.25);
			case 'healed' | 'eaten':
				PlatformSounds.play(what == 'healed' ? 'smw_1up' : 'smw_powerup', 0.7);
				if (what == 'healed') state.fx.burst(his, feet - 10, 0xFFFF90C0, 10, 50);
				else state.fx.burst(x, y - 16, 0xFFFFE060, 10, 50);
				if (what == 'eaten')
				{
					tintSky(f.life);
					quip('boss_eat');
				}
			case 'clink':
				PlatformSounds.play('smw_shell_ricochet', 0.7);
				state.fx.burst(his, feet, FlxColor.WHITE, 6, 50);
			case 'stomp':
				PlatformSounds.play('smw_stomp', 0.9);
				PlatformSounds.play('marisa_' + FlxG.random.int(1, 4), 0.6);
				state.shake(0.005, 0.14);
				state.fx.burst(his, feet, FlxColor.WHITE, 10, 80);
				tintSky(f.life);
				retire();
				if (f.life == PlatformBoss.LIFE >> 1)
				{
					if (FlxG.random.bool()) banter('fight_half');
					else quip('boss_half');
				}
				if (f.life > 0) return;
				OverworldMusic.duck(0, 0.7);
				state.barsIn();
			case 'ouch':
				hurt = true;
				state.pose = 'oh';
				PlatformSounds.play('smw_pipe', 0.7); // lo que suena al encogerse en SMW
				state.shake(0.006, 0.14);
				if (FlxG.random.bool(25)) once('fight_got');
				else quip('boss_got', 55);
			case 'beaten':
				hurt = false;
				silence();
				PlatformLevels.bump('mari_boss');
			default:
		}
	}

	static inline function touhou(name:String, volume:Float)
		FlxG.sound.play(Paths.sound('danmaku/$name'), volume);

	/** El polvo, el humo y lo que brilla, segun lo que hace. */
	function effects(f:BossState)
	{
		var x:Float = f.x / 256, y:Float = f.y / 256;
		dusty++;
		switch (f.act)
		{
			case PlatformBoss.RUN | PlatformBoss.CHASE if (dusty % 8 == 0):
				PlatformSounds.play('step', 0.3);
				state.fx.dust(x, y, 2, PlatformState.DUSTS.get(state.sounds.ground), 24);
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.FIRE && f.t == 1):
				state.fx.burst(x, y - 16, 0xFFFF6040, 12, 60);
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.CAPE && f.t == 1):
				PlatformSounds.play('smw_jump', 0.5);
				state.fx.dust(x, y, 8, PlatformState.DUSTS.get(state.sounds.ground), 40);
			case PlatformBoss.ATTACK if (charging(f) > 0 && f.t % 22 == 1):
				if (f.t == 1) loads = [];
				var load:FlxSound = FlxG.sound.play(Paths.sound('danmaku/charge'), 0.45);
				load.pitch = 0.8 + charging(f); // cada vez mas agudo
				loads.push(load);
				if (charging(f) > 0.6) state.shake(0.003, 0.2);
			case PlatformBoss.ATTACK if (PlatformBoss.burning(f) && dusty % 2 == 0): // lo que salta del rayo, y donde pega
				state.shake(0.004, 0.1);
				var color:FlxColor = STARRY[FlxG.random.int(0, STARRY.length - 1)];
				if (f.attack == PlatformBoss.METEOR)
				{
					state.fx.burst(x + FlxG.random.float(-22, 22), floor() - 2, color, 3, 90);
					if (dusty % 6 == 0) state.fx.dust(x, floor(), 4, PlatformState.DUSTS.get(state.sounds.ground), 70);
				}
				else
				{
					var wall:Float = (f.right ? boss.right : boss.left) / 256;
					state.fx.burst(wall, floor() - FlxG.random.float(4, 44), color, 3, 90);
					state.fx.burst(FlxG.random.float(Math.min(x, wall), Math.max(x, wall)), floor() - FlxG.random.float(4, 44), color, 2, 50);
				}
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.FINAL && f.t > PlatformBoss.CUT && dusty % 14 == 0): smoke(x, y);
			case PlatformBoss.ATTACK if ((f.attack == PlatformBoss.METEOR || f.attack == PlatformBoss.CAPE) && dusty % 8 == 0 && f.y < boss.floor):
				state.fx.burst(x, y - 6, 0xFFFFF060, 1, 24);
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.BLAZE && f.t >= PlatformBoss.DASH_LOW && dusty % 3 == 0): // la estela de estrellas
				state.fx.burst(x + (f.right ? -14 : 14), y - 10, FlxG.random.bool() ? 0xFFFFF060 : 0xFF90D0FF, 3, 30);
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.DUST && dusty % 6 == 0):
				state.fx.burst(x, y - 16, 0xFFB0E0FF, 2, 40);
			case PlatformBoss.REST if (f.attack == PlatformBoss.FINAL && dusty % 9 == 0): smoke(x, y);
			case PlatformBoss.REST if (f.attack != PlatformBoss.FINAL && f.t % 32 == 8): // cansada: ahora
				state.fx.debris(x - 9, y - 34, 18, 0xFFA8E0FF, 2);
			case PlatformBoss.LOST if (dusty % 9 == 0): smoke(x, y);
			default:
		}
	}

	/** Lo que lleva cargado un Master Spark: de 0 a 1; sin cargar nada, 0. */
	static function charging(f:BossState):Float
	{
		if (f.act != PlatformBoss.ATTACK) return 0;
		return switch (f.attack)
		{
			case PlatformBoss.SPARK if (f.t < PlatformBoss.AIM): f.t / PlatformBoss.AIM;
			case PlatformBoss.FINAL if (f.t < PlatformBoss.CHARGE): f.t / PlatformBoss.CHARGE;
			case PlatformBoss.METEOR if (f.t > PlatformBoss.HOVER - 44 && f.t < PlatformBoss.DOWN): (f.t - PlatformBoss.HOVER + 44) / (PlatformBoss.DOWN - PlatformBoss.HOVER + 44);
			default: 0;
		}
	}

	/** El rayo y su carga, callados en seco. Se olvidan al acabar cada ataque: el motor reutiliza los sonidos acabados para otros. */
	function silence()
	{
		beamSound?.stop();
		for (one in loads) one.stop();
		beamSound = null;
		loads = [];
	}

	/** Se corta la musica y el ambiente, o vuelven. */
	function hush(on:Bool)
	{
		if (hushed == on) return;
		hushed = on;
		OverworldMusic.duck(on ? 0 : 1, on ? 0.01 : 0.6);
		state.sounds.fade(on ? 0 : 1, on ? 0.01 : 1);
	}

	/** Anuncia su carta como en los danmakus: el nombre, y con las grandes, el retrato y las franjas por detras de todo. */
	function declare(attack:Int)
	{
		var at:Int = CARDS.indexOf(attack);
		if (at < 0)
		{
			retire();
			return;
		}
		cardText.text = GameLines.at('marisad_cards', at);
		cardTime = 0;
		cardOut = -1;
		if (!PORTRAITS.contains(attack)) return;
		var colour:String = PlatformLevels.suit();
		cut.play('marisa', colour == null || colour == '' || colour == 'black' ? null : colour);
		stripsTime = 0;
	}

	/** El nombre de la carta se va por la derecha. */
	inline function retire()
		if (cardTime >= 0 && cardOut < 0) cardOut = 0;

	/** El retrato, las franjas y el nombre, por tiempo. Las medidas del nombre, las del danmaku (DanmakuState.updateSpellHud). */
	function drawCard(dt:Float)
	{
		cut.left = state.viewX;
		cut.top = state.viewY;
		cut.tick(dt);
		cut.alpha = 0.8; // que no se coma a los dos, que son pequenos
		if (stripsTime >= 0)
		{
			stripsTime += dt;
			strips.visible = stripsTime < 2.4;
			strips.alpha = 0.3 * FlxMath.bound(Math.min(stripsTime / 0.3, (2.4 - stripsTime) / 0.35), 0, 1);
			strips.setPosition(state.viewX - stripsTime * 40, state.viewY + stripsTime * 22);
			if (!strips.visible) stripsTime = -1;
		}
		if (cardTime < 0) return;
		cardTime += dt;
		if (cardOut >= 0) cardOut += dt;
		if (cardOut > 0.4)
		{
			cardTime = cardOut = -1;
			cardLine.visible = cardText.visible = false;
			return;
		}
		var right:Float = FlxG.width - PlatformState.BAR + (cardOut < 0 ? 0 : FlxEase.quadIn(cardOut / 0.4) * 700);
		function grow(o:FlxSprite, x:Float, y:Float, size:Float, time:Float)
		{
			var k:Float = 4 - 3 * FlxEase.quadOut(Math.min(1, cardTime / time));
			o.origin.set(o.frameWidth, 0);
			o.scale.set(size * k, size * k);
			o.setPosition(x - o.frameWidth, y);
			o.alpha = Math.min(1, cardTime / 0.5);
			o.visible = true;
		}
		grow(cardLine, right + 6, 622, 1, 1);
		grow(cardText, right - 14, 650, 1, 0.5);
	}

	inline function smoke(x:Float, y:Float)
		state.fx.trail(x, y - 30, 0, -60, FlxG.random.bool() ? 0xFF909098 : 0xFF606068);

	function tintSky(life:Int)
	{
		var to:Float = SKIES[life];
		if (to == hue) return;
		FlxTween.cancelTweensOf(sky);
		FlxTween.tween(sky, {hue: to}, 0.6);
		hue = to;
	}

	/** Al volver tras perder: ella espera, sin interruptor y con los pilares puestos. Y al entrar en el nivel. */
	public function reset()
	{
		var f:BossState = fight(), on:Bool = PlatformBoss.closed(f);
		FlxTween.cancelTweensOf(sky);
		sky.hue = hue = 0;
		frozen = hurt = false;
		throwing = 0;
		watching = on && told;
		nest = PlatformBoss.NEST_Y - 5;
		away = (roomed = on && told) ? 1 : 0;
		if (words != null)
		{
			hush(false);
			silence();
			cut.stop();
			strips.visible = cardLine.visible = cardText.visible = false;
			stripsTime = cardTime = cardOut = -1;
			chat = [];
			used = [];
			frame();
			if (roomed) // con la pantalla en negro: de golpe
			{
				state.lens.hold(state.focus);
				state.lens.holdFeet(state.focusFeet, 1);
				state.lastCamX = state.lens.x;
				state.lastCamY = state.lens.y;
			}
		}
		known = [];
		state.bf.alpha = 1;
		lifted = on ? 0 : -1;
		her.visible = f.act != PlatformBoss.GONE;
		state.button.visible = boss.apart ? f.act == PlatformBoss.GONE : !on;
		if (prop != null) prop.visible = !told && f.act == PlatformBoss.AWAY;
		state.score?.fight(on, f.hearts, f.life);
		if (words != null)
		{
			words.visible = false;
			if (on && told && PlatformLevels.count('mari_boss') > 0) // «back already?»
			{
				if (FlxG.random.bool()) banter('fight_retry');
				else quip('boss_retry');
			}
		}
		remember();
	}

	// ------------------------------------------------------------------ las escenas
	static function lines(key:String):Array<RaymondLine>
		return [for (line in Raymond.read(Reflect.field(haxe.Json.parse(Paths.getTextFromFile('data/raymond/marisa.json')), key) ?? []))
			{face: line.face, text: fill(key, line.text), tone: line.tone, act: line.act}];

	/** Sus numeros de verdad: {N} y {M}. */
	static function fill(key:String, text:String):String
	{
		var hers:Int = PlatformLevels.count('mari_won');
		var total:Int = key == 'boss_retry' ? PlatformLevels.count('mari_boss') : hers + PlatformLevels.count('mari_lost');
		return text.split('{N}').join('$total').split('{M}').join('$hers');
	}

	// ------------------------------------------------------------------ lo que le suelta mientras pelean
	var words:FlxText;
	var wordsLeft:Float = 0;
	/** Lo que queda por decir, quien habla ahora y los segundos por frase (0, segun lo larga que sea). */
	var chat:Array<DuetLine> = [];
	var mine:Bool = true;
	var pace:Float = 0;
	/** Las que ya han salido en este intento. */
	var used:Array<String> = [];

	/** Una frase suelta encima de ella, corta y sin parar nada (el, 28/12/2026). Si estan hablando las dos, se calla. */
	function quip(key:String, chance:Float = 100)
	{
		var list:Array<RaymondLine> = lines(key);
		if (list.length < 1 || talking() || !FlxG.random.bool(chance)) return;
		chat = [{who: 'marisad', line: list[FlxG.random.int(0, list.length - 1)]}];
		pace = 1.8;
		chatter();
	}

	inline function talking():Bool
		return words.visible || chat.length > 0;

	/** Se dicen algo ella y Raymond, cada una encima de su cabeza. Corta lo que hubiera. */
	function banter(key:String, each:Float = 0)
	{
		if (!watching) return;
		chat = PlatformDuet.read(key);
		pace = each;
		chatter();
	}

	/** Lo mismo, una vez por intento y solo si estan calladas. */
	function once(key:String)
	{
		if (used.contains(key) || talking()) return;
		used.push(key);
		banter(key);
	}

	/** La frase siguiente, o nada. */
	function chatter()
	{
		var next:DuetLine = chat.shift();
		words.visible = next != null;
		if (next == null) return;
		mine = PlatformDuet.isHers(next);
		words.text = next.line.text;
		words.color = mine ? PlatformRace.COLOR : RaymondDialogue.NAME_COLOR;
		wordsLeft = pace > 0 ? pace : 1 + words.text.length * 0.025;
		if (mine) PlatformSounds.play('marisa_' + FlxG.random.int(1, 4), 0.35);
		else FlxG.sound.play(Paths.sound('raymond/talk'), 0.5);
	}

	/** Encima de quien habla, sin salirse de la vista ni taparse con el marcador. */
	function drawWords(dt:Float)
	{
		if (!words.visible) return;
		if ((wordsLeft -= dt) <= 0)
		{
			chatter();
			if (!words.visible) return;
		}
		var who:FlxSprite = mine ? her : raymond, bar:Float = PlatformState.BAR;
		var x:Float = bar + (who.x + who.width / 2 - state.viewX) * PlatformCamera.ZOOM - words.width / 2;
		var y:Float = (mine ? who.y + 16 : who.y) - state.viewY;
		words.setPosition(Std.int(FlxMath.bound(x, bar + 12, FlxG.width - bar - 12 - words.width)), Std.int(Math.max(76, y * PlatformCamera.ZOOM - words.height - 10)));
	}

	// ------------------------------------------------------------------ la vista y Raymond
	/** La vista, entre BF y la sala: quieta en el centro con el suelo abajo. */
	function frame()
	{
		if (away <= 0)
		{
			if (state.focusFeet >= 0) state.focus = state.focusFeet = -1;
			return;
		}
		var much:Float = FlxEase.sineInOut(away);
		state.focus = FlxMath.lerp(state.homeFocus(), (boss.left + boss.right) / 512, much);
		state.focusFeet = floor() - FlxMath.lerp(ARENA, STAGE, state.lens.lift);
		state.focusMuch = much;
	}

	/** Raymond, en su nube: aparece de golpe, como siempre. */
	function join()
	{
		watching = true;
		nest = NEST_LOW;
		PlatformSounds.play('appear', 0.8);
		raymond.animation.play('front');
	}

	function drawRaymond(f:BossState, dt:Float)
	{
		cloud.visible = raymond.visible = watching;
		if (!watching) return;
		nest += ((frozen ? NEST_LOW : PlatformBoss.NEST_Y - 5) - nest) * Math.min(1, dt * 4);
		var x:Float = boss.left / 256 + PlatformBoss.NEST_X, y:Float = floor() - nest + Math.sin(state.time * 2.2) * 2;
		cloud.setPosition(PlatformState.fine(x - cloud.width / 2), PlatformState.fine(y - 4));
		if (throwing > 0) throwing -= dt;
		if (!frozen)
		{
			var broken:Bool = f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.FINAL && f.t > PlatformBoss.BUZZES[1]; // no quiere ni verlo
			raymond.animation.play(throwing > 0 ? 'up' : broken ? 'back' : words.visible && !mine ? 'front' : 'idle');
			raymond.flipX = f.x / 256 < x;
		}
		raymond.setPosition(PlatformState.fine(x - raymond.frameWidth / 2), PlatformState.fine(y - raymond.frameHeight));
	}

	function say(key:String, then:Void->Void)
	{
		state.speak(lines(key), then, her);
		state.talk.setName(PlatformRace.NAME, PlatformRace.COLOR);
		state.talk.samples = PlatformRace.VOICE;
	}

	inline function homeX():Float return state.world.buttonAt()[0] * TILE;
	inline function homeY():Float return (state.world.buttonAt()[1] - 1) * TILE;
	inline function floor():Float return boss.floor / 256;

	inline function place(x:Float, y:Float)
		her.setPosition(PlatformState.fine(x - BOX_W / 2), PlatformState.fine(y - BOX_H));

	/** Coge el interruptor, lo levanta, dice algo y lo tira. */
	function take()
	{
		frozen = state.locked = true;
		told = true;
		roomed = true; // la vista se va a la sala
		PlatformLevels.see('marisad_' + state.level);
		var button:FlxSprite = state.button, x:Float = boss.spot / 256, up:Float = floor() - 31 - 32, t:Float = 0;
		if (prop != null) // en su sala ya lo tiene en las manos
		{
			her.animation.play('lift');
			state.act(function(dt:Float)
			{
				t += dt;
				her.flipX = true;
				return t > 0.8;
			}, () -> state.pickSuit(() -> say('boss_take', () -> toss(x))));
			return;
		}
		state.act(function(dt:Float)
		{
			t += dt;
			her.flipX = t < 0.5; // lo mira a el y se vuelve al interruptor
			if (t > 0.75) her.animation.play('duck');
			return t > 1.05;
		}, function()
		{
			PlatformSounds.play('smw_item', 0.6);
			state.fx.dust(homeX() + 16, floor(), 10, PlatformState.DUSTS.get(state.sounds.ground), 40);
			her.animation.play('lift');
			t = 0;
			state.act(function(dt:Float)
			{
				t += dt;
				var k:Float = Math.min(1, t / 0.24);
				button.setPosition(PlatformState.fine(FlxMath.lerp(homeX(), x - 16, k)), PlatformState.fine(FlxMath.lerp(homeY(), up, k) - Math.sin(k * Math.PI) * 10));
				if (t > 0.5) her.flipX = true;
				return t > 0.8;
			}, () -> state.pickSuit(() -> say('boss_take', () -> toss(x))));
		});
	}

	function toss(x:Float)
	{
		var button:FlxSprite = prop != null ? prop : state.button, vx:Float = 230, vy:Float = -210, t:Float = 0, flew:Bool = false;
		her.animation.play('lift');
		state.act(function(dt:Float)
		{
			t += dt;
			her.flipX = false;
			if (t < 0.22) return false;
			if (!flew)
			{
				flew = true;
				her.animation.play('throw');
				PlatformSounds.play('smw_kick', 0.8);
				PlatformSounds.play('smw_jump', 0.4);
			}
			vy += dt * 120;
			button.x += vx * dt;
			button.y += vy * dt;
			button.angle = Std.int(t * 12) * 90;
			return t > 1.15;
		}, function()
		{
			button.visible = false;
			button.angle = 0;
			her.flipX = true;
			her.animation.play('idle');
			join();
			t = 0;
			state.act(dt -> (t += dt) > 0.7, function()
			{
				raymond.flipX = false;
				PlatformDuet.play(state, 'boss_watch', raymond, her, () -> say(PlatformLevels.count('mari_won') > 0 ? 'boss_start_score' : 'boss_start', slam)); // le escuecen sus derrotas
			});
		});
	}

	/** Los pilares, del cielo; y a pelear. */
	function slam()
	{
		var high:Float = PlatformState.VIEW_H, vy:Float = 300, t:Float = 0, hit:Bool = false;
		her.animation.play('point');
		PlatformSounds.play('smw_spinjump', 0.7);
		lifted = high;
		state.act(function(dt:Float)
		{
			t += dt;
			if (hit) return t > 0.7;
			vy += dt * 2200;
			lifted = Math.max(0, lifted - vy * dt);
			if (lifted > 0) return false;
			hit = true;
			t = 0;
			state.pose = 'oh';
			PlatformSounds.play('smw_thud', 0.9);
			PlatformSounds.play('smw_break_block', 0.6);
			state.shake(0.012, 0.35);
			for (post in posts) state.fx.dust(post.x + TILE, floor(), 14, PlatformState.DUSTS.get(state.sounds.ground), 60);
			music();
			state.barsOut();
			return false;
		}, free);
	}

	function music()
	{
		state.sounds.fade(1, 0.5);
		state.score.fight(true, PlatformBoss.HEARTS, PlatformBoss.LIFE);
		OverworldMusic.duck(1, 0.2);
		OverworldMusic.play(MUSIC);
	}

	function free()
	{
		state.pose = null;
		state.walk = null;
		frozen = state.locked = false;
	}

	/** Vencida: dice lo suyo, se sacude y se va corriendo por donde ha venido BF. */
	function leave()
	{
		frozen = state.locked = true;
		state.facing = her.x + BOX_W / 2 > state.feetX();
		hush(false);
		retire();
		chat = [];
		words.visible = false;
		raymond.animation.play('idle');
		var t:Float = 0, x:Float = fight().x / 256;
		say('boss_beaten', function()
		{
			her.animation.play('hat');
			state.act(function(dt:Float)
			{
				t += dt;
				place(x + (Std.int(t * 24) % 2 == 0 ? -1 : 1), floor());
				if (Std.int(t * 20) != Std.int((t - dt) * 20)) state.fx.dust(x, floor() - 12, 2, 0xFF404048, 44); // se quita el hollin
				return t > 0.6;
			}, function()
			{
				her.animation.play('idle');
				her.flipX = x > boss.left / 256 + PlatformBoss.NEST_X; // se vuelve a Raymond
				raymond.flipX = !her.flipX;
				PlatformDuet.play(state, 'boss_after', raymond, her, () -> flee(x));
			});
		});
	}

	function flee(x:Float)
	{
		var y:Float = floor(), vy:Float = 0, steps:Float = 0, t:Float = 0;
		her.flipX = true;
		her.animation.play('run');
		PlatformSounds.play('smw_spinjump', 0.6);
		state.act(function(dt:Float)
		{
			t += dt;
			lifted = lifted < 0 ? -1 : lifted + (40 + t * 420) * dt;
			if (lifted > PlatformState.VIEW_H) lifted = -1;
			x -= 150 * dt;
			if (vy == 0 && state.world.at(Std.int((x - 6) / TILE), Std.int(floor() / TILE)) != '#') // se acaba el suelo: salta
			{
				vy = -230;
				her.animation.play('leap');
				PlatformSounds.play('smw_jump', 0.45);
			}
			if (vy != 0)
			{
				y += vy * dt;
				vy += 620 * dt;
			}
			else if ((steps += dt) > 0.16)
			{
				steps = 0;
				PlatformSounds.play('step', 0.35);
				state.fx.dust(x, y, 2, PlatformState.DUSTS.get(state.sounds.ground), 24);
			}
			state.facing = x > state.feetX();
			place(x, y);
			return lifted < 0 && (x < state.viewX - 30 || y > state.viewY + PlatformState.VIEW_H + 60);
		}, giveBack);
	}

	/** El interruptor vuelve a caer en su sitio. */
	function giveBack()
	{
		var button:FlxSprite = state.button, vy:Float = 60, t:Float = 0, hit:Bool = false;
		her.visible = false;
		if (prop != null) // su sitio esta fuera de la sala y de la vista: se le oye caer a lo lejos
		{
			button.visible = true;
			tintSky(0);
			PlatformSounds.play('smw_thud', 0.4);
			state.shake(0.004, 0.2);
			part();
			return;
		}
		button.visible = true;
		button.setPosition(homeX(), state.viewY - 40);
		state.facing = homeX() + 16 > state.feetX();
		tintSky(0);
		state.act(function(dt:Float)
		{
			t += dt;
			if (hit) return t > 0.6;
			if (t < 0.5) return false;
			vy += dt * 1100;
			button.y = Math.min(homeY(), button.y + vy * dt);
			if (button.y < homeY()) return false;
			hit = true;
			t = 0;
			state.pose = 'oh';
			PlatformSounds.play('smw_thud', 0.9);
			PlatformSounds.play('smw_break_block', 0.5);
			state.shake(0.01, 0.3);
			state.fx.dust(homeX() + 16, floor(), 16, PlatformState.DUSTS.get(state.sounds.ground), 70);
			return false;
		}, part);
	}

	/** Raymond desaparece como vino y la vista vuelve a BF. */
	function part()
	{
		var t:Float = 0;
		watching = false;
		PlatformSounds.play('appear', 0.6);
		roomed = false;
		state.act(dt -> (t += dt) > 0.3 && away <= 0, settle);
	}

	/** Se acabo: fuera el marcador, vuelve la musica del nivel y BF vuelve a mandar. */
	function settle()
	{
		state.score.fight(false);
		state.barsOut();
		OverworldMusic.duck(1, 0.4);
		OverworldMusic.play('platform/${state.tune}');
		free();
	}

	// ------------------------------------------------------------------ dibujarlo
	/** El giro de SMW: de lado, de frente, del otro lado y de espaldas. */
	static final TURN:Array<String> = ['idle', 'front', 'idle', 'back'];

	/** Por que cuarto de vuelta va, o -1 si no gira. Solo en el Master Spark desde arriba: despacio mientras sigue a BF, y deprisa al subir, al disparar y al bajar. */
	static function whirl(f:BossState):Int
	{
		if (f.act != PlatformBoss.ATTACK || f.attack != PlatformBoss.METEOR) return -1;
		return Std.int(f.t / (f.t > PlatformBoss.RISE && f.t < PlatformBoss.DOWN - 10 ? 6 : 3)) % 4;
	}

	/** Su cuadro en este paso. La capa, en el ataque de la pluma y en la embestida (el, 29/12/2026: la de siempre le gusta mas); a la lluvia de estrellas sube de un salto, y el Master Spark de arriba, girando. */
	function look(f:BossState):String
		return switch (f.act)
		{
			case PlatformBoss.RUN | PlatformBoss.CHASE: 'run';
			case PlatformBoss.WARN: f.attack == PlatformBoss.BORROW || starry(f.attack) ? 'lift' : 'idle';
			case PlatformBoss.ATTACK:
				switch (f.attack)
				{
					case PlatformBoss.BORROW: PlatformBoss.lifting(f) > -1 ? 'lift' : 'throw';
					case PlatformBoss.FIRE: Lambda.exists(PlatformBoss.SHOOTS, at -> f.t >= at && f.t < at + 14) ? 'redthrow' : 'red';
					case PlatformBoss.CAPE: f.t <= PlatformBoss.RISE ? 'soar' : f.t <= PlatformBoss.LOCK ? 'glide' : 'dive';
					case PlatformBoss.STARS: f.t < PlatformBoss.BURST ? 'puff' : 'front';
					case PlatformBoss.BLAZE: f.t < PlatformBoss.DASH_LOW ? 'duck' : 'glide';
					case PlatformBoss.DUST: f.t <= PlatformBoss.RISE ? 'jump' : f.t < PlatformBoss.RAIN_END - PlatformBoss.RISE ? 'point' : 'fall';
					case PlatformBoss.RAY | PlatformBoss.SPARK: 'point';
					case PlatformBoss.METEOR: TURN[whirl(f)];
					case PlatformBoss.BELT: PlatformBoss.launched(f) < 16 ? 'throw' : 'point';
					case PlatformBoss.ORBS: f.t < PlatformBoss.ORB_GO ? 'carry' : (f.t - PlatformBoss.ORB_GO) % PlatformBoss.ORB_EACH < 14 ? 'throw' : 'point';
					default: // el que falla: carga, dispara, se queda mirandolo, lo sacude y revienta
						if (f.t < PlatformBoss.CHARGE) 'carry';
						else if (f.t < PlatformBoss.CUT) 'point';
						else if (Lambda.exists(PlatformBoss.BUZZES, at -> f.t >= at && f.t < at + 40)) 'point';
						else if (f.t > PlatformBoss.BOOM - 18) 'puff';
						else 'front';
				}
			case PlatformBoss.REST:
				switch (f.attack)
				{
					case PlatformBoss.FIRE: 'red';
					case PlatformBoss.CAPE: 'dive'; // clavada
					case PlatformBoss.FINAL: 'burnt';
					default: 'front';
				}
			case PlatformBoss.HIDE: 'hat';
			case PlatformBoss.LOST: 'burnt';
			default: 'idle';
		}

	/** Un Master Spark: los tres, con una estrella encima al avisar. */
	static inline function starry(attack:Int):Bool
		return attack == PlatformBoss.SPARK || attack == PlatformBoss.METEOR || attack == PlatformBoss.FINAL;

	/** Los Master Spark: por donde van a pasar, y el rayo. `x` e `y`, sus pies. */
	function drawSpark(f:BossState, x:Float, y:Float, busy:Bool)
	{
		var load:Float = busy ? charging(f) : 0;
		var open:Float = 0;
		var down:Bool = f.attack == PlatformBoss.METEOR;
		if (busy && f.act == PlatformBoss.ATTACK)
			switch (f.attack)
			{
				case PlatformBoss.SPARK: open = Math.min((f.t - PlatformBoss.AIM) / 5, (PlatformBoss.AIM + PlatformBoss.BEAM_ON - f.t) / 8);
				case PlatformBoss.METEOR: open = Math.min((f.t - PlatformBoss.DOWN) / 5, (PlatformBoss.DOWN + PlatformBoss.DOWN_ON - f.t) / 8);
				case PlatformBoss.FINAL if (f.t >= PlatformBoss.CHARGE && f.t < PlatformBoss.CUT): // sale a tirones, cada vez mas fino
					open = (f.t % 6 < 3 ? 0.6 : 0.25) * (PlatformBoss.CUT - f.t + 6) / (PlatformBoss.CUT - PlatformBoss.CHARGE);
				default:
			}
		open = FlxMath.bound(open, 0, 1);
		var hand:Float = x + (f.right ? 12 : -12), wall:Float = (f.right ? boss.right : boss.left) / 256, long:Float = Math.abs(wall - hand);
		var tall:Float = PlatformBoss.BEAM_TALL / 256, half:Float = PlatformBoss.DOWN_HALF / 256;

		// el aviso: la franja entera, que parpadea cada vez mas deprisa, y una raya en medio
		aim.visible = aimLine.visible = load > 0 && (!down || f.t > PlatformBoss.HOVER);
		if (aim.visible)
		{
			var beat:Float = 0.5 + 0.5 * Math.sin(load * load * 60);
			aim.color = 0xFFFFF080;
			aim.alpha = 0.08 + 0.22 * load * beat;
			aimLine.alpha = 0.35 + 0.5 * load * beat;
			if (down)
			{
				box(aim, x - half, y, half * 2, floor() - y);
				box(aimLine, x - 0.5, y, 1, floor() - y);
			}
			else
			{
				box(aim, Math.min(hand, wall), floor() - tall, long, tall);
				box(aimLine, Math.min(hand, wall), floor() - tall / 2, long, 1);
			}
		}

		spark.visible = open > 0 && !down;
		fall.visible = open > 0 && down;
		if (spark.visible)
		{
			spark.flipX = !f.right;
			spark.scale.y = open;
			spark.clipRect = FlxRect.get(0, 0, Math.min(RAY_LONG, long), RAY_THICK);
			spark.setPosition(PlatformState.fine(f.right ? hand : hand - RAY_LONG), floor() - tall);
		}
		if (fall.visible)
		{
			fall.scale.x = open;
			fall.clipRect = FlxRect.get(0, 0, FALL_THICK, Math.min(FALL_LONG, floor() - y + 6));
			fall.setPosition(PlatformState.fine(x - FALL_THICK / 2), PlatformState.fine(y - 6));
		}
	}

	static function box(spr:FlxSprite, x:Float, y:Float, wide:Float, tall:Float)
	{
		spr.setGraphicSize(Std.int(Math.max(1, wide)), Std.int(Math.max(1, tall)));
		spr.updateHitbox();
		spr.setPosition(PlatformState.fine(x), PlatformState.fine(y));
	}

	/** `k`: lo que se lleva del paso siguiente. */
	public function draw(k:Float)
	{
		var f:BossState = fight(), s = state.world.state, dt:Float = state.menu != null ? 0 : FlxG.elapsed;
		away = FlxMath.bound(away + (roomed ? dt : -dt) / TRAVEL, 0, 1);
		frame();
		drawCard(dt);
		drawRaymond(f, dt);
		if (f.act == PlatformBoss.REST && f.t == 1) retire();
		// fuera de las escenas, los pilares se ven si estan puestos: unas paredes que paran nunca pueden quedarse sin dibujar
		if (!frozen && f.act > PlatformBoss.MET) lifted = f.act == PlatformBoss.GONE ? -1 : 0;
		for (i => post in posts)
		{
			post.visible = lifted >= 0;
			post.setPosition(i == 0 ? boss.left / 256 - POST_W * TILE : boss.right / 256, PlatformState.fine(floor() - POST_H * TILE - lifted) + 2); // hincado: tapa el borde negro del suelo
		}
		state.bf.alpha = hurt && !s.dead && !state.falling && Std.int(f.safe / 4) % 2 == 0 ? 0.3 : 1;
		var busy:Bool = PlatformBoss.fighting(f) && !frozen;
		held.visible = shadow.visible = false;
		var lit:Int = 0;
		for (one in f.shots)
		{
			if (one.kind != PlatformBoss.PILLAR || lit >= BEAMS) continue;
			var beam:FlxSprite = beams[lit++];
			var on:Bool = one.t >= PlatformBoss.RAY_WAIT;
			beam.visible = true;
			// el aviso, una raya fina que parpadea; la luz, entera y temblando
			beam.scale.x = on ? 1 + (one.t % 4 < 2 ? 0.12 : 0) : 0.12;
			beam.alpha = on ? Math.min(1, (PlatformBoss.RAY_WAIT + PlatformBoss.RAY_ON - one.t) / 6) : one.t % 10 < 6 ? 0.75 : 0.35;
			beam.setPosition(PlatformState.fine(one.x / 256 - beam.width / 2), floor() - BEAM_HIGH);
		}
		for (i in lit...BEAMS) beams[i].visible = false;
		for (i => spr in shots)
		{
			var one:BossShot = f.shots[i];
			var shiny:Bool = one != null && (one.kind == PlatformBoss.DROP || one.kind == PlatformBoss.STREAK || one.kind == PlatformBoss.ORB);
			gems[i].visible = shiny;
			if (shiny) // las suyas, de colores y dando vueltas
			{
				gems[i].animation.play(one.kind == PlatformBoss.ORB ? 'orb${one.hops % PLANETS.length}' : 'star${one.hops % STARRY.length}');
				gems[i].centerOrigin();
				gems[i].angle = Std.int(one.t / 3) * 24 * (one.vx < 0 ? -1 : 1);
				centre(gems[i], one.x / 256 - (one.t < 1 ? 0 : one.vx / 256 * (1 - k)), one.y / 256 - (one.t < 1 ? 0 : one.vy / 256 * (1 - k)));
			}
			spr.visible = one != null && !shiny && one.kind != PlatformBoss.PILLAR && (one.kind != PlatformBoss.STAR || one.t < PlatformBoss.STAR_LIFE - 50 || one.t % 6 < 3);
			if (!spr.visible) continue;
			spr.animation.play(KINDS[one.kind]);
			spr.angle = one.kind > PlatformBoss.FLAME ? 0 : Std.int(one.t / 5) * (one.vx < 0 ? -90 : 90);
			spr.centerOrigin(); // cada dibujo es de un tamano: si no, al girar se va del sitio
			var low:Float = floor() - (one.kind == PlatformBoss.FLAME ? 4 : 8);
			centre(spr, one.x / 256 - (one.t < 1 ? 0 : one.vx / 256 * (1 - k)), Math.min(low, one.y / 256 - (one.t < 1 ? 0 : one.vy / 256 * (1 - k))));
		}
		for (i => spr in ring)
		{
			spr.visible = busy && i >= PlatformBoss.thrown(f) && i < PlatformBoss.circling(f);
			if (!spr.visible) continue;
			spr.animation.play(f.attack == PlatformBoss.ORBS ? 'orb${i % PLANETS.length}' : 'star${i % STARRY.length}');
			spr.centerOrigin();
			spr.angle = Std.int(f.t / 3) * 24;
			var at:Array<Int> = PlatformBoss.ringAt(f, i);
			centre(spr, at[0] / 256, at[1] / 256);
		}
		state.score.keep(f.hearts, f.life);
		if (words != null) drawWords(dt);
		if (!busy) drawSpark(f, 0, 0, false);
		if (frozen || f.act == PlatformBoss.GONE) return;

		var far:Float = Math.abs(f.x / 256 - lastX) + Math.abs(f.y / 256 - lastY);
		var x:Float = far > 24 ? f.x / 256 : FlxMath.lerp(lastX, f.x / 256, k), y:Float = far > 24 ? f.y / 256 : FlxMath.lerp(lastY, f.y / 256, k);
		var waiting:Bool = prop != null && !told && f.act <= PlatformBoss.MET; // en su sala, con el interruptor en alto
		var name:String = waiting ? 'lift' : look(f);
		if (waiting) prop.setPosition(PlatformState.fine(x - 16), floor() - 31 - 32);
		if (her.animation.name != name) her.animation.play(name);
		var turn:Int = whirl(f);
		her.flipX = turn > -1 ? turn == 2 : !f.right; // girando, manda la vuelta
		var flying:Bool = f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.CAPE;
		if (f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.STARS && f.t < PlatformBoss.BURST) x += f.t % 4 < 2 ? -1 : 1; // a punto de reventar
		if (f.act == PlatformBoss.REST && f.attack == PlatformBoss.CAPE && f.t < 40) x += f.t % 6 < 3 ? -1 : 1; // tira para soltarse
		if (f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.FINAL && f.t > PlatformBoss.CUT // lo sacude, y a punto de reventar
			&& (Lambda.exists(PlatformBoss.BUZZES, at -> f.t >= at && f.t < at + 40) || f.t > PlatformBoss.BOOM - 18)) x += f.t % 4 < 2 ? -1.5 : 1.5;
		if (busy) drawSpark(f, x, y, true);
		place(x, y);
		if (flying && f.t > 6)
		{
			shadow.visible = f.t <= PlatformBoss.LOCK || f.t % 4 < 2;
			shadow.setPosition(PlatformState.fine(x - 13), floor() - 4);
		}
		if (!busy) return;
		var lifting:Int = PlatformBoss.lifting(f);
		if (lifting > -1) held.animation.play(KINDS[lifting]);
		else if (f.act == PlatformBoss.WARN && (f.attack <= PlatformBoss.STARS || starry(f.attack))) held.animation.play(f.attack == PlatformBoss.FIRE ? 'flower' : f.attack == PlatformBoss.CAPE ? 'feather' : 'star');
		else return;
		held.visible = true;
		// sale de un salto y se queda encima; si lo tiene en las manos, pegado
		var hop:Float = f.act == PlatformBoss.WARN ? 1 - Math.pow(1 - Math.min(1, f.t / 10), 2) : 1, high:Float = lifting > -1 ? 40 : 44 + Math.sin(f.t / 5) * 1.5;
		centre(held, x, y - high * hop);
	}

	inline function centre(spr:FlxSprite, x:Float, y:Float)
		spr.setPosition(PlatformState.fine(x - spr.frameWidth / 2), PlatformState.fine(y - spr.frameHeight / 2));
}
