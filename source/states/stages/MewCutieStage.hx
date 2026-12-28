package states.stages;

import objects.Character;
import objects.Note;
import objects.StrumNote;
import states.stages.objects.MewMods;
import substates.GameOverSubstate;

/**
 * Cutie Mew Mew Magic (Mew4Mew): el cafe, con Kris contra Pink y Maddie flotando detras con su propio carril. Port de su
 * cam transitions.hx, maddie.hx, modchart.hx y los pulsos de shaders.hx.
 *  - Maddie canta las notas de data/cutie-mew-mew-magic/maddie.json (se tocan solas, en pequeno, encima de ella) y en los
 *    estribillos tambien las de Pink.
 *  - En dos tramos el jugador pasa a tocar las flechas de Pink ("Mew Swap" en el chart): los campos se cambian de dueno
 *    ('cross' en el modchart) y un "You" dice donde tocar.
 */
@:access(states.PlayState)
class MewCutieStage extends MewStage
{
	static final SWAP:String = 'Mew Swap';
	static final THIRD:Array<FlxColor> = [0xFFC39BE8, 0xFFFFFFFF, 0xFF7E62AC];
	static final SINGS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
	/** Desde que paso canta quien las flechas de Pink: 1 = Pink, 2 = Maddie, 3 = las dos. */
	static final VOICES:Array<Array<Int>> = [
		[0, 1], [512, 3], [575, 2], [591, 1], [606, 3], [733, 1], [763, 2], [796, 3], [864, 1], [1640, 2], [1709, 3], [1869, 2],
		[1900, 1], [1932, 3]
	];

	var floorArt:FlxSprite;
	var maddie:Character;
	var maddieCam:Bool;
	var chorus:Bool;
	var time:Float;
	var wave:Float;

	var third:Array<Array<Float>>;
	var thirdIndex:Int;
	var thirdStrums:Array<StrumNote>;
	var thirdNotes:Array<Note>;
	var thirdAlpha:Float;
	var thirdSings:Bool;

	var you:FlxText;
	var arrow:FlxSprite;

	override function create()
	{
		super.create();
		maddieCam = false;
		chorus = false;
		time = 0;
		wave = 0;
		thirdIndex = 0;
		thirdStrums = [];
		thirdNotes = [];
		thirdAlpha = 0.75;
		thirdSings = true;
		floorArt = image('floor', -1000, -1250, 0.5);
		floorArt.color = 0xFFFFF0F8;
		add(floorArt);
		if (!ClientPrefs.data.lowQuality)
		{
			add(image('chairLeft', 25, 370, 0.5));
			add(image('chairRight', 2175, 405, 0.5));
		}
	}

	override function center():FlxPoint
		return FlxPoint.get(floorArt.x + floorArt.frameWidth / 2, floorArt.y + floorArt.frameHeight / 2);

	override function borderName():String
		return 'borderPink';

	override function songInfo():{title:String, composer:String}
		return {title: 'Cutie Mew Mew Magic', composer: 'NetoNero & RiruChan'};

	override function singers():Array<Character>
		return maddie == null ? [boyfriend, dad] : [boyfriend, dad, maddie];

	override function noteColors(note:Note):Array<FlxColor>
		return note.mustPress != (note.noteType == SWAP) ? [0xFF7CBBDF, 0xFFFFFFFF, 0xFF6391B3] : MewStage.LANE_PINK;

	/** Las flechas que eran de Pink (las toque quien las toque). */
	static inline function pinks(note:Note):Bool
		return note.mustPress == (note.noteType == SWAP);

