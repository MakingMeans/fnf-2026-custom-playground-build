package states;

import backend.Cards;
import backend.OverworldData;
import backend.OverworldMusic;
import objects.UndertaleUI;

/**
 * La sala de un interruptor (14/12/2026, peticion del usuario): entrar a su nodo no lleva a ninguna cancion, sino aqui, con
 * el boton enorme delante. Se pulsa con el raton (o el boton de confirmar del mando), sale su carta (backend.Cards) y al
 * volver al mapa se abren sus caminos. Uno ya pulsado se queda hundido y solo recuerda que carta dio.
 * Es un Switch Palace de SMW con los dibujos de su hoja: al pulsar, los huecos punteados de los lados se vuelven bloques "!".
 * Dibujos: tools/build_cards.py. Ver docs/specs/cards.md.
 */
class SwitchRoomState extends MusicBeatState
{
	/** La sala, el boton y los bloques van todos a la misma escala: un pixel de SMW son 8 de la pantalla. */
	static inline final SCALE:Int = 8;
	static inline final CARD_SCALE:Int = 5;
	/** Lo que sobra de la sala por cada lado, en sus pixeles (ROOM_MARGIN de build_cards.py). */
	static inline final ROOM_MARGIN:Int = 16;
	/** Lo alto del suelo, donde se apoya el boton. */
	static inline final FLOOR_Y:Float = 64 * SCALE;
	/** Los bloques "!", en pixeles de la sala: tres a cada lado, del mas cercano al boton al mas lejano. */
	static final BLOCK_X:Array<Int> = [40, 104, 24, 120, 8, 136];
	static inline final BLOCK_Y:Int = 32;
	/** Segundos entre cada pareja de bloques que se llena al pulsar. */
	static inline final BLOCK_TIME:Float = 0.12;
	/** Donde se queda la carta al salir. */
	static inline final CARD_Y:Float = 112;
	static inline final BOX_Y:Float = 534;
	/** Segundos por letra del cuadro de texto. */
	static inline final LETTER_TIME:Float = 0.03;

	var world:String;
	var nodeId:String;
	var info:CardInfo;

	var button:FlxSprite;
	var blocks:Array<FlxSprite> = [];
	var card:FlxSprite;
	var box:Array<FlxSprite> = [];
	var title:FlxText;
	var body:FlxText;
	var hint:FlxText;
	var arrow:FlxSprite;
	var fullBody:String = '';
	var shown:Float = 0;

	/** Ya estaba pulsado al entrar, o se acaba de pulsar. */
	var pressed:Bool = false;
	/** La carta ya ha salido: la siguiente pulsacion vuelve al mapa. */
	var done:Bool = false;
	var leaving:Bool = false;
	var hover:Bool = false;
	var time:Float = 0;

	public function new(world:String, nodeId:String, cardId:String)
	{
		super();
		this.world = world;
		this.nodeId = nodeId;
		info = Cards.info(cardId);
	}

	override function create()
	{
		FlxG.camera.bgColor = FlxColor.BLACK;
		persistentUpdate = true;
		pressed = done = OverworldData.isCompleted(world, nodeId) && Cards.has(info.id);

		var room:FlxSprite = new FlxSprite().loadGraphic(Paths.image('cards/room'));
		pixelScale(room);
		room.setPosition(-ROOM_MARGIN * SCALE, -ROOM_MARGIN * SCALE);
		add(room);

		for (x in BLOCK_X)
		{
			var block:FlxSprite = new FlxSprite(x * SCALE, BLOCK_Y * SCALE);
			block.frames = Paths.getSparrowAtlas('cards/blocks');
			block.animation.addByPrefix('solid', info.id + '0', 1, false);
			block.animation.addByPrefix('empty', 'empty_' + info.id + '0', 1, false);
			block.animation.play(pressed ? 'solid' : 'empty');
			pixelScale(block);
			blocks.push(block);
			add(block);
		}

		button = new FlxSprite();
		button.frames = Paths.getSparrowAtlas('cards/switch');
		button.animation.addByPrefix('idle', info.id + '0', 1, false);
		button.animation.addByPrefix('pressed', 'pressed_' + info.id + '0', 1, false);
		button.animation.play(pressed ? 'pressed' : 'idle');
		pixelScale(button);
		button.screenCenter(X);
		button.y = FLOOR_Y - button.height;
		add(button);

		card = UndertaleUI.card(0, CARD_Y, info.id, CARD_SCALE);
		card.screenCenter(X);
		card.visible = false;
		add(card);

		box.push(UndertaleUI.box(200, BOX_Y, 880, 172));
		title = UndertaleUI.text(232, BOX_Y + 20, 820);
		body = UndertaleUI.text(232, BOX_Y + 54, 820);
		hint = UndertaleUI.text(232, BOX_Y + 126, 820, '', UndertaleUI.GRAY);
		arrow = UndertaleUI.arrow(1080 - 46, BOX_Y + 172 - 36);
		for (spr in ([title, body, hint, arrow] : Array<FlxSprite>)) box.push(spr);
		for (spr in box)
		{
			spr.visible = false;
			add(spr);
		}

		FlxG.mouse.visible = true;
		super.create();
		FlxG.camera.fade(FlxColor.BLACK, 0.5, true);

		if (pressed)
			say('* This switch is already pressed.', FlxColor.WHITE, 'It gave you the ${info.name}.');
	}

