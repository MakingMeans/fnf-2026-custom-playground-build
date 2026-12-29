package states.stages;

import flixel.FlxBasic;
import flixel.tweens.FlxTween.TweenOptions;
import objects.Character;
import states.stages.objects.NesBeatParts;

/**
 * Unbeatable (Mario's Madness V2), escenario "nesbeat", parte 2: los disparadores del chart ("Triggers Unbeatable" y
 * el texto "ycbu text"). Las capas, los filtros, los turnos y las notas están en NesBeatBase.
 */
@:access(states.PlayState)
class NesBeatStage extends NesBeatBase
{
	// ---------------------------------------------------------------- eventos

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Triggers Universal' | 'Triggers Unbeatable':
				unbeatable(Std.parseFloat(value1), value2, strumTime);
			case 'ycbu text':
				ycbuText(value1, value2);
			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	/** "Change Character" del mod: el de Psych y luego el rival siempre a opacidad 1 y a la vista. */
	function changeChar(target:Int, name:String)
	{
		play.triggerEvent('Change Character', '' + target, name, Conductor.songPosition);
		if (target == 1)
		{
			dad.alpha = 1;
			for (other in dadGroup.members) other.visible = other == dad; // un fundido a medias no puede encender al que ya no canta
		}
	}

	function tw(obj:Dynamic, props:Dynamic, time:Float, ?options:TweenOptions):FlxTween
	{
		var tween:FlxTween = FlxTween.tween(obj, props, time, options);
		eventTweens.push(tween);
		return tween;
	}

	/** Un golpe (o una bajada) hasta `value`. Los objetos contestan una vez (PlayState.smoothHealth). */
	function healthTo(value:Float, time:Float = 0.1)
	{
		var tween:FlxTween = play.smoothHealth(value - play.health, time / play.playbackRate, FlxEase.quadOut);
		if (tween != null) eventTweens.push(tween);
	}

