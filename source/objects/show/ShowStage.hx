package objects.show;

import flixel.group.FlxGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import openfl.display.BlendMode;

/** Quien sale en la sala: sus posturas, de pie en `cx`, `feet` (en pixeles de la sala). */
class ShowActor extends FlxSprite
{
	public var cx:Float;
	public var feet:Float;
	public var pose(default, null):String = '';
	/** Lo que lleva de un salto, y lo alto que es. */
	var hopTime:Float = -1;
	var hopHeight:Float = 0;
	var hopLeft:Int = 0;
	static inline final HOP:Float = 0.32;

	public function new(atlas:String, cx:Float, feet:Float, pose:String)
	{
		super();
		frames = Paths.getSparrowAtlas(atlas);
		antialiasing = false;
		this.cx = cx;
		this.feet = feet;
		look(pose);
	}

	public function look(pose:String)
	{
		if (pose == '' || this.pose == pose || frames.getByName(pose + '0000') == null) return;
		this.pose = pose;
		animation.frameName = pose + '0000';
		updateHitbox();
		settle();
	}

	/** Da saltos en el sitio. */
	public function hop(height:Float = 8, times:Int = 1)
	{
		hopHeight = height;
		hopLeft = times;
		hopTime = 0;
	}

	public function settle()
	{
		var k:Float = hopTime < 0 ? 0 : hopTime / HOP;
		setPosition(Math.round(cx - width / 2), Math.round(feet - height - hopHeight * 4 * k * (1 - k)));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (hopTime >= 0)
		{
			hopTime += elapsed;
			if (hopTime >= HOP) hopTime = --hopLeft > 0 ? hopTime - HOP : -1;
		}
		settle();
	}
}

/**
 * La sala del encuentro de W14, hecha teatro (28/12/2026; docs/PLAN_DIBUJO_MARISAD.md): Buggy a la izquierda, bebiendo de la capsula por la cuerda; la capsula con BF; el centro,
 * libre para la hoja, y ellas a la derecha, en su tarima. Mide 427 x 240 y la camara va a x3; las medidas son las de `tools/build_show.py`, que hace los dibujos.
 */
class ShowStage extends FlxGroup
{
	static inline final DIR:String = 'raymond/show';
	public static inline final FLOOR:Int = 208;
	/** El centro de la capsula y su tapa. */
	static inline final CX:Int = 113;
	static inline final LID:Int = FLOOR - 62;
	/** Lo vacio que traen sus dibujos por debajo de los pies: sin contarlo, en el suelo se le veia flotando (el usuario, 29/12/2026). */
	static inline final BF_SOLE:Int = 2;
	/** El contorno del suelo, que con lo oscuro que tiene detras no se ve: se pisa la piedra clara. */
	static inline final EDGE:Int = 2;
	static inline final FEET:Int = FLOOR - 11 + BF_SOLE;
	/** La tarima, y donde esta cada una. */
	static inline final DAIS:Int = 176;
	public static inline final HER_X:Int = 326;
	static inline final RAYMOND_X:Int = 366;
	/** Donde tiene Buggy la oreja en cada dibujo: la cabeza gira sobre ella. */
	static final EAR:Map<String, Array<Int>> = ['s0' => [22, 46], 's1' => [26, 54], 's2' => [25, 67], 'p0' => [26, 42], 'p1' => [26, 54], 'p2' => [25, 67]];
	static final BUGGY_AT:Array<Int> = [12, 121];
	/** Por donde le entra la cuerda. */
	static final MOUTHS:Map<String, Array<Int>> = ['0' => [62, 146], '1' => [56, 143]];
	/** El Star Power que va por la cuerda en cada fallo: cada cuanto sale una estrella y lo que tarda en llegar. */
	static inline final SIP_EVERY:Float = 0.11;
	static inline final SIP_TIME:Float = 0.5;

	public static final LIGHTS:Map<String, FlxColor> = ['purple' => 0xFFB048FF, 'blue' => 0xFF40A8FF, 'green' => 0xFF48F06E, 'yellow' => 0xFFFFDC40, 'pink' => 0xFFFF48B0];

	public var her(default, null):ShowActor;
	public var raymond(default, null):ShowActor;
	public var bf(default, null):ShowActor;
	public var buggy(default, null):FlxSprite;
	/** Lo oscuro de toda la sala: 1, a oscuras. */
	public var dark(default, null):FlxSprite;
	/** Lo llena que esta la capsula, de 0 a 1. */
	public var level:Float = 1;
	/** La sala tiembla: pixeles. */
	public var shake:Float = 0;

