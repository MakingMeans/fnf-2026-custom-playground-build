package states.stages;

import backend.StageData;
import objects.Character;
import objects.Note;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * AKAGE: Reimagined (V-Slice 0.8, port de Scooby2372): escenario 'blanco' ('akage-blanco'), de tools/ports/akage.py.
 * Lo de sus scripts .hxc:
 * - stages/blanco.hxc: los fondos (tetobg y whitebg, y otherbg y akagetransparent que cambian con "stage test" y
 *   "colorbg"), la palabra AKAGE que bota, el fantasma de Miku y el meme; los rótulos a pantalla completa (camCutscene:
 *   aquí camOther) y las caras (camHUD, detrás de todo); las caras que saltan ("Jump Image"); la estela del rival
 *   ("Ghost Echo"); "Bounce Characters", "Float Characters" y "Screen Shake"; sin flechas del rival ni ratings.
 * - events/: camBetter ('other': la cámara va a un punto), "Flash Camera", "White Screen" y NoteSwapEvent (las notas de
 *   BF pasan de las de Teto a las de Miku y vuelven).
 * - modules/AkageHealthbar.hxc: la barra propia (Life Bar) con los iconos animados de BF, Teto, Miku y Teto que da
 *   miedo, "Hurt Player" (quita hasta 0,25, sin bajar de 0,05) y los eventos de iconos y color.
 * - AkageGameOver.hxc: el BF pera sobre blanco ('akage-bf-pear').
 * Los cambios de personaje son el 'Change Character' de Psych (el chart, convertido); PlayAnimation y FocusCamera, de
 * VSliceStage.
 * V-Slice no tiene barra ni texto de tiempo: se esconden junto a lo demás del HUD de Psych (`hidePsychHud`); el
 * @:access es para `timeTxt`, que en PlayState es privado.
 */
@:access(states.PlayState)
class AkageStage extends VSliceStage
{
	static inline var IMG:String = 'akage/';
	static final WORD_OFFSETS:Array<Float> = [0, -2, -4, -6, -8, -12, -16, -12, -8, -6, -4, -2, 0];
	static final GHOST_CHARS:Array<String> = ['akage-teto-chef', 'akage-teto-house', 'akage-teto-medic', 'akage-teto-classic'];

	var ak:Dynamic;

	var tetobg:FlxSprite;
	var otherbg:FlxSprite;
	var akagetransparent:FlxSprite;
	var whitebg:FlxSprite;
	var akageword:FlxSprite;
	var wordY:Float = 0;
	var wordIndex:Int = 0;
	var memeSprite:FlxSprite;
	var mikuGhost:FlxSprite;
	var whiteScreen:FlxSprite;
	/** Rótulos (camOther) y caras (camHUD) por el nombre de su evento, en minúsculas. */
	var toggles:Map<String, FlxSprite> = new Map();
	var jumps:Map<String, FlxSprite> = new Map();

	// personajes: sitio de cada uno sin mover (el mod los vuelve a poner en su sitio al cambiarlos)
	var basePos:Map<Character, FlxPoint> = new Map();
	var bounceActive:Bool = false;
	var bounceDelta:Float = 0;
	var bounceTween:FlxTween;
	var floatActive:Bool = false;
	var floatTimer:Float = 0;
	var floatSpeed:Float = 1.5;
	var floatRange:Float = 12;
	var floatDelta:Float = 0;

	// estela del rival
	var ghostSets:Map<String, Array<Character>> = new Map();
	var ghostActive:Bool = false;
	var ghostOffsets:Array<Float> = [0, 0, 0];
	var ghostAlphas:Array<Float> = [0, 0, 0];
	var activeGhost:String = '';
	var dadShift:Float = 0;
	var shiftTween:FlxTween;