	/** "Triggers Unbeatable" del mod. `raw2` es value2 tal cual (el 18 y el 5.5 lo leen como texto). */
	function unbeatable(trigger:Float, raw2:String, time:Float)
	{
		if (Math.isNaN(trigger)) return;
		var sub:Int = Std.int(MarioStage.parseNum(raw2));
		switch (trigger)
		{
			case -1:
				FlxTween.tween(blackinfrontobowser, {alpha: 0.3}, 10, {ease: FlxEase.quadInOut});
			case 0:
				tw(camHUD, {alpha: 1}, 5, {ease: FlxEase.quadInOut});
			case 0.5:
				dad.alpha = 1;
				titleText.text = 'Unbeatable(Level 1)';
				autorText.text = 'RedTV53 ft. Ironik';
				blackinfrontobowser.alpha = 0;
				play.resyncVocals();
			case 1:
				tw(dad, {alpha: 0}, 2, {ease: FlxEase.quadInOut});
				tw(play.iconP2, {alpha: 0}, 2, {ease: FlxEase.quadInOut});
			case 2:
				level2();
			case 3:
				blinkIcon();
				healthTo(play.health - 0.1);
				duckbg.color = ClientPrefs.data.flashing ? 0xFFDAAFA9 : 0xFF7B99AF;
				eventTimers.push(new FlxTimer().start(0.2, function(_) duckbg.color = 0xFF5595DA));
				addCameraZoom(0.010, 0.03);
				play.triggerEvent('Screen Shake', '0.05, 0.007', '0.05, 0.003', time);
			case 4:
				duck();
			case 5:
				estatica.alpha = 0.6;
				tw(estatica, {alpha: 0.05}, 0.5, {ease: FlxEase.quadInOut});
				changeChar(1, NesBeatBase.KOOPA);
				hideLevels();
				cutbg.visible = cutstatic.visible = true;
				cutskyline.visible = false;
				cutbg.animation.play('bowser');
				play.resyncVocals();
				healthTo(play.health - 0.1);
			case 5.5:
				changeChar(1, NesBeatBase.SYS);
				if (raw2 != 'cheese')
				{
					estatica.alpha = 0.6;
					tw(estatica, {alpha: 0.05}, 0.5, {ease: FlxEase.quadInOut});
				}
				hideLevels();
				cutbg.visible = cutstatic.visible = cutskyline.visible = false;
			case 6:
				level6(sub);
			case 7:
				level7(sub);
			case 8: // el final falso del mod (YCBUEndingShader): no sale en el chart
			case 9:
				// En el mod la barra y la puntuación copian siempre la opacidad del marco: aquí no queda nada del HUD
				var fading:Array<Dynamic> = [play.timeBar, play.timeTxt, healthFrame, play.healthBar, play.scoreTxt, play.iconP1, play.iconP2];
				for (obj in fading) tw(obj, {alpha: 0}, 1);
				nomiss = true;
			case 10:
				play.scoreTxt.alpha = play.timeBar.alpha = play.timeTxt.alpha = play.healthBar.alpha = healthFrame.alpha = play.iconP1.alpha = play.iconP2.alpha = 1;
				nomiss = false;
			case 11:
				level3(sub);
			case 12: // la lava sube: nada en el mod
			case 13:
				screencolor.alpha = 0.7;
				tw(screencolor, {alpha: 0}, 1 / (Conductor.bpm / 60));
			case 14:
				FlxTween.tween(blackinfrontobowser, {alpha: 0.7}, 5, {ease: FlxEase.quadInOut});
			case 15:
				FlxTween.tween(blackinfrontobowser, {alpha: 0}, 0.7, {ease: FlxEase.quadInOut});
			case 16:
				ycbuWhite.color = FlxColor.BLACK;
				reinsert(beatText, ycbuWhite, 1);
				FlxTween.tween(camHUD, {alpha: 0}, 0.5, {ease: FlxEase.quadInOut});
				FlxTween.tween(ycbuWhite, {alpha: 1}, 0.5, {ease: FlxEase.quadInOut, onComplete: function(_) unbeatable(5.5, 'cheese', time)});
			case 17:
				level4(sub, time);
			case 18:
				var split:Array<String> = raw2.split(',');
				dupeTimer = Std.int(MarioStage.parseNum(split[1]));
				shit = MarioStage.parseNum(split[0]);
			case 19:
				ycbuWhite.alpha = 1;
				FlxTween.tween(ycbuWhite, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				blackinfrontobowser.alpha = 0.85;
				cutbg.visible = cutskyline.visible = cutstatic.visible = false;
			case 20:
				level20(sub, time);
			case 21:
				fireBar.visible = true;
				fireBar.angle = ClientPrefs.data.downScroll ? -180 : 180;
				fireBar.y = ClientPrefs.data.downScroll ? -400 : 750;
				tw(fireBar, {y: ClientPrefs.data.downScroll ? -100 : 450}, 2 / (Conductor.bpm / 60), {ease: FlxEase.expoOut});
			case 22:
				tw(fireBar, {y: ClientPrefs.data.downScroll ? -400 : 750}, 2 / (Conductor.bpm / 60), {ease: FlxEase.backIn});
				eventTimers.push(new FlxTimer().start(2 / (Conductor.bpm / 60), function(_) fireBar.visible = false));
			case 23:
				level23(sub, time);
			case 24:
				clownCar.visible = true;
				clownCar.screenCenter();
				clownCar.y += 175;
				clownCar.color = FlxColor.BLACK;
				unbeatable(5.5, 'cheese', time);
				dad.alpha = 0;
				eventTimers.push(new FlxTimer().start(0.25, function(_)
				{
					eventTweens.push(FlxTween.color(clownCar, 0.4, FlxColor.BLACK, FlxColor.WHITE));
					tw(clownCar, {y: -1100}, 2, {ease: FlxEase.quintIn});
					tw(clownCar.scale, {x: 4, y: 4}, 2, {ease: FlxEase.cubeOut});
				}));
			case 25:
				ycbuText('', '');
				if (ClientPrefs.data.flashing) FlxG.camera.flash(FlxColor.WHITE, 2);
				play.triggerEvent('Screen Shake', '2, 0.003', '2, 0.003', time);
				cutbg.visible = cutskyline.visible = cutstatic.visible = funnylayer0.visible = gf.visible = false;
				dad.alpha = 0;
				// Las dos ultimas notas largas, solas sobre negro: BF y su GF se van con el fogonazo (en la 2.0 de los videos de 2023 seguian cantando)
				boyfriendGroup.visible = false;
				starmanGF.kill();
			case 26:
				eventTweens.push(FlxTween.num(0, 1000000, 0.75, {ease: FlxEase.cubeOut}, function(v:Float) ycbuText('score;' + Math.floor(v), '1')));
			case 27:
				chant(sub);
			case 28:
				hardstyle(sub);
			case 29:
				if (sub == 0)
				{
					ycbuCrosshair.visible = true;
					camHUD.visible = false;
					ycbuCrosshair.color = ycbuCrosshair.color == FlxColor.WHITE ? FlxColor.RED : FlxColor.WHITE;
				}
				else
				{
					ycbuCrosshair.visible = false;
					camHUD.visible = true;
				}
			case 30:
				var hit:Float = MarioStage.parseNum(raw2); // con decimales: el 23 pide 0,5, y `sub` lo redondeaba a 0, que es quitar 1
				var newhealth:Float = play.health - (hit == 0 ? 1 : hit);
				if (newhealth < 0.2) newhealth = 0.2;
				healthTo(newhealth);
			case 31:
				bullet(sub);
			case 32:
				podoboo(sub, time);
			case 33:
				iconSwap(sub);
		}
	}

	// ---------------------------------------------------------------- piezas de los disparadores

	/** remove + insert del mod: se coloca justo después (+1) o antes (-1) de otro objeto. */
	function reinsert(obj:FlxBasic, ref:FlxBasic, delta:Int)
	{
		remove(obj);
		insert(members.indexOf(ref) + delta, obj);
	}

	/** El icono de BF se pone negro un instante con cada golpe del pato (el cuadrado blanco del mod). */
	function blinkIcon()
	{
		var icon = play.iconP1;
		var square:FlxSprite = null;
		if (ClientPrefs.data.flashing)
		{
			square = new FlxSprite(icon.x + 60, icon.y + 30).makeGraphic(Std.int(icon.width / 2), Std.int(icon.height / 2), FlxColor.WHITE);
			square.cameras = [camHUD];
			add(square);
		}
		eventTimers.push(new FlxTimer().start(0.05, function(_)
		{
			if (square != null)
			{
				remove(square);
				square.destroy();
			}
			icon.color = 0x000000;
			eventTimers.push(new FlxTimer().start(0.05, function(_) icon.color = 0xFFFFFF));
		}));
	}

	/** Apaga los fondos de los niveles 2 y 3 (cabecera común de los disparadores 5, 5.5, 6 y 7 con "cut"). */
	function hideLevels()
	{
		duckleafs.visible = ducktree.visible = duckfloor.visible = duckbg.visible = false;
		bowbg.visible = bowbg2.visible = bowplat.visible = bowlava.visible = false;
	}

	/** Nivel 2: entra el cazador de Duck Hunt (disparador 2). */
	function level2()
	{
		titleText.text = 'Unbeatable(Level 2)';
		autorText.text = 'scrumbo_';
		var base:Float = dad.y; // el del anterior (Mr. SYS): el cazador acaba 100 px por debajo
		dad.alpha = 1;
		changeChar(1, NesBeatBase.HUNTER);
		play.iconP2.alpha = 0;
		dad.y += 800;
		dad.x -= 75;
		play.resyncVocals();

		duckleafs.visible = ducktree.visible = true;
		if (play.health > 1) healthTo(1, play.playbackRate);
		tw(play.iconP2, {alpha: 1}, 1, {ease: FlxEase.quadInOut});
		tw(duckbg, {alpha: 1}, 1, {ease: FlxEase.quadOut});
		tw(duckfloor, {alpha: 1}, 2, {ease: FlxEase.quadOut});
		tw(duckleafs, {x: 800}, 1, {startDelay: 1, ease: FlxEase.quadOut});
		tw(ducktree, {x: 0}, 1, {startDelay: 1, ease: FlxEase.quadOut});
		var target:Character = dad;
		tw(target, {y: base}, 1, {ease: FlxEase.quadInOut, onComplete: function(_) tw(target, {y: base + 100}, 1, {ease: FlxEase.quadInOut})});
	}

	/** Un pato cruza el fondo del nivel 2 (disparador 4). */
	function duck()
	{
		var kind:Int = FlxG.random.int(0, 2);
		var track:Int = FlxG.random.int(0, 4);
		var time:Float = 1;
		var bird:BGSprite = new BGSprite('unbeatable/duck' + kind, 250, 650, 0.7, 0.7, ['duck up'], true);
		bird.animation.addByPrefix('upB', 'duck up', 12, true);
		bird.animation.addByPrefix('idleB', 'duck fly', 12, true);
		bird.scale.set(6.5, 6.5);
		bird.updateHitbox();
		bird.antialiasing = false;
		bird.animation.play('upB');
		insert(members.indexOf(duckfloor) - 1, bird);
		switch (track)
		{
			case 0:
				time = 3;
				bird.setPosition(1500, -200);
				bird.animation.play('idleB');
				bird.flipX = true;
				tw(bird, {x: -400, y: 300}, time);
			case 1:
				time = 3.5;
				bird.setPosition(100, 800);
				tw(bird, {x: 600, y: -500}, time);
			case 2:
				time = 3;
				bird.animation.play('idleB');
				bird.setPosition(-800, 0);
				tw(bird, {x: 1600, y: 300}, time);
			case 3:
				time = 3;
				bird.setPosition(1500, 200);
				bird.flipX = true;
				tw(bird, {x: 200, y: -300}, time);
			default:
				time = 3;
				bird.setPosition(-800, 200);
				tw(bird, {x: 1600, y: -500}, time);
		}
		extraTimers.push(new FlxTimer().start(time, function(_) bird.destroy()));
	}

	/**
	 * Nivel 2 del chart: cambio con estática al cazador, a Mr. SYS o a los dos (disparador 6).
	 * El mod llama aquí (y en `level7`) al disparador 30, que baja 1 de vida, y a la vez baja 0,5: sus dos tweens escriben la misma vida y manda el
	 * último, así que solo se pierde 0,5. Las bajadas de `smoothHealth` se suman (1,5 de golpe: se moría sin fallar), y por eso el 30 no se llama.
	 */
	function level6(sub:Int)
	{
		switch (sub)
		{
			case 0:
				changeChar(1, NesBeatBase.HUNTER);
			case 1:
				setBarColors(gf, boyfriend);
				gf.x = dad.x - 25;
				gf.y = dad.y + 50;
				gf.visible = true;
				gf.alpha = 1;
				dad.alpha = 0.00001;
			case 2:
				changeChar(1, NesBeatBase.SYS);
				dad.alpha = 1;
				dad.y += 1000;
				reinsert(gfGroup, dadGroup, -1);
				var target:Character = dad;
				tw(target, {y: target.y - 1000}, 1.25, {ease: FlxEase.backOut});
				tw(gf, {x: gf.x - 425, y: gf.y + 50}, 0.75, {ease: FlxEase.cubeOut});
		}
		play.resyncVocals();
		healthTo(play.health - 0.5);
		if (sub != 2)
		{
			flashAngel(0.325);
			estatica.alpha = 0.6;
			tw(estatica, {alpha: 0.05}, 0.5, {ease: FlxEase.quadInOut});
		}
		cutbg.visible = cutstatic.visible = true;
		cutskyline.visible = false;
		cutbg.animation.play('duck');
	}

	/** Nivel 3 del chart: Bowser delante del fondo de estática, o el Bowser de fondo y Mr. SYS en blanco y negro (7). */
	function level7(sub:Int)
	{
		switch (sub)
		{
			case 0:
				changeChar(1, NesBeatBase.KOOPA);
				estatica.alpha = 0.6;
				tw(estatica, {alpha: 0.05}, 0.5, {ease: FlxEase.quadInOut});
			case 1:
				changeChar(1, NesBeatBase.SYS_WB);
				play.healthBar.setColors(FlxColor.fromRGB(10, 255, 137), FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]));
				reinsert(funnylayer0, dadGroup, -1);
				funnylayer0.setPosition(1300, 800);
				funnylayer0.visible = true;
				tw(funnylayer0, {x: 600, y: 100}, 1.25, {ease: FlxEase.backOut});
		}
		play.resyncVocals();
		healthTo(play.health - 0.5);
		flashAngel(0.325);
		cutbg.visible = cutskyline.visible = cutstatic.visible = true;
		cutbg.animation.play('bowser');
		cutskyline.animation.play('duck');
	}

	function setBarColors(left:Character, right:Character)
	{
		play.healthBar.setColors(FlxColor.fromRGB(left.healthColorArray[0], left.healthColorArray[1], left.healthColorArray[2]),
			FlxColor.fromRGB(right.healthColorArray[0], right.healthColorArray[1], right.healthColorArray[2]));
	}

	/** Nivel 3: el castillo de Bowser (disparador 11, cinco pasos). */
	function level3(sub:Int)
	{
		switch (sub)
		{
			case 0:
				tw(duckleafs, {y: duckleafs.y + 1200}, 1.5, {ease: FlxEase.quadIn});
				tw(ducktree, {y: ducktree.y + 1200}, 1.5, {ease: FlxEase.quadIn});
				tw(duckfloor, {y: duckfloor.y + 1200}, 1.5, {ease: FlxEase.quadIn, onComplete: function(_) duckleafs.visible = ducktree.visible = duckfloor.visible = false});
				eventTweens.push(FlxTween.color(duckbg, 2, duckbg.color, FlxColor.BLACK, {ease: FlxEase.cubeInOut}));
			case 1:
				bowbg.visible = bowbg2.visible = bowlava.visible = bowplat.visible = true;
				bowbg2.y -= 200;
				bowbg.y += 1000;
				bowplat.x += 800;
				tw(bowbg2, {y: bowbg2.y + 200}, 0.5, {ease: FlxEase.quadOut});
				if (play.health > 1) healthTo(1, play.playbackRate);
			case 2:
				tw(bowbg, {y: bowbg.y - 1000}, 0.5, {ease: FlxEase.quadOut});
			case 3:
				tw(bowplat, {x: 800}, 0.5, {ease: FlxEase.quadOut, onComplete: function(_) tw(bowplat, {x: 600}, 1.5, {type: PINGPONG, loopDelay: 0.5})});
			case 4:
				titleText.text = 'Unbeatable(Level 3)';
				autorText.text = 'theWAHbox ft. RedTV53';
				changeChar(1, NesBeatBase.KOOPA);
				var base:Float = dad.y;
				dad.alpha = 1;
				dad.y += 800;
				play.resyncVocals();
				tw(bowlava, {y: 550}, 1.5, {ease: FlxEase.quadInOut, onComplete: function(_)
				{
					tw(bowlava, {y: 775}, 1.25, {ease: FlxEase.quadInOut, onComplete: function(_) tw(bowlava, {y: 750}, 0.5, {ease: FlxEase.quadInOut})});
				}});
				var target:Character = dad;
				tw(target, {y: base - 100}, 1, {ease: FlxEase.quadInOut, onComplete: function(_) tw(target, {y: base}, 1, {ease: FlxEase.quadInOut})});
				tw(play.iconP2, {alpha: 1}, 1.5, {ease: FlxEase.expoOut});
		}
	}

	/** Nivel 4 (disparador 17): vuelve el blanco, Mr. SYS en blanco y negro y por fin Mr. SYS con los tres iconos. */
	function level4(sub:Int, time:Float)
	{
		switch (sub)
		{
			case 0:
				ycbuWhite.color = FlxColor.WHITE;
				ycbuLakitu.visible = ycbuGyromite.visible = gf.visible = funnylayer0.visible = false;
				FlxG.camera.zoom = 0.9;
				followChars = true;
				zoomChars = true;
			case 1:
				changeChar(1, NesBeatBase.SYS_WB);
				reinsert(dadGroup, otherBeatText, 1);
				// solo el que canta: subir la opacidad del grupo encendia tambien a los otros rivales, que Psych guarda casi transparentes
				dad.alpha = 0;
				tw(dad, {alpha: 1}, 0.75, {ease: FlxEase.cubeOut});
			case 2:
				changeChar(1, NesBeatBase.SYS);
				unbeatable(15, '', time);
				FlxTween.tween(ycbuWhite, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				FlxTween.tween(camHUD, {alpha: 1}, 0.25, {ease: FlxEase.quadOut});
				var ui = play.uiGroup;
				for (icon in [icons.sys, icons.hunter, icons.bowser]) ui.insert(ui.members.indexOf(play.iconP2) + 1, icon);
				play.iconP2.visible = false;
				icons.sys.visible = icons.hunter.visible = icons.bowser.visible = true;
				icons.hunter.alpha = icons.bowser.alpha = 0;
				reinsert(beatText, starmanGF, -1);
				titleText.text = 'Unbeatable(Level 4)';
				autorText.text = 'RedTV53 ft. FriedFrick';
				play.resyncVocals();
				flashAngel(0.325);
				if (play.health > 1) play.health = 1;
		}
	}

	/** Disparador 20: blanco con Gyromite y Lakitu; con 1, Mr. SYS en blanco y negro sobre negro. */
	function level20(sub:Int, time:Float)
	{
		unbeatable(5.5, '', time);
		changeChar(1, NesBeatBase.SYS);
		blackinfrontobowser.alpha = 0;
		ycbuWhite.alpha = ycbuGyromite.alpha = ycbuLakitu.alpha = 1;
		cutbg.visible = cutskyline.visible = cutstatic.visible = funnylayer0.visible = gf.visible = false;
		ycbuLakitu.x = 0;
		ycbuGyromite.x = 800;
		ycbuGyromite.y = ycbuLakitu.y = 400;
		reinsert(ycbuGyromite, beatText, 1);
		if (sub == 1)
		{
			changeChar(1, NesBeatBase.SYS_WB);
			ycbuWhite.color = FlxColor.BLACK;
			ycbuWhite.alpha = 1;
			reinsert(ycbuWhite, beatText, -1);
			reinsert(beatText, ycbuWhite, 1);
			reinsert(ycbuGyromite, beatText, 1);
			reinsert(gfGroup, ycbuLakitu, 1);
			reinsert(dadGroup, gfGroup, 1);
			ycbuLakitu.y -= 350;
			ycbuGyromite.y = ycbuLakitu.y;
			gf.visible = funnylayer0.visible = true;
			// La barra de vida, la puntuacion y los iconos se van y ya no vuelven (en la 2.0 de los videos de 2023 se quedaban hasta el final)
			var fading:Array<Dynamic> = [healthFrame, play.healthBar, play.scoreTxt, play.iconP1, play.iconP2, icons.sys, icons.hunter, icons.bowser];
			for (obj in fading) tw(obj, {alpha: 0}, 0.5, {ease: FlxEase.quadInOut});
		}
		else
			FlxTween.tween(ycbuWhite, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
	}

	/** Disparador 23: entra por abajo el cazador, Bowser, Gyromite o Lakitu sobre el blanco. */
	function level23(sub:Int, time:Float)
	{
		remove(ycbuWhite);
		remove(otherBeatText);
		insert(members.indexOf(ycbuLakitu) - 1, otherBeatText);
		insert(members.indexOf(otherBeatText) - 1, ycbuWhite);
		unbeatable(30, '0.5', time);
		ycbuGyromite.alpha = ycbuLakitu.alpha = 0;
		ycbuWhite.alpha = 1;
		dad.alpha = 0;
		switch (sub)
		{
			case 0 | 1:
				changeChar(1, sub == 0 ? NesBeatBase.HUNTER : NesBeatBase.KOOPA);
				var base:Float = dad.y;
				dad.y += sub == 0 ? 950 : 1000;
				dad.alpha = 1;
				var target:Character = dad;
				tw(target, {y: base}, 1.25, {ease: FlxEase.backOut});
				reinsert(dadGroup, otherBeatText, 1);
			case 2:
				ycbuGyromite.screenCenter(X);
				ycbuGyromite.visible = true;
				ycbuGyromite.y = FlxG.height;
				tw(ycbuGyromite, {y: 200}, 1.25, {ease: FlxEase.backOut});
				ycbuGyromite.alpha = 1;
				reinsert(ycbuGyromite, otherBeatText, 1);
			case 3:
				ycbuLakitu.screenCenter(X);
				ycbuLakitu.visible = true;
				ycbuLakitu.y = FlxG.height;
				tw(ycbuLakitu, {y: 200}, 1.25, {ease: FlxEase.backOut});
				ycbuLakitu.alpha = 1;
				reinsert(ycbuLakitu, otherBeatText, 1);
		}
	}

	/** El "you cannot beat us" antes del final (disparador 27): cada uno sube por su lado. */
	function chant(sub:Int)
	{
		switch (sub)
		{
			case 0:
				reinsert(ycbuLakitu, otherBeatText, 3);
				zoomChars = false;
				followChars = false;
				ycbuLakitu.setPosition(-600, FlxG.height);
				ycbuLakitu.visible = true;
				tw(ycbuLakitu, {x: -50}, 1, {ease: FlxEase.quadOut});
				tw(ycbuLakitu, {y: 400}, 1, {ease: FlxEase.quadIn});
				tw(FlxG.camera, {zoom: 1.4}, 5.9, {ease: FlxEase.quintIn});
			case 1:
				reinsert(funnylayer0, otherBeatText, 1);
				funnylayer0.setPosition(650, FlxG.height);
				funnylayer0.visible = true;
				tw(funnylayer0, {y: -100}, 1.5, {ease: FlxEase.backOut});
			case 2:
				reinsert(ycbuGyromite, otherBeatText, 4);
				ycbuGyromite.setPosition(1300, FlxG.height);
				ycbuGyromite.visible = true;
				tw(ycbuGyromite, {x: 850}, 1, {ease: FlxEase.quadOut});
				tw(ycbuGyromite, {y: 400}, 1, {ease: FlxEase.quadIn});
			case 3:
				reinsert(gfGroup, otherBeatText, 2);
				gf.x = dad.x - 470;
				gf.y = FlxG.height;
				gf.visible = true;
				gf.alpha = 1;
				var target:Character = gf;
				tw(target, {y: dad.y - 180}, 1.5, {ease: FlxEase.backOut});
		}
	}

	/** El "hardstyle" (disparador 28): las cabezas de los lados bajan, suben, se cruzan y cambian de personaje. */
	function hardstyle(sub:Int)
	{
		var heads:NesBeatSides = sides;
		var left = heads.headL;
		var right = heads.headR;
		switch (sub)
		{
			case 0:
				ycbuText('', '');
				flashAngel(0.325);
				heads.show(false);
			case 1:
				ycbuText('', '');
				flashAngel(0.325);
				left.velocity.y = 600;
				right.velocity.y = -600;
				heads.placeLights();
				heads.show(true);
			case 2:
				if (Math.abs(left.velocity.y) != 1 && left.animation.curAnim.name == 'LOL') flashAngel(0.1);
				tw(left, {y: left.y + left.velocity.y}, 0.1, {ease: FlxEase.quadOut});
				tw(right, {y: right.y + right.velocity.y}, 0.1, {ease: FlxEase.quadOut});
				tw(left.velocity, {y: left.velocity.y * -1}, 0.1, {ease: FlxEase.quadOut});
				tw(right.velocity, {y: right.velocity.y * -1}, 0.1, {ease: FlxEase.quadOut});
			case 3:
				if (left.animation.curAnim.name == 'LOL') flashAngel(0.1);
				tw(left, {y: left.y + 250 * (left.velocity.y / Math.abs(left.velocity.y))}, 0.25, {ease: FlxEase.quadOut});
				tw(right, {y: right.y + 250 * (right.velocity.y / Math.abs(right.velocity.y))}, 0.25, {ease: FlxEase.quadOut});
			case 4:
				left.velocity.y /= Math.abs(left.velocity.y);
				right.velocity.y /= Math.abs(right.velocity.y);
			case 5:
				left.velocity.y *= 420;
				right.velocity.y *= 420;
			case 6:
				var firstX:Float = left.x;
				tw(left, {x: right.x}, 0.2, {ease: FlxEase.quadOut});
				tw(right, {x: firstX}, 0.2, {ease: FlxEase.quadOut});
				firstX = heads.lightL.x;
				tw(heads.lightL, {x: heads.lightR.x}, 0.2, {ease: FlxEase.quadOut});
				tw(heads.lightR, {x: firstX}, 0.2, {ease: FlxEase.quadOut});
			case 7:
				left.animation.play('LOL', true);
				right.animation.play('LOL', true);
				left.spacing.y = right.spacing.y = 0;
				left.flipX = true;
				right.flipX = false;
				heads.placeHeads();
			case 8:
				left.animation.play('gyromite', true);
				right.animation.play('gyromite', true);
				left.spacing.y = right.spacing.y = 150;
				left.flipX = false;
				right.flipX = true;
				left.x = -50;
				right.x = 830;
			case 9:
				left.animation.play('lakitu', true);
				right.animation.play('lakitu', true);
				left.spacing.y = right.spacing.y = 150;
				left.flipX = true;
				right.flipX = false;
				left.x = -50;
				right.x = 840;
		}
	}

	/** Bill Bala por la pantalla (disparador 31): de derecha a izquierda (0) o al revés (1), en la cámara del HUD. */
	function bullet(sub:Int)
	{
		if (play.distractionsHidden()) return; // carta verde: pasan por delante de las notas
		var bill:FlxSprite = new FlxSprite().loadGraphic(Paths.image('unbeatable/bullet'));
		bill.scale.set(7, 7);
		bill.cameras = [camHUD];
		bill.y = FlxG.random.int(40, 680);
		bill.antialiasing = false;
		add(bill);
		var to:Float = sub == 0 ? -60 : 1320;
		bill.x = sub == 0 ? 1320 : -60;
		bill.flipX = sub != 0;
		tw(bill, {x: to}, 1.5, {onComplete: function(_)
		{
			remove(bill);
			bill.destroy();
		}});
	}

	/** Podoboo del nivel 3 (disparador 32): salta de la lava; el 0 lanza también otro, con fogonazo rojo. */
	function podoboo(sub:Int, time:Float)
	{
		var fire:FlxSprite = new FlxSprite().loadGraphic(Paths.image('unbeatable/fire'));
		fire.scale.set(6, 6);
		fire.updateHitbox();
		fire.antialiasing = false;
		fire.angle = 0;
		switch (sub)
		{
			case 0:
				fire.setPosition(FlxG.random.int(125, 275), 900);
				unbeatable(32, '2', time);
				if (ClientPrefs.data.flashing)
				{
					eventTweens.push(FlxTween.color(duckbg, 0.5, 0xFF740000, FlxColor.BLACK, {ease: FlxEase.quadOut}));
					addCameraZoom(0.006, 0.03);
					play.triggerEvent('Screen Shake', '0.15, 0.003', '0.15, 0.002', time);
				}
			case 1:
				fire.setPosition(FlxG.random.int(25, 350), 900);
			default:
				fire.setPosition(FlxG.random.int(775, 1100), 900);
		}
		insert(members.indexOf(bowlava) - 1, fire);
		var beat:Float = 1 / (Conductor.bpm / 60);
		tw(fire, {angle: FlxG.random.bool(50) ? 180 : -180}, 0.5 * beat, {startDelay: 0.75 * beat, ease: FlxEase.quadInOut});
		tw(fire, {y: 300}, beat, {ease: FlxEase.quadOut, onComplete: function(_)
		{
			tw(fire, {y: 900}, beat, {ease: FlxEase.quadIn, onComplete: function(_)
			{
				remove(fire);
				fire.destroy();
			}});
		}});
	}

	/** Los tres iconos del final (disparador 33): enseña el del cazador o el de Bowser y los va rotando de sitio. */
	function iconSwap(sub:Int)
	{
		var p1:FlxPoint = icons.pos1;
		var p2:FlxPoint = icons.pos2;
		var p3:FlxPoint = icons.pos3;
		var x3:Float = p3.x;
		var y3:Float = p3.y;
		switch (sub)
		{
			case 1:
				tw(icons.hunter, {alpha: 1}, 0.2, {ease: FlxEase.quadOut});
			case 2:
				tw(icons.bowser, {alpha: 1}, 0.2, {ease: FlxEase.quadOut});
			case 3:
				var ax:Float = p2.x, ay:Float = p2.y, bx:Float = p1.x, by:Float = p1.y;
				tw(p1, {x: ax, y: ay}, 0.2, {ease: FlxEase.quadOut});
				tw(p3, {x: bx, y: by}, 0.2, {ease: FlxEase.quadOut});
				tw(p2, {x: x3, y: y3}, 0.2, {ease: FlxEase.quadOut});
		}
		if (sub != 3)
		{
			var ax:Float = p2.x, ay:Float = p2.y, bx:Float = p1.x, by:Float = p1.y;
			tw(p3, {x: ax, y: ay}, 0.2, {ease: FlxEase.quadOut});
			tw(p2, {x: bx, y: by}, 0.2, {ease: FlxEase.quadOut});
			tw(p1, {x: x3, y: y3}, 0.2, {ease: FlxEase.quadOut});
		}
	}

	/** Evento "ycbu text": las palabras de "you cannot beat us" (blancas, o negras con 1) y quién asoma con ellas. */
	function ycbuText(value1:String, value2:String)
	{
		var text:String = value1.replace(';', '\n');
		var kind:Int = Std.int(MarioStage.parseNum(value2));
		var left = sides.headL;
		var right = sides.headR;
		switch (kind)
		{
			case 1 | 2:
				ycbuGyromite.animation.play('idle', true);
				ycbuLakitu.animation.play('idle', true);
			case 3:
				ycbuLakitu.alpha = 0;
			case 4:
				ycbuGyromite.animation.play('idle', true);
				left.animation.play('gyromite', true);
				right.animation.play('gyromite', true);
			case 5:
				ycbuLakitu.animation.play('idle', true);
				left.animation.play('lakitu', true);
				right.animation.play('lakitu', true);
		}
		var target:FlxText = kind == 1 ? otherBeatText : beatText;
		if (ClientPrefs.data.flashing) target.color = 0xFFF87858;
		target.text = text;
		target.updateHitbox();
		target.screenCenter();
		for (timer in extraTimers) timer.cancel();
		extraTimers.push(new FlxTimer().start(0.1, function(_) target.color = kind == 1 ? FlxColor.BLACK : FlxColor.WHITE));
	}
}