	public var crowd(default, null):ShowCrowd;
	var clock:Float = 0;
	var beams:Map<String, FlxSprite> = new Map();
	var inside:FlxSprite;
	var fill:FlxSprite;
	var tube:FlxSprite;
	var ropes:Map<String, FlxSprite> = new Map();
	var rope:String = 'dark';
	/** Las estrellas sueltas. */
	var bits:FlxTypedGroup<FlxSprite>;
	/** Las que van por la cuerda. */
	var sips:Array<{spr:FlxSprite, time:Float, drunk:Bool}> = [];
	var gulped:Void->Void;
	var drained:Void->Void;
	var buggyPose:String = 's1';
	var spew:Float = 0;
	/** De lado, al llevarse la capsula. */
	var capsuleTurn:Float = 0;
	var capsuleX:Float = 0;
	var capsuleY:Float = 0;

	public function new()
	{
		super();
		image('hall_back');
		add(crowd = new ShowCrowd());
		image('hall_front');
		add(her = new ShowActor(backend.platform.PlatformLevels.dressed('$DIR/marisad'), HER_X, DAIS, 'front'));
		add(raymond = new ShowActor('$DIR/pieces', RAYMOND_X, DAIS, 'raymond_front'));
		her.flipX = raymond.flipX = true;
		add(buggy = new FlxSprite());
		buggy.frames = Paths.getSparrowAtlas('$DIR/pieces');
		buggy.antialiasing = false;
		add(inside = part('inside', CX - 22, LID + 6));
		add(fill = new FlxSprite().makeGraphic(1, 1, 0xFFFFE14D));
		fill.alpha = 0.35;
		add(bf = new ShowActor('$DIR/pieces', CX, FEET, 'bf_oh'));
		add(tube = part('tube', CX - 24, LID));
		for (name in ['dark', '0', '1', 'loose']) ropes.set(name, image('rope_$name'));
		add(bits = new FlxTypedGroup<FlxSprite>());
		for (name in ['left', 'right', 'centre'])
		{
			var beam:FlxSprite = image('beam_$name');
			beam.alpha = 0;
			beams.set(name, beam);
		}
		add(part('lamp', 170, 15));
		add(part('lamp', 262, 15));
		add(dark = new FlxSprite().makeGraphic(1, 1, 0xFF04040C));
		dark.scale.set(480, 340);
		dark.updateHitbox();
		dark.setPosition(-20, -20);
		pose('s1', false);
		buggy.visible = false;
		light('blue');
	}

