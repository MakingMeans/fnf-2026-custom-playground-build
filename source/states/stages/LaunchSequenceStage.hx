package states.stages;

import backend.CardLife;
import flixel.util.FlxDestroyUtil;
import objects.PerspectiveSkewSprite;

/**
 * Launch Sequence (Evil B01-K1LL3R, mod de FPS Plus; tools/ports/evil_bk.py): BK ensaya solo en el garaje del Dr. Einhoff,
 * delante de un muneco de BF (data/stages/BkGarageSolo.hxc y scripts/LaunchSequenceRScript.hxc).
 *  - BK es el jugador, en el sitio del rival; sin rival a la vista y con las flechas en el centro.
 *  - Paredes, suelo y techo, en perspectiva: lo de lejos va a 0,8 y lo de cerca a 1,2.
 *  - De la casa (W5, 23/12/2026): BK se calienta. Un fallo sube el calor 12, un SHIT 8 y un BAD 4; un SICK lo baja 1. A 100 se quema y se
 *    acaba. La carta amarilla decide si lo que sube no sube o sube el doble; cada bloque amarillo quita 25. Su pico es la mision 'gauge'.
 *  - Camara de FPS Plus: solo la mueven los eventos (camFocus, camZoom), con su curva, y se asoma 10 px hacia cada nota.
 */
@:access(states.PlayState)
class LaunchSequenceStage extends BaseStage
{
	static inline final KEY:String = 'evil-bk';
	static inline final BACK:Float = 0.8;
	static inline final FRONT:Float = 1.2;
	static inline final TINT:FlxColor = 0xFFF4C8BD;

	/** Lo que se asoma la camara al cantar, y lo que tarda (camOffsetAmount, defaultCameraOffsetTime). */
	static inline final NOTE_OFFSET:Float = 10;
	static inline final NOTE_OFFSET_TIME:Float = 1.4;
	/** Golpe de zoom cada 4 pulsos (uiBop). */
	static inline final BOP:Float = 0.0175;
	static inline final BOP_TIME:Float = 0.8;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	static inline final HEAT_MISS:Float = 12;
	static inline final HEAT_SHIT:Float = 8;
	static inline final HEAT_BAD:Float = 4;
	static inline final HEAT_BLOCK:Float = 25;
	/** Desde aqui avisa: pita y BK se pone rojo. */
	static inline final HEAT_WARN:Float = 70;
	var heat:Float;
	var heatShown:Float;
	var heatFrame:FlxSprite;
	var heatFill:FlxSprite;
	var heatText:FlxText;
	var heatBeep:Float;

	var savedMiddleScroll:Null<Bool>;
	var floor:PerspectiveSkewSprite;
	var vignette:FlxSprite;
	var strumsHidden:Bool;

	/** Camara: adonde mira, lo que se asoma y el zoom (el de la cancion mas el golpe). */
	var focus:FlxPoint;
	var noteOffset:FlxPoint;
	var zoom:Float;
	var bop:Float;
	var leaning:Bool;
	var focusTween:FlxTween;
	var offsetTween:FlxTween;
	var zoomTween:FlxTween;
	var bopTween:FlxTween;

	override function create()
	{
		savedMiddleScroll = ClientPrefs.data.middleScroll;
		ClientPrefs.data.middleScroll = true; // forceCenteredNotes

		focus = FlxPoint.get(725, 450); // entre las camaras fijas de BF (800,450) y del rival (650,450)
		noteOffset = FlxPoint.get();
		zoom = play.defaultCamZoom;
		bop = 0;
		leaning = strumsHidden = false;

		addSprite('back-wall', 300, 150, BACK);
		addWall('ceiling', false, 745, 160, BACK, 745, -227, FRONT);
		floor = addWall('floor', false, 745, 947, FRONT, 745, 560, BACK);
		var rightWall:PerspectiveSkewSprite = addWall('right-wall', true, 2052, 360, FRONT, 1170, 360, BACK);
		var leftWall:PerspectiveSkewSprite = addWall('left-wall', true, 315, 360, BACK, -567, 360, FRONT);

		// lo que va apoyado, con el scroll del punto donde se apoya
		addSprite('buttons', 1185, 350, rightWall.scrollAt(1215));
		addSprite('board', -400, 30, leftWall.scrollAt(-200));
		addOnFloor('closed-box', 1240, 570, 25);
		addOnFloor('open-box', 1308, 563, 50);
		addSprite('glow', 160, 250, BACK).blend = ADD;
	}

