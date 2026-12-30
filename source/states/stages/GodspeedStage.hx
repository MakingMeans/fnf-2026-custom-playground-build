package states.stages;

import backend.Cards;
import flixel.addons.display.FlxBackdrop;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import objects.Character;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SyncedVideo;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * "Godspeed" (Vs Sonic.exe, carpeta EXE), escenario "god". Port de stages/god.lua y de data/godspeed/*.lua y *.hx del mod
 * (tools/ports/sonic_exe_extras.py):
 *  - Fondo que corre sin parar: ocho capas de FlxBackdrop (montañas, totems, arboles, suelo) y fuego, cada una a su
 *    velocidad, con el cielo fijo. GOD y BF (con Metal Sonic detras) flotan con un seno; GOD se acerca cuanto menos vida tienes.
 *  - godEvents: fireappear (sale el fuego y vuelve el HUD), godBye/godAPPEAR (GOD se va y vuelve), cinematic/goacceleration/
 *    cinematicend (los personajes pasan corriendo mientras el fondo se para y vuelve a arrancar), cinematica (el video de
 *    "good speed" encima, sin sonido y sin poder saltarlo, como en el mod; las notas que tapa su final las toca el bot) y exeSpeak/exeSpeakShort (pantalla en negro con una frase en rojo; mientras tanto
 *    juega el bot: cpuAssist).
 *  - Barra de vida del mod (healthBar.hx): una cadena entre dos banderas que se acorta con la vida, con BF a 2, sin
 *    curar y quitando x0.7; el HUD de Psych va escondido. La vida baja sola un poco (0.0015/s). Sin dano por las notas del rival.
 *  - Sombreadores (shaders.lua): brillo/contraste (el evento "bright zoom" lo hace destellar), aberracion cromatica, ondas de
 *    calor tras fireappear y la sombra naranja de los personajes. Los tentaculos negros (customHealthBar.lua) tapan mas la
 *    pantalla cuanta menos vida quede. Las notas sencillas del rival van a velocidades distintas (multSpeed 1.2-2).
 *  - Game over propio (GodspeedGameOver): una pantalla negra que se acerca; a los 10 s grita y se sale (en el mod, System.exit).
 * Sin pantalla de inicio propia (esta cancion no la tenia: dontShowSlide).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class GodspeedStage extends SonicStage
{
	static inline final IMAGES:String = 'godspeed/';

	var firstPlay:Bool;

	// fondo
	var backdrops:Array<FlxBackdrop>;
	var fires:Array<FlxBackdrop>;
	var frontParts:Array<FlxSprite>;
	var inCinematic:Bool;
	var isEndingCine:Bool;
	var sine:Float;
	var godOffsetX:Float;
	var godTween:FlxTween;
	var metal:FlxSprite;

	// HUD del mod
	var healthColor:FlxSprite;
	var flagLeft:FlxSprite;
	var flagRight:FlxSprite;
	var hbChain:FlxSprite;
	var tentacles:FlxSprite;
	var blackVG:FlxSprite;

	// exeSpeak y el bot
	var exeSpeak:FlxText;
	var speakLines:Array<String>;
	var usedLines:Array<String>;
	var speakTimer:FlxTimer;
	var assistTimer:FlxTimer;
	var assist:Bool;
	var wasBot:Bool;
	var scoreHidden:Bool;
	var itemLife:backend.ItemLife;

	// sombreadores
	var bloom:ErrorHandledRuntimeShader;
	var cab:ErrorHandledRuntimeShader;
	var hws:ErrorHandledRuntimeShader;
	var shadowDad:ErrorHandledRuntimeShader;
	var shadowBf:ErrorHandledRuntimeShader;
	var bloomX:Float;
	var targetBloom:Float;
	var hwsX:Float;
	var bloomTween:FlxTween;
	var shaderTime:Float;
	var cameraAngle:Float;
	var dadAngle:Float;

	/** El video de "good speed" (ms de cancion): su evento, lo que dura y hasta cuando toca el bot (0,9 s despues, con lo que tapaba ya visto). */
	static inline final VIDEO_AT:Float = 249474;
	static inline final VIDEO_TIME:Float = 16890;
	static inline final VIDEO_BOT:Float = 267260;
	/** Las notas de BF hasta aqui son del bot: la larga de 267,16 la acaba el aunque ya haya devuelto el control. */
	static inline final VIDEO_NOTES:Float = 267500;

	// video
	var video:SyncedVideo;
	var videoDone:Bool;
	/** El bot juega por el video (el de exeSpeak va con sus temporizadores). */
	var videoBot:Bool;
	var camVideo:FlxCamera;

	override function create()
	{
		super.create();
		Paths.forceGPUCaching = true; // fondos y personajes enormes: solo en la grafica
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		hudFrame = ''; // customHealthBar.lua: la barra de Psych se esconde (healthBar.hx), sin marco
		healthDamage = 0; // HealthStuff.lua: godspeed esta en su lista negra (el rival no quita vida)
		splashStyle = states.stages.objects.SonicSplashes.blood();
		pauseMini = 'godspeed';
		sectionZoom = [0.6, 0.45]; // GodStage.onSectionHit del exe: mas cerca cuando canta BF
		GameOverSubstate.custom = new GodspeedGameOver();
		GameOverSubstate.deathSoundName = ''; // gameOver.hx: 'empty'
		inCinematic = isEndingCine = false;
		assist = wasBot = scoreHidden = videoDone = videoBot = false;
		sine = 0;
		godOffsetX = 0;
		bloomX = targetBloom = hwsX = 0;
		shaderTime = 0;
		cameraAngle = 0;
		dadAngle = 3;
		backdrops = [];
		fires = [];
		frontParts = [];
		usedLines = [];
		speakLines = [];
		loadCameraAngles();
		var raw:String = Paths.getTextFromFile('data/godspeed/exeSpeak.txt');
		if (raw != null) for (line in raw.split('\n')) speakLines.push(line);

		// stages/god.lua: las capas de atras (despues, en createPost, las de delante)
		var sky:FlxSprite = new FlxSprite(-2950, -1200).loadGraphic(Paths.image(IMAGES + 'stage/son'));
		sky.scale.set(3.5, 3.5);
		sky.updateHitbox();
		sky.scrollFactor.set(0.05, 0.05);
		sky.antialiasing = ClientPrefs.data.antialiasing;
		add(sky);

		layer('mount1', -500, 2, 0.2, -2000, 2000, 0, -300, 0xFF555555);
		fire(-2000, -1300 + 1200, 0.3, false, 5, 5);
		layer('mount1', -500, 1.5, 0.5, -3000, 3000, 0, -100, 0xFFAAAAAA);
		layer('mount1', -200, 1.5, 0.6, -4000, 4000, 0, -300);
		fire(-5000, -300 + 1200, 0.8, false);
		layer('mount2', -200, 1, 0.8, -5000, 5000, 0, 200);

		var grad:FlxSprite = new FlxSprite(-1500, -500).loadGraphic(Paths.image(IMAGES + 'stage/grad'));
		grad.scale.set(5500, 2);
		grad.updateHitbox();
		grad.antialiasing = ClientPrefs.data.antialiasing;
		add(grad);

		fire(-6000, 0 + 1200, 1, false);
		layer('totems/totem1-2', 12000, 1.25, 0.9, -6000, 6000, -10000, -1000, 0xFF888888);
		layer('totems/totem2-2', 12000, 1.25, 0.9, -6000, 6000, -2000, -1000, 0xFF888888);
		for (i in 1...4)
		{
			var front:Bool = i > 1;
			var speed:Float = 6000 + 1500 * (i - 1);
			layer('1', 12000, 1.3 + 0.2 * (i - 1), 1 + 0.2 * (i - 1), -speed, speed, 5000 * i, 200 + 80 * (i - 1), FlxColor.WHITE, front);
			layer('floor', -100, 0.9 + 0.2 * (i - 1), 1 + 0.2 * (i - 1), -speed, speed, 0, 100 + 80 * (i - 1),
				i == 1 ? 0xFF555555 : (i == 2 ? 0xFFAAAAAA : FlxColor.WHITE), front);
			if (i == 1)
			{
				layer('totems/totem1-2', 10000, 3.5, 1, -8000, 8000, 0, -3500, FlxColor.WHITE, true);
				layer('totems/totem2-2', 10000, 3.5, 1, -8000, 8000, 20000, -3500, FlxColor.WHITE, true);
			}
			else if (i == 2) fire(-7500, 340 + 1200, 1.2, true);
		}
	}

	/** Los dibujos que el mod guarda encogidos, y cuanto (el septimo dato de su image_trims.json). */
	static final SHRUNK:Map<String, Float> = ['mount1' => 1.3361, 'mount2' => 1.1113, 'floor' => 1.4257];

	/** Un fondo que se repite en horizontal y corre con su velocidad (FlxBackdrop de god.lua). */
	function layer(image:String, spacing:Float, scale:Float, scroll:Float, velocity:Float, maxVelocity:Float, x:Float, y:Float,
			color:FlxColor = FlxColor.WHITE, front:Bool = false):FlxBackdrop
	{
		var shrunk:Float = SHRUNK.exists(image) ? SHRUNK[image] : 1;
		var back:FlxBackdrop = new FlxBackdrop(Paths.image(IMAGES + 'stage/' + image), FlxAxes.X, spacing / shrunk);
		back.scale.set(scale * shrunk, scale * shrunk);
		back.updateHitbox();
		back.scrollFactor.set(scroll, scroll);
		back.velocity.x = velocity;
		back.maxVelocity.x = maxVelocity;
		back.setPosition(x, y);
		back.color = color;
		back.antialiasing = ClientPrefs.data.antialiasing;
		backdrops.push(back);
		if (front) frontParts.push(back);
		else add(back);
		return back;
	}

	/** makeFire: el fuego (atlas animado) que se repite, mas ancho que alto. */
	function fire(velocity:Float, y:Float, scroll:Float, front:Bool, scaleX:Float = 1.5, scaleY:Float = 3):FlxBackdrop
	{
		var back:FlxBackdrop = new objects.EvenBackdrop(null, FlxAxes.X, -5);
		back.frames = Paths.getSparrowAtlas(IMAGES + 'stage/FIRE 2');
		back.animation.addByPrefix('idle', 'fire', 24, true);
		back.animation.play('idle');
		back.scale.set(scaleX, scaleY);
		back.updateHitbox();
		back.spacing.y = -5;
		back.y = y;
		back.scrollFactor.set(scroll, scroll);
		back.velocity.x = velocity;
		back.antialiasing = ClientPrefs.data.antialiasing;
		fires.push(back);
		if (front) frontParts.push(back);
		else add(back);
		return back;
	}

	/** cameraSettings.json: "Angle" (base) y "DADAngle" (el giro de la camara cuando enfoca a GOD). */
	function loadCameraAngles()
	{
		var path:String = 'data/godspeed/cameraSettings.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return;
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		if (json.Angle != null) cameraAngle = json.Angle;
		if (json.DADAngle != null) dadAngle = json.DADAngle;
	}

	override function createPost()
	{
		super.createPost();
		for (part in frontParts) add(part);

		// onCreatePost del mod: las notas sencillas del rival van a velocidades distintas
		for (i in 0...unspawnNotes.length)
		{
			var note:Note = unspawnNotes[i];
			if (note.mustPress || note.isSustainNote) continue;
			var next:Note = i + 1 < unspawnNotes.length ? unspawnNotes[i + 1] : null;
			if (next != null && next.isSustainNote) continue;
			note.multSpeed = FlxG.random.float(1.2, 2);
		}

		metal = new FlxSprite(2130, 350);
		metal.frames = Paths.getSparrowAtlas(IMAGES + 'metal');
		metal.animation.addByPrefix('idle', 'Símbolo 100', 24, true);
		metal.animation.play('idle');
		metal.antialiasing = ClientPrefs.data.antialiasing;
		play.insert(play.members.indexOf(play.boyfriendGroup), metal);

		// healthBar.hx
		play.health = 2;
		play.healthGain = 0;
		// objetos (docs/specs/items.md): el cereal, 0,27 % por segundo; el aceite, 1 % cada 24 aciertos
		play.itemHealRate = 0.0054;
		itemLife = new backend.ItemLife(1, 24);
		play.healthLoss = 0.7;
		play.noHealing = true; // carta naranja: aqui casi no se cura, y los fallos quitan la mitad
		var down:Bool = ClientPrefs.data.downScroll;
		healthColor = hudPart(new FlxSprite(320, down ? 80 : FlxG.height - 80).makeGraphic(660, 20, FlxColor.WHITE));
		healthColor.color = 0xFF24CDF1;
		flagLeft = flag(225, down, false);
		hbChain = hudPart(new FlxSprite(225 + flagLeft.width - 2, flagLeft.y + 32.9).loadGraphic(Paths.image(IMAGES + 'hb/chain')));
		hbChain.scale.set(21.2, 0.8);
		hbChain.updateHitbox();
		flagRight = flag(960, down, true);
		for (icon in [hud.iconBF, hud.iconOpp]) if (play.members.contains(icon)) // healthBar.hx: justo encima de las banderas
		{
			play.remove(icon, true);
			play.add(icon);
		}
		// la barra de Psych (bg, relleno y separador del HUD del mod) invisible; los iconos y la puntuacion se quedan
		for (part in [hud.bg, hud.playerFill, hud.opponentFill, hud.separator]) part.alpha = 0;

		// customHealthBar.lua (de la cancion): los tentaculos negros y la viñeta, en la camara de arriba
		tentacles = new FlxSprite();
		tentacles.frames = Paths.getSparrowAtlas(IMAGES + 'tentacles');
		tentacles.animation.addByPrefix('idle', 'Símbolo', 24, true);
		tentacles.animation.play('idle');
		tentacles.scale.set(0.725, 0.725);
		tentacles.updateHitbox();
		tentacles.screenCenter();
		blackVG = new FlxSprite().loadGraphic(Paths.image('sonic_exe/VG'));
		blackVG.color = FlxColor.BLACK;
		blackVG.scale.set(1.1, 1.1);
		blackVG.updateHitbox();
		for (spr in [tentacles, blackVG])
		{
			spr.cameras = [camOther];
			spr.antialiasing = ClientPrefs.data.antialiasing;
			if (Curses.hudHidden()) spr.visible = false;
			play.add(spr);
		}

		exeSpeak = new FlxText(0, 0, FlxG.width, 'null', 80);
		exeSpeak.setFormat(Paths.font('voidspeak.ttf'), 80, 0xFFFF0000, CENTER, FlxTextBorderStyle.NONE, FlxColor.BLACK);
		exeSpeak.antialiasing = ClientPrefs.data.antialiasing;
		exeSpeak.cameras = [camOther];
		exeSpeak.screenCenter();
		exeSpeak.visible = false;
		play.add(exeSpeak);

		// el video "good speed" sale en el evento cinematica (el mod ya lo cargaba al empezar, sin reproducirlo)

		setupShaders();
		updatePositions(0);
	}

	/** Una pieza del HUD propio: en la camara del HUD, por encima de las notas y de la puntuacion (el mod las anade al final de todo). */
	function hudPart(spr:FlxSprite):FlxSprite
	{
		spr.cameras = [camHUD];
		spr.antialiasing = ClientPrefs.data.antialiasing;
		if (Curses.hudHidden()) spr.visible = false;
		play.add(spr);
		return spr;
	}

	function flag(x:Float, down:Bool, flip:Bool):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, down ? 32 : FlxG.height - 126);
		spr.frames = Paths.getSparrowAtlas(IMAGES + 'hb/Flag-Godspeed');
		spr.animation.addByPrefix('idle', 'Símbolo 3', 24, true);
		spr.animation.play('idle', true);
		spr.flipX = flip;
		spr.scale.set(0.8, 0.8);
		spr.updateHitbox();
		return hudPart(spr);
	}

	/** shaders.lua. */
	function setupShaders()
	{
		if (!ClientPrefs.data.shaders) return;
		bloom = play.createRuntimeShader('godspeed-brightness');
		bloom.setFloat('saturation', 1);
		cab = play.createRuntimeShader('godspeed-chromabber');
		cab.setFloat('amount', 0.2);
		hws = play.createRuntimeShader('godspeed-HeatwaveShader');
		var distort:flixel.graphics.FlxGraphic = Paths.image(IMAGES + 'heatwave', null, false);
		if (distort != null) hws.setSampler2D('distortTexture', distort.bitmap);
		if (ClientPrefs.data.lowQuality) return;

		shadowDad = makeShadow(dad, 80);
		shadowBf = makeShadow(boyfriend, 135);
		camGame.filters = [new ShaderFilter(bloom), new ShaderFilter(cab)];
		camHUD.filters = [new ShaderFilter(bloom)];
	}

	function makeShadow(char:Character, angle:Float):ErrorHandledRuntimeShader
	{
		var s:ErrorHandledRuntimeShader = play.createRuntimeShader('godspeed-DropShadowShader');
		s.setFloat('hue', 0);
		s.setFloat('saturation', 0);
		s.setFloat('contrast', 0);
		s.setFloat('str', 1);
		s.setFloat('brightness', 0);
		s.setFloatArray('dropColor', [150 / 255, 65 / 255, 22 / 255]);
		s.setFloat('ang', angle * Math.PI / 180);
		s.setFloat('dist', 15);
		s.setFloat('thr', 0.1);
		s.setFloat('AA_STAGES', 2);
		s.setFloat('angOffset', 0);
		s.setFloat('thr2', 0);
		s.setBool('useMask', false);
		char.shader = s;
		return s;
	}

	/** El fotograma actual dentro del atlas (animation.callback del mod). */
	function updateShadowFrame(char:Character, s:ErrorHandledRuntimeShader)
	{
		if (s == null || char == null || char.frame == null) return;
		var uv = char.frame.uv;
		s.setFloatArray('uFrameBounds', [uv.x, uv.y, uv.width, uv.height]);
		s.setFloat('angOffset', char.frame.angle * Math.PI / 180);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (!note.isSustainNote && itemLife.hit() > 0) play.health = Math.min(2, play.health + 0.02);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		updateVideo(elapsed);
		sine += elapsed * 2;
		updatePositions(elapsed);

		// healthBar.hx
		var health:Float = play.health;
		hbChain.scale.x = FlxMath.bound(FlxMath.lerp(hbChain.scale.x, health * (21.2 / 2), Math.min(elapsed * 10, 1)), 0.01, 21);
		hbChain.updateHitbox();
		hbChain.x = 225 + flagLeft.width - 2 + (636 - hbChain.width) - 6;
		flagLeft.x = 225 + (636 - hbChain.width);
		healthColor.setGraphicSize(FlxMath.bound(FlxMath.lerp(hbChain.width + 35, 660 - ((2 - health) * (660 / 2)), Math.min(elapsed * 10, 1)), 1, 660), 20);
		healthColor.updateHitbox();
		healthColor.x = 320 + (660 - healthColor.width);
		var icon = hud.iconOpp;
		icon.x = 250 + (660 - healthColor.width) + FlxG.random.float(-1, 1);
		icon.y = hud.bg.y + hud.bg.height / 2 - 75 + FlxG.random.float(-1, 1);
		icon.angle = FlxG.random.float(-1, 1);
		if (icon.animation.curAnim != null) icon.animation.curAnim.curFrame = health < 0.4 ? 1 : 0;
		if (play.startedCountdown && !play.isDead) play.health -= 0.0015 * elapsed;

		// customHealthBar.lua
		var cover:Float = play.distractionsHidden() ? 0 : 1.2 - play.health / 2; // carta verde: tapan las notas
		blackVG.alpha = cover;
		tentacles.alpha = cover;

		// god.lua
		var sway:Float = Cards.on('purple') ? 0 : 1; // carta morada: el HUD, quieto
		camHUD.angle = Math.sin(sine) * sway;
		camHUD.x = Math.cos(sine / 2) * 10 * sway;
		camHUD.y = Math.sin(sine) * 10 * sway;
		if (isEndingCine && dad.velocity.x < 0)
		{
			inCinematic = isEndingCine = false;
			for (spr in movers())
				spr.acceleration.x = 0;
		}
		// la camara se inclina cuando enfoca a GOD (DADAngle de cameraSettings.json)
		var section = PlayState.SONG.notes[play.curSection];
		var onDad:Bool = !cameraCenter && section != null && !section.mustHitSection && !section.gfSection;
		camGame.angle = FlxMath.lerp(onDad ? dadAngle : cameraAngle, camGame.angle, Math.exp(-elapsed * 3 * play.playbackRate));

		// shaders.lua
		if (hws != null)
		{
			shaderTime += elapsed * 3;
			hws.setFloat('iTime', shaderTime);
			hws.setFloat('intensity', hwsX);
		}
		if (bloom != null)
		{
			bloom.setFloat('brightness', -0.06 + targetBloom / 2 + bloomX * 2);
			bloom.setFloat('contrast', 0.94 + Math.abs(targetBloom) + bloomX * 4);
			bloom.setFloat('saturation', 0.94);
		}
		if (shadowBf != null)
		{
			var t:Float = (camGame.scroll.x + 90) / 1350;
			shadowBf.setFloat('ang', FlxMath.lerp(180, 90, t) * Math.PI / 180);
			shadowDad.setFloat('ang', FlxMath.lerp(90, 0, t) * Math.PI / 180);
			updateShadowFrame(dad, shadowDad);
			updateShadowFrame(boyfriend, shadowBf);
		}

		// el bot de exeSpeak no se ve en la puntuacion (cpuAssist no es el botplay)
		var hide:Bool = assist && !wasBot;
		if (hide != scoreHidden && hud != null && !Curses.hudHidden())
		{
			scoreHidden = hide;
			hud.scoreText.visible = !hide;
		}
	}

	/** god.lua (onUpdatePost): GOD, BF y Metal flotan; GOD se acerca cuanto menos vida. */
	function updatePositions(elapsed:Float)
	{
		if (inCinematic) return;
		dad.setPosition(100 + godOffsetX + FlxMath.lerp(500, 0, play.health / 2) + Math.cos(sine / 2) * 80, 150 + Math.sin(sine) * 150);
		boyfriend.setPosition(2200 + Math.cos(0.5 + sine / 2) * 50, 20 + Math.sin(0.5 + sine) * 75);
		metal.setPosition(2130 + Math.cos(0.5 + sine / 2) * 50, 350 + Math.sin(0.5 + sine) * 75);
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBeat % 2 == 0 && boyfriend.getAnimationName() == 'idle') boyfriend.playAnim('idle', true);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'camSnapToTarget':
				camGame.snapToTarget();

			case 'bright zoom':
				// shaders.lua: solo con sombreadores y destellos
				if (bloom == null || !ClientPrefs.data.flashing) return;
				if (bloomTween != null) bloomTween.cancel();
				bloomX = 0.2;
				bloomTween = FlxTween.num(0.2, 0, Conductor.crochet / 250 / play.playbackRate, {ease: FlxEase.cubeOut}, function(v) bloomX = v);

			case 'godEvents':
				godEvent(value1.trim());
		}
	}

	function godEvent(name:String)
	{
		switch (name)
		{
			case 'fireappear':
				FlxTween.tween(camHUD, {alpha: 1}, 1.3);
				for (fire in fires) FlxTween.tween(fire, {y: fire.y - 1200}, 4, {ease: FlxEase.cubeOut});
				if (bloom != null)
				{
					FlxTween.num(targetBloom, -0.05, 4, null, function(v) targetBloom = v);
					FlxTween.num(hwsX, 0.015, 4, null, function(v) hwsX = v);
					camGame.filters = [new ShaderFilter(hws), new ShaderFilter(bloom), new ShaderFilter(cab)];
				}

			case 'godBye':
				FlxTween.tween(camHUD, {alpha: 0}, 3);
				moveGod(-3000, 4, FlxEase.cubeIn);

			case 'godAPPEAR':
				moveGod(0, 8, FlxEase.cubeOut);

			case 'cinematic':
				inCinematic = true;
				for (spr in movers()) spr.velocity.x = 8000;
				dad.x = godOffsetX - 5000;
				boyfriend.x = 2200 - 5000;
				metal.x = 2130 - 5000;
				for (back in backdrops)
				{
					back.velocity.x = 0;
					back.x += 5000;
				}

			case 'goacceleration':
				var accel:Float = -8000 / (Conductor.crochet / 500);
				for (spr in movers()) spr.acceleration.x = accel;

			case 'cinematicend':
				isEndingCine = true;
				for (back in backdrops)
					if (back.maxVelocity.x < 10000) back.acceleration.x = -back.maxVelocity.x;

			case 'cinematica':
				// lo lleva updateVideo: se abre unos segundos antes para que salga (y acabe) en su sitio

			case 'exeSpeak':
				speak(Conductor.crochet / 250);

			case 'exeSpeakShort':
				speak(Conductor.crochet / 500);
		}
	}

	/**
	 * El video de en medio. Abriendolo en su evento salia unas decimas tarde y acababa encima de las primeras notas de BF (266,37 s, justo cuando termina):
	 * ahora va a la par de la musica y, mientras se ve y 0,9 s mas, toca el bot (el, 29/12/2026). No se puede saltar, como en el mod.
	 */
	function updateVideo(elapsed:Float)
	{
		var pos:Float = Conductor.songPosition;
		#if VIDEOS_ALLOWED
		if (!videoDone && video == null && pos > VIDEO_AT - 5000 && pos < VIDEO_AT + VIDEO_TIME - 1000)
		{
			// por debajo del HUD, como en el mod: las flechas (con `fireappear`) vuelven medio segundo antes de que acabe
			camVideo = new FlxCamera();
			camVideo.bgColor = 0;
			FlxG.cameras.add(camVideo, false);
			FlxG.cameras.list.remove(camVideo);
			FlxG.cameras.list.insert(FlxG.cameras.list.indexOf(camHUD), camVideo);
			FlxG.game.setChildIndex(camVideo.flashSprite, FlxG.game.getChildIndex(camHUD.flashSprite));
			video = new SyncedVideo(IMAGES + 'good-speed', camVideo, function(v)
			{
				v.setGraphicSize(FlxG.width, FlxG.height);
				v.updateHitbox();
				v.screenCenter();
			});
			if (video.sprite != null)
			{
				video.sprite.visible = false;
				play.add(video.sprite);
			}
		}
		if (video != null && !videoDone)
		{
			if (!video.started && pos >= VIDEO_AT - 20) video.start(VIDEO_AT);
			video.update(elapsed);
			videoDone = pos > VIDEO_AT + VIDEO_TIME; // no con `video.ended`: VLC avisa un par de decimas antes, y se queda en su ultimo dibujo
			if (video.sprite != null) video.sprite.visible = video.started && video.ready && !videoDone;
			if (videoDone) video.stop();
		}
		#end
		var wanted:Bool = pos >= VIDEO_AT && pos < VIDEO_BOT;
		if (wanted != videoBot)
		{
			videoBot = wanted;
			if (wanted)
			{
				assist = true;
				wasBot = play.cpuControlled;
				play.cpuControlled = true;
			}
			else
			{
				assist = false;
				play.cpuControlled = wasBot;
			}
		}
		// lo que le quede a la ultima nota larga del bot, con el control ya devuelto
		if (!videoBot && pos >= VIDEO_BOT && pos < VIDEO_NOTES + 1500)
			for (note in play.notes)
				if (note != null && note.exists && note.mustPress && note.isSustainNote && !note.wasGoodHit && !note.blockHit && note.strumTime <= pos && note.parent != null
					&& note.parent.wasGoodHit && note.parent.strumTime >= VIDEO_AT && note.parent.strumTime < VIDEO_NOTES)
					play.goodNoteHit(note);
	}

	inline function movers():Array<FlxSprite>
		return [dad, boyfriend, metal];

	function moveGod(to:Float, time:Float, ease:Float->Float)
	{
		if (godTween != null) godTween.cancel();
		godTween = FlxTween.num(godOffsetX, to, time / play.playbackRate, {ease: ease}, function(v) godOffsetX = v);
	}

	/** exeSpeak: pantalla negra con una frase y el bot jugando; vuelve todo tras `seconds` (y el bot 0,2 s despues). */
	function speak(seconds:Float)
	{
		if (!assist)
		{
			assist = true;
			wasBot = play.cpuControlled;
			play.cpuControlled = true;
		}
		if (speakTimer != null) speakTimer.cancel();
		if (assistTimer != null) assistTimer.cancel();
		speakTimer = new FlxTimer().start(seconds, function(_)
		{
			play.cameraSpeed = 1;
			camGame.alpha = camHUD.alpha = 1;
			exeSpeak.visible = false;
		});
		assistTimer = new FlxTimer().start(seconds + 0.2, function(_)
		{
			assist = false;
			play.cpuControlled = wasBot;
		});
		play.cameraSpeed = 9999;
		camGame.alpha = camHUD.alpha = 0;
		exeSpeak.visible = true;
		exeSpeak.text = nextLine();
		exeSpeak.screenCenter();
	}

	/** getExeSpeak: una frase al azar sin repetir hasta agotarlas; el "$" es un salto de linea. */
	function nextLine():String
	{
		if (speakLines.length == 0)
		{
			speakLines = usedLines;
			usedLines = [];
		}
		if (speakLines.length == 0) return '';
		var line:String = speakLines.splice(FlxG.random.int(0, speakLines.length - 1), 1)[0];
		usedLines.push(line);
		return StringTools.trim(line.replace('$', '\n'));
	}

	override function openSubState(SubState:flixel.FlxSubState) if (video != null) video.onSubState(true, SubState);

	override function closeSubState() if (video != null) video.onSubState(false);

	override function destroy()
	{
		if (video != null) video.destroy();
		Paths.forceGPUCaching = false;
		super.destroy();
	}
}

