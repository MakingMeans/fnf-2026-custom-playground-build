package states.stages.objects;

import flixel.addons.display.FlxBackdrop;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Version minima de SkyParade (Prey, Vs Sonic.exe): badniks que cruzan el cielo entre las capas del fondo. La clase
 * del mod va compilada en el exe; de ella solo se conocen los nombres de sus campos, el sombreador ParadeShader
 * (texto GLSL en el exe -> shaders/prey-parade.frag: siluetas con niebla "haze", borde iluminado "rim" y
 * destello "flash") y estas tablas de dobles: por carril, rim y haze (190,40,110 / 34,0,14; 255,70,160 / 16,0,8;
 * 255,90,170 / 6,0,3), KIND_WEIGHTS 38/32/18/12 y 45/40/15 (que aqui se usan como peso de cada carril).
 * SUPOSICIONES (no hay datos): las capas detras de las que va cada carril, su altura, la velocidad y el ritmo de
 * salida; solo vuelan Badnik_1 y Badnik_2 (los de suelo/caja no). Con un rayo (strike) destellan y uno explota.
 * Empieza con el evento preyEvent "addbg" (como en el mod) y se para en el final.
 */
class PreySkyParade
{
	static inline final PATH:String = 'prey/enemies/';
	static inline final UNIT:Float = 3; // escala del fondo (la del mod: new SkyParade(..., 3))
	static final KINDS:Array<String> = ['Badnik_1', 'Badnik_2'];
	static final KIND_WEIGHTS:Array<Float> = [38, 32];
	static final LANE_WEIGHTS:Array<Float> = [45, 40, 15];
	// carril: capa (1-15) que queda justo detras, fila de la textura del fondo (768 de alto, x3, en y = -900) y
	// colores de ParadeShader. Del mas lejano al mas cercano. Capas y filas: suposicion (ver arriba).
	static final LANE_LAYERS:Array<Int> = [11, 8, 5];
	static final LANE_ROWS:Array<Float> = [262, 232, 204];
	static final LANE_RIMS:Array<Array<Float>> = [[190, 40, 110], [255, 70, 160], [255, 90, 170]];
	static final LANE_HAZES:Array<Array<Float>> = [[34, 0, 14], [16, 0, 8], [6, 0, 3]];

	public var lanes(default, null):Array<PreyParadeLane> = [];
	public var active:Bool = false;
	var play:PlayState;
	var bgVelocity:Int->Float;
	var spawnTimer:Float = 1;
	var booms:Array<FlxSprite> = [];

	/**
	 * @param bgVelocity  velocidad x de la capa N del fondo (bg1..bg15)
	 * @param layers      capas del fondo (bg1 delante ... bg15 detras) detras de las que va cada carril
	 */
	public function new(play:PlayState, layers:Array<FlxBackdrop>, bgVelocity:Int->Float, shadersOn:Bool)
	{
		this.play = play;
		this.bgVelocity = bgVelocity;
		for (i in 0...LANE_LAYERS.length)
		{
			var lane:PreyParadeLane = new PreyParadeLane(LANE_LAYERS[i], LANE_ROWS[i]);
			if (shadersOn)
			{
				lane.shader = play.createRuntimeShader('prey-parade');
				lane.shader.setFloatArray('haze', LANE_HAZES[i]);
				lane.shader.setFloatArray('rim', LANE_RIMS[i]);
				lane.shader.setFloat('rimAlpha', 0.85);
				lane.shader.setFloat('flash', 0);
				lane.shader.setFloatArray('flashColor', [255, 210, 235]);
			}
			else
			{
				var haze:Array<Float> = LANE_HAZES[i];
				lane.tint = FlxColor.fromRGB(Std.int(haze[0] * 2), Std.int(haze[1] * 2), Std.int(haze[2] * 2));
			}
			var target:FlxBackdrop = layers[lane.layer - 1];
			var index:Int = target != null ? play.members.indexOf(target) : -1;
			play.insert(index >= 0 ? index + 1 : play.members.length, lane.group);
			lane.group.visible = false;
			lanes.push(lane);
		}
		for (kind in KINDS) Paths.getSparrowAtlas(PATH + kind);
		Paths.getSparrowAtlas(PATH + 'Explosion');
	}

	public function setVisible(value:Bool)
	{
		for (lane in lanes) lane.group.visible = value;
	}