	// barra de vida (AkageHealthbar)
	static inline var BAR_W:Int = 973;
	static inline var BAR_H:Int = 29;
	var barBG:FlxSprite;
	var tetoBar:FlxSprite;
	var mikuBar:FlxSprite;
	var lifeBar:FlxSprite;
	var iconBF:FlxSprite;
	var iconTeto:FlxSprite;
	var iconMiku:FlxSprite;
	var iconTetoScary:FlxSprite;
	var healthLerp:Float = 1;
	var iconBounce:Bool = false;
	var iconTweens:Array<FlxTween> = [];
	var scaryActive:Bool = false;
	var scaryCap:Float = 2;
	var barY:Float = 0;

	override function create()
	{
		super.create();
		var file:Dynamic = StageData.getStageFile(PlayState.curStage);
		var vsl:Dynamic = file != null ? Reflect.field(file, 'vslice') : null;
		ak = vsl != null ? Reflect.field(vsl, 'akage') : null;

		tetobg = bgSprite('bg/tetobg', -2000, -750, 2, 1.5, 489);
		otherbg = bgSprite('bg/otherbg', -2000, -750, 2, 1.5, 900);
		otherbg.alpha = 0;
		akagetransparent = bgSprite('bg/akagetransparent', -160, -30, 1.2, 1.2, 901);
		akagetransparent.scrollFactor.set(0.7, 0.7);
		akagetransparent.alpha = 0;
		whitebg = bgSprite('bg/whitebg', -1500, -750, 2, 1.5, 490);
		akageword = bgSprite('bg/akageword', -300, -370, 0.5, 0.5, 8000);
		wordY = akageword.y;
		memeSprite = bgSprite('game/meme', -1100, -360, 0.3, 0.3, 950);
		memeSprite.alpha = 0;
		memeSprite.visible = false;

		// lo que se cambia a media canción, ya cargado
		Paths.getSparrowAtlas(IMG + 'notes/miku');
		Paths.getSparrowAtlas(IMG + 'notes/miku-splash');
		GameOverSubstate.custom = new AkageGameOver();
	}

	function bgSprite(image:String, x:Float, y:Float, sx:Float, sy:Float, z:Float):FlxSprite
	{
		// como el mod: escala sin updateHitbox (crece desde el centro de la imagen)
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(IMG + image));
		spr.scale.set(sx, sy);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		propZ.set(spr, z);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		var play:PlayState = PlayState.instance;
		// V-Slice: GF con scroll 1 y todos bailan en cada pulso
		gfGroup.scrollFactor.set(1, 1);
		for (map in [play.boyfriendMap, play.dadMap, play.gfMap])
			for (char in map) char.danceEveryNumBeats = 1;
		for (char in play.gfMap) char.scrollFactor.set(1, 1);
		if (gf != null) gf.scrollFactor.set(1, 1);

		// estela: tres copias de cada Teto que la usa, detrás del rival
		for (name in GHOST_CHARS) ghostSet(name);

		// sin ratings ni flechas del rival; la barra y los iconos de Psych, fuera (la barra es la del mod)
		play.comboGroup.visible = false;
		for (strum in play.opponentStrums) strum.visible = false;
		hidePsychHud();

		// caras (camHUD, detrás de todo) y rótulos (camOther)
		var at:Int = play.members.indexOf(play.comboGroup);
		var game:Dynamic = ak != null ? ak.game : null;
		if (game != null)
			for (key in Reflect.fields(game))
			{
				var spr:FlxSprite = screenSprite('game/' + key, Reflect.field(game, key), camHUD);
				play.insert(at++, spr);
				toggles.set(key.toLowerCase(), spr);
			}
		var hud:Dynamic = ak != null ? ak.hud : null;
		if (hud != null)
			for (key in Reflect.fields(hud))
			{
				var spr:FlxSprite = screenSprite('hud/' + key.toLowerCase(), Reflect.field(hud, key), camOther);
				play.add(spr);
				toggles.set(key.toLowerCase(), spr);
			}
		whiteScreen = new FlxSprite().makeGraphic(Std.int(FlxG.width * 1.5), Std.int(FlxG.height * 1.5), FlxColor.WHITE);
		whiteScreen.screenCenter();
		whiteScreen.scrollFactor.set();
		whiteScreen.cameras = [camOther];
		whiteScreen.alpha = 0;
		play.add(whiteScreen);
		// el fantasma de Miku va en camCutscene con el sitio de la palabra (como en el mod: arriba a la izquierda)
		mikuGhost = new FlxSprite(akageword.x - 100, akageword.y + 30);
		mikuGhost.frames = Paths.getSparrowAtlas(IMG + 'miku-ghost');
		mikuGhost.animation.addByPrefix('idle', 'Símbolo', 24, true);
		mikuGhost.animation.play('idle', true);
		mikuGhost.antialiasing = ClientPrefs.data.antialiasing;
		mikuGhost.visible = false;
		mikuGhost.cameras = [camOther];
		play.add(mikuGhost);

