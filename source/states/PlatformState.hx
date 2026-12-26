package states;

import backend.Cards;
import backend.OverworldData;
import backend.OverworldMusic;
import backend.Raymond;
import backend.platform.PlatformLevels;
import backend.platform.PlatformWorld;
import flixel.FlxCamera;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.RaymondDialogue;
import objects.UndertaleUI;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;

/**
 * Un nivel de plataformas (25/12/2026, peticion suya; docs/specs/platforming.md): lo que hay antes de cada interruptor y de los cuatro castillos de los key items.
 * Solo tiene precipicios, que devuelven al principio, y se puede salir cuando se quiera. Los bloques «!» de los interruptores ya pulsados son de verdad.
 *  - Interruptor: al final esta el boton. Se pisa, los bloques de su color se llenan y sale su carta (lo que antes era una sala aparte).
 *  - Castillo: al final esta la puerta, y no hay que volver a pasarlo.
 *  - Hakurei II acaba en un camino largo sin precipicios donde sale Raymond.
 * Como se mueve todo: backend/platform/PlatformWorld. Aqui, lo que se ve. Un pixel de SMW son 4 de la pantalla.
 */
class PlatformState extends MusicBeatState
{
	static inline final ZOOM:Int = 4;
	static inline final VIEW_W:Float = 320;
	static inline final VIEW_H:Float = 180;
	static inline final STEP:Float = 1 / 60;
	static inline final TILE:Int = PlatformWorld.TILE;
	static inline final CARD_SCALE:Int = 5;
	static inline final CARD_Y:Float = 112;
	static inline final BOX_Y:Float = 534;
	/** Lo que tapa cada barra negra de la escena, en pixeles de la pantalla. */
	static inline final BARS:Int = 96;

	final level:String;
	final mapWorld:String;
	final nodeId:String;
	final info:CardInfo;

	var world:PlatformWorld;
	var clock:Float = 0;
	var lastX:Float;
	var lastY:Float;
	/** Un salto pedido entre dos pasos no se pierde. */
	var tapped:Bool = false;
	/** El jugador no manda: se ha pulsado el boton, habla Raymond o se esta cayendo. */
	var locked:Bool = false;
	var leaving:Bool = false;
	var falls:Int = 0;
	var time:Float = 0;

	var cam:FlxCamera;
	var hud:FlxCamera;
	/** Lo que mira la camara (el centro), si no es a BF. */
	var focus:Float = -1;
	var viewX:Float = 0;
	var viewY:Float = 0;
	var backdrop:Array<FlxSprite> = [];
	var backBoth:Bool = false;

	var bf:FlxSprite;
	var facing:Bool = true;
	var pose:String = null;
	var blocks:Array<{spr:FlxSprite, color:String, x:Float, y:Float}> = [];
	var things:Array<FlxSprite> = [];
	var button:FlxSprite;
	var door:FlxSprite;
	var springs:Array<{spr:FlxSprite, time:Float}> = [];
	var front:Array<FlxSprite> = [];
	var veil:FlxSprite;

	var box:FlxGroup;
	var title:FlxText;
	var body:FlxText;
	var note:FlxText;
	var arrow:FlxSprite;
	var full:String = '';
	var shown:Float = 0;
	var hint:FlxText;
	var hintTime:Float = 0;
	/** El menu de ESC, y donde esta el corazon. */
	var menu:FlxGroup;
	var heart:FlxSprite;
	var row:Int = 0;

	var card:FlxSprite;
	/** Ya tiene la carta: aceptar vuelve al mapa. */
	var finished:Bool = false;

	/** `card`: el del interruptor de ese color; null, el de un castillo. */
	public function new(level:String, mapWorld:String, nodeId:String, ?card:String)
	{
		super();
		this.level = level;
		this.mapWorld = mapWorld;
		this.nodeId = nodeId;
		info = card == null ? null : Cards.info(card);
	}