	function image(name:String, x:Float = 0, y:Float = 0):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$DIR/$name'));
		spr.antialiasing = false;
		add(spr);
		return spr;
	}

	function part(name:String, x:Float = 0, y:Float = 0):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas('$DIR/pieces');
		spr.animation.frameName = name + '0000';
		spr.updateHitbox();
		spr.antialiasing = false;
		return spr;
	}

	// ------------------------------------------------------------------ luces

	/** Los focos de ese color, y cuales estan encendidos. */
	public function light(color:String, ?on:Array<String>)
	{
		for (name => beam in beams)
		{
			beam.color = LIGHTS.get(color);
			if (on != null) beam.alpha = on.contains(name) ? 1 : 0;
		}
	}

	// ------------------------------------------------------------------ Buggy y la cuerda

	/** 's' con su cara de siempre, 'p' podrido; 0 cerrada, 1 abierta, 2 del todo. `tied`: la cuerda le sigue la boca. */
	public function pose(name:String, tied:Bool = true)
	{
		buggyPose = name;
		buggy.animation.frameName = 'buggy_${name}0000';
		buggy.updateHitbox();
		placeBuggy();
		if (tied) tie(name.charAt(1) == '0' ? '0' : '1');
	}

	public var buggyX:Float = 0;
	public var buggyY:Float = 0;

	function placeBuggy()
	{
		var ear:Array<Int> = EAR.get(buggyPose);
		buggy.setPosition(BUGGY_AT[0] - ear[0] + buggyX, BUGGY_AT[1] - ear[1] + buggyY);
	}

	/** Que cuerda se ve: 'dark' (se pierde en lo oscuro), '0' y '1' (hasta su boca), 'loose' (en el suelo) o '' (ninguna). */
	public function tie(name:String)
	{
		rope = name;
		for (key => spr in ropes) spr.visible = key == name;
	}

	/** Bebe `count` estrellas: salen de la capsula y van por la cuerda. `gulp`, con cada una que traga; `then`, al acabar. */
	public function drain(count:Int, gulp:Void->Void, then:Void->Void)
	{
		gulped = gulp;
		drained = then;
		pose('s1');
		for (i in 0...count)
		{
			var spr:FlxSprite = part('star${i % 4 + 1}');
			spr.scale.set(0.75, 0.75);
			spr.visible = false;
			bits.add(spr);
			sips.push({spr: spr, time: -i * SIP_EVERY, drunk: false});
		}
	}

	/** Un punto de la cuerda, de la capsula (0) a su boca (1): el mismo arco de tools/build_show.py. */
	static function along(t:Float, mouth:Array<Int>):Array<Float>
	{
		var u:Float = 1 - t;
		var a:Float = u * u * u, b:Float = 3 * u * u * t, c:Float = 3 * u * t * t, d:Float = t * t * t;
		return [a * CX + b * (CX - 4) + c * (CX - 26) + d * mouth[0], a * (LID - 9) + b * (LID - 34) + c * (LID + 10) + d * mouth[1]];
	}

	function updateSips(elapsed:Float)
	{
		if (sips.length < 1) return;
		for (sip in sips)
		{
			sip.time += elapsed;
			sip.spr.visible = sip.time >= 0;
			var at:Array<Float> = along(Math.max(0, Math.min(1, sip.time / SIP_TIME)), MOUTHS.get('1'));
			sip.spr.setPosition(Math.round(at[0] - sip.spr.width / 2), Math.round(at[1] - sip.spr.height / 2));
			if (sip.time < SIP_TIME || sip.drunk) continue;
			sip.drunk = true;
			sip.spr.visible = false;
			bits.remove(sip.spr, true);
			sip.spr.destroy();
			if (gulped != null) gulped();
		}
		sips = sips.filter(sip -> !sip.drunk);
		if (sips.length > 0) return;
		pose('s0'); // cierra la boca y se lo traga
		var then:Void->Void = drained;
		drained = null;
		if (then != null) then();
	}

	/** Se le sale todo por la boca, durante esos segundos. */
	public function overflow(seconds:Float)
		spew = seconds;

	function updateSpew(elapsed:Float)
	{
		if (spew <= 0) return;
		var before:Int = Std.int(spew * 45);
		spew -= elapsed;
		for (i in Std.int(Math.max(0, spew * 45))...before)
		{
			var spr:FlxSprite = part('star${FlxG.random.int(1, 4)}');
			spr.setPosition(buggy.x + 44, buggy.y + 78);
			spr.velocity.set(FlxG.random.float(60, 330), FlxG.random.float(-230, 40));
			spr.acceleration.y = 210;
			spr.angularVelocity = FlxG.random.float(-240, 240);
			bits.add(spr);
		}
	}

	// ------------------------------------------------------------------ la capsula

	/** Revienta: los cristales y las dos tapas, por los aires, y BF, de pie en el suelo. */
	public function burst()
	{
		inside.visible = fill.visible = tube.visible = false;
		tie('');
		for (i in 0...34)
		{
			var spr:FlxSprite = part('shard${i % 3 + 1}', CX + FlxG.random.float(-22, 18), FlxG.random.float(LID + 6, FLOOR - 12));
			spr.velocity.set((spr.x - CX) * FlxG.random.float(3, 9), FlxG.random.float(-220, -40));
			spr.acceleration.y = 520;
			spr.angularVelocity = FlxG.random.float(-500, 500);
			bits.add(spr);
		}
		for (side in [-1, 1])
		{
			var bar:FlxSprite = part('bar', CX - 24, side < 0 ? LID : FLOOR - 14);
			bar.velocity.set(side * 70 + 60, side < 0 ? -230 : -150);
			bar.acceleration.y = 520;
			bar.angularVelocity = side * 300;
			bits.add(bar);
		}
		bf.cx = CX + 14;
		bf.feet = FLOOR + BF_SOLE + EDGE;
		bf.look('bf_victory');
	}

	/** Buggy se lleva la capsula por delante: de 0 a 1. */
	public function knock(k:Float)
	{
		capsuleTurn = 14 * k;
		capsuleX = 70 * k;
		capsuleY = -16 * k;
	}

	/** Todo lo de la capsula, girado sobre su base. */
	function placeCapsule()
	{
		var h:Float = 50 * Math.max(0, Math.min(1, level));
		fill.setGraphicSize(42, Std.int(Math.max(1, h)));
		fill.updateHitbox();
		fill.setPosition(CX - 21, LID + 56 - h);
		inside.setPosition(CX - 22, LID + 6);
		tube.setPosition(CX - 24, LID);
		if (capsuleTurn == 0) return;
		fill.visible = false;
		var angle:Float = capsuleTurn * Math.PI / 180;
		for (spr in [inside, tube, bf])
		{
			var dx:Float = spr.x + spr.width / 2 - CX, dy:Float = spr.y + spr.height / 2 - FLOOR;
			spr.angle = capsuleTurn;
			spr.x = CX + dx * Math.cos(angle) - dy * Math.sin(angle) - spr.width / 2 + capsuleX;
			spr.y = FLOOR + dx * Math.sin(angle) + dy * Math.cos(angle) - spr.height / 2 + capsuleY;
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		clock += elapsed;
		updateSips(elapsed);
		updateSpew(elapsed);
		placeBuggy();
		if (sips.length > 0) buggy.x += Std.int(clock * 14) % 2; // tira de la cuerda
		placeCapsule();
		var over:Array<FlxSprite> = bits.members.filter(spr -> spr != null && spr.y > 330);
		for (spr in over)
		{
			bits.remove(spr, true);
			spr.destroy();
		}
	}
}