	override function createPost()
	{
		dad.visible = dad.active = false;
		play.iconP2.visible = false;
		play.healthBar.setColors(FlxColor.RED, 0xFF61202A); // el granate de su icono (24/12/2026)

		boyfriend.scrollFactor.set(1.07, 1.07);
		gf.scrollFactor.set(0.98, 0.98);
		gf.color = TINT; // BK no: el mod tine al "boyfriend", que luego es el que no se ve

		var dummy:FlxSprite = addOnFloor('bf-dummy', 790, 490, 50, 0.9);
		dummy.color = TINT;
		remove(dummy, true);
		insert(members.indexOf(gfGroup) + 1, dummy); // delante de Einhoff y detras de BK

		addSprite('light-off', 700, -250, FRONT);
		addSprite('light-on', -200, -250, FRONT);
		addSprite('foreground-box', -225, 700, FRONT + 0.15);

		vignette = new FlxSprite().loadGraphic(Paths.image('$KEY/vignette'));
		vignette.scrollFactor.set();
		vignette.cameras = [camHUD];
		insert(members.indexOf(play.uiGroup), vignette);

		play.isCameraOnForcedPos = true;
		applyCamera();
		buildHeat();
	}

	// ------------------------------------------------------------------ calor (W5)
	static inline final HEAT_X:Float = 1186;
	static inline final HEAT_Y:Float = 196;
	static inline final HEAT_TALL:Float = 268;

	function buildHeat()
	{
		heat = heatShown = heatBeep = 0;
		play.trackGauge(0);
		play.blockCounter = function(n:Int) heat = Math.max(0, heat - HEAT_BLOCK * n);
		play.itemRevive = function() heat = Math.min(heat, 50); // un 1-Up lo enfria: si no, volveria a quemarse
		heatFill = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		heatFrame = new FlxSprite(HEAT_X, HEAT_Y).loadGraphic(Paths.image('w5/heat'));
		heatText = new FlxText(HEAT_X - 24, HEAT_Y + heatFrame.height + 2, heatFrame.width + 48, '0', 24);
		heatText.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		heatText.borderSize = 2;
		for (spr in [heatFill, heatFrame, heatText])
		{
			spr.cameras = [camHUD];
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.visible = !ClientPrefs.data.hideHud;
			insert(members.indexOf(play.uiGroup), spr);
		}
	}

	var windReserve:Float = -1;

	function addHeat(amount:Float)
	{
		if (amount > 0) amount *= CardLife.roll();
		if (windReserve < 0) windReserve = backend.Items.windReserve(); // Wind-up Key
		if (amount > 0 && windReserve > 0)
		{
			var eaten:Float = Math.min(windReserve, amount);
			windReserve -= eaten;
			amount -= eaten;
		}
		heat = FlxMath.bound(heat + amount, 0, 100);
		play.trackGauge(heat);
		if (heat >= 100 && !play.isDead && !play.endingSong) play.health = 0;
	}

