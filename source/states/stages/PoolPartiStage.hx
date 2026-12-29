package states.stages;

import backend.Checkpoints;
import objects.Character;
import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinZoomSprite;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.CodenameFeel;
import states.stages.objects.LazyCharacters;

/** Una capa que se repite sin fin: sus dos copias, lo que mide y lo deprisa que va. */
typedef PoolLoop =
{
	var names:Array<String>;
	var size:Float;
	var speed:Float;
}

/** Lo que se sabe de un sprite del escenario antes de cargar su imagen. */
typedef PoolPiece =
{
	var key:String;
	var scale:Float;
	var atlas:Bool;
	var loop:Bool;
	var phase:String;
}

/**
 * Pool-Parti (Bikini Horrors), el duelo de Spongephanes (24/12/2026; docs/specs/shops.md): 8:48, cuatro fases, 19 personajes y 8 videos. Los pasos son
 * los de data/stages/pool_parti.hx y songs/pool-parti/scripts/events.hx:
 *  - 0-1312, la piscina: la mano y su amigo; en el 512 se va todo hacia abajo y suben cuatro invitados.
 *  - 1312-2896: Jellyfield, Satanpants y Barnacles; desde el 2096 el cielo pasa volando; en el 2352, la isla flotante. Flechas en el centro, abiertas.
 *  - 2896-4000: Jose Juan persigue en moto (carretera en bucle) y, en el 3648, pide el like.
 *  - 4000-4737: las cadenas (canta el guerrero encadenado) y Plankton. 4737-final: Spongephanes vuela en circulos sobre un agua hecha con un shader y tus
 *    tres amigos cantan contigo (tipos de nota `Pool ...`).
 * Memoria: el mod abre 1,9 GB de fondos de golpe. Aqui cada tramo se carga antes en otro hilo (`BackgroundImageLoader`) y se suelta al pasar, y los
 * personajes van por LazyCharacters. Puntos de control: al perder el duelo se vuelve al principio de la fase (`backend/Checkpoints`); en el Freeplay, no.
 */
@:access(states.PlayState)
class PoolPartiStage extends BikiniStage
{
	static inline final DIR:String = 'pool-parti/stage/';
	/** Cuanto antes de su paso se pide cada tramo (se decodifica en otro hilo). */
	static inline final LEAD:Int = 110;
	/** [tramo, necesario en, soltar en]. */
	static final PHASES:Array<Array<Dynamic>> = [
		['A', 0, 1312], ['B', 1312, 2352], ['F', 2352, 2896], ['R', 2896, 4000], ['J', 3648, 4000], ['C', 4000, 4704], ['P', 4704, 4737], ['Z', 4737, 99999]
	];
	/** Principio de cada fase, donde se vuelve al perder el duelo: sus pasos. */
	static final STARTS:Array<Int> = [1312, 2896, 4000];
	static inline final BOBS:Float = 1100;
	static final GUESTS:Array<String> = ['doll', 'dvd', 'ketchup', 'mermaid', 'temu', 'usa', 'gnomo', 'crisbobal', 'sanded'];
	/** La carretera: [capa, velocidad]. Todas empiezan en la misma x, como en el mod. */
	static final ROAD:Array<Array<Dynamic>> = [
		['phase3_0', 0.1], ['phase3_1', 0.15], ['phase3_2', 0.2], ['phase3_3', 0.25], ['phase3_4', 0.25], ['phase3_4_5', 0.25], ['phase3_5', 0.4],
		['phase3_6', 0.8], ['phase3_7', 0.8]
	];
	static inline final ROAD_X:Float = -1924;

	var pieces:Map<String, FlxSprite>;
	var defs:Map<String, PoolPiece>;
	var loader:BackgroundImageLoader;
	var requested:Array<Int>;
	var sky:Array<PoolLoop>;
	var road:Array<PoolLoop>;
	/** Subaru, Squidwirdy y Krabitipatiti: cantan en el final. */
	var friends:Map<String, Character>;
	var friendTimers:Map<String, FlxTimer>;
	var black:FlxSprite;
	var water:DustinZoomSprite;
	var waterShader:ErrorHandledRuntimeShader;
	var waterTime:Float;
	var fishEye:ErrorHandledRuntimeShader;
	var shaking:Bool;
	var flying:Bool;
	var flyTime:Float;
	var flyX:Float;
	var flyY:Float;
	var swaying:Bool;
	var swayTween:FlxTween;
	var strumHome:Array<Float>;