	public function update(elapsed:Float)
	{
		for (lane in lanes)
		{
			if (lane.flash > 0)
			{
				lane.flash = Math.max(0, lane.flash - elapsed * 2.5);
				if (lane.shader != null) lane.shader.setFloat('flash', lane.flash);
			}
			for (spr in lane.group.members)
			{
				if (spr == null || !spr.alive) continue;
				// muy a la izquierda de lo que se ve de su capa: fuera
				if (spr.x + spr.width < play.camGame.scroll.x * spr.scrollFactor.x + FlxG.width / 2 - FlxG.width / (2 * play.camGame.zoom) - 400) spr.kill();
			}
		}
		for (boom in booms.copy())
			if (boom.animation.finished)
			{
				booms.remove(boom);
				play.remove(boom, true);
				boom.destroy();
			}

		if (!active) return;
		spawnTimer -= elapsed;
		if (spawnTimer <= 0)
		{
			spawnTimer = FlxG.random.float(0.9, 2.2);
			spawn(lanes[FlxG.random.weightedPick(LANE_WEIGHTS)]);
		}
	}

	function spawn(lane:PreyParadeLane)
	{
		var kind:String = KINDS[FlxG.random.weightedPick(KIND_WEIGHTS)];
		var spr:FlxSprite = lane.group.recycle(FlxSprite);
		spr.frames = Paths.getSparrowAtlas(PATH + kind);
		spr.animation.addByPrefix('fly', kind, 10, true);
		spr.animation.play('fly', true);
		spr.scale.set(UNIT, UNIT);
		spr.updateHitbox();
		spr.antialiasing = false;
		spr.flipX = false;
		spr.scrollFactor.set(0.2, 0.6);
		spr.shader = lane.shader;
		spr.color = lane.shader == null ? lane.tint : FlxColor.WHITE;
		// entra por la derecha de lo que se ve de su capa y va algo mas despacio que ella (vuela junto a Sonic)
		spr.x = play.camGame.scroll.x * 0.2 + FlxG.width / 2 + FlxG.width / (2 * play.camGame.zoom) + FlxG.random.float(20, 220);
		spr.y = -900 + lane.row * UNIT - spr.height / 2 + FlxG.random.float(-20, 20);
		spr.velocity.x = bgVelocity(lane.layer) * FlxG.random.float(0.35, 0.6);
		spr.velocity.y = 0;
	}

	/** Un rayo: todos destellan y uno de los que se ven explota. */
	public function strike()
	{
		for (lane in lanes)
		{
			lane.flash = 1;
			if (lane.shader != null) lane.shader.setFloat('flash', 1);
		}
		var alive:Array<{lane:PreyParadeLane, spr:FlxSprite}> = [];
		for (lane in lanes)
			for (spr in lane.group.members)
				if (spr != null && spr.alive) alive.push({lane: lane, spr: spr});
		if (alive.length == 0) return;
		var pick = alive[FlxG.random.int(0, alive.length - 1)];
		var boom:FlxSprite = new FlxSprite(pick.spr.x + pick.spr.width / 2, pick.spr.y + pick.spr.height / 2);
		boom.frames = Paths.getSparrowAtlas(PATH + 'Explosion');
		boom.animation.addByPrefix('boom', 'Explosion', 12.5, false);
		boom.animation.play('boom', true);
		boom.scale.set(UNIT, UNIT);
		boom.updateHitbox();
		boom.x -= boom.width / 2;
		boom.y -= boom.height / 2;
		boom.antialiasing = false;
		boom.scrollFactor.set(0.2, 0.6);
		boom.velocity.x = pick.spr.velocity.x;
		boom.shader = pick.lane.shader;
		var index:Int = play.members.indexOf(pick.lane.group);
		play.insert(index + 1, boom);
		booms.push(boom);
		pick.spr.kill();
	}

	/** Cambio de velocidad del fondo: los que ya vuelan se adaptan. */
	public function rescale(ratio:Float)
	{
		for (lane in lanes)
			for (spr in lane.group.members)
				if (spr != null) spr.velocity.x *= ratio;
	}
}

class PreyParadeLane
{
	public var layer:Int;
	public var row:Float;
	public var group:FlxTypedGroup<FlxSprite> = new FlxTypedGroup<FlxSprite>();
	public var shader:ErrorHandledRuntimeShader;
	public var tint:FlxColor = FlxColor.WHITE;
	public var flash:Float = 0;

	public function new(layer:Int, row:Float)
	{
		this.layer = layer;
		this.row = row;
	}
}