		// caras que saltan (camHUD, debajo de la barra) y la barra
		var hudAt:Int = play.members.indexOf(play.noteGroup);
		var jumpData:Dynamic = ak != null ? ak.jump : null;
		for (key in ['BfHappy', 'TetoHappy'])
		{
			var d:Dynamic = jumpData != null ? Reflect.field(jumpData, key) : null;
			if (d == null) continue;
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(IMG + 'jump/' + key.toLowerCase()));
			var sc:Float = Math.min(Math.min(FlxG.width * 0.9 / d.w, FlxG.height * 0.84 / d.h), 1.0);
			spr.scale.set(sc / d.f, sc / d.f);
			spr.updateHitbox();
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.visible = false;
			spr.cameras = [camHUD];
			play.insert(hudAt++, spr);
			jumps.set(key, spr);
		}
		createBar(hudAt);

		focusOn(-1, 0, 0, 'INSTANT', null, 0); // camBetter 'other' (0, 0) al empezar
		startWordBounce();
	}

	function screenSprite(image:String, pos:Array<Float>, cam:FlxCamera):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(pos[0], pos[1]).loadGraphic(Paths.image(IMG + image));
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false;
		spr.cameras = [cam];
		return spr;
	}

	function hidePsychHud()
	{
		var play:PlayState = PlayState.instance;
		if (play.healthBar != null) play.healthBar.visible = false;
		if (play.iconP1 != null) play.iconP1.visible = false;
		if (play.iconP2 != null) play.iconP2.visible = false;
		if (play.scoreTxt != null) play.scoreTxt.visible = false;
		if (play.timeBar != null) play.timeBar.visible = false;
		if (play.timeTxt != null) play.timeTxt.visible = false;
	}

	function startWordBounce()
	{
		FlxTween.tween(akageword, {y: wordY + WORD_OFFSETS[wordIndex]}, 0.8, {ease: FlxEase.sineInOut, onComplete: function(_) {
			wordIndex = (wordIndex + 1) % WORD_OFFSETS.length;
			startWordBounce();
		}});
	}

	// ------------------------------------------------------------------ barra de vida
	function createBar(at:Int)
	{
		var play:PlayState = PlayState.instance;
		var baseX:Float = FlxG.width / 2 - BAR_W / 2;
		barY = ClientPrefs.data.downScroll ? FlxG.height * 0.1 : FlxG.height * 0.9 - BAR_UP; // healthBarBG de V-Slice
		barBG = barRect(0xFFEEDCDB, baseX + 6.5, barY + 8.5);
		mikuBar = barRect(0xFF2CD6E2, baseX + 8.5, barY + 6.5);
		mikuBar.visible = false;
		tetoBar = barRect(0xFFC15E6C, baseX + 8.5, barY + 6.5);
		lifeBar = new FlxSprite(baseX, barY);
		lifeBar.frames = Paths.getSparrowAtlas(IMG + 'hud/life-bar');
		lifeBar.animation.addByPrefix('idle', 'Bar', 12, true);
		lifeBar.animation.play('idle', true);
		iconTeto = barIcon('icon-teto', 'M icon');
		iconTeto.animation.addByPrefix('losing', 'M cry', 24, true);
		iconTetoScary = barIcon('icon-teto-scary', 'M gor');
		iconTetoScary.visible = false;
		iconMiku = barIcon('icon-miku', 'miku icon');
		iconMiku.visible = false;
		iconBF = barIcon('icon-bf', 'Bf icon');
		iconBF.scale.set(0.85, 0.85);
		iconTeto.scale.set(0.9, 0.9);
		for (spr in [barBG, mikuBar, tetoBar, lifeBar, iconTeto, iconTetoScary, iconMiku, iconBF])
		{
			spr.scrollFactor.set();
			spr.cameras = [camHUD];
			play.insert(at++, spr);
		}
		lifeBar.antialiasing = ClientPrefs.data.antialiasing;
		healthLerp = play.health;
		updateBar(0);
	}

	function barRect(color:FlxColor, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(BAR_W, BAR_H, color);
		spr.origin.x = 0;
		return spr;
	}

	function barIcon(image:String, prefix:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(0, barY - 70);
		spr.frames = Paths.getSparrowAtlas(IMG + 'hud/' + image);
		spr.animation.addByPrefix('idle', prefix, 24, true);
		spr.animation.play('idle', true);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function updateBar(elapsed:Float)
	{
		var play:PlayState = PlayState.instance;
		if (scaryActive)
		{
			// bloque naranja: mientras dura, aqui si se cura
			// un objeto que devuelve vida de golpe (1-Up, Paracetamol, Butcher's Knife) sube el tope: si no, se la quitaba el fotograma siguiente
			if (play.health - scaryCap > 0.15 && backend.Items.active.length > 0) scaryCap = Math.min(2, play.health);
			if (play.blockOn('orange')) scaryCap = Math.max(scaryCap, Math.min(play.health, 2));
			else if (backend.Items.count(backend.Items.ICE_FLOWER) > 0 && play.health > scaryCap) // Ice Flower: la mitad de lo que curaria
				scaryCap = Math.min(2, scaryCap + (play.health - scaryCap) / 3);
			play.capHealth(scaryCap);
			if (play.health < 0.05) play.health = 0.05;
		}
		healthLerp = FlxMath.bound(FlxMath.lerp(healthLerp, FlxMath.bound(play.health, 0, 2), FlxMath.bound(elapsed * 9, 0, 1)), 0, 2);
		var ratio:Float = healthLerp / 2;
		tetoBar.scale.x = mikuBar.scale.x = FlxMath.bound(1 - ratio, 0, 1);
		var divider:Float = FlxMath.bound(barBG.x + BAR_W * (1 - ratio), barBG.x + 95, barBG.x + BAR_W - 95);
		iconBF.x = divider - 26;
		iconTeto.x = divider - 150;
		iconMiku.x = divider - 165;
		iconTetoScary.x = divider - 150;
		if (!iconBounce) for (icon in [iconBF, iconTeto, iconTetoScary, iconMiku]) icon.y = barBG.y - 70;
		var cur:String = iconTeto.animation.curAnim != null ? iconTeto.animation.curAnim.name : '';
		if (healthLerp < 1.6 && cur != 'idle') iconTeto.animation.play('idle', true);
		else if (healthLerp >= 1.6 && cur != 'losing') iconTeto.animation.play('losing', true);
	}

	function barEvent(name:String, v1:String):Bool
	{
		var play:PlayState = PlayState.instance;
		var on:Bool = v1.toLowerCase() == 'on';
		switch (name)
		{
			case 'Hurt Player':
				var damage:Float = 0.1;
				var valid:Bool = true;
				if (v1 != '')
				{
					var parsed:Float = Std.parseFloat(v1);
					valid = !Math.isNaN(parsed) && parsed > 0;
					if (valid) damage = Math.min(parsed, 0.25);
				}
				if (valid && !backend.Cards.on('blue') && !play.blockOn('blue')) // la carta y el bloque azules paran los golpes (24/12/2026, decision suya)
				{
					var next:Float = Math.max(0.05, play.health - damage);
					play.health = next;
					if (scaryActive) scaryCap = Math.min(scaryCap, next);
				}
			case 'Icon Beat Bounce':
				iconBounce = on;
			case 'Toggle Teto Icon':
				iconTeto.visible = tetoBar.visible = on;
			case 'Toggle Miku Icon':
				iconMiku.visible = mikuBar.visible = on;
			case 'Toggle TetoScary Icon':
				scaryActive = on;
				play.noHealing = on; // de 60 a 70 s la vida no sube: carta naranja, los fallos quitan la mitad
				if (on && backend.Cards.on('orange') && play.cardHud != null) play.cardHud.use('orange');
				scaryCap = on ? FlxMath.bound(play.health, 0.05, 2) : 2;
				iconTetoScary.visible = on;
				if (on) tetoBar.visible = true;
			case 'Enemy Bar color':
				mikuBar.visible = on;
				tetoBar.visible = !on;
			default:
				return false;
		}
		return true;
	}

	// ------------------------------------------------------------------ bucle
	/**
	 * La base, como en el juego original y no como en el port a V-Slice (24/12/2026, comparada con un video en los mismos segundos): la camara va a 500 px de cada
	 * lado, no a 625, y se corre 30 px hacia la nota que se canta (`noteFollow`, que el port ya no hacia con 'other'); la barra, 36 px mas arriba. BF y Teto
	 * estan mas separados: sus sitios, en stages/akage-blanco.json.
	 */
	static inline final CAMERA_REACH:Float = 0.8;
	static inline final BAR_UP:Float = 36;
	var noteFollow:Float = 0;

	function followNotes()
	{
		var x:Float = 0, y:Float = 0;
		for (char in [dad, boyfriend])
		{
			var anim:String = char == null ? '' : char.getAnimationName();
			if (anim.startsWith('singLEFT')) x = -noteFollow;
			else if (anim.startsWith('singRIGHT')) x = noteFollow;
			else if (anim.startsWith('singUP')) y = -noteFollow;
			else if (anim.startsWith('singDOWN')) y = noteFollow;
		}
		camGame.targetOffset.set(x, y);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		var play:PlayState = PlayState.instance;
		if (play.paused) return;
		followNotes();
		hidePsychHud();
		updateBar(elapsed);

		if (floatActive)
		{
			floatTimer += elapsed * floatSpeed;
			floatDelta = Math.sin(floatTimer) * floatRange;
		}
		var moveY:Float = floatDelta + bounceDelta;
		if (boyfriend != null) boyfriend.y = base(boyfriend).y + moveY;
		if (dad != null)
		{
			var p:FlxPoint = base(dad);
			dad.x = p.x + dadShift;
			dad.y = p.y + moveY;
			updateGhosts();
		}
		for (note in play.notes.members)
			if (note != null && note.alive && !note.mustPress) note.visible = false;
	}

	function base(char:Character):FlxPoint
	{
		var p:FlxPoint = basePos.get(char);
		if (p == null)
		{
			p = FlxPoint.get(char.x, char.y);
			basePos.set(char, p);
		}
		return p;
	}

	override function beatHit()
	{
		super.beatHit();
		if (bounceActive)
		{
			if (bounceTween != null) bounceTween.cancel();
			bounceDelta = 0;
			bounceTween = FlxTween.num(0, 40, 0.06, {ease: FlxEase.sineOut, onComplete: function(_) {
				bounceTween = FlxTween.num(40, 0, 0.14, {ease: FlxEase.sineIn}, function(v:Float) bounceDelta = v);
			}}, function(v:Float) bounceDelta = v);
		}
		if (iconBounce)
		{
			for (t in iconTweens) t.cancel();
			iconTweens = [];
			var y:Float = barBG.y - 70;
			for (icon in [iconBF, iconTeto, iconMiku, iconTetoScary])
			{
				icon.y = y + 24;
				iconTweens.push(FlxTween.tween(icon, {y: y}, 0.24, {ease: FlxEase.sineOut}));
			}
		}
	}

	// ------------------------------------------------------------------ estela del rival (Ghost Echo)
	function ghostSet(name:String):Array<Character>
	{
		var set:Array<Character> = ghostSets.get(name);
		if (set != null) return set;
		set = [];
		var at:Int = members.indexOf(dadGroup);
		for (i in 0...3)
		{
			var clone:Character = new Character(0, 0, name);
			clone.active = false; // la animación la copia del rival
			clone.visible = false;
			clone.alpha = 0;
			insert(at, clone); // detrás del rival; la primera, la más cercana
			set.push(clone);
		}
		ghostSets.set(name, set);
		return set;
	}

	function hideGhosts(?except:String)
	{
		for (name => set in ghostSets)
		{
			if (name == except) continue;
			for (clone in set)
			{
				clone.visible = false;
				clone.alpha = 0;
			}
		}
	}

	function updateGhosts()
	{
		if (!ghostActive) return;
		var name:String = dad.curCharacter;
		if (name != activeGhost)
		{
			activeGhost = name;
			hideGhosts(name);
		}
		var set:Array<Character> = ghostSet(name);
		var anim:String = dad.getAnimationName();
		var frame:Int = dad.animation.curAnim != null ? dad.animation.curAnim.curFrame : 0;
		for (i in 0...set.length)
		{
			var clone:Character = set[i];
			clone.visible = ghostAlphas[i] > 0.001;
			if (!clone.visible) continue;
			clone.alpha = ghostAlphas[i];
			clone.flipX = dad.flipX;
			clone.scale.copyFrom(dad.scale);
			clone.scrollFactor.copyFrom(dad.scrollFactor);
			clone.x = dad.x + ghostOffsets[i];
			clone.y = dad.y;
			if (anim != null && anim.length > 0 && clone.hasAnimation(anim))
			{
				if (clone.getAnimationName() != anim) clone.playAnim(anim, true);
				if (clone.animation.curAnim != null) clone.animation.curAnim.curFrame = frame;
			}
		}
	}

	function ghostShift(target:Float, duration:Float)
	{
		if (shiftTween != null) shiftTween.cancel();
		shiftTween = null;
		if (duration <= 0)
		{
			dadShift = target;
			return;
		}
		shiftTween = FlxTween.num(dadShift, target, duration, {ease: FlxEase.cubeOut, onComplete: function(_) shiftTween = null},
			function(v:Float) dadShift = v);
	}

	function ghostEcho(action:String, mode:String)
	{
		if (action != 'on') return;
		if (mode.startsWith('ghost')) ghostActive = true;
		switch (mode)
		{
			case 'ghostleft1':
				ghostShift(-110, 0);
				ghostOffsets = [0, 0, 0];
				ghostAlphas = [0, 0, 0];
				hideGhosts();
			case 'ghostleft2':
				ghostOffsets[0] = 170;
				ghostAlphas[0] = 0.75;
			case 'ghostleft3':
				ghostOffsets[1] = 340;
				ghostAlphas[1] = 0.5;
			case 'ghostleft4':
				ghostOffsets[2] = 510;
				ghostAlphas[2] = 0.25;
			case 'ghostright1':
				ghostShift(140, 0);
				ghostOffsets = [0, 0, 0];
				ghostAlphas = [0, 0, 0];
				hideGhosts();
			case 'ghostright2':
				if (dadShift <= 0) ghostShift(140, 0);
				ghostOffsets[0] = -210;
				ghostAlphas[0] = 0.67;
			case 'ghostright3':
				ghostOffsets[1] = -420;
				ghostAlphas[1] = 0.34;
			case 'noghost':
				for (i in 0...3)
				{
					var idx:Int = i;
					if (ghostAlphas[idx] > 0)
						FlxTween.num(ghostAlphas[idx], 0, 0.1, {ease: FlxEase.cubeIn, onComplete: function(_) {
							ghostAlphas[idx] = 0;
							ghostOffsets[idx] = 0;
						}}, function(v:Float) ghostAlphas[idx] = v);
					else
						ghostOffsets[idx] = 0;
				}
				new FlxTimer().start(0.11, function(_) {
					if (ghostAlphas[0] <= 0.001 && ghostAlphas[1] <= 0.001 && ghostAlphas[2] <= 0.001)
					{
						ghostActive = false;
						hideGhosts();
					}
				});
				ghostShift(0, 0.25);
		}
	}

	// ------------------------------------------------------------------ eventos
	override function vsliceEvent(name:String, v:Dynamic, strumTime:Float)
	{
		var v1:String = v.value1 != null ? Std.string(v.value1) : '';
		var v2:String = v.value2 != null ? Std.string(v.value2) : '';
		var on:Bool = v1.toLowerCase() == 'on';
		if (barEvent(name, v1)) return;
		switch (name)
		{
			case 'camBetter':
				camGame.targetOffset.set(0, 0);
				noteFollow = v.noteFollow == true ? VSliceStage.num(v.noteOffset, 0) : 0;
				if (v.char == 'other') focusOn(-1, VSliceStage.num(v.xPos, 0) * CAMERA_REACH, VSliceStage.num(v.yPos, 0), 'CLASSIC', null, 0);
				else focusOn(v.char == 'dad' ? 1 : (v.char == 'gf' ? 2 : 0), VSliceStage.num(v.xPos, 0), VSliceStage.num(v.yPos, 0), 'CLASSIC', null, 0);
			case 'Flash Camera':
				var dur:Float = Std.parseFloat(v1);
				if (Math.isNaN(dur) || dur <= 0) dur = 1;
				if (ClientPrefs.data.flashing) camHUD.flash(FlxColor.WHITE, dur);
			case 'White Screen':
				var speed:Float = Std.parseFloat(v2);
				if (Math.isNaN(speed) || speed < 0) speed = 0.5;
				FlxTween.cancelTweensOf(whiteScreen);
				if (v1 == '' || v1.toLowerCase() == 'on') FlxTween.tween(whiteScreen, {alpha: 1}, speed);
				else if (v1.toLowerCase() == 'off') whiteScreen.alpha = 0;
			case 'NoteSwapEvent':
				swapNotes(Std.string(v.notestyle));
			case 'Jump Image':
				jumpImage(v1);
			case 'Screen Shake':
				var duration:Float = Std.parseFloat(v1 != '' ? v1 : '0.1');
				var intensity:Float = Std.parseFloat(v2 != '' ? v2 : '0.007');
				if (!Math.isNaN(duration) && !Math.isNaN(intensity) && duration > 0 && intensity > 0)
				{
					camGame.shake(intensity, duration);
					camHUD.shake(intensity, duration);
				}
			case 'Bounce Characters':
				bounceActive = on;
				if (!on)
				{
					if (bounceTween != null) bounceTween.cancel();
					bounceTween = null;
					bounceDelta = 0;
				}
			case 'Float Characters':
				floatActive = on;
				if (on)
				{
					floatTimer = 0;
					floatSpeed = 1.5;
					floatRange = 12;
					if (v2 != '')
					{
						var parts:Array<String> = v2.split(',');
						var sp:Float = Std.parseFloat(parts[0]);
						if (!Math.isNaN(sp)) floatSpeed = sp;
						if (parts.length > 1)
						{
							var rg:Float = Std.parseFloat(parts[1]);
							if (!Math.isNaN(rg)) floatRange = rg;
						}
					}
				}
				else floatDelta = 0;
			case 'Ghost Echo':
				ghostEcho(v1.toLowerCase(), v2);
			case 'stage test':
				switch (v1)
				{
					case 'otherbg':
						whitebg.alpha = 0;
						akageword.alpha = 0;
						otherbg.alpha = 1;
						akagetransparent.alpha = 1;
					case 'blanco':
						whitebg.alpha = 1;
						akageword.alpha = 1;
				}
			case 'colorbg':
				if (v1 == 'on')
				{
					otherbg.alpha = 0;
					akagetransparent.alpha = 0;
				}
				else if (v1 == 'off')
				{
					otherbg.alpha = 1;
					akagetransparent.alpha = 1;
				}
			case 'Show Miku Ghost':
				mikuGhost.alpha = 1;
				mikuGhost.visible = on;
				if (on) mikuGhost.animation.play('idle', true);
			case 'Akage Word':
				akageword.alpha = on ? 1 : 0;
			case 'Meme Appear':
				FlxTween.cancelTweensOf(memeSprite);
				memeSprite.visible = on;
				memeSprite.alpha = on ? 1 : 0;
				if (on)
				{
					memeSprite.x = -1100;
					FlxTween.tween(memeSprite, {x: -1300}, 0.6, {ease: FlxEase.circOut});
				}
			default:
				var spr:FlxSprite = toggles.get(name.toLowerCase());
				if (spr != null) spr.visible = on;
		}
	}

	function jumpImage(key:String)
	{
		var spr:FlxSprite = jumps.get(key);
		if (spr == null) return;
		FlxTween.cancelTweensOf(spr);
		spr.visible = true;
		spr.x = (FlxG.width - spr.width) / 2 + (key == 'BfHappy' ? -60 : 15);
		spr.y = FlxG.height;
		FlxTween.tween(spr, {y: FlxG.height - spr.height + 20}, 0.2, {ease: FlxEase.circOut, onComplete: function(_) {
			new FlxTimer().start(0.12, function(_) {
				FlxTween.tween(spr, {y: FlxG.height}, 0.18, {ease: FlxEase.circIn, onComplete: function(_) spr.visible = false});
			});
		}});
	}

	/** NoteSwapEvent: las flechas y notas de BF (también las que faltan por salir) con las de Teto o las de Miku. */
	function swapNotes(style:String)
	{
		if (style != 'teto' && style != 'miku') return;
		var play:PlayState = PlayState.instance;
		var tex:String = IMG + 'notes/' + style;
		for (strum in play.playerStrums) strum.texture = tex;
		var swap = function(note:Note) {
			if (note == null || !note.mustPress) return;
			note.texture = tex;
			note.noteSplashData.texture = tex + '-splash';
		};
		for (note in play.notes.members) swap(note);
		for (note in play.unspawnNotes) swap(note);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (Std.isOfType(SubState, GameOverSubstate))
			for (spr in [whiteScreen, mikuGhost]) if (spr != null) spr.visible = false;
	}

	override function destroy()
	{
		for (p in basePos) p.put();
		basePos = null;
		super.destroy();
	}
}