	// ------------------------------------------------------------------ montarlo
	override function create()
	{
		persistentUpdate = true;
		cam = new FlxCamera(0, 0, FlxG.width, FlxG.height, ZOOM);
		cam.bgColor = FlxColor.BLACK;
		cam.pixelPerfectRender = false;
		hud = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		hud.bgColor.alpha = 0;
		FlxG.cameras.reset(cam);
		FlxG.cameras.add(hud, false);
		FlxG.cameras.setDefaultDrawTarget(cam, true);
		_psychCameraInitialized = true; // la suya la quitaria

		world = new PlatformWorld(PlatformLevels.load(level), PlatformLevels.solid());
		var again:Bool = info != null && OverworldData.isCompleted(mapWorld, nodeId) && Cards.has(info.id);
		if (again)
		{
			world.pressed = true;
			world.standByButton();
			if (!world.solid.contains(info.id)) world.solid.push(info.id);
		}
		remember();

		makeBack();
		add(new FlxSprite().loadGraphic(paint()));
		makeBlocks();
		makeGoal();
		makeThings();
		add(bf = sprite('platform/bf', [
			['idle', 'MarioIdle', 1], ['walk', 'MarioRight', 12], ['run', 'MarioRunRight', 16], ['jump', 'MarioJumpRight0000', 1], ['fall', 'MarioJumpRight0001', 1],
			['leap', 'MarioJumpRunRight', 1], ['duck', 'MarioDuck', 1], ['front', 'MarioFront', 1], ['back', 'MarioBack', 1], ['win', 'MarioVictory', 1], ['oh', 'MarioOh', 1]]));
		makeFront();
		makeHud();
		veil = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		veil.cameras = [hud];
		add(veil);
		FlxTween.tween(veil, {alpha: 0}, 0.4);

		super.create();
		draw0();
		look(true);
		OverworldMusic.play('platform/$level');

		if (again)
		{
			finished = locked = true;
			say('* This switch is already pressed.', FlxColor.WHITE, 'It gave you the ${info.name}.');
		}
		else tell('${key('pf_left')} ${key('pf_right')} move     ${key('pf_jump')} jump     ${key('pf_run')} run     ${key('ow_back')} leave', 7);

		#if debug
		var at:Int = Sys.args().indexOf('-platform-at'); // -platform-at <columna>: empieza en ese sitio, en el primer suelo que haya
		if (at > -1) jumpTo(Std.parseInt(Sys.args()[at + 1]));
		at = Sys.args().indexOf('-platform-demo'); // -platform-demo <solucion.json>: lo juega solo (tools/platform_check)
		if (at > -1)
		{
			demo = haxe.Json.parse(sys.io.File.getContent(Sys.args()[at + 1]));
			world.skill = 940;
		}
		#end
	}

	function key(name:String):String
		return '[' + backend.InputFormatter.actionName(name).toUpperCase() + ']';

	function sprite(image:String, anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(image);
		for (anim in anims) spr.animation.addByPrefix(anim[0], anim[1], anim[2], true);
		spr.animation.play(anims[0][0]);
		spr.updateHitbox(); // en la hoja hay piezas de varios tamanos: sin esto mide lo que la primera
		spr.antialiasing = false;
		return spr;
	}

	/** El cielo, quieto, y delante su pieza, que va a la cuarta parte de lo que anda la camara. */
	function makeBack()
	{
		var sky:FlxSprite = new FlxSprite().loadGraphic(Paths.image('platform/backs/${world.file.back}_sky'));
		sky.scrollFactor.set();
		add(sky);
		backdrop.push(sky);
		if (!Paths.fileExists('images/platform/backs/${world.file.back}.png', IMAGE)) return;
		var graphic = Paths.image('platform/backs/${world.file.back}');
		backBoth = graphic.height > VIEW_H * 2 - 60 && ['w5', 'uprising', 'hakurei'].contains(world.file.back);
		for (i in 0...(backBoth ? 4 : 2)) // de 486 a 512 de ancho: con dos se cubre siempre la vista
		{
			var piece:FlxSprite = new FlxSprite().loadGraphic(graphic);
			add(piece);
			backdrop.push(piece);
		}
		for (spr in backdrop) spr.antialiasing = false;
	}

	/** El terreno, en una sola imagen: cada casilla, de cuatro trozos de 8, segun lo que tenga al lado. Y las tablas quietas. */
	function paint():BitmapData
	{
		var out:BitmapData = new BitmapData(world.columns * TILE, world.lines * TILE, true, 0);
		var art:BitmapData = Paths.image('platform/${world.file.theme}', null, false).bitmap; // sin pasarla a la grafica: hay que leerla
		inline function earth(x:Int, y:Int):Bool
			return y >= world.lines || y >= 0 && (x < 0 || x >= world.columns ? world.at(x < 0 ? 0 : world.columns - 1, y) == '#' : world.at(x, y) == '#');
		var from:Rectangle = new Rectangle(0, 0, 8, 8);
		var to:Point = new Point();
		for (y in 0...world.lines)
			for (x in 0...world.columns)
			{
				if (world.at(x, y) != '#') continue;
				var left:Bool = earth(x - 1, y), right:Bool = earth(x + 1, y), up:Bool = earth(x, y - 1), down:Bool = earth(x, y + 1);
				for (qy in 0...2)
					for (qx in 0...2)
					{
						from.x = 8 * (!left && (qx == 0 || right) ? qx : !right && (qx == 1 || left) ? 4 + qx : 2 + qx);
						from.y = 8 * (!up && (qy == 0 || down) ? qy : !down && (qy == 1 || up) ? 4 + qy : 2 + qy);
						to.setTo(x * TILE + qx * 8, y * TILE + qy * 8);
						out.copyPixels(art, from, to);
					}
			}
		return out;
	}