	override function createPost()
	{
		for (note in play.unspawnNotes)
		{
			if (note.noteType != SWAP && !(pinks(note) && note.noteType != 'No Animation')) continue;
			note.noAnimation = true; // canta quien toque (ver animate)
			note.noMissAnimation = true;
		}

		maddie = new Character(1100, -300, 'mew-maddie-cutie');
		maddie.x += maddie.positionArray[0];
		maddie.y += maddie.positionArray[1];

		super.createPost();
		// el mod no le pone game over propio: el de Cat Patella (el usuario, 27/12/2026)
		GorefieldStage.sansfieldGameOver();
		voiceAsked = true; // sin las frases de Mew4Mew
		insert(members.indexOf(white) - 1, maddie);
		if (!ClientPrefs.data.lowQuality)
		{
			var overlay:FlxSprite = image('overlay', -1000, -1250, 0.5);
			overlay.alpha = 0.45;
			insert(members.indexOf(black), overlay);
		}

		third = [];
		var path:String = 'data/${songName}/maddie.json';
		if (Paths.fileExists(path, TEXT)) third = cast haxe.Json.parse(Paths.getTextFromFile(path));
		for (lane in 0...4)
		{
			var strum:StrumNote = new StrumNote(0, 0, lane, 0);
			strum.cameras = [camGame];
			strum.scrollFactor.set(1, 1);
			strum.playAnim('static');
			thirdStrums.push(strum);
			insert(members.indexOf(white), strum);
		}

		you = label(615, ClientPrefs.data.downScroll ? 475 : 210, 40, FlxColor.BLACK, 3);
		you.text = 'You';
		you.alpha = 0;
		arrow = new FlxSprite(640, 0).loadGraphic(Paths.image(MewStage.ART + 'arrow'));
		arrow.scale.set(3, 3);
		arrow.antialiasing = false;
		arrow.angle = ClientPrefs.data.downScroll ? 90 : -90;
		arrow.cameras = [camOther];
		arrow.alpha = 0;
		add(arrow);

		snapOn(dad);
		setZoom(0.5);
		camGame.zoom = 0.7;
		blackBack.alpha = 0.5;
		play.camZooming = false;
	}

	// ---------------------------------------------------------------- quien canta
	function voicesAt(strumTime:Float):Int
	{
		var step:Float = (strumTime + 5) / Conductor.stepCrochet;
		var voices:Int = 1;
		for (entry in VOICES)
			if (step >= entry[0]) voices = entry[1];
		return voices;
	}