/** AkageGameOver.hxc: el BF pera centrado sobre blanco; la música del game over a los 2 s o al acabar su primera
 * animación, y al reintentar, 0,7 s y fundido a negro de 1,5 s (sonidos los de siempre). */
class AkageGameOver extends GameOverCustom
{
	var cam:FlxCamera;
	var time:Float = 0;
	var looping:Bool = false;

	public function new()
	{
		super();
		autoLoop = false;
		endFadeDelay = 0.7;
		endFadeTime = 1.5;
	}

	override function create()
	{
		cam = new FlxCamera();
		cam.bgColor = FlxColor.WHITE;
		FlxG.cameras.add(cam, false);
		var bf:Character = sub.boyfriend;
		bf.cameras = [cam];
		bf.scrollFactor.set();
		bf.screenCenter();
	}

	override function update(elapsed:Float)
	{
		if (looping || sub.isEnding) return;
		time += elapsed;
		var bf:Character = sub.boyfriend;
		if (time >= 2 || (bf.getAnimationName() == 'firstDeath' && bf.isAnimationFinished()))
		{
			looping = true;
			sub.startDeathLoop();
		}
	}

	override function confirm()
	{
		looping = true;
		new FlxTimer().start(endFadeDelay, function(_) cam.fade(FlxColor.BLACK, endFadeTime, false));
	}
}