	override function create()
	{
		super.create();
		pieces = new Map();
		defs = new Map();
		loader = new BackgroundImageLoader();
		requested = [];
		sky = [];
		road = [];
		friends = new Map();
		friendTimers = new Map();
		shaking = flying = swaying = false;
		waterTime = 0;
		flyTime = 2;
		// la primera vez; no al reintentar ni empezando a mitad
		// (aqui la cuenta atras espera al video: la tarjeta de episodio va delante de el, en vez de como en las otras)
		if (episode) setStartCallback(() -> states.stages.objects.EpisodeIntro.show(play, 'pool-parti', startIntro));
		else if (!PlayState.seenCutscene && PlayState.startOnTime <= 0) setStartCallback(startIntro);
		episode = false;

		piece('phase1_0', -689, -550, 1.5, 0.3, 0.3, 'A');
		piece('phase1_1', -578, -474, 1.5, 0.4, 0.4, 'A');
		piece('phase1_2', -525, -501, 1.5, 0.5, 0.5, 'A');
		piece('phase1_4', -521, -475, 1.5, 0.6, 0.6, 'A');
		piece('phase1_5', -223, 363, 1.5, 0.8, 0.8, 'A', true);
		piece('phase1_6', -33, 481, 1.5, 0.9, 0.9, 'A', true);
		piece('phase1_7', -420, -392, 1.5, 1, 1, 'A');
		var tower:Array<Array<Float>> = [[-194, -1141, 2, 0.3, 0.3], [-320, -985, 1.8, 0.5, 0.4], [98, -926, 1.4, 0.7, 0.5]]; // x, y, escala, scroll, velocidad
		for (i => l in tower) piece('phase2_$i', l[0], l[1], l[2], l[3], l[3], 'B', 0);
		for (i => l in tower)
		{
			var names:Array<String> = ['sky${i}a', 'sky${i}b'];
			for (name in names) piece(name, l[0], l[1], l[2], l[3], l[3], 'B', 0, 'phase2_$i');
			sky.push({names: names, size: 0, speed: 6000 * l[4]});
		}
		piece('cielo', -1149, -660, 0.7, 0.3, 0.3, 'F', 0);
		piece('isla', -918, -636, 0.7, 0.5, 0.5, 'F', 0);
		piece('plataformas', -598, -398, 0.5, 1, 1, 'F', 0);
		piece('luz', -574, -571, 0.7, 1, 1, 'F', 0);
		var lanes:Array<Array<Float>> = [[-1094, 0.3], [-1123, 0.35], [-1164, 0.4], [-1178, 0.45], [-1215, 0.5], [-489, 0.5], [-1206, 0.55], [100, 0.6]];
		for (i => l in lanes) lane(ROAD[i][0], l[0], l[1], 1);
		piece('bgChains', -1803, -991, 1.1, 1, 1, 'C', 0);
		piece('chains', -1924, -1094, 1.1, 1, 1, 'C', 0, true);
		piece('bgPacma', -1668, -933, 0.85, 1, 1, 'P', 0);
		piece('swPacma', 671, 509, 0.95, 1, 1, 'P', 0);
		water = new DustinZoomSprite();
		water.makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		water.zoomFactor = 0;
		water.scrollFactor.set();
		water.visible = false;
		add(water);
		piece('platform', 671, 509, 1, 1, 1, 'Z', 0);
		for (guest in ([['usa', 1470, -15, 0.55], ['gnomo', 259, 133, 0.55], ['crisbobal', 230, 295, 0.55], ['sanded', 1627, 318, 0.6], ['doll', 914, 57, 0.6],
			['dvd', 836, 156, 0.65], ['ketchup', 724, 226, 0.7], ['temu', 1164, 132, 0.65], ['mermaid', 1318, 246, 0.7]] : Array<Array<Dynamic>>))
			piece(guest[0], guest[1], guest[2], 1, guest[3], guest[3], 'B', 0, ['crisbobal', 'dvd', 'mermaid'].contains(guest[0]));
		piece('barnacles', 909, 326, 1, 0.8, 0.8, 'BF', 0, true);
		piece('Satan', 591, 444, 1.4, 1, 1, 'B', 0, 'satan_pl');
		piece('Field', 725, 425, 1.4, 1, 1, 'B', 0, 'field_pl');
		piece('triste_pl', -87, 263, 0.8, 0.9, 0.9, 'A', 0, 'satan_pl');
		piece('bobTriste', 794, 445, 1, 0.9, 0.9, 'A', 0, true);
		piece('bros_pl', -47, 440, 0.8, 0.9, 0.9, 'A', 0, 'barna_pl');
		piece('kenny', 450, 400, 1, 0.9, 0.9, 'A', 0, true);
		piece('bud_pl', 951, 348, 0.9, 0.9, 0.9, 'A', 0, 'field_pl');
		piece('spongebud', 1034, 413, 1, 0.9, 0.9, 'A', 0, true);
		piece('lord_pl', 1088, 522, 0.6, 0.9, 0.9, 'A', 0, 'sp_plataforma');
		piece('spongelord', 1353, 409, 1, 0.9, 0.9, 'A', 0, true);
		piece('sw_plataforma', 961, 766, 0.8, 1, 1, 'A', 0);
		piece('sp_plataforma', -78, 795, 1.4, 1, 1, 'A', 0);
	}

