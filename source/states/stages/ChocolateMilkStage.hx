package states.stages;

import states.stages.SunkyStage.SunkyGameOver;
import states.stages.SunkyStage.W;
import states.stages.SunkyStage.H;
import states.stages.SunkyStage.BG;
import substates.GameOverSubstate;

/**
 * "Chocolate Milk" (Vs Sonic.exe, carpeta SUNKY), escenario "sunkeh". Port de stages/sunkeh.lua y data/chocolate-milk/*.lua del
 * mod (tools/ports/sonic_exe_extras.py), sobre SunkyStage (4:3, flechas, colores de la barra, bailes, game over):
 *  - La bola de discoteca cae (se queda parada hasta "bolita"), y a partir de ahi, cada 8 secciones (la segunda de cada ocho) cruza
 *    la pantalla uno de los 22 renders de Sunky, sin repetir hasta usarlos todos: el 35 % en recto (horizontal o vertical por
 *    el medio) y si no en diagonal, durante 16 pulsos.
 *  - "sunkyEvent": sunkympeg (el cartel "sonido" aparece), bolita (cae la bola y empiezan los renders), transIn/transOut (la
 *    leche cae y se lleva el escenario: fondo de cereales y leche que cambia a cada pulso, el suelo "floot", Sunky y BF
 *    clasicos), blackscreen/bobrisa/back (vuelta al escenario con los personajes de antes), spotlight/lightspot (foco sobre BF
 *    y el resto oscuro) y endsongg (negro al final).
 * El fondo de leche y los iconos se escalan a 1/zoom para llenar siempre la ventana (scrollFactor 0).
 */
@:access(states.PlayState)
class ChocolateMilkStage extends SunkyStage
{
	static inline final CHOCOLATE:String = 'chocolate-milk/';
	static final RENDERS:Array<String> = ['cereal', 'Ilustracion23', 'SunkyGiveYouCereal', 'sunkyMunch', 'sunkyPose', 'jajaxd', 'SunkehTake1',
		'sunkyrender', 'SUNKYYYYSYSYSYSYSYSY', 'sunkasd', 'sunkehhh', 'lunky', 'sunkyhog', 'sunkypoto', 'sunkypiss', 'sunkyrtx', 'sunkyevil',
		'schio', 'rabty', 'cooks', 'captain', 'cardoso'];

	var secondbg:Array<FlxSprite>;
	var icons:Array<FlxSprite>;
	var floot:FlxSprite;
	var tras:FlxSprite;
	var blackscr:FlxSprite;
	var sunkage:FlxSprite;
	var sunkdance:FlxSprite;
	var blackscr2:FlxSprite;
	var spotlight:FlxSprite;
	var renders:Array<FlxSprite>;
	var availableRenders:Array<Int>;
	var canRendersAppear:Bool;

	override function create()
	{
		super.create();
		introName = 'intro-chocolate';
		pauseMini = 'chocolate-milk';
		GameOverSubstate.custom = new SunkyGameOver('chocolate-milk/gameover/dancin', 'Dance');
		canRendersAppear = false;
		renders = [for (_ in RENDERS) null];
		availableRenders = [];
		secondbg = [];
		icons = [];

		// stages/sunkeh.lua
		buildStage(false);
		disco = discoBall();
		disco.animation.addByPrefix('drop', 'drop', 24, false);
		disco.animation.play('drop', true);
		disco.animation.pause(); // quieta hasta "bolita"
		disco.offset.set(290, 335);

		var iconNames:Array<String> = ['cereal', 'milk'];
		for (i in 0...2)
		{
			var bgSprite:FlxSprite = new FlxSprite().loadGraphic(Paths.image(CHOCOLATE + 'bg/bg' + (i + 1)));
			bgSprite.scrollFactor.set(0, 0);
			bgSprite.alpha = 0;
			bgSprite.antialiasing = ClientPrefs.data.antialiasing;
			bgSprite.visible = i == 0;
			add(bgSprite);
			secondbg.push(bgSprite);

			var icon:FlxSprite = new FlxSprite().loadGraphic(Paths.image(CHOCOLATE + 'bg/' + iconNames[i]));
			icon.scrollFactor.set(0, 0);
			icon.alpha = 0;
			icon.visible = i == 0;
			icon.antialiasing = ClientPrefs.data.antialiasing;
			add(icon);
			icons.push(icon);
		}
		floot = new FlxSprite(-420, -420).loadGraphic(Paths.image(CHOCOLATE + 'bg/floot'));
		floot.scale.set(2, 2);
		floot.updateHitbox();
		floot.alpha = 0;
		floot.antialiasing = ClientPrefs.data.antialiasing;
		add(floot);

		// sunkyEvent.lua: la leche que cae (en la camara del HUD, por debajo de las flechas)
		tras = new FlxSprite();
		tras.frames = Paths.getSparrowAtlas(CHOCOLATE + 'milk trasition');
		tras.animation.addByPrefix('falls', 'milk falls', 24, false);
		tras.animation.addByPrefix('go', 'milk go', 24, false);
		tras.animation.addByPrefix('static', 'milk static', 24, false);
		tras.alpha = 0;
		tras.cameras = [camHUD];
		tras.antialiasing = ClientPrefs.data.antialiasing;
		add(tras);
		startFlow();
	}

