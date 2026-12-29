package states.stages;

import objects.Character;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SoulPhase;
import substates.GameOverSubstate;

/**
 * Cat Patella (Gorefield; escenario "gorefield-patella", el patella del mod), 15/12/2026. Port de data/stages/patella.xml/.hx,
 * songs/cat patella/scripts/change_stage.hx, data/characters/jon-black.hx y del evento "Cineamatic Bars" del mod (las notas,
 * la camara, el zoom, el HUD, la pausa y el game over comunes de Gorefield estan en GorefieldStage).
 *
 *  - Escenario (orden del XML): cueva (scroll 0.6), hielo (0.8/1) y fondo, a escala 1.5; Sansfield, BF y Jon (la GF de
 *    Psych: strumline oculta 2, delante de los dos y con scroll 1, oculto hasta el paso 694); la tormenta de nieve en
 *    camHUD; el marco de Undertale y los huesos (ocultos hasta el paso 640; quietos: patella.xml no les da animacion), un
 *    negro a pantalla completa y la viñeta "v" (zoomFactor 0).
 *  - Al empezar: el negro se va en 1.5 s, la camara viene de +0.6 de zoom, el HUD aparece y las flechas estan fuera de la
 *    pantalla; en el paso 120 suben girando (con la carta morada se quedan en su sitio todo el rato).
 *  - Saturacion ("HScript Call" set_sat) en camGame y camHUD, que se acerca poco a poco al valor pedido. El filtro solo se
 *    pone mientras la saturacion no es 1 (con 1 no cambia nada: ahorra FPS).
 *  - Pasos 637-640: el negro parpadea y el escenario pasa a ser el de Mondaylovania (solo el marco y los huesos; BF y
 *    Sansfield a sus posiciones de sans.xml). A la vez el chart cambia a sansfield-black y bf-black (que ya usan los atlas
 *    de Mondaylovania). Pasos 694-704: temblores y llega Jon; "pipe" de Jon y de BF; Jon muere (animacion "death", que
 *    ya no cambia: jon-black.hx) y se va en el 965; paso 1152: fundido a negro.
 *  - Cada pulso, un 10 % de que el hielo cruce el fondo (el mod nunca guardaba el tween: si sale otra vez, vuelve a
 *    empezar; aqui se cancela el anterior, que se ve igual).
 *  - Barras de cine ("Cineamatic Bars" [tween?, tamano, pasos, ease, tipo, color]) en camHUD por debajo de todo, sin
 *    zoom; sin color en el chart, negras (como en el mod).
 *  - Game over: siempre bf-black (gameOverChar de bf-sb), con la musica de Sansfield.
 *  - La fase del alma (objects/SoulPhase): en los huecos sin notas del jugador pasado el paso 640, una caja de Undertale con huesos que
 *    se esquivan con las flechas; cada golpe quita un quinto de la barra y cuenta para las misiones 'dodge' y 'nohit'.
 *    El karma (los fallos se cobraban poco a poco) y su mision se quitaron el 25/12/2026: lo pidio el usuario.
 *  No se porta (solo historia o fuera de la cancion): cutscene.mp4, la pantalla de carga y el easter egg de los cuadros.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class CatPatellaStage extends GorefieldStage
{
	static inline final IMAGES:String = 'gorefield/stages/patella/';
	static inline final DEATH_CHAR:String = 'cat-patella-bf-black';
	/** Posiciones de data/stages/sans.xml (Mondaylovania) a las que pasan BF y Sansfield en el paso 640. */
	static final SANS_BF:Array<Float> = [830, -130];
	static final SANS_DAD:Array<Float> = [440, -520];
	/** Paso 655: dad.cameraOffset.x = -250 (sansfield-black: camx -440 + 210 del hueco = -230). */
	static inline final DAD_CAM_FIX:Float = -20;

	var cave:FlxSprite;
	var ice:FlxSprite;
	var bg:FlxSprite;
	var snow:FlxSprite;
	var frame:FlxSprite;
	var bones:FlxSprite;
	var black:FlxSprite;
	var overlay:FlxSprite;
	var bars:Array<FlxSprite>;
	var barSize:Float;
	var barTween:FlxTween;

	var saturationShader:ErrorHandledRuntimeShader;
	var saturation:Float;
	var newSaturation:Float;
	var saturationOn:Bool;

	var iceTween:FlxTween;
	var shakeAmount:Float;
	var stageChanged:Bool;
	var jonDead:Bool;
	var strumBaseY:Map<StrumNote, Float>;

	var soul:SoulPhase;

	override function create()
	{
		super.create();
		stageZoom = 0.55;
		healthBarColor = 'gray';
		gameOverMusic = 'gorefield/gameover_sansfield_loop';
		gameOverEnd = 'gorefield/gameover_sansfield_end';
		gameOverBpm = 148;

		saturation = newSaturation = 1;
		saturationOn = false;
		shakeAmount = 1;
		stageChanged = jonDead = false;
		barSize = 0;
		strumBaseY = new Map();

		// orden del XML: cueva, hielo y fondo (escala 1.5 sin updateHitbox, como Codename)
		cave = scaledSprite('sansfield_cave', 0, 0, 0.6, 0.6);
		ice = scaledSprite('sansfield_ice', -900, 400, 0.8, 1);
		bg = scaledSprite('sansfield_bg', 0, 0, 1, 1);
		add(cave);
		add(ice);
		add(bg);

		// en camHUD (snowStorm.cameras = [camHUD], barras de cine con insert(0)): se anaden ahora para quedar por debajo
		// de las flechas y la barra de vida
		bars = [];
		for (i in 0...2)
		{
			var bar:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			bar.origin.set(0, 0);
			bar.scrollFactor.set();
			bar.color = FlxColor.BLACK;
			bar.visible = false;
			add(bar);
			bars.push(bar);
		}
		snow = new FlxSprite();
		snow.frames = Paths.getSparrowAtlas(IMAGES + 'Snow-Storm');
		snow.animation.addByPrefix('idle', 'tormenta', 24, true);
		snow.animation.play('idle');
		snow.antialiasing = ClientPrefs.data.antialiasing;
		snow.scrollFactor.set();
		add(snow);
	}

	function scaledSprite(image:String, x:Float, y:Float, scrollX:Float, scrollY:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(IMAGES + image, x, y);
		spr.scrollFactor.set(scrollX, scrollY);
		spr.scale.set(1.5, 1.5);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		GameOverSubstate.characterName = DEATH_CHAR;
		snow.cameras = [camHUD];
		for (bar in bars) bar.cameras = [camHUD];

		// Jon delante de Sansfield y BF (en el XML va despues) y con scroll 1; canta su strumline oculta
		if (gf != null)
		{
			play.remove(gfGroup, true);
			play.insert(play.members.indexOf(boyfriendGroup) + 1, gfGroup);
			gfGroup.scrollFactor.set(1, 1);
			gf.visible = gf.active = false;
			addLineSinger(2, gf, 'gf');
		}

		frame = stageSprite(IMAGES + 'marco_UNDERTALE_1', 0, 0);
		frame.visible = frame.active = false;
		add(frame);
		bones = new FlxSprite(50, -900);
		bones.frames = Paths.getSparrowAtlas(IMAGES + 'bones');
		bones.antialiasing = ClientPrefs.data.antialiasing;
		bones.visible = bones.active = false;
		add(bones);
		black = solid(-640, -360, 2560, 1440, FlxColor.BLACK, 0);
		add(black);
		overlay = stageSprite(IMAGES + 'v', 0, 0, 0);
		overlay.alpha = 0;
		keepScreenSize(overlay);
		add(overlay);
		addRatings(250, 250); // patella.hx

		saturationShader = makeShader('gorefield-saturation', ['sat' => 1.0]);

		// fase del alma (21/12/2026; el karma que llevaba se quito el 25/12)
		soul = new SoulPhase(play, camOther);
		soul.damage = 0.4; // la de una cancion facil
		soul.patterns['red'] = ['wallR', 'cyanR', 'wallL', 'fallWall', 'orangeL', 'low', 'riseWall', 'cyanOrange', 'double'];

		// postCreate de change_stage.hx: todo oculto, camara 0.6 mas cerca, flechas fuera de la pantalla
		zoomDisabled = true;
		camGame.zoom += 0.6;
		camHUD.alpha = 0.0001;
		hud.setAlpha(0);
		var down:Bool = ClientPrefs.data.downScroll;
		var purple:Bool = backend.Cards.on('purple'); // carta morada: las flechas se quedan en su sitio
		if (!purple) for (group in [play.opponentStrums, play.playerStrums])
			for (strum in group.members)
				if (strum != null)
				{
					strumBaseY.set(strum, strum.y);
					strum.y += down ? 200 : 700; // Codename volteaba camHUD: con downscroll bajaban 200
				}

		// onStartCountdown (aqui no hay cuenta atras: sus 5 pulsos empiezan ya)
		FlxTween.tween(black, {alpha: 0}, 1.5, {startDelay: 0.4, onComplete: function(_)
		{
			black.visible = false;
			black.alpha = 1;
		}});
		FlxTween.tween(camHUD, {alpha: 1}, 0.5, {startDelay: 0.4});
		FlxTween.tween(overlay, {alpha: 1}, 0.3, {startDelay: 0.4});
		FlxTween.tween(camGame, {zoom: play.defaultCamZoom}, 2, {ease: FlxEase.cubeOut, startDelay: 0.4, onComplete: function(_) zoomDisabled = false});
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		saturation += (newSaturation - saturation) * Math.min(1, (1 / 30) * 60 * elapsed);
		if (saturationShader != null)
		{
			saturationShader.setFloat('sat', saturation);
			var on:Bool = Math.abs(saturation - 1) > 0.001;
			if (on != saturationOn)
			{
				saturationOn = on;
				setCameraShaders(camGame, on ? [saturationShader] : null);
				setCameraShaders(camHUD, on ? [saturationShader] : null);
			}
		}
		updateBars();
		if (soul != null) soul.update(elapsed);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (soul != null) soul.onSubState(SubState);
	}

	override function closeSubState()
	{
		if (soul != null) soul.onPause(false);
	}

	/** Barras de cine con zoomFactor 0: tamano y posicion en pantalla aunque camHUD tenga zoom. */
	function updateBars()
	{
		var zoom:Float = camHUD.zoom;
		var h:Float = FlxG.height / 2 * barSize;
		var cx:Float = FlxG.width / 2;
		var cy:Float = FlxG.height / 2;
		for (i => bar in bars)
		{
			bar.visible = h > 0.25;
			if (!bar.visible) continue;
			bar.scale.set(FlxG.width / zoom + 2, h / zoom);
			bar.x = cx - cx / zoom - 1;
			bar.y = i == 0 ? cy - cy / zoom : cy + (FlxG.height - h - cy) / zoom;
		}
	}

	override function beatEvent(beat:Int)
	{
		if (!FlxG.random.bool(10)) return;
		if (iceTween != null) iceTween.cancel();
		ice.setPosition(-700, 400);
		iceTween = FlxTween.tween(ice, {x: 2400}, 2.5);
	}

	// ------------------------------------------------------------------ pasos (stepHit de change_stage.hx)
	override function stepEvent(step:Int)
	{
		var s:Float = Conductor.stepCrochet / 1000;
		var beat:Float = Conductor.crochet / 1000;
		switch (step)
		{
			case 120:
				hud.tweenAlpha(1, s * 2);
				if (!backend.Cards.on('purple')) for (group in [play.opponentStrums, play.playerStrums])
					for (i => strum in group.members)
					{
						if (strum == null) continue;
						var baseY:Float = strumBaseY.exists(strum) ? strumBaseY.get(strum) : strum.y;
						strum.angle -= ClientPrefs.data.downScroll ? -180 : 180;
						FlxTween.tween(strum, {y: baseY, angle: 0}, s * 4, {ease: FlxEase.cubeOut, startDelay: 0.1 * i});
					}
			case 637 | 638 | 639 | 640: // el negro parpadea
				var on:Bool = !black.visible;
				black.active = black.visible = overlay.visible = on;
				hud.setAlpha(on ? 0 : 1);
				if (step == 640) changeToSans();
			case 655:
				moveCamOffset(dad, DAD_CAM_FIX, 0);
			case 694 | 696 | 698 | 700 | 702 | 704:
				play.vocals.volume = 1; // el mod la vuelve a abrir aqui, aunque se venga de fallar
				camGame.shake(0.02 * Math.max(shakeAmount, 0.05), beat / 4 / 2);
				shakeAmount -= 0.15;
				if (step == 694)
				{
					if (gf != null) gf.active = gf.visible = true;
					FlxTween.tween(camHUD, {alpha: 0}, beat / 2);
				}
			case 733:
				camGame.zoom += 0.13;
				bopPower = 0;
			case 748:
				camGame.zoom += 0.04;
			case 760:
				camGame.zoom += 0.02;
			case 768:
				FlxTween.tween(camHUD, {alpha: 1}, beat * 2);
			case 816:
				strumLineGfZoom += 0.2;
			case 832:
				strumLineGfZoom -= 0.2;
			case 944:
				strumLineGfZoom += 0.4;
				moveCamOffset(gf, -200, 50);
				hud.tweenAlpha(0, s * 3);
			case 960:
				strumLineGfZoom -= 0.4;
				camGame.shake(0.05, beat / 4);
				hud.tweenAlpha(1, s * 4);
			case 965:
				if (gf != null) gf.active = gf.visible = false;
				bopPower = 1;
			case 1136:
				strumLineBfZoom += 0.4;
				moveCamOffset(boyfriend, 350, 50);
				hud.tweenAlpha(0, s * 6);
			case 1152:
				black.alpha = 0;
				black.active = black.visible = true;
				FlxTween.tween(black, {alpha: 1}, beat * 4);
		}
	}

	/** Paso 640: del escenario solo quedan el marco y los huesos; BF y Sansfield van a las posiciones de sans.xml. */
	function changeToSans()
	{
		stageChanged = true;
		for (spr in [cave, ice, bg, snow, black, overlay])
			spr.active = spr.visible = false;
		frame.active = frame.visible = bones.active = bones.visible = true;
		placeSansChars();
		if (ratings != null)
		{
			ratings.x -= 330;
			ratings.y -= 275;
		}
		camFollow.setPosition(802, 295);
		camGame.snapToTarget();
	}

	function placeSansChars()
	{
		if (boyfriend != null) boyfriend.setPosition(SANS_BF[0] + boyfriend.positionArray[0], SANS_BF[1] + boyfriend.positionArray[1]);
		if (dad != null) dad.setPosition(SANS_DAD[0] + dad.positionArray[0], SANS_DAD[1] + dad.positionArray[1]);
	}

	/** El "Change Character" del chart (paso 640) puede llegar justo antes o justo despues del cambio de escenario. */
	override function characterChanged()
	{
		super.characterChanged();
		GameOverSubstate.characterName = DEATH_CHAR;
		if (stageChanged) placeSansChars();
	}

	// ------------------------------------------------------------------ eventos
	override function gorefieldEvent(name:String, params:Array<Dynamic>, strumTime:Float):Bool
	{
		switch (name)
		{
			case 'Cineamatic Bars':
				cinematicBars(params);
				return true;
			case 'HScript Call': // change_stage.hx solo tiene set_sat
				if (Std.string(params[0]) == 'set_sat') newSaturation = CodenameStage.num(params[1], 1);
				return true;
			case 'Play Animation': // jon-black.hx: tras "death" Jon ya no hace ninguna otra animacion
				if (Std.int(CodenameStage.num(params[0])) == 2 && gf != null)
				{
					if (jonDead) return true;
					if (Std.string(params[1]) == 'death')
					{
						jonDead = true;
						gf.skipDance = true;
					}
				}
		}
		return super.gorefieldEvent(name, params, strumTime);
	}

	/** data/events/Cineamatic Bars.hx: [tween?, tamano (0-1 de media pantalla), pasos, ease, tipo, color]. */
	function cinematicBars(params:Array<Dynamic>)
	{
		var color:FlxColor = params[5] == null ? FlxColor.BLACK : GorefieldStage.colorOf(params[5]);
		for (bar in bars) bar.color = color;
		var size:Float = CodenameStage.num(params[1], 0);
		if (barTween != null) barTween.cancel();
		barTween = null;
		if (params[0] == false) barSize = size;
		else
			barTween = FlxTween.num(barSize, size, stepTime(params[2]), {ease: CodenameStage.easeOf(params[3], params[4])},
				function(v:Float) barSize = v);
	}

	override function destroy()
	{
		if (soul != null) soul.destroy();
		soul = null;
		saturationShader = null;
		super.destroy();
	}
}