	function makeBlocks()
	{
		for (y in 0...world.lines)
		{
			var x:Int = 0;
			while (x < world.columns)
			{
				var char:String = world.at(x, y);
				var color:String = PlatformWorld.colorOf(char);
				if (color != null)
				{
					var spr:FlxSprite = sprite('cards/blocks', [['empty', 'empty_${color}0', 1], ['solid', '${color}0', 1]]);
					spr.setPosition(x * TILE, y * TILE);
					spr.animation.play(world.solid.contains(color) ? 'solid' : 'empty');
					blocks.push({spr: spr, color: color, x: spr.x, y: spr.y});
					add(spr);
				}
				else if (char == '^')
				{
					var spr:FlxSprite = sprite('platform/things', [['rest', 'spring0000', 1], ['push', 'spring0002', 1]]);
					spr.setPosition(x * TILE, y * TILE);
					springs.push({spr: spr, time: 0});
					add(spr);
				}
				else if (char == '=')
				{
					var wide:Int = 1;
					while (world.at(x + wide, y) == '=') wide++;
					add(plank(world.file.plank, wide, x * TILE, y * TILE));
					x += wide - 1;
				}
				x++;
			}
		}
	}

	function plank(style:String, wide:Int, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = sprite('platform/things', [['still', '${style}_${Std.int(FlxMath.bound(wide, 2, 5))}0', 1]]);
		spr.setPosition(x, y);
		return spr;
	}

	function makeGoal()
	{
		if (info != null)
		{
			var at:Array<Int> = world.buttonAt();
			button = sprite('cards/switch', [['idle', '${info.id}0', 1], ['pressed', 'pressed_${info.id}0', 1]]);
			button.setPosition(at[0] * TILE, (at[1] - 1) * TILE);
			if (world.pressed) button.animation.play('pressed');
			add(button);
		}
		else
		{
			var at:Array<Int> = world.doorAt();
			door = sprite('platform/things', [['still', 'door_$level', 1]]);
			door.setPosition(at[0] * TILE + 8 - door.width / 2, (at[1] + 1) * TILE - door.height);
			add(door);
		}
	}

	function makeThings()
		for (thing in world.file.things)
		{
			var style:String = switch (thing.kind)
			{
				case 'crumble': 'crumble';
				case 'log': 'log';
				case 'blink': thing.phase == 0 ? 'blinka' : 'blinkb';
				default: world.file.plank;
			}
			var spr:FlxSprite = plank(style, thing.w, 0, 0);
			things.push(spr);
			add(spr);
		}

