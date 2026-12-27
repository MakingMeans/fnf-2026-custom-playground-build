package states;

import backend.Items;
import backend.Raymond;
import backend.RaymondFinale;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import objects.RaymondDialogue;
import objects.UndertaleUI;

/**
 * El final de la historia de Raymond (24/12/2026): lo que se ve de backend/RaymondFinale. Usa el escenario, el cuadro y la voz de RaymondState y las
 * frases de data/raymond/script.json. Escenas:
 *   'survive'   ganada Broken Reality: se enfada y empieza la batalla que solo se puede aguantar
 *   'survived'  la ha aguantado: el Lost World se abre
 *   'code'      ganada Unbeatable: el codigo (lamina 26), con PASTE, CLEAR y SHUT DOWN
 *   'battle'    la segunda batalla, si se cerro el juego antes de acabarla o se salio de ella
 *   'song'      You Are
 *   'talk'      la ultima conversacion: solo texto
 *   'ending1', 'ending2', 'ending3', 'good'   los cuatro finales: sus frases, su lamina y los creditos
 *   'daisuki'   la ultima cancion, tras el final bueno
 *   'cursed'    llegar a Broken Reality con una maldicion: le toma el alma. La primera vez, 'ending5'; despues, vuelta al mapa
 *   'ending4', 'ending5'   los dos finales malos secretos (perder contra Buggy, y el de la maldicion)
 *   'bow'       lo que se ve tras Daisuki, antes de los creditos
 * **Los finales son como la intro de Undertale** (el usuario, 25/12/2026): una vineta de pocos colores por frase (PICTURES), lo que ella dice debajo y, con la
 * ultima, el rotulo del final. Desde el 26/12/2026, las vinetas son las suyas de Gemini (images/raymond/vignettes); las de antes, en images/raymond/endings.
 */
class RaymondFinaleState extends RaymondState
{
	public static final SCENES:Array<String> = ['survive', 'survived', 'code', 'battle', 'song', 'talk', 'ending1', 'ending2', 'ending3', 'good', 'daisuki',
		'cursed', 'ending4', 'ending5', 'bow'];

	static inline final CODE_LENGTH:Int = 32;
	static inline final PANEL_X:Int = 222;
	static inline final PANEL_Y:Int = 318;
	static final BUTTONS:Array<{name:String, x:Int, width:Int}> = [{name: 'PASTE', x: 286, width: 180}, {name: 'CLEAR', x: 498, width: 180}, {name: 'SHUT DOWN', x: 710, width: 284}];

	override function boxFrame():Array<Int>
		return scene == 'code' ? [560, 140] : super.boxFrame();

	override function start()
	{
		if (scene != 'survive' && scene != 'survived' && scene != 'cursed') bg.alpha = light.alpha = 0; // desde Unbeatable ya no hay nada detras de ella
		switch (scene)
		{
			case 'survive': lightsOn(resume(survive));
			case 'survived': lightsOn(survived);
			case 'cursed': lightsOn(cursed);
			case 'code': lightsOn(resume(code));
			case 'battle': lightsOn(resume(say.bind('battle_again', lastBattle)));
			case 'song': lightsOn(resume(herSong));
			case 'talk': lastTalk();
			case 'daisuki': playLast(RaymondFinale.LAST_SONG);
			case 'bow': bow();
			default: ending(scene);
		}
	}

	/** Si se cerro el juego en medio de esa escena, antes de seguir lo comenta (backend/PlayerActs). */
	function resume(scene0:Void->Void):Void->Void
	{
		var lines:Array<RaymondLine> = backend.PlayerActs.finaleLines(scene);
		return lines.length < 1 ? scene0 : play.bind(lines, scene0);
	}

	override function boxClosed()
	{
		if (typing) remark(backend.PlayerActs.lines('box_closed_code')[0]);
	}

	override function openMusic()
	{
		if (scene == 'song' || scene == 'survived') theme('before_song');
		else super.openMusic();
	}

	/** Todo a negro de golpe, sin ella; su cuadro, un momento despues. */
	function blackout()
	{
		vanish();
		dark.visible = true;
		dark.alpha = 1;
		stopMusic(0.4);
	}

	// ------------------------------------------------------------------ Broken Reality