	override function createPost()
	{
		super.createPost();
		// lo de arriba del todo (camara de arriba)
		sunkdance = overlay('sonido');
		blackscr = rect(0, 0, W, H, FlxColor.BLACK);
		blackscr.alpha = 0;
		blackscr.cameras = [camOther];
		play.add(blackscr);
		sunkage = overlay('risa');

		// el foco sobre BF y la oscuridad que lo rodea (detras y delante de BF)
		blackscr2 = rect(-500, -400, 2400, 1800, FlxColor.BLACK);
		blackscr2.alpha = 0;
		play.insert(play.members.indexOf(play.boyfriendGroup), blackscr2);
		spotlight = new FlxSprite(boyfriend.x - 300, boyfriend.y - 700).loadGraphic(Paths.image(CHOCOLATE + 'light'));
		spotlight.alpha = 0;
		spotlight.antialiasing = ClientPrefs.data.antialiasing;
		play.insert(play.members.indexOf(play.boyfriendGroup) + 1, spotlight);

		play.addCharacterToList('chocolate-milk-sunky-classic', 1);
		play.addCharacterToList('chocolate-milk-bf-classic', 0);
		play.addCharacterToList('chocolate-milk-bf-special', 0);
		// los del principio, a los que se vuelve: no estan en la lista
		play.addCharacterToList('chocolate-milk-sunky', 1);
		play.addCharacterToList('chocolate-milk-bf', 0);
	}

