package states.stages.objects;

/**
 * Las secciones de dibujo (24/12/2026, PLAN_CORRECCIONES_24-12, seccion 7): en un hueco sin notas cae una hoja con un dibujo a medio hacer y hay que
 * completar lo que falta, que la hoja ensena en rojo (el usuario, 26/12/2026: como en Frickbear's 3), con el raton (o con el stick y el boton de esquivar, como en
 * No Party) y entregarlo con ESPACIO. Los dibujos son suyos, de su Gemini: lo hecho en negro y lo que falta en rojo, para repasarlo encima. El cursor es el raton de siempre, el de Windows; con mando o
 * con el bot, que no tienen raton que seguir, la flecha de No Party (el usuario, 26/12/2026: nada de lapiz). Si hay varias, dice cual es (1/2). Entregada, sale el porcentaje de lo que habia que completar; por debajo de 60 quita
 * vida (una en blanco, el 55 % de la barra: dos matan; el usuario, 26/12/2026) y por encima de 85 cura. Al acabarse el tiempo se entrega sola con lo
 * que lleve; ESPACIO es solo para entregar antes.
 * Antes de cada hoja sale «DRAW!» en grande (el usuario, 26/12/2026): entra `EARLY` ms antes de su hueco y la hoja cae `LATE` ms despues.
 *
 * La hoja, el lapiz y la nota estan en `SketchSheet`. Los huecos, `sketch` en `data/song_extras.json`: [de, a, dibujo o lista de dibujos, de la que sale uno al azar] en ms.
 * El bot lo calca solo; `-autodraw <0-100>`, hasta esa parte y con sus consecuencias. Con `-scribble`, garabatea en zigzag toda la hoja (para probar la nota).
 */
class SketchPages
{
	/** De aqui para abajo quita vida. Hasta el 25/12/2026 eran 50, con 12 y 18 px (mas exigente, lo pidio el usuario). */
	static inline final PASS:Float = 60;
	/** Lo que quita una hoja en blanco (el 55 % de la barra, que entera es 2: dos sin dibujar matan) y lo mas que cura una perfecta. */
	static inline final HURT:Float = 1.1;
	static inline final HEAL:Float = 0.35;
	/** El «DRAW!»: cuanto antes del hueco entra (antes de cada hoja hay 0,45 s sin notas como poco) y cuanto despues cae la hoja. */
	static inline final EARLY:Float = 450;
	static inline final LATE:Float = 500;

	public var pages:Array<Array<Dynamic>>;
	/** Hay una hoja en pantalla. */
	public var isOpen(get, never):Bool;
	inline function get_isOpen():Bool return current > -1;

	var play:PlayState;
	var sheet:SketchSheet;
	var result:FlxText;
	var remark:FlxText;
	var shout:FlxText;
	/** Debajo del «DRAW!», que hay que hacer. */
	var order:FlxText;
	/** La hoja que ya se ha anunciado. */
	var shouted:Int = -1;

	var current:Int = -1;
	/** La nota de cada hoja ya entregada (si la Syringe la repite, la nueva). */
	var scores:Map<Int, Float> = new Map();
	var done:Int = 0;
	var open:Bool = false;
	var auto:Float = -1;
	var tweens:Array<FlxTween> = [];
	var paused:Bool = false;