	static function pixelScale(spr:FlxSprite)
	{
		spr.antialiasing = false;
		spr.scale.set(SCALE, SCALE);
		spr.updateHitbox();
	}

	/** El cuadro de abajo; el texto (no el titulo) sale letra a letra. */
	function say(head:String, color:FlxColor, text:String, note:String = '')
	{
		for (spr in box) spr.visible = true;
		title.text = head;
		title.color = color;
		fullBody = '  ' + text.split('\n').join('\n  ');
		body.text = '';
		shown = 0;
		hint.text = note;
		hint.visible = false;
	}

	/** La descripcion viene partida para el cuadro del inventario; aqui caben 56 letras por linea, y con tres lineas pisaria la nota de abajo. */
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

	inline function typing():Bool
		return body.text.length < fullBody.length;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		if (typing())
		{
			shown += elapsed / LETTER_TIME;
			body.text = fullBody.substr(0, Std.int(Math.min(shown, fullBody.length)));
		}
		else if (fullBody.length > 0) hint.visible = true;
		arrow.visible = fullBody.length > 0 && !typing() && UndertaleUI.blink(time);

		// la carta flota mientras se lee
		if (done && card.visible) card.y = CARD_Y + Math.round(Math.sin(time * 2.4) * 2) * CARD_SCALE / 2;
		if (leaving) return;

		// con el raton encima, el boton se aclara
		var over:Bool = !pressed && FlxG.mouse.overlaps(button);
		if (over != hover)
		{
			hover = over;
			var add:Float = hover ? 34 : 0;
			button.setColorTransform(1, 1, 1, 1, add, add, add);
		}

		#if debug
		// -switch-press <s>: se pulsa solo a los s segundos (para capturarlo sin raton simulado)
		var at:Int = Sys.args().indexOf('-switch-press');
		if (!pressed && at > -1 && at + 1 < Sys.args().length && time > Std.parseFloat(Sys.args()[at + 1])) press();
		#end

		if (controls.justPressed('ow_back') && (!pressed || done))
		{
			leave();
			return;
		}
		if (!pressed)
		{
			if ((hover && FlxG.mouse.justPressed) || (controls.controllerMode && controls.justPressed('ow_accept'))) press();
		}
		else if (done && (FlxG.mouse.justPressed || controls.justPressed('ow_accept')))
		{
			if (typing()) shown = fullBody.length;
			else leave();
		}
	}

	/** El boton se hunde de golpe, tiembla la sala y sale su carta dando vueltas. */
	function press()
	{
		pressed = true;
		hover = false;
		button.setColorTransform();
		button.animation.play('pressed');
		var isNew:Bool = OverworldState.pressSwitch(world, nodeId, info.id);

		FlxG.sound.play(Paths.sound('bad-day/smw_thud'));
		FlxG.camera.shake(0.012, 0.35);
		FlxG.camera.flash(info.color, 0.5);

		// los huecos punteados se llenan de dos en dos, del boton hacia fuera
		for (pair in 0...Std.int(blocks.length / 2))
			new FlxTimer().start(0.25 + pair * BLOCK_TIME, function(_)
			{
				FlxG.sound.play(Paths.sound('overworld/move'), 0.6);
				for (block in blocks.slice(pair * 2, pair * 2 + 2)) block.animation.play('solid');
			});

		new FlxTimer().start(0.7, function(_)
		{
			FlxG.sound.play(Paths.sound('overworld/smw_feather_get'));
			UndertaleUI.setCard(card, 'back');
			card.visible = true;
			card.y = FLOOR_Y - card.height;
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
				if (turn < 6) spin(turn + 1, isNew);
				else reveal(isNew);
			}});
		}});
	}

	function reveal(isNew:Bool)
	{
		time = 0;
		done = true;
		FlxG.sound.play(Paths.sound('cards/message'));
		say(isNew ? '* You got the ${info.name}!' : '* You already had the ${info.name}.', info.color, wide(info.text),
			'  Equip it in the inventory.');
	}

	function leave()
	{
		leaving = true;
		FlxG.camera.fade(FlxColor.BLACK, 0.5, false, OverworldState.backFromSwitch);
	}

	override function destroy()
	{
		FlxG.mouse.visible = false;
		super.destroy();
	}
}