	/** Lo del fondo de los precipicios: una tira que se mueve despacio. */
	function makeFront()
	{
		if (world.file.front == '') return;
		var graphic = Paths.image('platform/front_${world.file.front}');
		for (i in 0...Std.int(VIEW_W / graphic.width) + 2)
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(graphic);
			spr.antialiasing = false;
			front.push(spr);
			add(spr);
		}
	}

	function makeHud()
	{
		hint = UndertaleUI.text(0, 34, FlxG.width, '', FlxColor.WHITE, CENTER, 32);
		hint.setBorderStyle(OUTLINE, FlxColor.BLACK, 3);
		hint.cameras = [hud];
		hint.alpha = 0;
		add(hint);
		if (info == null) return;
		card = UndertaleUI.card(0, CARD_Y, info.id, CARD_SCALE);
		card.screenCenter(X);
		card.visible = false;
		card.cameras = [hud];
		add(card);
		box = new FlxGroup();
		box.add(UndertaleUI.box(200, BOX_Y, 880, 172));
		box.add(title = UndertaleUI.text(232, BOX_Y + 20, 820));
		box.add(body = UndertaleUI.text(232, BOX_Y + 54, 820));
		box.add(note = UndertaleUI.text(232, BOX_Y + 126, 820, '', UndertaleUI.GRAY));
		box.add(arrow = UndertaleUI.arrow(1080 - 46, BOX_Y + 172 - 36));
		box.cameras = [hud];
		box.visible = false;
		add(box);
	}

	/** Una linea arriba, unos segundos. */
	function tell(text:String, seconds:Float)
	{
		hint.text = text;
		hintTime = seconds;
	}

	// ------------------------------------------------------------------ jugar
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		#if debug
		var at:Int = Sys.args().indexOf('-platform-win'); // -platform-win <s>: pasado a los s segundos
		if (at > -1 && time > Std.parseFloat(Sys.args()[at + 1])) skip();
		if (Sys.args().contains('-platform-tour') && !locked && Std.int(time / TOUR) > stop && stop < 8) // -platform-tour: nueve paradas, de punta a punta
			jumpTo(Std.int((world.columns - 12) * (stop = Std.int(time / TOUR)) / 8) + 2);
		#end
		hintTime -= elapsed;
		hint.alpha = FlxMath.bound(hintTime * 2, 0, 1);
		if (box != null && box.visible) typeBox(elapsed);

		if (menu != null) menuKeys();
		else if (!leaving)
		{
			if (talk != null) talkKeys();
			else if (finished)
			{
				card.y = CARD_Y + Math.round(Math.sin(time * 2.4) * 2) * CARD_SCALE / 2;
				if (controls.justPressed('ow_accept') || controls.justPressed('ow_back') || FlxG.mouse.justPressed)
				{
					if (body.text.length < full.length) shown = full.length;
					else leave();
				}
			}
			else if (!locked && controls.justPressed('ow_back')) openMenu();
		}

		if (menu == null)
		{
			if (!locked && controls.justPressed('pf_jump')) tapped = true;
			playScene(elapsed);
			clock += Math.min(elapsed, 0.1) #if debug * (locked ? 1 : speed) #end;
			while (clock >= STEP)
			{
				clock -= STEP;
				remember();
				advance();
			}
		}
		draw0();
		look(false);
	}

	function remember()
	{
		lastX = world.state.x;
		lastY = world.state.y;
	}

	function advance()
	{
		if (walk != null) // la escena: Raymond anda sola
		{
			world.step(false, false, false, false);
			return;
		}
		if (world.state.dead || (world.state.won && !finished)) return;
		var left:Bool = !locked && controls.pressed('pf_left');
		var right:Bool = !locked && controls.pressed('pf_right');
		var jump:Bool = !locked && (tapped || controls.pressed('pf_jump'));
		var run:Bool = !locked && controls.pressed('pf_run');
		tapped = false;
		#if debug
		if (demo != null && !locked)
		{
			var act:Int = Std.int(world.state.frame / demo.hold);
			act = act < demo.acts.length ? demo.acts[act] : 4;
			left = act > 5;
			right = act < 4;
			jump = act == 1 || act == 3 || act == 5 || act == 7;
			run = act < 2 || act == 7;
		}
		#end
		if (left != right) facing = right;
		ducking = !locked && controls.pressed('pf_down') && world.state.air == 0;
		world.step(left && !ducking, right && !ducking, jump, run);
		for (what in world.heard)
			switch (what)
			{
				case 'jump': FlxG.sound.play(Paths.sound('platform/jump'), 0.6);
				case 'spring':
					FlxG.sound.play(Paths.sound('platform/spring'), 0.7);
					var at:Float = world.state.x / 256;
					for (spring in springs) if (Math.abs(spring.spr.x - at) < TILE + 2) spring.time = 0.16;
				case 'crumble': FlxG.sound.play(Paths.sound('platform/crack'), 0.35);
				case 'bump': FlxG.sound.play(Paths.sound('platform/bump'), 0.4);
				default:
			}
		if (world.state.dead) fall();
		else if (world.state.won) win();
		else if (world.file.scene != null && !sceneSeen && !locked && world.state.air == 0 && world.state.x / 256 >= world.file.scene * TILE) meetRaymond();
	}

	var ducking:Bool = false;
	var demo:{hold:Int, acts:Array<Int>} = null;
	#if debug
	/** -platform-speed <n>: n veces mas rapido, para las pruebas con -platform-demo. */
	var speed:Float = Sys.args().contains('-platform-speed') ? Std.parseFloat(Sys.args()[Sys.args().indexOf('-platform-speed') + 1]) : 1;
	#end

	/** Por un precipicio: vuelta al principio, sin mas. */
	function fall()
	{
		locked = true;
		falls++;
		#if debug backend.SelfShots.note('NIVEL $level: se cae en la columna ${Std.int(world.state.x / 256 / TILE)}, paso ${world.state.frame}'); #end
		FlxG.sound.play(Paths.sound('platform/fall'), 0.6);
		FlxTween.tween(veil, {alpha: 1}, 0.22, {onComplete: function(_)
		{
			world.restart();
			remember();
			facing = true;
			draw0();
			look(true);
			locked = false;
			FlxTween.tween(veil, {alpha: 0}, 0.25);
			// lo que no se puede cruzar todavia, dicho sin rodeos: se puede volver mas tarde
			if (falls > 1 && level == 'cataclysm' && !world.solid.contains('black')) tell('Hollow black blocks. Somewhere there is a switch for them.', 5);
		}});
	}

	function win()
	{
		#if debug backend.SelfShots.note('NIVEL $level: pasado en el paso ${world.state.frame}, con $falls caidas'); #end
		if (info != null) press();
		else enterDoor();
	}

	// ------------------------------------------------------------------ dibujarlo
	function draw0()
	{
		var k:Float = clock / STEP;
		var s:PlatformState0 = world.state;
		var x:Float = FlxMath.lerp(lastX, s.x, k) / 256 + PlatformWorld.WIDTH / 2;
		var y:Float = FlxMath.lerp(lastY, s.y, k) / 256 + PlatformWorld.HEIGHT;
		if (pose == null)
		{
			var fast:Bool = Math.abs(s.vx) > 460;
			var name:String = s.air > 0 ? (fast ? 'leap' : s.vy < 0 ? 'jump' : 'fall') : ducking ? 'duck' : Math.abs(s.vx) > 20 ? (fast ? 'run' : 'walk') : 'idle';
			if (bf.animation.name != name) bf.animation.play(name);
		}
		else bf.animation.play(pose);
		bf.flipX = !facing;
		bf.setPosition(Math.round((x - bf.frameWidth / 2) * ZOOM) / ZOOM, Math.round((y - bf.frameHeight) * ZOOM) / ZOOM);

		for (i => spr in things)
		{
			var at:Array<Int> = world.placeOf(i, s.frame, s.memory);
			var used:Int = s.memory[i];
			spr.setPosition(at[0] / 256, at[1] / 256);
			switch (world.file.things[i].kind)
			{
				case 'crumble':
					if (used > 0 && used < PlatformWorld.HOLD) spr.x += used % 4 < 2 ? -1 : 1;
					else if (used >= PlatformWorld.HOLD)
					{
						var down:Float = used - PlatformWorld.HOLD;
						spr.y += down * down * 0.12;
						if (used > PlatformWorld.HOLD + PlatformWorld.BACK - 24) spr.y = at[1] / 256; // vuelve a salir, a parpadeos
					}
					spr.alpha = used > PlatformWorld.HOLD + PlatformWorld.BACK - 24 && used % 6 < 3 ? 0.2 : 1;
				case 'blink':
					var left:Int = PlatformWorld.TURN_TIME - s.frame % PlatformWorld.TURN_TIME;
					var on:Bool = world.standable(i, s.frame, s.memory);
					spr.alpha = on ? (left < 26 && left % 8 < 4 ? 0.5 : 1) : left < 14 ? 0.4 : 0.16;
				default:
			}
		}
		for (spring in springs)
		{
			spring.time -= FlxG.elapsed;
			spring.spr.animation.play(spring.time > 0 ? 'push' : 'rest');
		}
	}

	/** La camara va con BF, algo por delante de hacia donde mira, y arriba y abajo solo lo justo. */
	function look(now:Bool)
	{
		var width:Float = world.columns * TILE, height:Float = world.lines * TILE;
		var toX:Float = focus >= 0 ? focus : bf.x + bf.frameWidth / 2 + (facing ? 22 : -22);
		var toY:Float = bf.y + bf.frameHeight / 2 - 14;
		var k:Float = now ? 1 : 1 - Math.exp(-FlxG.elapsed * 5);
		viewX = FlxMath.bound(FlxMath.lerp(viewX, toX - VIEW_W / 2, focus >= 0 ? 1 : k), 0, width - VIEW_W);
		viewY = FlxMath.bound(FlxMath.lerp(viewY, toY - VIEW_H / 2, k), 0, height - VIEW_H);
		var x:Float = Math.round(viewX * ZOOM) / ZOOM, y:Float = Math.round(viewY * ZOOM) / ZOOM;
		cam.scroll.set(x - cam.viewMarginX, y - cam.viewMarginY);

		backdrop[0].setPosition(cam.viewMarginX, cam.viewMarginY);
		for (i in 1...backdrop.length)
		{
			var piece:FlxSprite = backdrop[i];
			var shift:Float = (x * 0.25) % piece.width; // con parentesis: en Haxe % va antes que *
			piece.x = x - shift + ((i - 1) % 2) * piece.width;
			if (backBoth) piece.y = y - (y * 0.25) % piece.height + (i > 2 ? piece.height : 0);
			else piece.y = y + VIEW_H - piece.height + (height - VIEW_H - y) * 0.12;
		}
		if (front.length > 0)
		{
			var wide:Float = front[0].width;
			var start:Float = Math.floor(x / wide) * wide - (time * 9) % wide;
			for (i => spr in front) spr.setPosition(start + i * wide, height - spr.height + Math.sin(time * 1.6) * 1.5);
		}
	}

	// ------------------------------------------------------------------ el boton
	/** Se hunde, tiembla todo, los bloques de su color se llenan del boton hacia fuera y sale la carta dando vueltas. */
	function press()
	{
		locked = true;
		world.pressed = true;
		button.animation.play('pressed');
		world.state.y += TILE * 256;
		world.state.vx = world.state.vy = 0; // con carrerilla, al soltarlo se salia del boton
		remember();
		var isNew:Bool = OverworldState.pressSwitch(mapWorld, nodeId, info.id);
		FlxG.sound.play(Paths.sound('bad-day/smw_thud'));
		cam.shake(0.012, 0.35);
		if (ClientPrefs.data.flashing) hud.flash(info.color, 0.5);

		var mine = [for (block in blocks) if (block.color == info.id) block];
		var from:Float = button.x + 16;
		mine.sort((a, b) -> Std.int(Math.abs(a.x + 8 - from) - Math.abs(b.x + 8 - from)));
		var last:Float = 0;
		for (i => block in mine)
		{
			var wait:Float = 0.25 + Math.abs(block.x + 8 - from) / 16 * 0.07;
			new FlxTimer().start(wait, _ -> block.spr.animation.play('solid'));
			if (wait - last > 0.05)
			{
				last = wait;
				new FlxTimer().start(wait, _ -> FlxG.sound.play(Paths.sound('overworld/move'), 0.5));
			}
		}
		if (!world.solid.contains(info.id)) world.solid.push(info.id);
		world.state.won = false;

		new FlxTimer().start(1.5, function(_)
		{
			pose = 'win';
			FlxG.sound.play(Paths.sound('overworld/smw_feather_get'));
			UndertaleUI.setCard(card, 'back');
			card.visible = true;
			card.y = (button.y - viewY) * ZOOM - card.height / 2;
			FlxTween.tween(card, {y: CARD_Y}, 1.1, {ease: FlxEase.quadOut});
			spin(0, isNew);
		});
	}

	/** Media vuelta de la carta tras otra: de espaldas, de cara, de espaldas... y acaba de cara. */
	function spin(turn:Int, isNew:Bool)
	{
		var half:Float = 0.07 + turn * 0.018;
		FlxTween.tween(card.scale, {x: 0.01}, half, {ease: FlxEase.sineIn, onComplete: function(_)
		{
			UndertaleUI.setCard(card, turn % 2 == 0 ? info.id : 'back');
			FlxTween.tween(card.scale, {x: CARD_SCALE}, half, {ease: FlxEase.sineOut, onComplete: function(_)
			{
				if (turn < 6)
				{
					spin(turn + 1, isNew);
					return;
				}
				time = 0;
				finished = true;
				FlxG.sound.play(Paths.sound('cards/message'));
				say(isNew ? '* You got the ${info.name}!' : '* You already had the ${info.name}.', info.color, wide(info.text), '  Equip it in the inventory.');
			}});
		}});
	}

	/** El cuadro de abajo; el texto (no el titulo) sale letra a letra. */
	function say(head:String, color:FlxColor, text:String, more:String = '')
	{
		box.visible = true;
		title.text = head;
		title.color = color;
		full = '  ' + text.split('\n').join('\n  ');
		body.text = '';
		shown = 0;
		note.text = more;
		note.visible = false;
	}

	function typeBox(elapsed:Float)
	{
		if (body.text.length < full.length) body.text = full.substr(0, Std.int(Math.min(shown += elapsed / 0.03, full.length)));
		else note.visible = true;
		arrow.visible = note.visible && UndertaleUI.blink(time);
	}

	/** La descripcion viene partida para el cuadro del inventario; aqui caben 56 letras por linea. */
	static function wide(text:String):String
	{
		var lines:Array<String> = [''];
		for (word in text.split('\n').join(' ').split(' '))
		{
			var last:String = lines[lines.length - 1];
			if (last.length + word.length + 1 > 56) lines.push(word);
			else lines[lines.length - 1] = last.length < 1 ? word : '$last $word';
		}
		return lines.join('\n');
	}

	// ------------------------------------------------------------------ la puerta
	function enterDoor()
	{
		locked = leaving = true;
		pose = 'back';
		PlatformLevels.pass(level);
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.7, 0);
		FlxG.sound.play(Paths.sound('platform/door'), 0.8);
		FlxTween.tween(bf, {alpha: 0}, 0.35, {startDelay: 0.3});
		FlxTween.tween(veil, {alpha: 1}, 0.5, {startDelay: 0.55, onComplete: function(_)
		{
			OverworldState.reopenMenu = nodeId; // del otro lado, la cancion
			OverworldState.backFromPlatform();
		}});
	}

	function leave()
	{
		leaving = true;
		FlxTween.tween(veil, {alpha: 1}, 0.5, {onComplete: _ -> OverworldState.backFromPlatform()});
	}

	// ------------------------------------------------------------------ el menu
	static final ROWS:Array<String> = ['Keep going', 'Back to the start', 'Leave'];

	function openMenu()
	{
		FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		row = 0;
		menu = new FlxGroup();
		var dark:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xA0000000);
		menu.add(dark);
		menu.add(UndertaleUI.box(380, 236, 520, 248));
		for (i => name in ROWS) menu.add(UndertaleUI.text(484, 272 + i * 60, 0, name, FlxColor.WHITE, LEFT, 48));
		menu.add(heart = UndertaleUI.heart(2));
		menu.cameras = [hud];
		add(menu);
		placeHeart();
	}

	function placeHeart()
		heart.setPosition(430, 272 + row * 60 + 10);

	function menuKeys()
	{
		var move:Int = (controls.justPressed('ow_down') ? 1 : 0) - (controls.justPressed('ow_up') ? 1 : 0);
		if (move != 0)
		{
			row = FlxMath.wrap(row + move, 0, ROWS.length - 1);
			placeHeart();
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		}
		var back:Bool = controls.justPressed('ow_back');
		if (!back && !controls.justPressed('ow_accept')) return;
		FlxG.sound.play(Paths.sound(back ? 'cards/move' : 'cards/equip'), 0.7);
		remove(menu, true).destroy();
		menu = null;
		tapped = false;
		if (back) return;
		switch (row)
		{
			case 1:
				falls--;
				fall();
			case 2:
				locked = true;
				leave();
			default:
		}
	}

	// ------------------------------------------------------------------ Hakurei II: Raymond
	var talk:RaymondDialogue;
	var sceneLines:Array<RaymondLine>;
	var sceneSeen:Bool = false;
	var her:FlxSprite;
	/** Lo que esta haciendo ella, fotograma a fotograma; al devolver true, `next`. */
	var walk:Float->Bool = null;
	var next:Void->Void;
	var bars:Array<FlxSprite> = [];
	var herX:Float;
	var herY:Float;

	/** Llega andando desde la derecha, habla, se vuelve por donde vino y salta al vacio. */
	function meetRaymond()
	{
		sceneSeen = locked = true;
		facing = true;
		var ground:Float = world.state.y / 256 + PlatformWorld.HEIGHT;
		var here:Float = world.state.x / 256 + PlatformWorld.WIDTH / 2;
		var from:Float = focusNow();
		her = sprite('platform/raymond', [['idle', 'idle', 1], ['walk', 'walk', 7], ['front', 'front', 1], ['back', 'back', 1], ['jump', 'jump', 1], ['fall', 'fall', 1], ['up', 'up', 1]]);
		insert(members.indexOf(bf), her);
		herX = here + 230;
		herY = ground;
		her.flipX = true;
		her.visible = false;
		for (i in 0...2)
		{
			var bar:FlxSprite = new FlxSprite(0, i == 0 ? -BARS : FlxG.height).makeGraphic(FlxG.width, BARS, FlxColor.BLACK);
			bar.cameras = [hud];
			insert(members.indexOf(hint), bar);
			bars.push(bar);
			FlxTween.tween(bar, {y: i == 0 ? 0 : FlxG.height - BARS}, 0.8, {ease: FlxEase.quadOut});
		}
		OverworldMusic.duck(0, 1.2);
		var t:Float = 0;
		act(function(dt:Float)
		{
			t += dt;
			focus = FlxMath.lerp(from, here + 52, FlxEase.sineInOut(Math.min(1, t / 1.4)));
			return t > 2;
		}, function()
		{
			her.visible = true;
			her.animation.play('walk');
			var steps:Float = 0;
			act(function(dt:Float)
			{
				herX -= dt * 52;
				if ((steps += dt) > 0.3)
				{
					steps = 0;
					FlxG.sound.play(Paths.sound('platform/step'), 0.35);
				}
				return herX <= here + 92;
			}, function()
			{
				her.animation.play('idle');
				var wait:Float = 0;
				act(dt -> (wait += dt) > 0.8, () -> speak(Raymond.lines('platform_hakurei'), goAway));
			});
		});
	}

	/** Lo que hace ella en este fotograma y, si ya ha acabado, lo siguiente. */
	function playScene(elapsed:Float)
	{
		if (walk == null) return;
		if (walk(Math.min(elapsed, 0.1))) next(); // `next` pone lo que viene, o suelta al jugador
		her.setPosition(Math.round((herX - her.frameWidth / 2) * ZOOM) / ZOOM, Math.round((herY - her.frameHeight) * ZOOM) / ZOOM);
	}

	function focusNow():Float
		return viewX + VIEW_W / 2;

	function act(what:Float->Bool, then:Void->Void)
	{
		walk = what;
		next = then;
	}

	function speak(lines:Array<RaymondLine>, then:Void->Void)
	{
		sceneLines = lines.copy();
		walk = _ -> false;
		next = then;
		talk = new RaymondDialogue(160, 500, 960, 196);
		talk.cameras = [hud];
		insert(members.indexOf(veil), talk);
		sayNext();
	}

	function sayNext()
	{
		var line:RaymondLine = sceneLines.shift();
		if (line == null)
		{
			remove(talk, true).destroy();
			talk = null;
			walk = null;
			next();
			return;
		}
		if (line.act != '' && her.animation.exists(line.act)) her.animation.play(line.act); // su postura: idle, front, up o back
		talk.say(Raymond.fill(line.text), line.tone);
	}

	function talkKeys()
	{
		if (!controls.justPressed('ow_accept') && !FlxG.mouse.justPressed) return;
		if (talk.finished) sayNext();
		else talk.finish();
	}

	function goAway()
	{
		var edge:Float = 0; // donde se acaba el suelo
		for (x in 0...world.columns) if (world.at(x, world.lines - 1) == '#') edge = (x + 1) * TILE;
		her.flipX = false;
		her.animation.play('walk');
		var steps:Float = 0;
		var from:Float = focus;
		var start:Float = herX;
		act(function(dt:Float)
		{
			herX += dt * (herX - start < 60 ? 52 : 118);
			if ((steps += dt) > (herX - start < 60 ? 0.3 : 0.17))
			{
				steps = 0;
				FlxG.sound.play(Paths.sound('platform/step'), 0.35);
			}
			focus = Math.max(from, Math.min(herX - 10, edge - 40));
			return herX >= edge - 9;
		}, function()
		{
			her.animation.play('back');
			var wait:Float = 0;
			act(dt -> (wait += dt) > 1.3, function()
			{
				var speed:Float = -150;
				FlxG.sound.play(Paths.sound('platform/jump'), 0.5);
				her.animation.play('jump');
				act(function(dt:Float)
				{
					speed += dt * 420;
					if (speed > 0) her.animation.play('fall');
					herX += dt * 44;
					herY += speed * dt;
					return herY > world.lines * TILE + 60;
				}, function()
				{
					her.visible = false;
					var quiet:Float = 0;
					var far:Float = focus;
					act(function(dt:Float)
					{
						quiet += dt;
						focus = FlxMath.lerp(far, from, FlxEase.sineInOut(FlxMath.bound((quiet - 1.4) / 1.8, 0, 1)));
						return quiet > 3.4;
					}, function()
					{
						walk = null;
						focus = -1;
						viewX = from - VIEW_W / 2;
						for (i => bar in bars) FlxTween.tween(bar, {y: i == 0 ? -BARS : FlxG.height}, 0.6, {ease: FlxEase.quadIn});
						OverworldMusic.duck(0.8, 2);
						locked = false;
					});
				});
			});
		});
	}

	override function destroy()
	{
		walk = null;
		super.destroy();
	}

	#if debug
	/** Para las pruebas: pasado, sin saltar. */
	public function skip()
	{
		if (locked || leaving || menu != null) return;
		if (info != null) world.standByButton();
		remember();
		win();
	}

	static inline final TOUR:Float = 1.5;
	var stop:Int = 0;

	function jumpTo(column:Int)
	{
		for (x in column...world.columns)
			for (y in 1...world.lines)
				if (world.at(x, y) == '#' && world.at(x, y - 1) != '#')
				{
					world.state.x = x * TILE * 256;
					world.state.y = (y * TILE - PlatformWorld.HEIGHT) * 256;
					remember();
					draw0();
					look(true);
					return;
				}
	}
	#end
}

private typedef PlatformState0 = backend.platform.PlatformWorld.PlatformState;