	function survive()
	{
		var strong:Bool = RaymondFinale.canSurvive();
		var again:Bool = RaymondFinale.seen(1) > 0;
		var trick:Bool = strong && !again; // con bastante star power, la primera vez hace trampa: se lo apaga
		var doomed:Bool = !strong || trick;
		var first:Array<RaymondLine> = Raymond.lines(RaymondFinale.returning ? 'survive_back' : again ? 'survive_again' : 'survive');
		if (!again && Raymond.phase < Raymond.DONE) first = Raymond.lines('stranger').concat(first); // una partida de antes de que existiera
		play(first.concat(Raymond.lines(!strong ? 'survive_weak' : RaymondFinale.cheated(1) ? 'survive_cheated' : 'survive_strong')), function()
		{
			blackout();
			sound('noise');
			delay(0.9, () -> DanmakuState.startStory('raymond1', doomed, function(won:Bool)
			{
				if (won) RaymondFinale.open('survived');
				else if (doomed && !DanmakuState.storyQuit)
				{
					if (trick) RaymondFinale.cheat(1, 'survive');
					RaymondFinale.open('ending1');
				}
				else RaymondFinale.leave(true); // ha salido: la batalla espera en su nodo
			}));
		});
	}

	function survived()
	{
		RaymondFinale.survive(); // lo primero, apuntarlo
		RaymondFinale.step = null; // ya esta: si se cierra el juego aqui, no hay que repetir la batalla
		say('survived', function()
		{
			blackout();
			sound('noise');
			delay(1, () -> RaymondFinale.leave());
		});
	}

	/** Con una maldicion encima no hay cancion: su alma sale sola y va a las manos de ella. */
	function cursed()
	{
		var again:Bool = RaymondFinale.seen(5) > 0;
		say(again ? 'cursed_again' : 'cursed', function()
		{
			dialogue.visible = false;
			stopMusic(0.5);
			var soul:FlxSprite = UndertaleUI.heart(4);
			soul.setPosition(640 - soul.width / 2, 610);
			soul.alpha = 0;
			top.add(soul);
			sound('bell');
			FlxTween.tween(soul, {alpha: 1}, 0.4);
			FlxTween.tween(soul, {y: 300 - soul.height / 2}, 2.2, {startDelay: 0.7, ease: FlxEase.quadInOut, onStart: _ -> sound('power')});
			FlxTween.tween(soul.scale, {x: soul.scale.x * 0.45, y: soul.scale.y * 0.45}, 2.2, {startDelay: 0.7, ease: FlxEase.quadInOut});
			delay(3.1, function()
			{
				sound('impact');
				top.remove(soul, true).destroy();
				blackout();
				if (again) delay(1.2, () -> playLaugh('short', () -> delay(0.8, () -> RaymondFinale.afterCredits())));
				else ending('ending5');
			});
		});
	}

	// ------------------------------------------------------------------ Unbeatable: el codigo

	var panel:FlxTypedGroup<FlxSprite>;
	var cells:Array<FlxText> = [];
	var buttons:Array<FlxText> = [];
	var frames:Array<Array<FlxSprite>> = [];
	var counter:FlxText;
	var panelHeart:FlxSprite;
	var typed:String = '';
	var button:Int = 0;
	var typing:Bool = false;
	var tremble:Bool = false;
	var wrong:Int = 0;

	function code()
	{
		var tries:Int = RaymondFinale.seen(2) + RaymondFinale.seen(3);
		var intro:String = RaymondFinale.returning ? 'code_back' : tries > 0 && !RaymondFinale.ended ? 'code_again' : 'code'; // repetir el final ya visto: como si fuera la primera vez
		if (!Items.hasKey(Items.NOTE_OF_CODE))
		{
			say(intro, say.bind('code_nothing', function()
			{
				blackout();
				delay(1, () -> RaymondFinale.leave());
			}));
			return;
		}
		say(intro, function()
		{
			dialogue.visible = false;
			FlxTween.num(herY, -92, 0.45, {ease: FlxEase.quadInOut, onComplete: function(_) // sube para dejar sitio al cuadro
			{
				openPanel();
				dialogue.visible = tremble = true;
				theme('code');
				// su programa, por la pagina de apagarla (el usuario, 25/12/2026): el codigo se puede escribir en ella o aqui, y se ve en los dos sitios
				backend.OfferingBox.open('shop#shutdown');
				backend.OfferingBox.hold(); // mientras espera el codigo, no se cierra
				backend.OfferingBox.send('code_on');
				say('code_ask', waitCode);
			}}, value -> herY = value);
		});
	}