	function updateHeat(elapsed:Float)
	{
		heatShown += (heat - heatShown) * Math.min(1, elapsed * 8);
		var k:Float = heatShown / 100;
		heatFill.color = FlxColor.interpolate(0xFFFFC83D, 0xFFFF2A1C, k);
		heatFill.scale.set(22, Math.max(1, HEAT_TALL * k));
		heatFill.updateHitbox();
		heatFill.setPosition(HEAT_X + 21, HEAT_Y + 22 + HEAT_TALL - heatFill.height);
		heatText.text = Math.round(heat) + '%';
		var red:Float = FlxMath.bound((heatShown - 40) / 60, 0, 1);
		boyfriend.color = FlxColor.interpolate(FlxColor.WHITE, 0xFFFF5A48, red);
		heatFrame.offset.x = heat >= HEAT_WARN ? FlxG.random.float(-2, 2) : 0;
		heatBeep -= elapsed;
		if (heat >= HEAT_WARN && heatBeep <= 0 && !play.endingSong && !play.isDead)
		{
			heatBeep = heat >= 88 ? 0.35 : 0.7;
			FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.5);
		}
	}

	override function noteMiss(note:objects.Note)
		if (!note.isSustainNote) addHeat(HEAT_MISS);

	override function noteMissPress(direction:Int)
		addHeat(HEAT_MISS);

	// ------------------------------------------------------------------ escenario
	function addSprite(name:String, x:Float, y:Float, scroll:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$KEY/$name'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set(scroll, scroll);
		add(spr);
		return spr;
	}

	/** Apoyado en el suelo: se mueve como el punto del suelo que pisa (`lift` px por encima de su borde de abajo). */
	function addOnFloor(name:String, x:Float, y:Float, lift:Float, scale:Float = 1):FlxSprite
	{
		var spr:FlxSprite = addSprite(name, x, y, 1);
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		var scroll:Float = floor.scrollAt(y + spr.height - lift);
		spr.scrollFactor.set(scroll, scroll);
		return spr;
	}

	function addWall(name:String, vertical:Bool, bottomX:Float, bottomY:Float, bottomScroll:Float, topX:Float, topY:Float, topScroll:Float):PerspectiveSkewSprite
	{
		var wall:PerspectiveSkewSprite = new PerspectiveSkewSprite(Paths.image('$KEY/$name'), vertical);
		wall.setPoints(bottomX, bottomY, bottomScroll, topX, topY, topScroll);
		wall.antialiasing = ClientPrefs.data.antialiasing;
		add(wall);
		return wall;
	}

	// ------------------------------------------------------------------ camara
	override function updatePost(elapsed:Float)
	{
		if (play.paused) return;
		if (!strumsHidden && play.opponentStrums.length > 0)
		{
			strumsHidden = true;
			for (strum in play.opponentStrums) strum.visible = false;
		}
		if (leaning && !boyfriend.getAnimationName().startsWith('sing'))
		{
			leaning = false;
			lean(0, 0);
		}
		applyCamera();
		if (heatFill != null) updateHeat(elapsed);
	}

	/** La camara va donde dice la cuenta, sin el retraso de la de Psych. */
	function applyCamera()
	{
		camFollow.setPosition(focus.x + noteOffset.x, focus.y + noteOffset.y);
		camGame.target = null;
		camGame.scroll.set(camFollow.x - camGame.width * 0.5, camFollow.y - camGame.height * 0.5);
		play.defaultCamZoom = zoom;
		camGame.zoom = zoom + bop;
		vignette.scale.set(1 / camHUD.zoom, 1 / camHUD.zoom); // va en una camara aparte, que no da golpes
	}

	override function beatHit()
	{
		if (curBeat % 4 != 0 || !ClientPrefs.data.camZooms) return;
		if (bopTween != null) bopTween.cancel();
		bop = BOP;
		bopTween = FlxTween.num(BOP, 0, BOP_TIME, {ease: FlxEase.quintOut}, function(v:Float) bop = v);
	}

	override function goodNoteHit(note:objects.Note)
	{
		if (note.isSustainNote) return;
		if (note.blockColor.length < 1) switch (note.rating)
		{
			case 'sick': addHeat(-1);
			case 'bad': addHeat(HEAT_BAD);
			case 'shit': addHeat(HEAT_SHIT);
		}
		leaning = true;
		switch (note.noteData)
		{
			case 0: lean(-NOTE_OFFSET, 0);
			case 1: lean(0, NOTE_OFFSET);
			case 2: lean(0, -NOTE_OFFSET);
			default: lean(NOTE_OFFSET, 0);
		}
	}

	function lean(x:Float, y:Float)
	{
		if (offsetTween != null) offsetTween.cancel();
		offsetTween = FlxTween.tween(noteOffset, {x: x, y: y}, NOTE_OFFSET_TIME, {ease: FlxEase.expoOut});
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'camFocus': // "personaje,x,y" y "segundos,curva"
				var to:Array<String> = value1.split(',');
				var how:Array<String> = value2.split(',');
				var x:Float = (to[0] == 'gf' ? 725 : 650) + Std.parseFloat(to[1]);
				var y:Float = (to[0] == 'gf' ? 400 : 450) + Std.parseFloat(to[2]);
				if (focusTween != null) focusTween.cancel();
				focusTween = FlxTween.tween(focus, {x: x, y: y}, Std.parseFloat(how[0]), {ease: easeOf(how[1])});
				lean(0, 0);
			case 'camZoom': // zoom y "segundos,curva"
				var how:Array<String> = value2.split(',');
				if (zoomTween != null) zoomTween.cancel();
				zoomTween = FlxTween.num(zoom, flValue1, Std.parseFloat(how[0]), {ease: easeOf(how[1])}, function(v:Float) zoom = v);
			case 'fadeOutHud':
				camHUD.fade(FlxColor.BLACK, flValue1);
		}
	}

	static function easeOf(name:String):Float->Float
		return switch (name)
		{
			case 'elasticOut': FlxEase.elasticOut;
			case 'cubeInOut': FlxEase.cubeInOut;
			case 'cubeIn': FlxEase.cubeIn;
			default: FlxEase.expoOut;
		}

	override function destroy()
	{
		if (savedMiddleScroll != null) ClientPrefs.data.middleScroll = savedMiddleScroll;
		savedMiddleScroll = null;
		focus = FlxDestroyUtil.put(focus);
		noteOffset = FlxDestroyUtil.put(noteOffset);
		super.destroy();
	}
}