	static function sing(char:Character, anim:String)
	{
		if (char == null) return;
		char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	function animate(note:Note, miss:Bool = false)
	{
		if (!note.noAnimation && !miss) return;
		if (note.noteType == 'No Animation') return;
		var anim:String = SINGS[note.noteData % 4] + note.animSuffix + (miss ? 'miss' : '');
		if (pinks(note))
		{
			if (miss) return;
			var voices:Int = voicesAt(note.strumTime);
			if (voices & 1 != 0) sing(dad, anim);
			if (voices & 2 != 0) sing(maddie, SINGS[note.noteData % 4]);
		}
		else if (note.noteType == SWAP) sing(boyfriend, anim);
	}

	override function goodNoteHit(note:Note)
	{
		animate(note);
		if (chorus && note.noteData == 2) sing(maddie, 'singUP-alt');
	}

	override function opponentNoteHit(note:Note)
		animate(note);

	override function noteMiss(note:Note)
	{
		if (note.noteType == SWAP) animate(note, true);
	}

	// ---------------------------------------------------------------- cada fotograma
	override function update(elapsed:Float)
	{
		if (!play.paused)
		{
			time += elapsed;
			maddie.setPosition(Math.sin(time * -2) / 0.05 + 1000 + maddie.positionArray[0],
				Math.sin(time) / 0.05 - 100 + maddie.positionArray[1]);
			maddie.alpha = Math.sin(time * 6.5) / 4 + 0.6;
			updateThird(elapsed);
			var step:Float = Conductor.songPosition / Conductor.stepCrochet;
			if (mods != null && step >= 924 && step < 960)
			{
				wave += elapsed;
				mods.live('transformX', Math.sin(wave * 2) * 67, 0);
			}
			else if (mods != null && step >= 1052 && step < 1088)
			{
				wave += elapsed;
				mods.live('transformX', Math.sin(wave * 2) * 67);
			}
			if (maddieCam) snapOn(maddie);
			arrow.y = Math.sin(time * -4) / 0.75 + (ClientPrefs.data.downScroll ? 525 : 202);
		}
		super.update(elapsed);
	}

	/** El carril de Maddie: cuatro flechas pequenas encima de ella que se tocan solas. */
	function updateThird(elapsed:Float)
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var left:Float = maddie.x + maddie.width / 2 - 224;
		var top:Float = down ? maddie.y + maddie.height - 40 : maddie.y - 130;
		var direction:Float = down ? -1 : 1;
		var drift:Float = Math.cos(time * 1.9) * 9;
		for (lane => strum in thirdStrums)
		{
			strum.setPosition(left + lane * 112, top + drift * (lane % 2 == 0 ? 1 : -1));
			strum.alpha = thirdAlpha;
		}

		var now:Float = Conductor.songPosition;
		while (thirdIndex < third.length && third[thirdIndex][0] - now < 1600)
		{
			var data:Array<Float> = third[thirdIndex++];
			if (data[0] < now - 200) continue;
			var note:Note = new Note(data[0], Std.int(data[1]));
			note.cameras = [camGame];
			note.scrollFactor.set(1, 1);
			note.rgbShader.r = THIRD[0];
			note.rgbShader.g = THIRD[1];
			note.rgbShader.b = THIRD[2];
			note.sustainLength = data[2];
			thirdNotes.push(note);
			insert(members.indexOf(white), note);
		}
		var i:Int = thirdNotes.length;
		while (i-- > 0)
		{
			var note:Note = thirdNotes[i];
			var strum:StrumNote = thirdStrums[note.noteData];
			var far:Float = 0.45 * (note.strumTime - now) * play.songSpeed;
			note.setPosition(strum.x, strum.y + far * direction);
			note.alpha = thirdAlpha;
			if (note.strumTime > now) continue;
			strum.playAnim('confirm', true);
			strum.resetAnim = 0.15 + note.sustainLength / 1000;
			if (thirdSings) sing(maddie, SINGS[note.noteData]);
			thirdNotes.splice(i, 1);
			remove(note, true);
			note.destroy();
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBeat % 2 == 0 && !maddie.getAnimationName().startsWith('sing')) maddie.dance();
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'Maddie Cam') return;
		switch (value1.toLowerCase().trim())
		{
			case 'on':
				maddieCam = true;
			case 'off':
				maddieCam = false;
				free();
		}
	}

	function indicator(show:Bool, ?x:Float)
	{
		// con la morada nadie cambia de lado, y en middlescroll el jugador esta siempre en el centro
		if (show && (backend.Cards.on('purple') || play.blockOn('purple'))) return;
		if (x != null && ClientPrefs.data.middleScroll) x = 615;
		if (x != null)
		{
			you.x = x;
			arrow.x = x == 615 ? 640 : 870;
		}
		fade(you, show ? 1 : 0, beats(1));
		fade(arrow, show ? 1 : 0, beats(1));
	}

	function thirdTo(alpha:Float, length:Float)
		FlxTween.num(thirdAlpha, alpha, Math.max(0.001, length), null, function(v:Float) thirdAlpha = v);

	function bump(amount:Float, length:Float = 1)
		zoomTo(camGame.zoom + amount, beats(length), FlxEase.quartOut);

	function zoomOn(char:Character, from:Float, value:Float, length:Float)
	{
		snapOn(char);
		setZoom(from);
		zoomTo(value, beats(length), FlxEase.cubeOut);
	}

	function zoomCenter(from:Float, value:Float, length:Float)
	{
		snapCenter();
		setZoom(from);
		zoomTo(value, beats(length), FlxEase.cubeOut);
	}

	override function plan()
	{
		inline function zoomIn(step:Float, value:Float, length:Float, ease:flixel.tweens.FlxEase.EaseFunction)
			at(step, function() zoomTo(value, beats(length), ease));
		zoomIn(0, 0.5, 2, FlxEase.expoOut);
		zoomIn(8, 0.7, 2, FlxEase.expoIn);
		zoomIn(16, 0.6, 2, FlxEase.quartOut);
		zoomIn(32, 0.55, 2, FlxEase.quartOut);
		zoomIn(40, 0.7, 2, FlxEase.expoIn);
		zoomIn(48, 0.6, 1, FlxEase.quartOut);
		zoomIn(56, 1, 2, FlxEase.expoIn);
		at(64, function()
		{
			snapOn(boyfriend);
			zoomTo(0.5, beats(2), FlxEase.expoOut);
		});
		zoomIn(72, 0.7, 2, FlxEase.expoIn);
		zoomIn(80, 0.6, 2, FlxEase.quartOut);
		zoomIn(86, 0.8, 1, FlxEase.expoIn);
		zoomIn(90, 0.65, 2, FlxEase.quartOut);
		zoomIn(104, 1, 2, FlxEase.expoIn);
		at(112, function()
		{
			snapOn(dad);
			setZoom(0.8);
		});
		at(116, function() snapOn(boyfriend));
		at(120, function()
		{
			snapCenter();
			setZoom(0.45);
			zoomTo(1.25, beats(2), FlxEase.expoIn);
		});
		at(128, function()
		{
			free();
			fade(blackBack, 0, beats(1.33));
			zoomTo(0.5, beats(2), FlxEase.quartOut);
			turn(['beatStreak'], true);
			chromaHit(0.01, beats(1));
		});
		zoomIn(248, 0.45, 2, FlxEase.expoOut);
		zoomIn(256, 0.5, 1, FlxEase.cubeOut);
		at(272, function()
		{
			free();
			zoomTo(0.55, beats(2), FlxEase.expoOut);
		});
		at(360, function()
		{
			snapOn(maddie);
			setZoom(0.65);
		});
		at(368, function()
		{
			snapOn(boyfriend);
			setZoom(0.5);
			turn(['beatStreak'], false);
		});
		for (step in [368, 372, 376, 380]) at(step, function() bump(0.05));
		at(376, function() fade(black, 1, beats(2)));
		at(384, function()
		{
			setZoom(0.45);
			silhouettes();
			thirdAlpha = 0;
			snapCenter();
			fade(black, 0, beats(4));
		});
		at(448, function()
		{
			free();
			colorsBack(beats(4));
			zoomTo(0.5, beats(2), FlxEase.cubeOut);
			thirdTo(0.75, beats(1));
		});
		for (step in [480, 484, 488, 492]) at(step, function() bump(0.075));
		at(496, function()
		{
			thirdTo(0, beats(1));
			snapCenter();
			zoomTo(0.5, beats(1), FlxEase.quartOut);
			indicator(true, 615);
		});
		at(512, function()
		{
			turn(['beatStreak', 'strong', 'blurBeat'], true);
			chorus = true;
			thirdSings = false;
			indicator(false);
			zoomTo(0.45, beats(2), FlxEase.cubeOut);
			pinkTo(1, beats(1));
		});
		zoomIn(576, 0.55, 2, FlxEase.cubeOut);
		at(591, function() chorus = false);
		zoomIn(592, 0.5, 2, FlxEase.cubeOut);
		at(606, function()
		{
			turn(['beatStreak', 'blurBeat'], false);
			chorus = true;
		});
		zoomIn(608, 0.45, 2, FlxEase.cubeOut);
		at(612, function() zoomOn(dad, 0.8, 0.6, 1.33));
		at(620, function() zoomOn(boyfriend, 0.8, 0.6, 1.33));
		at(628, function() zoomCenter(0.8, 0.45, 1.33));
		at(639, function() turn(['beatStreak', 'blurBeat'], true));
		at(733, function()
		{
			chorus = false;
			turn(['strong'], false);
		});
		zoomIn(764, 0.55, 2, FlxEase.cubeOut);
		at(763, function() chorus = true);
		at(800, function()
		{
			zoomTo(0.45, beats(2), FlxEase.cubeOut);
			turn(['strong'], true);
		});
		at(832, function()
		{
			turn(['beatStreak', 'blurBeat'], false);
			zoomOn(boyfriend, 0.8, 0.6, 2);
		});
		at(840, function()
		{
			snapOn(dad);
			zoomTo(0.8, beats(2), FlxEase.cubeOut);
		});
		at(848, function()
		{
			setZoom(0.45);
			thirdTo(1, beats(2));
			indicator(true, 842);
			snapCenter();
		});
		for (step in [848, 852, 856, 860]) at(step, function() bump(0.075));
		at(864, function()
		{
			free();
			thirdSings = true;
			chorus = false;
			zoomTo(0.5, beats(1), FlxEase.quartOut);
			indicator(false);
			pinkTo(0, beats(1));
		});
		at(912, function()
		{
			fade(black, 1, beats(4));
			zoomTo(0.8, beats(4), FlxEase.quartIn);
		});
		function dark(step:Float)
		{
			at(step, function()
			{
				setZoom(0.45);
				silhouettes();
				thirdTo(0, 0);
				snapCenter();
				fade(black, 0, beats(2));
			});
		}
		function light(step:Float, zoom:Float, length:Float)
		{
			at(step, function()
			{
				free();
				colorsBack(beats(2));
				zoomTo(zoom, beats(length), FlxEase.cubeOut);
			});
		}
		dark(928);
		light(960, 0.5, 2);
		at(960, function() thirdTo(1, beats(2)));
		at(1012, function()
		{
			glideCenter(beats(1), FlxEase.cubeInOut);
			zoomTo(0.45, beats(2), FlxEase.cubeInOut);
		});
		zoomIn(1024, 0.5, 2, FlxEase.cubeOut);
		at(1040, function()
		{
			free();
			zoomTo(0.55, beats(2), FlxEase.cubeOut);
		});
		zoomIn(1048, 0.75, 2, FlxEase.cubeIn);
		dark(1056);
		light(1088, 0.55, 2);
		at(1088, function() thirdTo(1, beats(2)));
		for (step in [1168, 1172, 1176, 1180]) at(step, function() bump(0.05));
		at(1176, function() fade(black, 1, beats(2)));
		dark(1184);
		light(1248, 0.55, 1);
		at(1248, function() thirdTo(1, beats(2)));
		for (i => step in [1280, 1284, 1288, 1292])
			at(step, function()
			{
				switch (i)
				{
					case 0: snapOn(dad);
					case 1: snapOn(boyfriend);
					case 2: snapOn(maddie);
					default: snapCenter();
				}
				setZoom(0.55);
				zoomTo(0.65, beats(0.8), FlxEase.quartOut);
			});
		at(1296, function()
		{
			fade(black, 1, beats(2));
			thirdTo(0, beats(2));
		});
		at(1312, function()
		{
			setZoom(0.45);
			fade(black, 0, beats(4));
			thirdTo(0.75, beats(4));
		});
		for (step in [1440, 1504, 1536, 1568, 1600]) at(step, function() bump(0.01, 4));
		at(1616, function()
		{
			snapOn(boyfriend);
			setZoom(1);
			thirdTo(0, beats(2));
		});
		at(1629, function() snapOn(dad));
		at(1632, function()
		{
			indicator(true, 615);
			sing(dad, 'hey');
			sing(maddie, 'hey');
			dad.specialAnim = maddie.specialAnim = true;
			dad.x += 200;
			dad.y += 200;
		});
		at(1638, function()
		{
			dad.specialAnim = maddie.specialAnim = false;
			dad.x -= 200;
			dad.y -= 200;
			dad.dance();
			maddie.dance();
		});
		at(1640, function()
		{
			thirdSings = false;
			chorus = true;
		});
		at(1648, function()
		{
			turn(['beatStreak', 'strong', 'blurBeat'], true);
			snapCenter();
			zoomTo(0.45, beats(1), FlxEase.cubeOut);
			indicator(false);
			pinkTo(1, beats(1));
		});
		at(1743, function() turn(['beatStreak', 'blurBeat'], false));
		at(1748, function() zoomOn(dad, 0.8, 0.6, 1.33));
		at(1756, function() zoomOn(boyfriend, 0.8, 0.6, 1.33));
		at(1764, function() zoomCenter(0.8, 0.45, 1.33));
		at(1775, function() turn(['beatStreak', 'blurBeat'], true));
		at(1900, function()
		{
			chorus = false;
			turn(['strong'], false);
		});
		at(1932, function()
		{
			chorus = true;
			turn(['strong'], true);
		});
		at(1968, function()
		{
			turn(['beatStreak', 'blurBeat'], false);
			zoomOn(boyfriend, 0.8, 0.6, 2);
		});
		at(1976, function()
		{
			snapOn(dad);
			zoomTo(0.8, beats(2), FlxEase.cubeOut);
		});
		at(1984, function()
		{
			snapCenter();
			setZoom(0.45);
		});
		for (step in [1984, 1988, 1992, 1996]) at(step, function() bump(0.075));
		at(2000, function()
		{
			free();
			thirdTo(1, beats(2));
			zoomTo(0.6, beats(1.33), FlxEase.cubeOut);
		});
		at(2008, function() indicator(true, 842));
		at(2024, function()
		{
			indicator(false);
			pinkTo(0, beats(1));
		});
		at(2152, function()
		{
			fade(camHUD, 0, beats(2));
			glideCenter(beats(2), FlxEase.cubeInOut);
			zoomTo(0.45, beats(4), FlxEase.quartInOut);
		});
		at(2216, function() camGame.alpha = 0);
	}

	override function modchart()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var base:Float = MewMods.scrollY();
		var rad:Float = Math.PI / 180;
		var up:Float = down ? -1 : 1;

		// quien toca cada campo y cuanto se ve (cam transitions.hx)
		mods.at(512, 'cross', 1, 0);
		mods.at(848, 'cross', 0, 0);
		mods.at(1648, 'cross', 1, 0);
		mods.at(1984, 'cross', 0, 0);
		mods.to(484, 500, 'alpha', 0, 'linear', 0);
		mods.to(848, 864, 'alpha', 1, 'linear', 0);
		mods.to(1304, 1312, 'alpha', 0);
		mods.to(1372, 1380, 'alpha', 0.5, 'linear', 1);
		mods.to(1432, 1440, 'alpha', 1, 'linear', 0);
		mods.to(1616, 1620, 'alpha', 0, 'linear', 0);
		mods.to(1616, 1620, 'alpha', 1, 'linear', 1);
		mods.to(1984, 2000, 'alpha', 1, 'linear', 0);

		function pulse(s:Float, mod:String, peak:Float, length:Float, ease:String, field:Int = -1)
		{
			mods.at(s, mod, peak, field);
			mods.to(s, s + length, mod, 0, ease, field);
		}
		for (i in 0...7) pulse(i * 16, 'transformX', -75, 6, 'cubeOut');
		for (s in [10, 26, 42, 56, 74, 90, 106]) pulse(s, 'transformX', 75, 6, 'cubeOut');
		for (s in [112, 116, 120, 124])
			for (lane in 0...4)
				pulse(s, 'transform${lane}Y', 50 * (lane % 2 == 0 ? -1 : 1) * (s % 8 == 0 ? 1 : -1), 4, 'cubeOut');
		at(128, function() turn(['rotZ'], true));
		mods.to(128, 136, 'confusion', 360, 'circOut');
		mods.at(136, 'confusion', 0);
		mods.to(128, 136, 'localrotateY', 360 * rad, 'circOut');
		mods.at(136, 'localrotateY', 0);
		mods.to(128, 132, 'beat', 0.25, 'cubeOut');
		mods.to(368, 370, 'beat', 0, 'cubeOut');
		mods.to(384, 390, 'tipsy', 0.25, 'quartOut');
		mods.to(376, 388, 'drunk', 0.5, 'quartInOut');
		mods.to(448, 452, 'tipsy', 0, 'cubeOut');
		mods.to(448, 452, 'drunk', 0, 'cubeOut');
		mods.to(448, 450, 'beat', 0.25, 'cubeOut');
		mods.to(496, 502, 'beat', 0, 'cubeOut');
		at(368, function() turn(['rotZ'], false));
		mods.to(480, 484, 'opponentSwap', 0.05, 'circOut');
		mods.to(484, 488, 'opponentSwap', 0.1, 'circOut');
		mods.to(488, 492, 'opponentSwap', 0.15, 'circOut');
		mods.to(492, 496, 'opponentSwap', 0.25, 'circOut');
		mods.to(496, 500, 'opponentSwap', 0.5, 'circOut');
		var chorusFlags:Array<String> = ['rotate', 'drunkTwo', 'wiggleTwo'];
		at(511, function() turn(chorusFlags, true));
		mods.to(512, 516, 'beat', 0.5, 'cubeOut', 1);
		function burst(s:Float)
		{
			pulse(s, 'confusion', -360, 6, 'cubeOut', 1);
			pulse(s, 'squish', 0.5, 6, 'backOut', 1);
			for (lane => x in [-200.0, -100.0, 100.0, 200.0]) pulse(s, 'transform${lane}X', x, 6, 'backOut', 1);
		}
		for (s in [612, 620, 628, 832]) burst(s);
		mods.at(512, 'localrotateY', 360 * rad, 1);
		mods.to(512, 518, 'localrotateY', 0, 'cubeOut', 1);
		/** El numero de volteretas del campo del rival en el estribillo, desde `s`. */
		function flips(s:Float)
		{
			mods.to(s, s + 6, 'localrotateX', -180 * up * rad, 'backIn', 1);
			mods.to(s, s + 6, 'transformY', 67 * up, 'backIn', 1);
			mods.to(s + 8, s + 14, 'localrotateZ', 180 * up * rad, 'cubeIn', 1);
			mods.to(s + 8, s + 14, 'localrotateY', -180 * up * rad, 'cubeIn', 1);
			mods.to(s + 8, s + 14, 'transformY', -67 * up, 'cubeIn', 1);
			mods.to(s + 16, s + 22, 'localrotateX', -360 * up * rad, 'backIn', 1);
			mods.to(s + 16, s + 22, 'transformY', 67 * up, 'backIn', 1);
		}
		flips(606);
		function settle(s:Float)
		{
			mods.at(s, 'localrotateX', 0, 1);
			mods.at(s, 'localrotateY', 0, 1);
			mods.at(s, 'localrotateZ', 0, 1);
		}
		mods.to(832, 840, 'reverse', 1, 'cubeOut', 1);
		mods.to(832, 840, 'transformY', base, 'cubeOut');
		mods.to(832, 840, 'beat', 0, 'cubeOut');
		mods.at(840, 'reverse', 0, 1);
		settle(840);
		mods.to(848, 852, 'opponentSwap', 0.25, 'circOut');
		mods.to(852, 856, 'opponentSwap', 0.15, 'circOut');
		mods.to(856, 860, 'opponentSwap', 0.05, 'circOut');
		mods.to(860, 864, 'opponentSwap', 0, 'circOut');
		at(832, function() turn(chorusFlags, false));
		mods.to(924, 936, 'localrotateX', 180 * up * rad, 'quadInOut', 0);
		mods.to(924, 936, 'transformY', 67 * up, 'quadInOut', 0);
		mods.to(924, 936, 'opponentSwap', 0.15, 'quadInOut', 0);
		mods.to(924, 932, 'drunk', 0.75, 'quartInOut', 0);
		mods.to(924, 932, 'tipsy', 1, 'quartInOut', 0);
		mods.to(928, 944, 'confusion', 360, 'circOut', 0);
		mods.to(944, 960, 'confusion', 0, 'circOut', 0);
		mods.to(940, 952, 'localrotateX', 360 * up * rad, 'quadInOut', 0);
		mods.to(940, 952, 'transformY', -67 * up, 'quadInOut', 0);
		mods.to(940, 952, 'opponentSwap', 0, 'quadInOut', 0);
		function shake(s:Float, strength:Float, length:Float, field:Int)
		{
			pulse(s, 'squish', -0.25 * strength, length, 'backOut', field);
			for (lane => x in [-100.0, -50.0, 50.0, 100.0]) pulse(s, 'transform${lane}X', x * strength, length, 'backOut', field);
		}
		for (s in [928, 938, 944, 960]) shake(s, 1, 6, 0);
		for (s in [952, 954, 956, 958]) shake(s, 0.5, 2, 0);
		at(959, function() turn(['miniBeat', 'rotZ'], true));
		mods.at(959, 'localrotateX', 0);
		mods.at(960, 'beat', 0.25);
		mods.to(960, 968, 'localrotateY', -360 * rad, 'circOut', 0);
		mods.to(960, 964, 'drunk', 0, 'backOut', 0);
		mods.to(960, 964, 'tipsy', 0, 'backOut', 0);
		mods.to(960, 964, 'transformX', 0, 'backOut', 0);
		mods.at(968, 'localrotateY', 0, 0);
		at(1051, function() turn(['miniBeat', 'rotZ'], false));
		mods.to(1052, 1064, 'localrotateX', 180 * up * rad, 'quadInOut');
		mods.to(1052, 1064, 'transformY', 67 * up, 'quadInOut');
		mods.to(1052, 1064, 'opponentSwap', 0.15, 'quadInOut');
		mods.to(1052, 1060, 'drunk', 0.75, 'quartInOut');
		mods.to(1052, 1060, 'tipsy', 1, 'quartInOut');
		mods.to(1056, 1072, 'confusion', 360, 'circOut');
		mods.to(1072, 1088, 'confusion', 0, 'circOut');
		mods.to(1068, 1080, 'localrotateX', 360 * up * rad, 'quadInOut');
		mods.to(1068, 1080, 'opponentSwap', 0, 'quadInOut');
		mods.to(1068, 1080, 'transformY', -67 * up, 'quadInOut');
		for (s in [1056, 1066, 1072, 1088]) shake(s, 1, 6, -1);
		for (s in [1080, 1082, 1084, 1086]) shake(s, 0.5, 2, -1);
		at(1087, function() turn(['miniBeat', 'rotZ'], true));
		mods.at(1087, 'localrotateX', 0);
		mods.at(1088, 'beat', 0.25);
		mods.to(1088, 1094, 'localrotateY', -360 * rad, 'circOut');
		mods.at(1094, 'localrotateY', 0);
		mods.to(1088, 1092, 'drunk', 0, 'backOut');
		mods.to(1088, 1092, 'tipsy', 0, 'backOut');
		mods.to(1088, 1092, 'transformX', 0, 'backOut');
		mods.to(1168, 1172, 'beat', 0, 'cubeOut');
		mods.at(1184, 'confusion', -360);
		mods.to(1184, 1192, 'confusion', 0, 'cubeOut');
		mods.to(1184, 1192, 'tipsy', 0.25, 'backOut');
		mods.to(1176, 1192, 'drunk', 0.5, 'quartInOut');
		mods.to(1248, 1252, 'tipsy', 0, 'cubeOut');
		mods.to(1248, 1252, 'drunk', 0, 'cubeOut');
		mods.to(1248, 1250, 'beat', 0.25, 'cubeOut');
		mods.to(1296, 1300, 'beat', 0, 'circOut');
		mods.at(1330, 'opponentSwap', 0.5);
		for (lane => x in [-350.0, -325.0, 325.0, 350.0])
		{
			mods.to(1366, 1380, 'transform${lane}X', x, 'quartOut', 1);
			mods.to(1616, 1622, 'transform${lane}X', 0, 'cubeOut', 1);
		}
		mods.to(1372, 1380, 'tipsy', 0.5, 'cubeInOut');
		at(1484, function() turn(['miniBeat', 'rotZ'], false));
		mods.at(1484, 'beat', 0);
		mods.to(1616, 1624, 'drunk', 0, 'backOut');
		mods.to(1616, 1624, 'tipsy', 0, 'backOut');
		at(1647, function() turn(chorusFlags, true));
		mods.to(1648, 1650, 'beat', 0.5, 'cubeOut', 1);
		for (s in [1748, 1750, 1756, 1764]) burst(s);
		mods.at(1648, 'localrotateY', 360 * rad, 1);
		mods.to(1648, 1654, 'localrotateY', 0, 'cubeOut', 1);
		mods.at(1741, 'localrotateX', 0, 1);
		flips(1742);
		mods.to(1968, 1984, 'reverse', 1, 'cubeOut', 1);
		mods.to(1968, 1984, 'transformY', base, 'cubeOut');
		mods.to(1968, 1984, 'beat', 0, 'cubeOut');
		mods.at(1984, 'reverse', 0, 1);
		mods.at(1984, 'localrotateY', 0);
		mods.at(1984, 'localrotateZ', 0);
		mods.at(1984, 'localrotateX', 0);
		mods.to(1984, 1988, 'opponentSwap', 0.25, 'circOut');
		mods.to(1988, 1992, 'opponentSwap', 0.15, 'circOut');
		mods.to(1992, 1996, 'opponentSwap', 0.05, 'circOut');
		mods.to(1996, 2000, 'opponentSwap', 0, 'circOut');
		at(1968, function() turn(chorusFlags, false));
		at(2023, function() turn(chorusFlags.concat(['rotZ']), true));
		mods.to(2024, 2028, 'beat', 0.5, 'backOut');
		mods.to(2024, 2032, 'localrotateY', 360 * rad, 'backOut');
		mods.to(2216, 2220, 'beat', 0, 'cubeOut');
		at(2152, function() turn(chorusFlags.concat(['rotZ']), false));
	}
}
