package objects;

import flixel.group.FlxGroup;

private typedef Petal =
{
	x:Float, y:Float, size:Float, fall:Float, sway:Float, turn:Float, alpha:Float
}

/**
 * La noche de la portada (TitleState), el menu principal y los logros: cielo, luna tras los montes, circulo magico, rama de cerezo
 * y petalos. El arte sale de tools/build_menu_art.py. Las tres pantallas pasan de una a otra sin fundido: los petalos, el circulo
 * y el encuadre son estaticos, asi que la siguiente los pinta donde los dejo la anterior.
 */
class NightScene extends FlxGroup
{
	/** Lo que baja la camara en la intro: las estrellas que tiene el cielo encima de la portada (tres pantallas). */
	public static inline var SKY:Float = 2160;
	/** Centro de la luna en la portada. */
	public static inline var MOON_X:Float = 880;
	public static inline var MOON_Y:Float = 320;
	/** Lo que se aparta la luna con `aside`: queda detras de la carta de los logros. */
	public static inline var ASIDE:Float = 88;
	/**
	 * El compas de freakyMenu (medido nota a nota): 154 golpes por minuto desde el milisegundo 0. El golpe 1 abre la primera frase tras dos
	 * y pico de entrada (1,169 s); cada frase son 12 golpes (4,675 s), con cambio de acorde en el 1, el 4, el 7 y el 10.
	 */
	public static inline var BEAT:Float = 60000 / 154;
	public static inline var PHRASE:Int = 12;
	static inline var BAR:Int = 3;

	static var petals:Array<Petal> = null;
	static var clock:Float = 0;
	/** 0 = la portada; 1 = un menu: velo oscuro a la izquierda, luna apagada y circulo encendido. Se mueve solo hacia `menu`. */
	static var view:Float = 0;
	/** 1 = la luna y la rama apartadas a la derecha, para la lista ancha de los logros. Se mueve sola hacia `aside`. */
	static var shift:Float = 0;

	/** Hacia donde va el encuadre: true en los menus. */
	public var menu:Bool;
	/** Aparta la luna y la rama a la derecha (los logros). */
	public var aside:Bool;
	/** 0 = la camara en las estrellas; 1 = en la portada. */
	public var descent:Float = 1;
	/** 0 = la luna escondida tras los montes; 1 = en su sitio. */
	public var moonrise:Float = 1;
	/** 0 = la rama fuera de la pantalla; 1 = en su sitio. */
	public var bloom:Float = 1;
	/** Cuanto se ve el circulo magico en la portada. */
	public var magic:Float = 1;
	/** Cuantos petalos caen (0 a 1). */
	public var falling:Float = 1;
	/** Racha de viento (0 = brisa): se apaga sola. */
	public static var gust:Float = 0;

	/** Entre el circulo y el suelo: aqui van las visiones del menu. */
	public var inside:FlxGroup;

	var sky:FlxSprite;
	var moon:FlxSprite;
	var hills:FlxSprite;
	var ring:FlxSprite;
	var ground:FlxSprite;
	var branch:FlxSprite;
	var veil:FlxSprite;
	var sprites:Array<FlxSprite> = [];
	var lastDescent:Float = 1;

	public function new(menu:Bool, aside:Bool = false)
	{
		super();
		this.menu = menu;
		this.aside = aside;

		sky = layer('sky', 0);
		moon = layer('moon', 0);
		hills = layer('hills', 0);
		ring = layer('ring', 0);
		add(inside = new FlxGroup());
		ground = layer('ground', 0);
		branch = layer('branch', 0);

		if (petals == null)
		{
			petals = [];
			for (i in 0...70)
				petals.push({
					x: FlxG.random.float(0, 1400), y: FlxG.random.float(-20, 740), size: FlxG.random.float(0.26, 0.72), fall: FlxG.random.float(26, 72),
					sway: FlxG.random.float(0.6, 2.1), turn: FlxG.random.float(0, 6.28), alpha: FlxG.random.float(0.5, 1)
				});
		}
		for (i in 0...(ClientPrefs.data.lowQuality ? 28 : petals.length)) sprites.push(layer('petal', 0));
		veil = layer('veil', 0);
		place();
	}

