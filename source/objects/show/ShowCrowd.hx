package objects.show;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxRandom;

/** Uno del publico: sus dos posturas (y sus espejos), su ritmo y por donde va. */
class ShowFan extends FlxSprite
{
	/** Pies en `y`; en que beat va; cuantos hace por segundo; lo que tarda en contagiarse de un aplauso. */
	public var homeY:Float;
	public var beat:Float;
	public var pace:Float;
	public var delay:Float;
	/** Sus ocho beats: 0 y 1, sus posturas; 2 y 3, las mismas del reves. */
	public var steps:Array<Int>;
	/** Lo que hace al animarse: solo dos beats. */
	public var wild:Array<Int>;
	public var body:String;
	var shown:Int = -1;

	public function show(step:Int)
	{
		if (step == shown) return;
		shown = step;
		animation.frameName = '${body}_${step % 2}0000';
		flipX = step > 1;
	}
}

/**
 * El publico del teatro de W14: tres filas de Toads y Koopas (las hojas que mando el), cada uno a lo suyo y sin parar nunca (el, 28/12/2026). Nadie va a la vez: cada cual tiene su desfase, su ritmo
 * y su orden de posturas. Van mas tranquilos mientras se dibuja (`calm`) y saltan con `cheer`, que se contagia de uno a otro. Todos salen de un solo atlas, asi que se pintan de una vez.
 */
class ShowCrowd extends FlxTypedGroup<FlxSprite>
{
	static inline final TOP:Int = 124;
	/** Lo que ocupa cada butaca, y donde van los pies y el asiento dentro de su fila. */
	static inline final SEAT:Int = 22;
	static inline final FEET:Int = 38;
	static inline final CUSHION:Int = 25;
	static inline final SEATS:Int = 21;
	/** De atras a delante: la altura, la luz que le llega y lo corrida que esta. */
	static final ROWS:Array<{y:Int, light:Float, shift:Int}> = [{y: 0, light: 0.34, shift: 7}, {y: 14, light: 0.56, shift: 15}, {y: 30, light: 0.86, shift: 0}];
	static final BODIES:Array<String> = ['toad_r', 'koopa_g', 'toad_b', 'koopa_y', 'toad_g', 'koopa_r', 'toad_y', 'koopa_b'];
	static final TOAD_STEPS:Array<Array<Int>> = [[0, 0, 1, 1, 0, 0, 3, 3], [1, 3, 1, 3, 0, 0, 0, 0], [0, 0, 0, 1, 0, 0, 0, 3], [1, 1, 0, 1, 1, 0, 3, 0]];
	static final KOOPA_STEPS:Array<Array<Int>> = [[0, 2, 0, 2, 0, 2, 0, 2], [0, 2, 0, 2, 1, 1, 3, 3], [1, 1, 0, 2, 3, 3, 0, 2], [0, 0, 2, 2, 0, 2, 0, 2]];
	/** Beats por segundo de cada cual, y por cuanto se multiplican dibujando y al animarse. */
	static inline final PACE:Float = 1.5;
	static inline final CALM:Float = 0.7;
	static inline final WILD:Float = 2.1;
	/** Lo que tarda en contagiarse el ultimo. */
	static inline final SPREAD:Float = 0.3;

	/** Mas tranquilos: hay una hoja delante. */
	public var calm:Bool = false;

	var fans:Array<ShowFan> = [];
	var rows:Array<Array<FlxSprite>> = [];
	var cheerLeft:Float = 0;
	var cheerAge:Float = 0;

	public function new()
	{
		super();
		var frames = Paths.getSparrowAtlas('raymond/show/crowd');
		var random:FlxRandom = new FlxRandom(14);
		for (r => row in ROWS)
		{
			var all:Array<FlxSprite> = [];
			var seats:FlxSprite = new FlxSprite();
			seats.frames = frames;
			seats.animation.frameName = 'seats0000';
			seats.updateHitbox();
			seats.setPosition(row.shift - SEAT, TOP + row.y + CUSHION);
			all.push(seats);
			for (i in 0...SEATS)
			{
				var body:String = BODIES[(i + 7 + r * 3) % BODIES.length];
				var toad:Bool = body.charAt(0) == 't';
				var fan:ShowFan = new ShowFan();
				fan.frames = frames;
				fan.body = body;
				fan.steps = random.getObject(toad ? TOAD_STEPS : KOOPA_STEPS);
				fan.wild = toad ? [1, 3] : [0, 2];
				fan.beat = random.float(0, 8);
				fan.pace = PACE * random.float(0.84, 1.2);
				fan.delay = random.float(0, SPREAD);
				fan.show(fan.steps[Std.int(fan.beat)]);
				fan.updateHitbox();
				fan.homeY = TOP + row.y + FEET - fan.height;
				fan.setPosition((i - 1) * SEAT + row.shift + 1, fan.homeY);
				fans.push(fan);
				all.push(fan);
			}
			for (spr in all)
			{
				spr.antialiasing = false;
				spr.active = false; // los mueve este grupo
				add(spr);
			}
			rows.push(all);
		}
		dim(0.55);
	}

	/** Se animan esos segundos. */
	public function cheer(seconds:Float)
	{
		if (cheerLeft <= 0) cheerAge = 0;
		cheerLeft = Math.max(cheerLeft, seconds);
	}

	/** Mas claros (1) o mas oscuros; los de atras, siempre menos. */
	public function dim(k:Float)
		for (r => row in ROWS)
		{
			var light:Float = row.light * k, haze:Float = (1 - row.light) * k;
			for (spr in rows[r]) spr.setColorTransform(light, light, light, 1, Std.int(3 + 20 * haze), Std.int(2 + 10 * haze), Std.int(7 + 34 * haze));
		}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		cheerAge += elapsed;
		cheerLeft = Math.max(-SPREAD, cheerLeft - elapsed);
		for (fan in fans)
		{
			var wild:Bool = cheerLeft > -fan.delay && cheerAge >= fan.delay;
			fan.beat = (fan.beat + elapsed * fan.pace * (wild ? WILD : calm ? CALM : 1)) % 8;
			var at:Int = Std.int(fan.beat);
			var k:Float = fan.beat - at;
			fan.show(wild ? fan.wild[at % 2] : fan.steps[at]);
			// un botecito de un pixel en cada beat; animados, un salto
			fan.y = fan.homeY - (wild ? Math.round(16 * k * (1 - k)) : k < 0.5 ? 1 : 0);
		}
	}
}