/**
 * Game over de Godspeed (data/godspeed/gameOver.hx): sin sonido, BF oculto y una pantalla negra que se acerca y aparece en 5 s.
 * A los 10 s grita y, al acabar su animacion, el mod cerraba el juego (System.exit): aqui se vuelve al menu. Mientras
 * tanto no se puede reintentar tras el grito. Al reintentar se calla todo.
 */
class GodspeedGameOver extends GameOverCustom
{
	var screen:FlxSprite;
	var timer:Float;
	var screaming:Bool;
	var silenced:Bool;

	public function new()
	{
		super();
		timer = 10;
		screaming = false;
		silenced = false;
	}

	override function create()
	{
		sub.boyfriend.visible = false;
		screen = new FlxSprite();
		screen.frames = Paths.getSparrowAtlas('godspeed/gameover/black');
		screen.animation.addByPrefix('intro', 'a', 24, false);
		screen.animation.addByPrefix('loop', 'scremer', 24, false);
		screen.animation.play('intro');
		screen.antialiasing = ClientPrefs.data.antialiasing;
		screen.screenCenter();
		screen.scrollFactor.set();
		screen.alpha = 0;
		screen.scale.set(0.95, 0.95);
		sub.add(screen);
		FlxTween.tween(screen, {alpha: 1}, 5);
		FlxTween.tween(screen.scale, {x: 1, y: 1}, 5, {ease: FlxEase.cubeOut});
		FlxG.camera.follow(null);
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = 0.7;
	}

	override function update(elapsed:Float)
	{
		if (sub.boyfriend.getAnimationName() == 'deathLoop' && !silenced)
		{
			silenced = true;
			FlxG.sound.music.volume = 0;
		}
		if (timer > 0)
		{
			timer -= elapsed;
			if (timer <= 0)
			{
				screaming = true;
				screen.animation.play('loop');
				FlxG.sound.play(Paths.sound('godspeed/scream'));
			}
		}
		if (screaming && screen.animation.curAnim != null && screen.animation.curAnim.name == 'loop' && screen.animation.curAnim.finished)
			sub.exitToMenu();
	}

	override function canConfirm():Bool return !screaming;

	override function confirm()
	{
		GameOverSubstate.endSoundName = ''; // el mod silencia todo lo que suena al reintentar
		for (sound in FlxG.sound.list) if (sound.playing) sound.volume = 0;
		screen.visible = false;
	}

	override function leave()
	{
		for (sound in FlxG.sound.list) if (sound.playing) sound.volume = 0;
	}
}