	/** El cuadro del codigo: dos filas de 16 casillas en grupos de cuatro y tres botones. */
	function openPanel()
	{
		panel = new FlxTypedGroup<FlxSprite>();
		insert(members.indexOf(dialogue), panel);
		for (i in 0...26) // ella se pierde en lo negro por debajo del pecho
		{
			var shade:FlxSprite = new FlxSprite(0, 170 + i * 4).makeGraphic(1, 1, FlxColor.BLACK);
			shade.scale.set(FlxG.width, 4);
			shade.updateHitbox();
			shade.alpha = i / 25;
			panel.add(shade);
		}
		var floor:FlxSprite = new FlxSprite(0, 274).makeGraphic(1, 1, FlxColor.BLACK);
		floor.scale.set(FlxG.width, 240);
		floor.updateHitbox();
		panel.add(floor);
		panel.add(UndertaleUI.text(PANEL_X, 276, 500, 'SHUTDOWN CODE', UndertaleUI.GRAY, LEFT, 32));
		panel.add(counter = UndertaleUI.text(858, 276, 200, '0 / 32', UndertaleUI.GRAY, RIGHT, 32));
		for (i in 0...CODE_LENGTH)
		{
			var column:Int = i % 16;
			var x:Float = PANEL_X + column * 50 + Std.int(column / 4) * 12;
			var y:Float = PANEL_Y + Std.int(i / 16) * 60;
			for (part in [[0, 0, 44, 52, 0xFFFFFFFF], [3, 3, 38, 46, 0xFF000000]])
			{
				var spr:FlxSprite = new FlxSprite(x + part[0], y + part[1]).makeGraphic(part[2], part[3], part[4]);
				panel.add(spr);
			}
			var letter:FlxText = UndertaleUI.text(x, y - 2, 46, '', FlxColor.WHITE, CENTER, 48);
			cells.push(letter);
			panel.add(letter);
		}
		for (data in BUTTONS)
		{
			var pair:Array<FlxSprite> = [];
			for (part in [[0, 0], [6, 6]])
			{
				var spr:FlxSprite = new FlxSprite(data.x + part[0], 440 + part[1]).makeGraphic(data.width - part[0] * 2, 58 - part[1] * 2, FlxColor.WHITE);
				if (part[0] > 0) spr.color = FlxColor.BLACK;
				pair.push(spr);
				panel.add(spr);
			}
			frames.push(pair);
			var label:FlxText = UndertaleUI.text(data.x + (data.name == 'SHUT DOWN' ? 70 : 0), 441, data.width - (data.name == 'SHUT DOWN' ? 70 : 0), data.name, FlxColor.WHITE,
				data.name == 'SHUT DOWN' ? LEFT : CENTER, 48);
			buttons.push(label);
			panel.add(label);
		}
		panel.add(panelHeart = UndertaleUI.heart(2));
		mark(0);
		setCode('');
	}

	function mark(by:Int)
	{
		button = FlxMath.wrap(button + by, 0, BUTTONS.length - 1);
		for (i => label in buttons)
		{
			label.color = i == button ? UndertaleUI.YELLOW : FlxColor.WHITE;
			frames[i][0].color = i == button && i == 2 ? RaymondState.RED : FlxColor.WHITE;
		}
		panelHeart.setPosition(button == 2 ? BUTTONS[2].x + 18 : BUTTONS[button].x - 40, 453);
		if (by != 0) sound('squeak');
	}

	function setCode(text:String)
	{
		typed = text;
		for (i => cell in cells)
		{
			cell.text = text.charAt(i);
			cell.color = FlxColor.WHITE;
		}
		counter.text = '${text.length} / $CODE_LENGTH';
		counter.color = text.length == CODE_LENGTH ? UndertaleUI.YELLOW : UndertaleUI.GRAY;
	}

	function waitCode()
	{
		typing = true;
		cool = 0.15;
		FlxG.stage.window.textInputEnabled = true;
		ClientPrefs.toggleVolumeKeys(false);
		#if debug
		// -raymond-type KEY: se pega el bueno y se pulsa solo; otra cosa, eso
		if (Raymond.debugType != null)
		{
			var text:String = Raymond.debugType;
			Raymond.debugType = null;
			delay(1, () -> addLetters(text == 'KEY' ? Raymond.code() : text));
			delay(2.2, submit);
		}
		#end
	}

	/** Solo letras y numeros, hasta 32. */
	function addLetters(text:String)
	{
		if (!typing || text == null) return;
		var out:String = typed;
		for (i in 0...text.length)
		{
			var char:String = text.charAt(i).toUpperCase();
			if (out.length < CODE_LENGTH && ~/[A-Z0-9]/.match(char)) out += char;
		}
		if (out != typed) setCode(out);
	}

	/** Lo copiado o, si en el portapapeles no hay un codigo (con mando, por ejemplo), el de la nota que se lleva encima. */
	function paste()
	{
		var text:String = lime.system.Clipboard.text;
		var clean:String = text == null ? '' : ~/[^A-Za-z0-9]/g.replace(text, '');
		setCode('');
		addLetters(clean.length == CODE_LENGTH ? clean : Raymond.code());
		sound('select');
	}

	override function onTextInput(text:String)
	{
		if (typing) addLetters(text);
		else super.onTextInput(text);
	}

