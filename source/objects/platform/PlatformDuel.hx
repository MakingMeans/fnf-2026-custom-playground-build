package objects.platform;

import backend.OverworldMusic;
import backend.Raymond;
import backend.platform.PlatformBoss;
import backend.platform.PlatformLevels;
import backend.platform.PlatformWorld;
import flixel.text.FlxText;
import shaders.ColorSwap;
import states.PlatformState;

/**
 * La pelea contra MariSAD en el Black Switch (27/12/2026, idea suya; docs/PLAN_MARISAD.md, docs/specs/platforming.md): lo que se ve y se oye. Las reglas estan en PlatformBoss.
 * BF llega al interruptor; ella se lo echa a la cabeza, lo tira, y a los lados caen dos pilares de la misma tierra del nivel: no es un cuarto, es ese sitio (el, 27/12/2026).
 * Vencida, vuelve a entrenar: los pilares se van, se va corriendo y el interruptor cae otra vez del cielo. Si pierde BF, se repite la pelea sin la escena.
 * Por la noche pidio para el Black Switch una sala aparte, sin las siluetas del boton y mas ancha (`boss.apart`): ella lo espera dentro con el interruptor en las manos, lo tira
 * hacia la explanada de despues, y los pilares tapan las dos puertas de la sala.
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
	static final KINDS:Array<String> = ['egg', 'pumpkin', 'key', 'ball', 'flame', 'star', 'mushroom', 'star'];
	static final CRUMBS:Array<FlxColor> = [0xFFF0F0F0, 0xFFF08028, 0xFFF0D060, 0xFFB0B0B8, 0xFFFFA030, 0xFFFFF060, 0xFFE04040, 0xFFFFF060];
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

	inline function fight():BossState return state.world.state.fight;

	/** Detras de BF: los pilares, su sombra y ella. */
	public function new(state:PlatformState)
	{
		this.state = state;
		boss = state.world.boss;
		var earth = state.cracked(POST_W, POST_H, false);
		for (i in 0...2)
		{
			var post:FlxSprite = new FlxSprite().loadGraphic(earth);
			post.antialiasing = false;
			post.visible = false;
			posts.push(post);
			state.add(post);
		}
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
		words = objects.UndertaleUI.text(0, 0, 170, '', FlxColor.WHITE, CENTER, 16);
		words.scrollFactor.set(1, 1); // va con ella, no con la pantalla
		words.setBorderStyle(OUTLINE, FlxColor.BLACK, 1);
		words.visible = false;
		state.add(words);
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
			var one:FlxSprite = item();
			shots.push(one);
			state.add(one);
		}
		for (i in 0...PlatformBoss.RING)
		{
			var one:FlxSprite = item();
			one.animation.play('star');
			ring.push(one);
			state.add(one);
		}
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
				else if (one.kind == PlatformBoss.STAR || one.kind == PlatformBoss.FLAME || one.kind == PlatformBoss.DROP) state.fx.burst(one.x / 256, one.y / 256, CRUMBS[one.kind], 5, 36);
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
				touhou('spark', 0.8);
				PlatformSounds.play('smw_boom', 0.9);
				PlatformSounds.play('smw_break_block', 0.7);
				state.shake(0.014, 0.45);
				if (ClientPrefs.data.flashing) state.cam.flash(0x88FFFFFF, 0.3);
				for (color in [0xFFFFF060, 0xFFFFFFFF, 0xFFFFA030]) state.fx.burst(x, y - 16, color, 16, 120);
				state.fx.dust(x, y - 10, 14, 0xFF606068, 60);
			case 'mushroom': PlatformSounds.play('smw_powerup_appears', 0.7);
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
				if (f.life == PlatformBoss.LIFE >> 1) quip('boss_half');
				if (f.life > 0) return;
				OverworldMusic.duck(0, 0.7);
				state.barsIn();
			case 'ouch':
				hurt = true;
				state.pose = 'oh';
				PlatformSounds.play('smw_pipe', 0.7); // lo que suena al encogerse en SMW
				state.shake(0.006, 0.14);
				quip('boss_got', 55);
			case 'beaten':
				hurt = false;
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
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.SPARK && f.t % 22 == 1):
				FlxG.sound.play(Paths.sound('danmaku/charge'), 0.45).pitch = 0.8 + f.t / PlatformBoss.CHARGE; // cada vez mas agudo
				if (f.t > PlatformBoss.CHARGE * 0.6) state.shake(0.003, 0.2);
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.BLAZE && f.t >= PlatformBoss.DASH_LOW && dusty % 3 == 0): // la estela de estrellas
				state.fx.burst(x + (f.right ? -14 : 14), y - 10, FlxG.random.bool() ? 0xFFFFF060 : 0xFF90D0FF, 3, 30);
			case PlatformBoss.ATTACK if (f.attack == PlatformBoss.DUST && dusty % 6 == 0):
				state.fx.burst(x, y - 16, 0xFFB0E0FF, 2, 40);
			case PlatformBoss.REST if (f.attack == PlatformBoss.SPARK && dusty % 9 == 0): smoke(x, y);
			case PlatformBoss.REST if (f.attack != PlatformBoss.SPARK && f.t % 32 == 8): // cansada: ahora
				state.fx.debris(x - 9, y - 34, 18, 0xFFA8E0FF, 2);
			case PlatformBoss.LOST if (dusty % 9 == 0): smoke(x, y);
			default:
		}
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
			if (on && told && PlatformLevels.count('mari_boss') > 0) quip('boss_retry'); // «back already?»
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

	/** Una frase suelta encima de ella, corta y sin parar nada (el, 28/12/2026). */
	function quip(key:String, chance:Float = 100)
	{
		var list:Array<RaymondLine> = lines(key);
		if (list.length < 1 || !FlxG.random.bool(chance)) return;
		words.text = list[FlxG.random.int(0, list.length - 1)].text;
		words.visible = true;
		wordsLeft = 1.8;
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
			say(PlatformLevels.count('mari_won') > 0 ? 'boss_start_score' : 'boss_start', slam); // le escuecen sus derrotas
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
			}, () -> flee(x));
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
			settle();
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
		}, settle);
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
	/** Su cuadro en este paso. */
	function look(f:BossState):String
		return switch (f.act)
		{
			case PlatformBoss.RUN | PlatformBoss.CHASE: 'run';
			case PlatformBoss.WARN: f.attack == PlatformBoss.BORROW || f.attack == PlatformBoss.SPARK ? 'lift' : 'idle';
			case PlatformBoss.ATTACK:
				switch (f.attack)
				{
					case PlatformBoss.BORROW: PlatformBoss.lifting(f) > -1 ? 'lift' : 'throw';
					case PlatformBoss.FIRE: Lambda.exists(PlatformBoss.SHOOTS, at -> f.t >= at && f.t < at + 14) ? 'redthrow' : 'red';
					case PlatformBoss.CAPE: f.t <= PlatformBoss.RISE ? 'soar' : f.t <= PlatformBoss.LOCK ? 'glide' : 'dive';
					case PlatformBoss.STARS: f.t < PlatformBoss.BURST ? 'puff' : 'front';
					case PlatformBoss.BLAZE: f.t < PlatformBoss.DASH_LOW ? 'duck' : 'glide';
					case PlatformBoss.DUST: f.t <= PlatformBoss.RISE ? 'soar' : f.y < boss.floor ? 'point' : 'fall';
					case PlatformBoss.RAY: 'point';
					default: 'carry';
				}
			case PlatformBoss.REST:
				switch (f.attack)
				{
					case PlatformBoss.FIRE: 'red';
					case PlatformBoss.CAPE: 'dive'; // clavada
					case PlatformBoss.SPARK: 'burnt';
					default: 'front';
				}
			case PlatformBoss.HIDE: 'hat';
			case PlatformBoss.LOST: 'burnt';
			default: 'idle';
		}

	/** `k`: lo que se lleva del paso siguiente. */
	public function draw(k:Float)
	{
		var f:BossState = fight(), s = state.world.state;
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
			spr.visible = one != null && one.kind != PlatformBoss.PILLAR && (one.kind != PlatformBoss.STAR || one.t < PlatformBoss.STAR_LIFE - 50 || one.t % 6 < 3);
			if (!spr.visible) continue;
			spr.animation.play(KINDS[one.kind]);
			spr.angle = one.kind == PlatformBoss.DROP ? one.t * 9 : one.kind > PlatformBoss.FLAME ? 0 : Std.int(one.t / 5) * (one.vx < 0 ? -90 : 90);
			spr.centerOrigin(); // cada dibujo es de un tamano: si no, al girar se va del sitio
			var low:Float = floor() - (one.kind == PlatformBoss.FLAME ? 4 : 8);
			centre(spr, one.x / 256 - (one.t < 1 ? 0 : one.vx / 256 * (1 - k)), Math.min(low, one.y / 256 - (one.t < 1 ? 0 : one.vy / 256 * (1 - k))));
		}
		var charging:Bool = busy && f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.SPARK;
		for (i => spr in ring)
		{
			spr.visible = charging;
			if (!charging) continue;
			var at:Array<Int> = PlatformBoss.ringAt(f, i);
			centre(spr, at[0] / 256, at[1] / 256);
		}
		state.score.keep(f.hearts, f.life);
		if (words != null && words.visible)
		{
			words.visible = (wordsLeft -= FlxG.elapsed) > 0;
			// sin salirse de la vista: con ella pegada a un borde, la frase se cortaba
			var left:Float = Math.max(state.viewX + 2, Math.min(state.viewX + backend.platform.PlatformCamera.VIEW_W - words.width - 2, her.x + her.width / 2 - words.width / 2));
			words.setPosition(PlatformState.fine(left), PlatformState.fine(her.y + 16 - words.height));
		}
		if (frozen || f.act == PlatformBoss.GONE) return;

		var far:Float = Math.abs(f.x / 256 - lastX) + Math.abs(f.y / 256 - lastY);
		var x:Float = far > 24 ? f.x / 256 : FlxMath.lerp(lastX, f.x / 256, k), y:Float = far > 24 ? f.y / 256 : FlxMath.lerp(lastY, f.y / 256, k);
		var waiting:Bool = prop != null && !told && f.act <= PlatformBoss.MET; // en su sala, con el interruptor en alto
		var name:String = waiting ? 'lift' : look(f);
		if (waiting) prop.setPosition(PlatformState.fine(x - 16), floor() - 31 - 32);
		if (her.animation.name != name) her.animation.play(name);
		her.flipX = !f.right;
		var flying:Bool = f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.CAPE;
		if (f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.STARS && f.t < PlatformBoss.BURST) x += f.t % 4 < 2 ? -1 : 1; // a punto de reventar
		if (f.act == PlatformBoss.REST && f.attack == PlatformBoss.CAPE && f.t < 40) x += f.t % 6 < 3 ? -1 : 1; // tira para soltarse
		place(x, y);
		if (flying && f.t > 6)
		{
			shadow.visible = f.t <= PlatformBoss.LOCK || f.t % 4 < 2;
			shadow.setPosition(PlatformState.fine(x - 13), floor() - 4);
		}
		if (!busy) return;
		var lifting:Int = PlatformBoss.lifting(f);
		if (lifting > -1) held.animation.play(KINDS[lifting]);
		else if (f.act == PlatformBoss.WARN && f.attack <= PlatformBoss.SPARK) held.animation.play(f.attack == PlatformBoss.FIRE ? 'flower' : f.attack == PlatformBoss.CAPE ? 'feather' : 'star');
		else return;
		held.visible = true;
		// sale de un salto y se queda encima; si lo tiene en las manos, pegado
		var hop:Float = f.act == PlatformBoss.WARN ? 1 - Math.pow(1 - Math.min(1, f.t / 10), 2) : 1, high:Float = lifting > -1 ? 40 : 44 + Math.sin(f.t / 5) * 1.5;
		centre(held, x, y - high * hop);
	}

	inline function centre(spr:FlxSprite, x:Float, y:Float)
		spr.setPosition(PlatformState.fine(x - spr.frameWidth / 2), PlatformState.fine(y - spr.frameHeight / 2));
}