	/** Una imagen a pantalla completa de arriba del todo, centrada en la ventana y a oscuras. */
	function overlay(name:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(CHOCOLATE + name));
		spr.setPosition((W - spr.width) / 2, (H - spr.height) / 2);
		spr.alpha = 0;
		spr.cameras = [camOther];
		spr.antialiasing = ClientPrefs.data.antialiasing;
		play.add(spr);
		return spr;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// la bola cae y se queda dando vueltas
		if (disco.animation.name == 'drop' && disco.animation.finished)
		{
			disco.animation.play('idle', true);
			disco.offset.set(0, 0);
		}
		// onUpdatePost de sunkeh.lua: el fondo y los iconos llenan la ventana sea cual sea el zoom
		var inv:Float = 1 / camGame.zoom;
		for (i in 0...2)
		{
			secondbg[i].scale.set(inv, inv);
			secondbg[i].updateHitbox();
			secondbg[i].setPosition((W - secondbg[i].width) / 2, (H - secondbg[i].height) / 2);
			icons[i].scale.set(0.7 * inv, 0.7 * inv);
			icons[i].updateHitbox();
			icons[i].setPosition((W - icons[i].width) / 2, (H - icons[i].height) / 2);
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBeat % 2 == 0)
		{
			var angle:Float = icons[1].angle == 0 ? 30 : 0;
			icons[0].angle = icons[1].angle = angle;
		}
		else
		{
			secondbg[1].visible = !secondbg[1].visible;
			icons[0].visible = !icons[0].visible;
			icons[1].visible = !icons[1].visible;
		}
	}

	override function sectionHit()
	{
		super.sectionHit();
		if (curSection % 8 == 1 && canRendersAppear) sendRender();
	}

	/** Un render al azar (sin repetir hasta agotarlos) que cruza la pantalla. */
	function sendRender()
	{
		if (play.distractionsHidden()) return; // carta verde: pasan por delante de las notas
		if (availableRenders.length == 0) availableRenders = [for (i in 1...RENDERS.length + 1) i];
		var render:Int = availableRenders.splice(FlxG.random.int(0, availableRenders.length - 1), 1)[0]; // 1-based, como en el mod
		var spr:FlxSprite = renders[render - 1];
		if (spr == null)
		{
			spr = new FlxSprite().loadGraphic(Paths.image(CHOCOLATE + 'renders/' + RENDERS[render - 1]));
			// scaleObjectByScreen(0.75)
			var factor:Float = Math.min(W / spr.width, H / spr.height);
			spr.setGraphicSize(Math.floor(spr.width * factor * 0.75), Math.floor(spr.height * factor * 0.75));
			spr.updateHitbox();
			spr.cameras = [camOther];
			spr.antialiasing = ClientPrefs.data.antialiasing;
			play.add(spr);
			renders[render - 1] = spr;
		}
		spr.visible = true;
		var time:Float = Conductor.crochet / (1000 / 16);
		var fromLeft:Bool = (render % 4) < 3;
		var fromTop:Bool = (render % 2) < 1;
		var done = function(_) spr.visible = false;
		FlxTween.cancelTweensOf(spr);
		if (FlxG.random.bool(35))
		{
			if (FlxG.random.bool())
			{
				spr.y = (H - spr.height) / 2;
				spr.x = fromLeft ? -spr.width : W;
				FlxTween.tween(spr, {x: fromLeft ? W : -spr.width}, time, {onComplete: done});
			}
			else
			{
				spr.x = (W - spr.width) / 2;
				spr.y = fromTop ? -spr.height : H;
				FlxTween.tween(spr, {y: fromTop ? H : -spr.height}, time, {onComplete: done});
			}
		}
		else
		{
			spr.x = fromLeft ? -spr.width : W;
			spr.y = fromTop ? -spr.height : H;
			FlxTween.tween(spr, {x: fromLeft ? W : -spr.width, y: fromTop ? H : -spr.height}, time, {onComplete: done});
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'sunkyEvent') return;
		var crochet:Float = Conductor.crochet;
		switch (value1.trim())
		{
			// carta verde: el cartel, el negro y la risa van en la camara de arriba y tapaban las flechas
			case 'sunkympeg':
				if (sunkdance != null && !play.distractionsHidden()) tweenTo('sunkdance', sunkdance, {alpha: 1}, 1);

			case 'bolita':
				cancelTween('sunkdance');
				dispose(sunkdance);
				sunkdance = null;
				disco.animation.resume();
				canRendersAppear = true;

			case 'transIn':
				tras.alpha = 1;
				tras.animation.play('falls', true);
				canRendersAppear = false;

			case 'transOut':
				tras.animation.play('go', true);
				for (i in 0...2)
				{
					icons[i].alpha = 1;
					secondbg[i].alpha = 1;
				}
				floot.alpha = 1;
				for (spr in [bg, floor, speakerL, speakerR, disco]) spr.alpha = 0;

			case 'blackscreen':
				if (!play.distractionsHidden()) blackscr.alpha = 1;

			case 'bobrisa':
				if (!play.distractionsHidden()) tweenTo('sunkage', sunkage, {alpha: 1}, crochet / (1000 / 3.9));

			case 'back':
				for (spr in secondbg.concat(icons).concat([floot])) spr.alpha = 0;
				for (spr in secondbg.concat(icons)) spr.visible = false;
				floot.visible = false;
				for (spr in [bg, floor, speakerL, speakerR, disco]) spr.alpha = 1;
				cancelTween('sunkage');
				sunkage.alpha = 0;
				blackscr.alpha = 0;
				play.triggerEvent('Change Character', 'dad', 'chocolate-milk-sunky', strumTime);
				play.triggerEvent('Change Character', 'bf', 'chocolate-milk-bf', strumTime);
				gf.alpha = 1;
				canRendersAppear = true;

			case 'spotlight':
				tweenTo('spotlight', spotlight, {alpha: 0.4}, 2);
				tweenTo('blackscr2', blackscr2, {alpha: 0.6}, 2);

			case 'lightspot':
				tweenTo('spotlight', spotlight, {alpha: 0}, 0.8);
				tweenTo('blackscr2', blackscr2, {alpha: 0}, 0.8);

			case 'endsongg':
				tweenTo('blackscr', blackscr, {alpha: 1}, crochet / 500);
		}
	}
}