	public function new(play:PlayState, cam:FlxCamera, pages:Array<Dynamic>)
	{
		this.play = play;
		this.pages = [];
		sheet = new SketchSheet(cam, spr -> play.add(spr));
		var used:Array<String> = [];
		for (page in (cast pages : Array<Array<Dynamic>>)) // una hoja con varios dibujos posibles: uno al azar, sin repetir en la cancion
		{
			var names:Array<String> = Std.isOfType(page[2], Array) ? cast page[2] : [page[2]];
			var left:Array<String> = names.filter(n -> !used.contains(n));
			var name:String = FlxG.random.getObject(left.length > 0 ? left : names);
			var at:Int = Sys.args().indexOf('-sketch'); // en las pruebas, el que se diga, este o no en ese hueco
			if (at > -1 && Reflect.hasField(sheet.drawings, Sys.args()[at + 1])) name = Sys.args()[at + 1];
			used.push(name);
			this.pages.push([page[0], page[1], name]);
			sheet.preload(name);
		}
		var at:Int = Sys.args().indexOf('-autodraw');
		if (at > -1) auto = Std.parseFloat(Sys.args()[at + 1]);

		result = text(58);
		remark = text(30);
		shout = text(190, 0xFFFFE14D);
		shout.borderSize = 8;
		shout.text = 'DRAW!';
		order = text(48);
		order.text = backend.GameLines.at('song_prompts', 4);
		for (spr in [result, remark, shout, order])
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			spr.antialiasing = ClientPrefs.data.antialiasing;
			play.add(spr);
		}
		Paths.sound('introGo');
	}

	function text(size:Int, color:FlxColor = FlxColor.WHITE):FlxText
	{
		var out:FlxText = new FlxText(0, 0, FlxG.width, '', size);
		out.setFormat(Paths.font('vcr.ttf'), size, color, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		out.borderSize = 3;
		return out;
	}

	public function update(elapsed:Float)
	{
		if (play.paused || paused) return;
		var ms:Float = Conductor.songPosition;
		if (current < 0)
		{
			if (done < pages.length && ms >= pages[done][0] - EARLY && !play.isDead && !play.endingSong)
			{
				if (ms >= pages[done][1] - 3000) done++;
				else
				{
					if (shouted != done) announce(done);
					if (ms >= pages[done][0] + LATE) start(done);
				}
			}
			return;
		}
		if (!open) return;
		sheet.place();
		var left:Float = (pages[current][1] - ms) / 1000;
		var whole:Float = (pages[current][1] - pages[current][0]) / 1000;
		sheet.time(left, whole);

		#if debug if (backend.BetaTester.on && auto < 0) auto = backend.BetaTester.drawing(); #end
		var bot:Bool = play.cpuControlled || auto >= 0;
		var end:Float = sheet.botTotal * (auto >= 0 ? auto / 100 : 1);
		// el bot acaba con un cuarto del tiempo de sobra
		if (!bot) sheet.draw(elapsed);
		else if (ms >= pages[current][0] + 900) sheet.follow(elapsed, sheet.botTotal / (whole * 0.75 - 0.9), end);
		sheet.after(elapsed, bot);
		if (!bot && sheet.handed() || left <= 0 || bot && sheet.botAt >= end) submit(); // al acabarse el tiempo, con lo que lleve
	}

	// ------------------------------------------------------------------ la hoja

	/** «DRAW!» en medio de la pantalla: aparece de golpe y se va cuando la hoja ya esta cayendo. */
	function announce(i:Int)
	{
		shouted = i;
		result.visible = remark.visible = false;
		shout.visible = true;
		shout.alpha = 1;
		shout.scale.set(1.8, 1.8);
		shout.setPosition(0, (FlxG.height - shout.height) / 2);
		order.visible = true;
		order.alpha = 0;
		order.setPosition(0, FlxG.height / 2 + 130);
		tweens.push(FlxTween.tween(order, {alpha: 1, y: FlxG.height / 2 + 110}, 0.2, {ease: FlxEase.quadOut}));
		tweens.push(FlxTween.tween(shout.scale, {x: 1, y: 1}, 0.25, {ease: FlxEase.backOut}));
		tweens.push(FlxTween.tween(shout, {alpha: 0}, 0.35, {startDelay: (EARLY + LATE) / 1000 - 0.1, onComplete: _ -> shout.visible = false}));
		tweens.push(FlxTween.tween(order, {alpha: 0}, 0.35, {startDelay: (EARLY + LATE) / 1000 - 0.1, onComplete: _ -> order.visible = false}));
		FlxG.sound.play(Paths.sound('introGo'), 0.7);
	}

	function start(i:Int)
	{
		current = i;
		done = i + 1;
		play.sawMechanic('drawing');
		play.phase = true;
		sheet.load(pages[i][2]);
		sheet.title.text = backend.GameLines.at('song_prompts', 4) + (pages.length > 1 ? '  ${i + 1}/${pages.length}' : '');
		result.visible = remark.visible = false;
		var paper:FlxSprite = sheet.paper;
		paper.x = (FlxG.width - paper.width) / 2;
		paper.y = -paper.height - 40;
		paper.angle = -9;
		sheet.place();
		tweens.push(FlxTween.tween(paper, {y: (FlxG.height - paper.height) / 2, angle: 0}, 0.75, {ease: FlxEase.bounceOut, onUpdate: _ -> sheet.place()}));
		FlxG.sound.play(Paths.sound('sketch/page'), 0.7);
		sheet.takeMouse();
		open = true;
	}

	// ------------------------------------------------------------------ la nota

	function submit()
	{
		if (!open) return;
		open = false;
		sheet.finish();
		play.phase = false;
		var got:Float = Math.round(sheet.score() * 100) / 100;
		var change:Float = got < PASS ? -HURT * (PASS - got) / PASS : got > 85 ? HEAL * (got - 85) / 15 : 0;
		if (!play.cpuControlled || auto >= 0)
		{
			if (change < 0) play.health += change * play.healthLoss; // puede matar
			else if (change > 0 && !play.noHealing) play.health = Math.min(play.maxHealth, play.health + change * play.healthGain);
		}
		scores[current] = got;
		play.ownScore = got;
		for (score in scores) play.ownScore = Math.min(play.ownScore, score); // la peor de las hojas (mision 'own': Weathergirl)
		#if debug
		trace('DIBUJO ${pages[current][2]}: $got%, vida $change, la peor ${play.ownScore}');
		#end
		#if debug if (backend.BetaTester.on) auto = -1; #end
		result.text = '$got%';
		result.color = got < PASS ? 0xFFFF5A5A : got > 85 ? 0xFF7CF08A : FlxColor.WHITE;
		remark.text = sheet.remark(got);
		result.setPosition(0, FlxG.height / 2 - 60);
		remark.setPosition(0, FlxG.height / 2 + 32);
		tweens.push(FlxTween.tween(remark, {alpha: 1, y: FlxG.height / 2 + 12}, 0.22, {ease: FlxEase.quadOut, startDelay: 0.12}));
		result.visible = remark.visible = true;
		result.alpha = 1;
		remark.alpha = 0;
		result.scale.set(1.5, 1.5);
		FlxG.sound.play(Paths.sound(got < PASS ? 'sketch/bad' : got > 85 ? 'sketch/great' : 'sketch/good'), 0.7);
		tweens.push(FlxTween.tween(result.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.backOut}));
		tweens.push(FlxTween.tween(sheet.paper, {y: FlxG.height + 60, angle: 14}, 0.8, {ease: FlxEase.quadIn, startDelay: 0.35, onUpdate: _ -> sheet.place(), onComplete: function(_)
		{
			sheet.hide();
			current = -1;
		}}));
		for (spr in [result, remark]) tweens.push(FlxTween.tween(spr, {alpha: 0}, 0.35, {startDelay: 1.5}));
	}

	/** La pausa tapa la hoja: el raton de siempre y ningun trazo a medias. */
	public function onPause(on:Bool)
	{
		paused = on;
		sheet.pause(on);
	}

	public function destroy()
	{
		for (tween in tweens) tween.cancel();
		sheet.destroy();
		play = null;
	}
}