	function layer(name:String, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(0, y).loadGraphic(Paths.image('nightmenu/$name'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.moves = false;
		add(spr);
		return spr;
	}

	/** Un menu abierto desde fuera (no desde la portada): el encuadre ya esta puesto. */
	public static function snapToMenu()
	{
		view = 1;
		shift = 0;
	}

	/** El golpe de freakyMenu que suena en el milisegundo `ms`, con el retraso de audio que el jugador puso en las opciones. */
	public static function beatAt(ms:Float):Float
		return (ms - ClientPrefs.data.noteOffset) / BEAT - 2;

	/** 1 al empezar cada compas de la musica del menu (3 golpes) y cae hasta 0. Solo va a ritmo con freakyMenu. */
	public static function pulse():Float
	{
		if (FlxG.sound.music == null) return 0;
		var beat:Float = beatAt(FlxG.sound.music.time) - 1;
		return beat < 0 ? 0 : Math.pow(1 - (beat / BAR) % 1, 3);
	}

	override function update(elapsed:Float)
	{
		clock += elapsed;
		view = menu ? Math.min(1, view + elapsed * 1.6) : Math.max(0, view - elapsed * 1.6);
		shift = aside ? Math.min(1, shift + elapsed * 1.6) : Math.max(0, shift - elapsed * 1.6);
		gust *= Math.exp(-elapsed * 1.5);
		// al caer la camara, los petalos se quedan atras: suben (si salta de golpe, no)
		var drop:Float = (descent - lastDescent) * SKY * 0.6;
		if (Math.abs(drop) > 60) drop = 0;
		lastDescent = descent;

		for (p in petals)
		{
			var wind:Float = 1 + gust * 9;
			p.turn += elapsed * p.sway * (1 + gust * 2);
			p.y += p.fall * elapsed * (1 + gust * 1.2) - drop * (0.6 + p.size);
			if (p.y < -40)
			{
				p.x = FlxG.random.float(0, 1400);
				p.y = 745;
			}
			p.x -= (p.fall * 0.75 * wind + Math.sin(clock * p.sway + p.turn) * 24) * elapsed;
			if (p.y > 750 || p.x < -30)
			{
				// con viento entran por la derecha; si no, por arriba
				if (FlxG.random.float() < Math.min(0.85, gust))
				{
					p.x = FlxG.random.float(1300, 1500);
					p.y = FlxG.random.float(-60, 600);
				}
				else
				{
					p.x = FlxG.random.float(120, 1500);
					p.y = -24;
				}
			}
		}
		place();
		super.update(elapsed);
	}

	/** Coloca todas las capas segun el encuadre y el momento. */
	public function place()
	{
		var v:Float = FlxEase.cubeInOut(view);
		var side:Float = FlxEase.cubeInOut(shift) * ASIDE;
		var up:Float = 1 - descent; // lo que falta por bajar
		var beat:Float = pulse();

		sky.y = -SKY * descent;
		// la luna esta mas lejos que los montes: se mueve menos y asoma antes
		moon.setPosition(MOON_X + side - 380, MOON_Y - 380 + 470 * (1 - moonrise) + 700 * up + Math.sin(clock * 0.4) * 2);
		moon.alpha = FlxMath.lerp(1, 0.5, v);
		hills.y = 460 + SKY * 0.95 * up;
		ring.setPosition(MOON_X + side - 310, MOON_Y - 310 + SKY * up);
		ring.angle = clock * 7;
		ring.alpha = magic * FlxMath.lerp(0.3, 0.62, v) * (0.85 + beat * 0.15);
		ring.scale.set(1, 1);
		ring.scale.scale(FlxMath.lerp(0.9, 1, v) + beat * 0.008);
		ring.visible = magic > 0.01;
		ground.y = 550 + SKY * 1.15 * up;
		branch.setPosition(64 * v + side * 3 + Math.sin(clock * 0.55) * 4, -30 - 112 * v - 440 * (1 - bloom) + Math.sin(clock * 0.8) * 3);
		branch.visible = bloom > 0.01;
		veil.alpha = v;
		veil.visible = v > 0;

		for (i => spr in sprites)
		{
			var p:Petal = petals[i];
			spr.visible = i < sprites.length * falling;
			if (!spr.visible) continue;
			spr.setPosition(p.x - 20, p.y - 20);
			spr.angle = p.turn * 57.3;
			spr.scale.set(p.size, p.size * (0.4 + 0.5 * Math.abs(Math.sin(p.turn * 1.3))));
			spr.alpha = p.alpha;
		}
	}
}