	override function onKeyDown(key:KeyCode, modifier:KeyModifier)
	{
		if (!typing)
		{
			super.onKeyDown(key, modifier);
			return;
		}
		switch (key)
		{
			case BACKSPACE: setCode(modifier.ctrlKey ? '' : typed.substr(0, typed.length - 1));
			case V if (modifier.ctrlKey || modifier.metaKey): paste();
			default:
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (tremble) her.x += Math.sin(time * 47) * 2.4;
		if (waitKey != null) updateKey();
		if (!typing || cool > 0) return;
		for (message in backend.OfferingBox.poll())
		{
			var code:String = ~/[^A-Z0-9]/g.replace(message.substr(message.indexOf(' ') + 1).toUpperCase(), '').substr(0, CODE_LENGTH);
			if (message.startsWith('typing ')) setCode(code);
			else if (message.startsWith('code '))
			{
				setCode(code);
				submit();
				return;
			}
		}
		// escribiendo, las letras de moverse son letras: solo las flechas
		var pad:Bool = controls.controllerMode;
		if (FlxG.keys.justPressed.LEFT || pad && controls.UI_LEFT_P) mark(-1);
		else if (FlxG.keys.justPressed.RIGHT || pad && controls.UI_RIGHT_P) mark(1);
		else if (FlxG.keys.justPressed.ENTER || pad && controls.ACCEPT)
		{
			switch (button)
			{
				case 0: paste();
				case 1:
					setCode('');
					sound('squeak');
				default: submit();
			}
		}
	}

	function submit()
	{
		if (typed.length < CODE_LENGTH)
		{
			sound('noise');
			return;
		}
		typing = false;
		ClientPrefs.toggleVolumeKeys(true);
		if (typed != Raymond.code())
		{
			FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'), 0.8);
			for (cell in cells) cell.color = RaymondState.RED;
			var lines:Array<RaymondLine> = Raymond.lines('code_wrong');
			play([lines[wrong++ % lines.length]], function()
			{
				backend.OfferingBox.send('code_bad');
				setCode('');
				waitCode();
			});
			return;
		}
		sound('power');
		for (cell in cells) cell.color = RaymondState.GREEN;
		stopMusic(0.3);
		say('code_right', shutDown);
	}

	/** La barra llega al 99 % y se para. Con los cuatro key items no puede soltarse; sin alguno, si. */
	function shutDown()
	{
		dialogue.visible = false;
		for (i in 0...BUTTONS.length)
		{
			for (spr in frames[i]) spr.visible = false;
			buttons[i].visible = false;
		}
		panelHeart.visible = false;
		var percent:FlxText = UndertaleUI.text(0, 442, FlxG.width, '', UndertaleUI.YELLOW, CENTER, 48);
		panel.add(percent);
		var last:Int = -1;
		FlxTween.num(0, 99, 5.2, {ease: FlxEase.quadOut, onComplete: _ -> delay(1.4, function()
		{
			percent.visible = false;
			backend.OfferingBox.close(); // se la cierra en la cara
			if (RaymondFinale.missingKeys().length > 0) missing('code_missing');
			else if (RaymondFinale.canWin() && RaymondFinale.mustSee(2)) // lo tiene todo: esta vez lo engana para que los suelte
			{
				RaymondFinale.cheat(2, 'code');
				missing('code_bluff');
			}
			else held();
		})}, function(v:Float)
		{
			var now:Int = Std.int(v);
			if (now == last) return;
			if (now % 6 == 0) FlxG.sound.play(Paths.sound('raymond/snd_squeak'), 0.35);
			last = now;
			percent.text = 'SHUTTING DOWN RAYMOND...  $now%';
			her.alpha = 1 - now / 160;
		});
	}

	/** Los cuatro huecos de los key items, donde estaba el codigo: con su dibujo los que se tienen. */
	function showKeys():Array<FlxSprite>
	{
		for (spr in panel.members) if (spr != null && spr.y > 274 && spr.height < 200) spr.visible = false;
		var icons:Array<FlxSprite> = [];
		for (i => id in Items.SECRET_KEYS)
		{
			var x:Float = 640 + (i - 1.5) * 170 - 66;
			panel.add(UndertaleUI.box(x, 330, 132, 132));
			var icon:FlxSprite = Items.hasKey(id) ? UndertaleUI.item(0, 0, id, 5) : UndertaleUI.text(0, 0, 0, '?', UndertaleUI.GRAY, LEFT, 64);
			icon.setPosition(Math.round(x + 66 - icon.width / 2), Math.round(396 - icon.height / 2));
			icon.visible = false;
			icons.push(icon);
			panel.add(icon);
		}
		return icons;
	}

	function reveal(icons:Array<FlxSprite>, then:Void->Void)
	{
		for (i => icon in icons)
			delay(0.5 + i * 0.7, function()
			{
				icon.visible = true;
				sound(Items.hasKey(Items.SECRET_KEYS[i]) ? 'bell' : 'noise');
			});
		delay(0.5 + icons.length * 0.7 + 0.4, function()
		{
			dialogue.visible = true;
			then();
		});
	}

	function missing(lines:String)
	{
		var icons:Array<FlxSprite> = showKeys();
		her.alpha = 1;
		tremble = false;
		reveal(icons, function()
		{
			playMusic(0.75);
			say(lines, function()
			{
				blackout();
				panel.visible = false;
				ending('ending2');
			});
		});
	}

	/** Los cuatro la sujetan: no puede hacer trampas, solo pelear. */
	function held()
	{
		RaymondFinale.step = 'battle';
		her.alpha = 1;
		reveal(showKeys(), say.bind('code_held', lastBattle));
	}

	function lastBattle()
	{
		RaymondFinale.step = 'battle';
		blackout();
		if (panel != null) panel.visible = false;
		sound('noise');
		delay(0.9, () -> DanmakuState.startStory('raymond2', false, function(won:Bool)
		{
			if (won)
			{
				RaymondFinale.step = 'song';
				RaymondFinale.open('song');
			}
			else RaymondFinale.leave(true); // ha salido: espera en el nodo de Unbeatable
		}));
	}

	// ------------------------------------------------------------------ You Are

	function herSong()
	{
		RaymondFinale.step = 'song';
		say('song', function()
		{
			blackout();
			delay(0.7, playLast.bind(RaymondFinale.HER_SONG));
		});
	}

	function playLast(song:String)
	{
		blackout();
		if (!RaymondFinale.prepareSong(song))
		{
			trace('No se pudo cargar $song');
			RaymondFinale.playing = song; // para que siga por donde toca
			RaymondFinale.songOver(true); // sin la cancion no hay pelea: que no se quede aqui para siempre
			return;
		}
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		LoadingState.loadAndSwitchState(new PlayState());
	}

	// ------------------------------------------------------------------ la ultima conversacion

	/** Lo que se espera con un boton en medio de lo negro. */
	var waitKey:Void->Void;
	var keyLabel:FlxText;
	var keyTime:Float = 0;

	/** Solo su voz, sobre negro. Al pulsar SHUT DOWN no pasa nada; con el TASK KILLER hay otro boton. */
	function lastTalk()
	{
		blackout();
		if (RaymondFinale.returning && Items.hasKey(Items.TASK_KILLER)) // otra vez, tras el «en uso»: sin repetir la charla
		{
			delay(2.2, () -> play(Raymond.lines('talk_back'), function()
			{
				voice.empty();
				killer();
			}, false, voice));
			return;
		}
		delay(2.2, function()
		{
			// si las seis almas han contestado (Souls.heardAll), se ha enterado: lo dice antes de las dos frases del codigo
			var lines:Array<RaymondLine> = backend.PlayerActs.finaleLines('talk').concat(Raymond.lines('talk'));
			if (backend.Souls.heardAll()) lines = lines.slice(0, -2).concat(Raymond.lines('talk_souls')).concat(lines.slice(-2));
			play(lines, function()
			{
				voice.empty();
				askKey('SHUT DOWN', function()
				{
					sound('select');
					delay(3.4, function()
					{
						play(Raymond.lines('talk_nothing'), function()
						{
							voice.empty();
							if (Items.hasKey(Items.TASK_KILLER)) killer();
							else laughOff();
						}, false, voice);
					});
				});
			}, false, voice);
		});
	}

	function laughOff()
	{
		playLaugh('medium', null);
		delay(1.2, ending.bind('ending3'));
	}

	/** El TASK KILLER borra a las cinco (el usuario, 25/12/2026). La primera vez, si no se ha visto el BAD ENDING 3, las otras cuatro lo tienen «en uso». */
	function killer()
	{
		var refused:Bool = RaymondFinale.mustSee(3);
		var icon:FlxSprite = UndertaleUI.item(0, 120, Items.TASK_KILLER, 7);
		icon.x = Math.round((FlxG.width - icon.width) / 2);
		delay(1, function()
		{
			add(icon);
			sound('bell');
			delay(1.3, function()
			{
				play(Raymond.lines(refused ? 'talk_locked' : RaymondFinale.cheated(3) ? 'talk_killer_again' : 'talk_killer'), function()
				{
					voice.empty();
					askKey('END TASK', function()
					{
						remove(icon, true).destroy();
						if (refused) inUse();
						else endTasks();
					});
				}, false, voice);
			});
		});
	}

	/** Los nombres de la lista, de arriba abajo: el de ella, el ultimo. */
	static final TASKS:Array<String> = ['ALABASTER', 'INFEMME', 'TETOLING', 'SPONGEPHANES', 'RAYMOND'];
	static inline final TASK_Y:Int = 196;
	static inline final TASK_STEP:Int = 54;

	/** La lista de tareas: un renglon por IA, con su estado a la derecha. */
	function taskList(state:String, from:Int):Array<{name:FlxText, state:FlxText}>
	{
		var rows:Array<{name:FlxText, state:FlxText}> = [];
		for (i in 0...from)
		{
			var y:Float = TASK_Y + i * TASK_STEP;
			var row = {name: UndertaleUI.text(330, y, 0, TASKS[i], FlxColor.WHITE, LEFT, 48), state: UndertaleUI.text(650, y, 300, state, UndertaleUI.GRAY, RIGHT, 48)};
			row.name.visible = row.state.visible = false;
			add(row.name);
			add(row.state);
			rows.push(row);
		}
		return rows;
	}

	/** «En uso» por las otras cuatro: no se cierra. */
	function inUse()
	{
		FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'), 0.8);
		RaymondFinale.cheat(3, 'talk');
		var title:FlxText = UndertaleUI.text(0, 96, FlxG.width, 'ACCESS DENIED', RaymondState.RED, CENTER, 64);
		var why:FlxText = UndertaleUI.text(0, 472, FlxG.width, 'This task is being used by 4 other programs.', UndertaleUI.GRAY, CENTER, 32);
		add(title);
		var rows = taskList('IN USE', TASKS.length - 1);
		for (i => row in rows)
			delay(0.9 + i * 0.45, function()
			{
				row.name.visible = row.state.visible = true;
				sound('impact');
			});
		delay(0.9 + rows.length * 0.45 + 0.3, () -> add(why));
		delay(0.9 + rows.length * 0.45 + 3, function()
		{
			for (text in [title, why].concat([for (row in rows) row.name]).concat([for (row in rows) row.state])) remove(text, true).destroy();
			play(Raymond.lines('talk_in_use'), function()
			{
				voice.empty();
				laughOff();
			}, false, voice);
		});
	}

	/** Se cierran una a una. La de ella espera: antes, su ultima cancion. */
	function endTasks()
	{
		FlxG.save.data.raymondGood = true; // lo primero, apuntarlo
		RaymondFinale.step = 'good';
		backend.OfferingBox.open('shop#shutdown'); // los cinco, tambien en su programa
		backend.OfferingBox.hold();
		backend.OfferingBox.send('tasks');
		var rows = taskList('RUNNING', TASKS.length);
		for (row in rows) row.name.visible = row.state.visible = true;
		sound('select');
		add(chipLayer = new FlxTypedGroup<FlxSprite>());
		for (i in 0...rows.length - 1)
			delay(1.4 + i * 1.5, function()
			{
				sound('vaporized');
				rows[i].state.text = '';
				dissolve(rows[i].name);
			});
		var last = rows[rows.length - 1];
		var end:Float = 1.4 + (rows.length - 1) * 1.5 + 0.6;
		delay(end, function()
		{
			last.state.text = 'ONE SONG LEFT';
			last.state.color = UndertaleUI.YELLOW;
			sound('bell');
		});
		delay(end + 2.6, function()
		{
			for (row in rows) remove(row.state, true).destroy();
			remove(last.name, true).destroy();
			backend.OfferingBox.close();
			ending('good');
		});
	}

	function askKey(label:String, then:Void->Void)
	{
		mode = WAIT;
		keyTime = 0;
		keyLabel = UndertaleUI.text(0, 336, FlxG.width, '[ $label ]', RaymondState.RED, CENTER, 64);
		add(keyLabel);
		waitKey = then;
		cool = 0.6;
	}

	function updateKey()
	{
		keyTime += FlxG.elapsed;
		if (keyLabel != null) keyLabel.alpha = 0.7 + 0.3 * Math.sin(keyTime * 4);
		if (cool > 0 || !controls.ACCEPT) return;
		var go:Void->Void = waitKey;
		waitKey = null;
		if (keyLabel != null) remove(keyLabel, true).destroy();
		keyLabel = null;
		go();
	}

	// ------------------------------------------------------------------ los finales

	/**
	 * Que vinetas acompanan a cada frase de cada final (images/raymond/vignettes), una lista por frase: habla con la ultima, y las de antes pasan solas, sin texto
	 * (con ENTER, antes). Si hay mas frases que listas, se queda la ultima vineta.
	 */
	static final PICTURES:Map<String, Array<Array<String>>> = [
		'ending1' => [['ending1_a'], ['ending1_b']], 'ending1_cheat' => [['ending1_hospital'], ['ending1_vending']],
		'ending2' => [['ending2_pose'], ['ending2_grab', 'ending2_take']], 'ending2_cheat' => [['ending2_mate'], ['ending2_flip']],
		'ending2_keys' => [['ending2_grave'], ['ending2_selfie']],
		'ending3' => [['ending3_pet'], ['ending3_night']], 'ending3_cheat' => [['ending3_five'], ['ending3_hand']],
		'ending4' => [['ending4_drink'], ['ending4_alone'], ['ending4_hand']], 'ending5' => [['ending5_a'], ['ending5_b']]
	];
	/** Las que pasan sin texto despues de la ultima frase, antes del rotulo. */
	static final LATER:Map<String, Array<String>> = ['ending2_keys' => ['ending2_grab', 'ending2_take']];
	/** El final bueno, sin una palabra: estas y, con el rotulo, 'good_mic'. Con las seis almas sueltas, las otras. Tras Daisuki, 'good_bow'. */
	static final GOOD:Array<String> = ['good_four', 'good_sit'];
	static final GOOD_SOULS:Array<String> = ['good_four', 'good_dare', 'good_silent', 'good_sit'];
	/** Siguen en el mismo sitio que la de antes: una se funde con la otra, sin pasar por negro. */
	static final SAME_PLACE:Array<String> = ['ending2_grab', 'ending2_take', 'ending2_selfie', 'ending2_flip', 'ending5_b', 'good_mic'];
	static inline final PICTURE_X:Int = 256; // el hueco mide 768x432
	static inline final PICTURE_Y:Int = 24;
	static inline final PICTURE_WIDTH:Int = 768;
	static inline final PICTURE_HEIGHT:Int = 432;
	static inline final SILENT:Float = 2.6;

	/** Las vinetas del final que se esta contando; null fuera de los finales. */
	var pictures:Array<Array<String>> = null;
	var turned:Int = 0;
	var art:FlxSprite;
	var artName:String = '';
	var caption:RaymondDialogue;

	/** En los finales, con cada frase cambia la vineta: se apaga la de antes, sale la nueva y entonces habla. */
	override function next()
	{
		if (pictures == null || queue.length < 1)
		{
			super.next();
			return;
		}
		mode = WAIT;
		caption.empty();
		var turn:Array<String> = turned < pictures.length ? pictures[turned] : pictures[pictures.length - 1].slice(-1);
		turned++;
		pass(turn.slice(0, -1), turnTo.bind(turn[turn.length - 1], 0.5, speak));
	}

	/** Esas vinetas, una detras de otra y sin texto. */
	function pass(names:Array<String>, then:Void->Void, hold:Float = SILENT)
	{
		if (names.length < 1)
		{
			then();
			return;
		}
		turnTo(names[0], 0.9, function()
		{
			var souls:Bool = freed && names[0] == 'good_sit';
			if (souls) freeSouls();
			rest(souls ? 6.5 : hold, pass.bind(names.slice(1), then, hold));
		});
	}

	/** Espera eso, o menos si se pulsa ENTER. */
	function rest(seconds:Float, then:Void->Void)
	{
		var timer:FlxTimer = new FlxTimer();
		var go:Void->Void = function()
		{
			timer.cancel();
			waitKey = null;
			then();
		};
		waitKey = go;
		cool = 0.5;
		timer.start(seconds, _ -> go());
	}

	function speak()
		super.next();

	function turnTo(name:String, time:Float, then:Void->Void)
	{
		if (name == artName)
		{
			then();
			return;
		}
		var first:Bool = artName == '';
		artName = name;
		var show:Void->Void = function()
		{
			art.loadGraphic(Paths.image('raymond/vignettes/$name'));
			fit(art);
			art.alpha = 0;
			FlxTween.tween(art, {alpha: 1}, time, {onComplete: _ -> then()});
		};
		if (first) show();
		else if (SAME_PLACE.contains(name))
		{
			var old:FlxSprite = new FlxSprite(0, 0, art.graphic);
			fit(old);
			top.insert(top.members.indexOf(art), old);
			art.alpha = 0;
			show();
			delay(time + 0.05, () -> top.remove(old, true).destroy());
		}
		else FlxTween.tween(art, {alpha: 0}, 0.4, {onComplete: _ -> show()});
	}

	/** Las vinetas vienen mas grandes que el hueco, cada una a un multiplo entero de su dibujo: se encajan y se centran (la del hospital es mas estrecha). */
	function fit(picture:FlxSprite)
	{
		var size:Float = Math.min(PICTURE_WIDTH / picture.frameWidth, PICTURE_HEIGHT / picture.frameHeight);
		picture.scale.set(size, size);
		picture.updateHitbox();
		picture.antialiasing = true; // si no, al reducir salen puntos de distinto tamano
		picture.setPosition(PICTURE_X + (PICTURE_WIDTH - picture.width) / 2, PICTURE_Y + (PICTURE_HEIGHT - picture.height) / 2);
	}

	/** Sus frases con sus vinetas (en los malos), el rotulo con su nombre y, con ENTER, los creditos (en el bueno, antes, Daisuki). */
	function ending(name:String)
	{
		var good:Bool = name == 'good';
		var bad:Int = good ? 0 : Std.parseInt(name.substr(6));
		blackout();
		short = bad > 3 && RaymondFinale.seen(bad) > 0;
		tricked = !good && RaymondFinale.badEnding(bad);
		#if debug if (!good && bad < 4 && Sys.args().contains('-raymond-trick')) tricked = true; #end
		#if ACHIEVEMENTS_ALLOWED Achievements.unlock(good ? 'raymond_good' : 'raymond_bad$bad'); #end
		delay(1.4, function()
		{
			var words:String = tricked ? '${name}_cheat' : name == 'ending2' && RaymondFinale.missingKeys().length > 0 ? 'ending2_keys' : name;
			addArt();
			if (good) // ni una palabra
			{
				freed = backend.Souls.heardAll();
				theme('good_end');
				pass(freed ? GOOD_SOULS : GOOD, picture.bind(name, good), 3.4);
				return;
			}
			pictures = PICTURES.get(words);
			add(caption = new RaymondDialogue(PICTURE_X, PICTURE_Y + 452, 768, 172, false));
			caption.corner = true;
			play(Raymond.lines(words), function()
			{
				caption.empty();
				if (LATER.exists(words)) pass(LATER.get(words), picture.bind(name, good));
				else delay(0.6, picture.bind(name, good));
			}, false, caption);
		});
	}

	function addArt()
	{
		top.add(art = new FlxSprite());
		art.alpha = 0;
	}

	/** Las seis almas han contestado: se sueltan en el final bueno. Al volver al mapa, todo esta como antes. */
	var freed:Bool = false;

	function freeSouls()
	{
		for (i => soul in backend.Souls.ALL)
		{
			var free:FlxSprite = backend.Souls.heart(soul.color, 2.5);
			free.setPosition(PICTURE_X + 768 / 2 + (i - 2.5) * 116 - free.width / 2, FlxG.height + 20);
			top.add(free);
			FlxTween.tween(free, {y: -80}, 5, {startDelay: 0.2 + i * 0.35, ease: FlxEase.sineIn});
			FlxTween.tween(free, {x: free.x + (i % 2 == 0 ? 26 : -26)}, 1.1, {startDelay: 0.2 + i * 0.35, ease: FlxEase.sineInOut, type: PINGPONG});
		}
	}

	/** Tras Daisuki: se queda solo, con su lazo. Sin musica y sin texto. Despues, los creditos. */
	function bow()
	{
		blackout();
		delay(1.2, function()
		{
			addArt();
			turnTo('good_bow', 1.6, () -> rest(5, function()
			{
				FlxTween.tween(art, {alpha: 0}, 1.4);
				delay(2, function()
				{
					FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
					MusicBeatState.switchState(new StaffRollState(3));
				});
			}));
		});
	}

	/** Este final ha salido porque ella ha hecho trampa. */
	var tricked:Bool = false;
	/** Los creditos de los secretos salen la primera vez; despues, del rotulo al mapa. */
	var short:Bool = false;

	function picture(name:String, good:Bool)
	{
		var words:Array<RaymondLine> = Raymond.lines('${name}_card'); // titulo, nombre y pista
		if (good) turnTo('good_mic', 1.2, function() {});
		var texts:Array<FlxText> = [
			UndertaleUI.text(0, 474, FlxG.width, words[0].text, good ? 0xFFFFE9A8 : RaymondState.RED, CENTER, 64),
			UndertaleUI.text(0, 546, FlxG.width, words[1].text, FlxColor.WHITE, CENTER, 48),
			UndertaleUI.text(0, 612, FlxG.width, Raymond.fill(words[tricked ? 3 : 2].text), UndertaleUI.GRAY, CENTER, 32)
		];
		if (!good) FlxG.sound.play(Paths.sound('raymond/scare'), 0.35);
		for (i => text in texts)
		{
			top.add(text);
			text.visible = false;
			delay((good ? 2.4 : 0.2) + i * 0.7, function()
			{
				text.visible = true;
				sound(good ? 'bell' : 'impact');
			});
		}
		delay((good ? 2.4 : 0.2) + 2.8, function()
		{
			waitKey = function()
			{
				sound('select');
				for (spr in ([art].concat(cast texts) : Array<FlxSprite>)) FlxTween.tween(spr, {alpha: 0}, 0.9);
				if (good) stopMusic(1.2);
				delay(1.3, function()
				{
					FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
					if (good)
					{
						RaymondFinale.step = 'daisuki';
						playLast(RaymondFinale.LAST_SONG);
					}
					else if (short) RaymondFinale.afterCredits();
					else MusicBeatState.switchState(new StaffRollState(Std.parseInt(name.substr(6)) - (name > 'ending3' ? 0 : 1)));
				});
			};
			cool = 0;
		});
	}
}