	/** Una capa de la carretera: dos copias, una detras de otra. */
	function lane(name:String, y:Float, scrollX:Float, scrollY:Float, front:Bool = false)
	{
		var names:Array<String> = [name + 'a', name + 'b'];
		var tall:Bool = name == 'phase3_4_5';
		for (copy in names) piece(copy, ROAD_X, y, tall ? 0.85 : 0.9, scrollX, scrollY, 'R', 0, tall, name, front ? play.members.length : -1);
		for (info in ROAD) if (info[0] == name) road.push({names: names, size: 0, speed: -5000 * info[1]});
	}

	/** Sprite del XML: se crea vacio en su sitio de la lista; la imagen llega con su tramo. `at`: donde va en PlayState (si no, detras de los personajes). */
	function piece(name:String, x:Float, y:Float, scale:Float, scrollX:Float, scrollY:Float, phase:String, alpha:Float = 1, atlas:Bool = false, ?image:String, at:Int = -1)
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.scrollFactor.set(scrollX, scrollY);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.alpha = alpha;
		spr.kill();
		defs.set(name, {key: DIR + (image != null ? image : name), scale: scale, atlas: atlas, loop: name != 'josejuanlike', phase: phase});
		pieces.set(name, spr);
		if (at >= 0) play.insert(at, spr);
		else add(spr);
	}

	inline function p(name:String):FlxSprite
		return pieces.get(name);

	function alphas(names:Array<String>, value:Float)
		for (name in names) p(name).alpha = value;

	/** El video que el mod pone antes de entrar en la cancion (songCutscenes de NewFreeplayState.hx: pizza_tower). Se salta como los demas. */
	function startIntro()
	{
		var video = play.startVideo('pool-parti/intro');
		if (video == null)
		{
			startCountdown();
			return;
		}
		camGame.visible = camHUD.visible = false;
		var onEnd:Void->Void = video.finishCallback;
		video.finishCallback = video.onSkip = function()
		{
			camGame.visible = camHUD.visible = true;
			onEnd();
		};
	}

	override function createPost()
	{
		super.createPost();
		// entre el y BF: la mano que lo sostiene y su amigo
		var at:Int = play.members.indexOf(play.boyfriendGroup);
		piece('sp_mano', 151, 440, 0.65, 1, 1, 'A', true, at);
		piece('underguater_lover', 153, 793, 0.65, 1, 1, 'A', at + 1);
		piece('moto', 1240, 535, 1, 1, 1, 'R', 0, true, play.members.length);
		piece('cartel', 533, -541, 1.5, 1, 1.3, 'A', play.members.length);
		lane('phase3_7', -1167, 0.7, 0.7, true);
		piece('shine', -623, -1185, 0.9, 1, 1, 'C', 0, play.members.length);
		piece('josejuanlike', 0, 0, 0.8, 0, 0, 'J', 0, true, play.members.length);
		p('josejuanlike').cameras = [camHUD];
		// empezando a mitad (un punto de control): lo que hara falta enseguida, ya cargado; si no, la cancion se atasca al empezar
		var start:Float = PlayState.startOnTime > 0 ? Conductor.getStep(PlayState.startOnTime) : 0;
		if (start < 1300) loadPhase('A');
		else for (phase in PHASES) if (phase[1] < start + LEAD / 2 && phase[2] > start) loader.ensure(phaseKeys(phase[0]));

		gf.visible = false;
		for (name in ['pp-squidwirdy', 'pp-krabitipatiti', 'pp-subaru'])
		{
			var char:Character = new Character(0, 0, name, true);
			char.alpha = 0;
			char.visible = false;
			friends.set(name, char);
			play.insert(play.members.indexOf(play.gfGroup), char);
		}
		for (note in play.unspawnNotes)
			if (['Pool subaruSings', 'Pool squidwirdySings', 'Pool krabitipatitiSings'].contains(note.noteType)) note.noAnimation = note.noMissAnimation = true;

		waterShader = makeShader('bikini-livinglavidaloca', ['u_time' => 0.0]);
		if (waterShader != null) water.shader = waterShader;
		else water.color = 0xFF9C86B4;
		fishEye = makeShader('bikini-fishEye', ['intensity' => 0.0, 'zoom' => 1.0]);

		black = screenBlack();
		strumHome = [];
	}

	// ------------------------------------------------------------------ tramos
	function phaseKeys(phase:String):Array<String>
	{
		var keys:Array<String> = [];
		for (def in defs) if (def.phase.indexOf(phase) >= 0 && !keys.contains(def.key)) keys.push(def.key);
		return keys;
	}

	/** Las imagenes de un tramo, ya y en sus sprites. */
	function loadPhase(phase:String)
	{
		loader.ensure(phaseKeys(phase));
		for (name => def in defs)
		{
			if (def.phase.indexOf(phase) < 0) continue;
			var spr:FlxSprite = p(name);
			if (spr.exists) continue;
			if (def.atlas)
			{
				spr.frames = Paths.getSparrowAtlas(def.key);
				spr.animation.addByPrefix('idle', '', 24, def.loop);
				spr.animation.play('idle');
			}
			else spr.loadGraphic(Paths.image(def.key));
			setFitScale(spr, def.key, def.scale);
			spr.revive();
		}
		if (phase == 'B') arrange(sky, false);
		if (phase == 'R') arrange(road, true);
		if (phase == 'J')
		{
			var like:FlxSprite = p('josejuanlike');
			like.screenCenter(X);
			like.y = 180;
		}
	}

	/** Suelta un tramo (menos lo que tambien sea del siguiente). */
	function freePhase(phase:String, next:String)
	{
		var keys:Array<String> = [];
		var keep:Array<String> = next.length > 0 ? phaseKeys(next) : [];
		for (name => def in defs)
		{
			if (def.phase.indexOf(phase) < 0 || (next.length > 0 && def.phase.indexOf(next) >= 0)) continue;
			FlxTween.cancelTweensOf(p(name));
			p(name).kill();
			if (!keys.contains(def.key) && !keep.contains(def.key)) keys.push(def.key);
		}
		loader.free(keys);
	}

	/** Las copias de cada capa, una a continuacion de otra. */
	function arrange(layers:Array<PoolLoop>, across:Bool)
	{
		for (layer in layers)
		{
			var first:FlxSprite = p(layer.names[0]);
			// lo que mide con su escala del mod (sin la reduccion de la textura)
			layer.size = (across ? first.width : first.height) * defs.get(layer.names[0]).scale;
			for (i => name in layer.names)
			{
				if (across) p(name).x = ROAD_X + layer.size * i;
				else p(name).y = first.y + layer.size * i;
			}
		}
	}

	function scroll(elapsed:Float)
	{
		if (p('sky0a').exists && p('sky0a').alpha > 0)
			for (layer in sky)
				for (name in layer.names)
				{
					var spr:FlxSprite = p(name);
					spr.y += layer.speed * elapsed;
					if (spr.y > FlxG.height + layer.size - 2000) spr.y -= layer.size * layer.names.length;
				}
		if (p('phase3_0a').exists)
			for (layer in road)
				for (name in layer.names)
				{
					var spr:FlxSprite = p(name);
					spr.x += layer.speed * elapsed;
					if (spr.x + layer.size < ROAD_X) spr.x += layer.size * layer.names.length;
				}
	}

	// ------------------------------------------------------------------ bucle
	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (!CodenameFeel.old) hideRival(); // en el mod solo se ve la fila del jugador
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		loader.update();
		scroll(elapsed);
		if (water.visible && waterShader != null)
		{
			waterTime += elapsed;
			waterShader.setFloat('u_time', waterTime);
		}
		if (fishEye != null && lateGameShaders.contains(fishEye))
		{
			// la vista, dentro de la textura del filtro (con la camara inclinada, OpenFL la agranda un 25 % y la lente salia descentrada)
			var ratio:Float = FlxG.stage.window != null ? FlxG.stage.window.scale : 1;
			fishEye.setFloatArray('iView', [camGame.width * FlxG.scaleMode.scale.x * ratio, camGame.height * FlxG.scaleMode.scale.y * ratio]);
		}
		if (flying)
		{
			flyTime += elapsed * 2;
			setCnPos(dad, flyX + Math.cos(flyTime / 2) * 240, flyY + Math.sin(flyTime) * 160);
			dad.angle = Math.cos(flyTime / 2) * 3.2;
		}
	}

	override function beatHit()
	{
		super.beatHit();
		for (char in friends)
			if (char.visible && !char.getAnimationName().startsWith('sing') && curBeat % char.danceEveryNumBeats == 0) char.dance();
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (shaking && !note.gfNote && ClientPrefs.data.flashing) camGame.shake(0.004, 0.1);
	}

	/** Las notas de los amigos (data/notes/*.hx): solas suyas, a duo con BF, o de todos. */
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		switch (note.noteType)
		{
			case 'Pool subaruSings' | 'Pool SwAndSubaru': friendSings('pp-subaru', note);
			case 'Pool squidwirdySings' | 'Pool SwAndSquid': friendSings('pp-squidwirdy', note);
			case 'Pool krabitipatitiSings' | 'Pool SwAndKrabity': friendSings('pp-krabitipatiti', note);
			case 'Pool EverybodySings': for (name in friends.keys()) friendSings(name, note);
		}
	}

	function friendSings(name:String, note:Note)
	{
		var char:Character = friends.get(name);
		var anim:String = play.singAnimations[note.noteData % 4];
		if (char == null || !char.hasAnimation(anim)) return;
		if (!note.isSustainNote || char.getAnimationName() != anim) char.playAnim(anim, true);
		char.holdTimer = 0;
		var timer:FlxTimer = friendTimers.get(name);
		if (timer == null) friendTimers.set(name, timer = new FlxTimer());
		timer.start(0.5, _ -> if (char.getAnimationName() == anim) char.dance());
	}

	// ------------------------------------------------------------------ pasos
	/** Desliza algo `by` pixeles desde donde esta. */
	function slide(spr:FlxSprite, by:Float, time:Float, ?ease:Float->Float, across:Bool = false)
	{
		var to:Dynamic = across ? {x: spr.x + by} : {y: spr.y + by};
		FlxTween.tween(spr, to, time, {ease: ease != null ? ease : FlxEase.quadOut});
	}

	/** hudVisibility() de su guion: la barra, los iconos y los textos (las flechas, no). */
	function fadeHud(alpha:Float, time:Float)
		for (e in hud.hudElements()) FlxTween.tween(e, {alpha: alpha}, time);

	/** Las flechas del jugador vuelven a verse (un «Change HUD Alpha» las habia escondido). */
	function showStrums()
		for (strum in play.playerStrums.members)
		{
			FlxTween.cancelTweensOf(strum, ['alpha']);
			FlxTween.tween(strum, {alpha: 1}, 0.5, {ease: FlxEase.quadOut});
		}

	/** Flechas en el centro y abiertas: dos a cada lado. */
	function openStrums()
	{
		if (strumHome.length < 1) for (strum in play.playerStrums.members) strumHome.push(strum.x);
		var spots:Array<Float> = [-300, -150, 150, 300];
		var width:Float = play.playerStrums.members[0].width;
		for (i => strum in play.playerStrums.members) FlxTween.tween(strum, {x: FlxG.width / 2 + spots[i] - width / 2}, 1, {ease: FlxEase.quadOut});
	}

	function closeStrums()
		if (strumHome.length > 0) for (i => strum in play.playerStrums.members) FlxTween.tween(strum, {x: strumHome[i]}, 0.03, {ease: FlxEase.expoOut});

	/** La camara se balancea al azar mientras el cielo pasa volando. */
	function sway()
	{
		swayTween = FlxTween.num(angleBase == null ? 0 : angleBase, FlxG.random.float(-2, 2), FlxG.random.float(0.4, 1), {ease: FlxEase.sineInOut, onComplete: _ -> if (swaying) sway()},
			value -> angleBase = value);
	}

	function calm()
	{
		swaying = false;
		if (swayTween != null) swayTween.cancel();
		FlxTween.num(angleBase == null ? 0 : angleBase, 0, 0.5, {ease: FlxEase.cubeOut, onComplete: _ -> angleBase = null}, value -> angleBase = value);
	}

	function requestPhases(step:Int)
	{
		for (i => phase in PHASES)
		{
			if (requested.contains(i) || step < phase[1] - LEAD) continue;
			requested.push(i);
			if (phase[1] > 0 && !(play.replaying && phase[2] <= play.replayLast)) loader.request(phaseKeys(phase[0]));
		}
	}

	override function songStep(step:Int)
	{
		requestPhases(step);
		for (phase in PHASES)
			if (phase[1] == step && step > 0) loadPhase(phase[0]);
		steps(step);
		for (i => phase in PHASES)
			if (phase[2] == step) freePhase(phase[0], i + 1 < PHASES.length ? PHASES[i + 1][0] : '');
		if ((backend.Shops.dueling != null #if debug || Sys.args().contains('-checkpoints') #end) && STARTS.contains(step)) Checkpoints.reach(play, Conductor.songPosition);
	}

	function steps(step:Int)
	{
		switch (step)
		{
			case 1:
				black.alpha = 0;
			case 500:
				for (spot in ([['kenny', 1300], ['bobTriste', 1345], ['spongebud', 1313], ['spongelord', 1309], ['bros_pl', 1340], ['triste_pl', 1163], ['bud_pl', 1248],
					['lord_pl', 1422]] : Array<Array<Dynamic>>)) p(spot[0]).y = spot[1];
			case 512:
				shaking = true;
				alphas(['sp_plataforma', 'sw_plataforma', 'kenny', 'bobTriste', 'spongebud', 'spongelord', 'bros_pl', 'triste_pl', 'bud_pl', 'lord_pl'], 1);
				for (name in ['phase1_0', 'phase1_1', 'phase1_2', 'phase1_4', 'phase1_5', 'phase1_6', 'phase1_7', 'cartel']) slide(p(name), 1300, 1.4);
				for (spr in ([boyfriend, p('sw_plataforma')] : Array<FlxSprite>)) slide(spr, 300, 1.6, FlxEase.quintOut, true);
				for (spr in ([p('sp_mano'), p('underguater_lover'), dad, p('sp_plataforma')] : Array<FlxSprite>)) slide(spr, -300, 1.6, FlxEase.quintOut, true);
			case 768: rise(['kenny', 'bros_pl']);
			case 896: rise(['bobTriste', 'triste_pl']);
			case 1024: rise(['spongebud', 'bud_pl']);
			case 1152: rise(['spongelord', 'lord_pl']);
			case 1296:
				FlxTween.tween(camGame.scroll, {y: camGame.scroll.y - 1600}, 1.5, {ease: FlxEase.quintIn});
				fadeHud(0, 0.7);
			case 1308:
				shaking = false;
			case 1312: pool();
			case 1375, 3516, 4032, 4733: showStrums();
			case 1440:
				slide(gf, -BOBS, 1.8);
				slide(p('Satan'), -BOBS, 1.8);
			case 1550: slide(p('barnacles'), -BOBS, 1.8);
			case 1568:
				for (i => name in GUESTS) slide(p(name), -BOBS, 2.9 + 0.1 * (i % 4), FlxEase.quintOut);
			case 1600:
				for (i => name in GUESTS) FlxTween.tween(p(name), {y: p(name).y + 30}, 1.8 + 0.1 * (i % 5), {ease: FlxEase.sineInOut, type: PINGPONG});
			case 2084:
				for (name in GUESTS.concat(['barnacles', 'phase2_0', 'phase2_1', 'phase2_2']))
				{
					FlxTween.cancelTweensOf(p(name));
					slide(p(name), name.startsWith('phase') ? 700 : BOBS, 2, FlxEase.quadIn);
				}
			case 2088:
				FlxTween.tween(camGame, {zoom: camGame.zoom + 1.5}, 0.8, {ease: FlxEase.quintIn});
			case 2096:
				if (ClientPrefs.data.flashing)
				{
					swaying = true;
					sway();
					camGame.shake(0.003, 100000);
				}
				alphas(['sky0a', 'sky0b', 'sky1a', 'sky1b', 'sky2a', 'sky2b'], 1);
				alphas(GUESTS, 0);
			case 2344:
				FlxTween.tween(camGame.scroll, {y: camGame.scroll.y - 500}, 0.88, {ease: FlxEase.quadIn});
			case 2352:
				camGame.shake(0, 0, null, true);
				if (swaying) calm();
				alphas(['cielo', 'isla', 'plataformas', 'luz'], 1);
			case 2752:
				for (spr in ([gf, p('plataformas'), dad] : Array<FlxSprite>)) slide(spr, -2000, 4, FlxEase.quadInOut);
			case 2896: ride();
			case 2990:
				FlxTween.tween(dad, {x: 100 + dad.positionArray[0]}, 4, {ease: FlxEase.cubeOut});
			case 3648:
				p('josejuanlike').alpha = 1;
				p('josejuanlike').animation.play('idle', true);
			case 4000:
				alphas(['bgChains', 'chains', 'shine'], 1);
				move(boyfriend, -1500, -600);
				dad.alpha = 0;
				setTitle('WE ARE BIKINI HORRORS');
				openStrums();
			case 4704:
				dad.alpha = 1;
				move(dad, -200, 325);
				boyfriend.alpha = 0;
				alphas(['bgPacma', 'swPacma'], 1);
				closeStrums();
			case 4737: finale();
			case 5201:
				if (fishEye == null) return;
				lateGameShaders.push(fishEye);
				refreshFilters();
				FlxTween.num(0, 1, 1, null, function(v:Float)
				{
					fishEye.setFloat('intensity', 0.3 * v);
					fishEye.setFloat('zoom', 1 + 0.4 * v);
				});
			case 5218:
				lateGameShaders.remove(fishEye);
				refreshFilters();
			case 5250:
				shaking = true;
		}
	}

	function move(char:Character, x:Float, y:Float)
		char.setPosition(char.x + x, char.y + y);

	function setTitle(title:String)
		if (!play.replaying) setWindowTitle(title);

	function rise(names:Array<String>)
		for (name in names) slide(p(name), -BOBS, 1.8);

	/** Paso 1312: abajo, en el fondo de la piscina. */
	function pool()
	{
		FlxTween.cancelTweensOf(dad);
		setCnPos(dad, -100, -325 + BOBS);
		slide(dad, -BOBS, 1.8);
		gf.visible = true;
		gf.y += BOBS;
		for (name in GUESTS.concat(['barnacles', 'Satan', 'Field'])) p(name).y += BOBS;
		slide(p('Field'), -BOBS, 1.8);
		alphas(GUESTS.concat(['barnacles', 'Satan', 'Field', 'phase2_0', 'phase2_1', 'phase2_2']), 1);
		setCnPos(boyfriend, 1418, cnY(boyfriend));
		fadeHud(1, 0.7);
		setTitle('MINIONS');
		play.health = 1;
		openStrums();
	}

	/** Paso 2896: en moto, con Jose Juan detras. */
	function ride()
	{
		FlxTween.cancelTweensOf(dad);
		FlxTween.cancelTweensOf(gf);
		setCnPos(dad, -900, 75);
		gf.alpha = 0;
		setCnPos(gf, 100, 144);
		move(boyfriend, 0, -200);
		for (layer in road) alphas(layer.names, 1);
		p('moto').alpha = 1;
		setTitle('SMOKING AND VAPING');
		closeStrums();
	}

	/** Paso 4737: Spongephanes vuela y llegan los amigos. */
	function finale()
	{
		boyfriend.alpha = 1;
		move(boyfriend, 1000, 400);
		flyX = cnX(dad) - 800;
		flyY = cnY(dad) - 1600;
		flying = true;
		p('platform').alpha = 1;
		water.visible = true;
		for (name => at in ['pp-subaru' => [-170, -270], 'pp-squidwirdy' => [-15, -600], 'pp-krabitipatiti' => [500, -300]])
		{
			var char:Character = friends.get(name);
			setCnPos(char, cnX(boyfriend) + at[0], cnY(boyfriend) + at[1]);
			char.visible = true;
			char.alpha = 1;
			char.dance();
		}
	}

	override function destroy()
	{
		swaying = false;
		if (swayTween != null) swayTween.cancel();
		for (timer in friendTimers) timer.cancel();
		if (loader != null) loader.destroy();
		super.destroy();
	}
}
