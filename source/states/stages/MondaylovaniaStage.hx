package states.stages;

import backend.Cards;
import objects.Character;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.GorefieldStage.GorefieldColor;
import states.stages.objects.GorefieldTrail;

/**
 * Mondaylovania (Gorefield; escenario "gorefield-sans", el sans del mod), 17/11/2026. Port de data/stages/sans.xml/.hx
 * y de songs/mondaylovania/scripts/song_events.hx (song_mechanic.hx, las notas Blue/Orange/Guitar y lo comun de
 * Gorefield estan en GorefieldStage).
 *
 *  - Escenario (orden del XML): Sansfield, BF, la GF (delante de los dos), el marco de Undertale, los huesos animados,
 *    un blanco a pantalla completa (oculto hasta el final) y la viñeta (zoomFactor 0, oculta hasta el paso 1184).
 *    Zoom por lado: rival 0.6, BF 0.65, GF 1.1 ("Change Stage Zoom" los cambia).
 *  - Bloom y aberracion sobre todo el juego (FlxG.game, como el mod; sin ellos si los shaders estan desactivados), que
 *    laten en varios momentos.
 *  - Sansfield aparece en cuatro golpes (pasos 16-28), el HUD en el 32, BF, las flechas del jugador y el escenario en
 *    el 96. Estelas de colores (segun la animacion -alt) para Sansfield y BF, con escala que late desde el paso 1184.
 *    Los huesos y la viñeta se tinen con las flechas -alt.
 *  - Paso 672-896: flechas 80 px arriba (abajo con downscroll), HUD balanceandose y mas pequeno.
 *  - Pasos 1172-1200: botplay forzado (sin el rotulo BOTPLAY si no lo tenias puesto); en el 1176 desaparecen las
 *    flechas y notas del rival y en el 1184 las del jugador se van a su sitio.
 *  - Desde el paso 1184 la guitarra: las flechas cambian de piel ("Change Strum Skin") y los dos cantan con -alt.
 *  - Paso 1312: las flechas salen de la pantalla, llega la GF (canta su strumline oculta, data/mondaylovania/
 *    extra-singers.json), Sansfield se duerme; fundido a blanco desde el 1448.
 *  - Rotulo Mondaylovania al empezar (intro-title-card.json). end-cutscene.mp4 es solo del modo historia: no esta.
 *  - Con la carta morada (23/12/2026) las flechas no suben ni cambian de lado y el HUD no se balancea; solo se van al final, cuando ya no hay notas.
 *  Fallos del mod que se mantienen tal cual se veian: el segundo "case 1172" no se ejecutaba nunca (la estela del rival
 *  late desde el 1184, no desde el 1172) y FlxEase.qaudInOut / qaudIn no existen (esos tweens son lineales).
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class MondaylovaniaStage extends GorefieldStage
{
	static inline final IMAGES:String = 'gorefield/stages/patella/';

	var frame:FlxSprite;
	var bones:FlxSprite;
	var white:FlxSprite;
	var overlay:FlxSprite;
	var stageSprites:Array<FlxSprite>;
	var boneColor:GorefieldColor;

	var bloom:ErrorHandledRuntimeShader;
	var distortion:ErrorHandledRuntimeShader;
	var dadTrail:GorefieldTrail;
	var bfTrail:GorefieldTrail;

	var totalTime:Float;
	var coolSineMulti:Float;
	var coolSineX:Bool;
	var coolSineY:Bool;
	var coolDadTrail:Bool;
	var coolBfTrail:Bool;
	var hideOpponentNotes:Bool;

	override function create()
	{
		super.create();
		stageZoom = 0.6;
		strumLineDadZoom = 0.6; // opponentZoom / playerZoom / gfZoom del XML
		strumLineBfZoom = 0.65;
		strumLineGfZoom = 1.1;
		healthBarColor = 'gray';
		gameOverMusic = 'gorefield/gameover_sansfield_loop';
		gameOverEnd = 'gorefield/gameover_sansfield_end';
		gameOverBpm = 148;

		totalTime = 0;
		coolSineMulti = 1;
		coolSineX = coolSineY = coolDadTrail = coolBfTrail = hideOpponentNotes = false;
		boneColor = new GorefieldColor(FlxColor.WHITE);
	}

	override function createPost()
	{
		super.createPost();
		// la GF va delante de Sansfield y BF (en el XML esta despues) y con scroll 1
		if (gf != null)
		{
			play.remove(gfGroup, true);
			play.insert(play.members.indexOf(boyfriendGroup) + 1, gfGroup);
			gfGroup.scrollFactor.set(1, 1);
			gf.visible = gf.active = false;
			addLineSinger(2, gf, 'gf');
		}
		boyfriend.visible = false;
		moveCamOffset(dad, 0, 90);

		bloom = makeShader('gorefield-glow', ['size' => 0.0, 'dim' => 2.5]);
		distortion = makeShader('gorefield-chromaticWarp', ['distortion' => 0.0]);
		setGameShaders([bloom, distortion]);

		dadTrail = new GorefieldTrail(dad, 6, 16, 0.3, 0.069);
		dadTrail.visible = false;
		addBehindDad(dadTrail);
		bfTrail = new GorefieldTrail(boyfriend, 6, 16, 0.45, 0.069);
		bfTrail.visible = false;
		addBehindBF(bfTrail);

		frame = stageSprite(IMAGES + 'marco_UNDERTALE_1', 0, 0);
		add(frame);
		bones = new FlxSprite(70, -900);
		bones.frames = Paths.getSparrowAtlas(IMAGES + 'bones');
		bones.animation.addByPrefix('idle', 'bones', 24, true);
		bones.animation.play('idle');
		bones.antialiasing = ClientPrefs.data.antialiasing;
		add(bones);
		white = solid(-1000, -1000, 3000, 3000, FlxColor.WHITE, 0);
		white.visible = white.active = false;
		add(white);
		overlay = stageSprite(IMAGES + 'pure_vignette', 0, 0, 0);
		overlay.visible = overlay.active = false;
		keepScreenSize(overlay);
		add(overlay);
		stageSprites = [frame, bones, white, overlay];
		addRatings(-80, -25); // sans.hx

		// postCreate de song_events.hx: todo oculto al principio
		hud.setAlpha(0);
		for (strum in play.playerStrums.members) strum.alpha = 0;
		for (spr in stageSprites) spr.alpha = 0;
		dad.alpha = 0;
		camHUD.alpha = 0;
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		totalTime += elapsed;
		var k:Float = Math.min(1, 0.25 * 60 * elapsed);
		// carta morada: el balanceo del HUD tambien mueve las flechas
		var still:Bool = Cards.on('purple');
		camHUD.angle += ((coolSineY && !still ? 3 * coolSineMulti * FlxMath.fastSin(totalTime * 2) : 0) - camHUD.angle) * k;
		camHUD.y += ((coolSineY && !still ? FlxMath.fastSin(totalTime * 1.6 + Math.PI * 2) * (9 * coolSineMulti) : 0) - camHUD.y) * k;
		camHUD.x += ((coolSineX && !still ? FlxMath.fastCos(totalTime * 2 + Math.PI * 2) * (12 * coolSineMulti) : 0) - camHUD.x) * k;

		boneColor.fpsLerpTo(altColor(dad, 0xFFF122A9), 1 / 10, elapsed);
		bones.color = boneColor.color;
		var focus:Character = cameraTarget == 1 ? boyfriend : dad;
		overlay.color = switch (focus.getAnimationName())
		{
			case 'singLEFT-alt': 0xFFFF00A6;
			case 'singDOWN-alt': 0xFF3AF7F7;
			case 'singUP-alt': 0xFF22F217;
			case 'singRIGHT-alt': 0xFFFF141C;
			default: FlxColor.WHITE;
		}

		if (hideOpponentNotes)
			for (note in play.notes.members)
				if (note != null && !note.mustPress) note.visible = false;
	}

	/** Color de las estelas y los huesos segun la animacion -alt (la de la izquierda cambia: estelas C24B99, huesos F122A9). */
	static function altColor(char:Character, left:FlxColor):FlxColor
	{
		return switch (char.getAnimationName())
		{
			case 'singLEFT-alt': left;
			case 'singDOWN-alt': 0xFF00FFFF;
			case 'singUP-alt': 0xFF12FA05;
			case 'singRIGHT-alt': 0xFFF9393F;
			default: FlxColor.WHITE;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// estelas: escala que late (desde el 1184) y color; despues de que la estela apunte su posicion
		var beat:Float = (Conductor.songPosition / 1000) * (Conductor.bpm / 60);
		styleTrail(dadTrail, dad, coolDadTrail, beat);
		styleTrail(bfTrail, boyfriend, coolBfTrail, beat);
	}

	function styleTrail(trail:GorefieldTrail, char:Character, beating:Bool, beat:Float)
	{
		if (trail == null || char == null) return;
		var step:Float = Conductor.stepCrochet / 1000;
		var color:FlxColor = altColor(char, 0xFFC24B99);
		for (i => spr in trail.members)
		{
			if (spr == null) continue;
			var mult:Float = !beating ? 1 : FlxMath.bound(1 + 0.16 * FlxMath.fastSin(beat + i * FlxG.random.float(step, step * 1.2)), 0, 999);
			spr.scale.set(char.scale.x * mult, char.scale.y * mult);
			spr.color = color;
		}
	}

	// ------------------------------------------------------------------ pasos (stepHit de song_events.hx)
	function shaderTween(shader:ErrorHandledRuntimeShader, name:String, from:Float, to:Float, steps:Float)
	{
		if (shader == null) return;
		FlxTween.num(from, to, Conductor.stepCrochet / 1000 * steps, {}, function(v:Float) shader.setFloat(name, v));
	}

	function bloomTo(dimFrom:Float, dimTo:Float, sizeFrom:Float, sizeTo:Float, steps:Float)
	{
		shaderTween(bloom, 'dim', dimFrom, dimTo, steps);
		shaderTween(bloom, 'size', sizeFrom, sizeTo, steps);
	}

	function moveStrumsY(amount:Float, steps:Float)
	{
		if (Cards.on('purple')) return;
		if (ClientPrefs.data.downScroll) amount = -amount; // Codename volteaba camHUD: en downscroll bajan
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
				if (strum != null) FlxTween.tween(strum, {y: strum.y + amount}, Conductor.stepCrochet / 1000 * steps);
	}

	override function stepEvent(step:Int)
	{
		var s:Float = Conductor.stepCrochet / 1000;
		switch (step)
		{
			case 16 | 20 | 24 | 28:
				FlxTween.tween(dad, {alpha: dad.alpha + 0.25}, s * 2);
				if (step == 28) moveCamOffset(dad, 0, -90);
			case 32:
				FlxTween.tween(camHUD, {alpha: 1}, s * 4);
			case 96:
				hud.tweenAlpha(1, s * 4);
				for (spr in stageSprites) FlxTween.tween(spr, {alpha: 1}, s * 4);
				for (strum in play.playerStrums.members) FlxTween.tween(strum, {alpha: 1}, s * 4);
				boyfriend.visible = dadTrail.visible = true;
				bloomTo(2.5, 2.1, 0, 8, 4);
				shaderTween(distortion, 'distortion', 0, 0.25, 4);
			case 104 | 120 | 136 | 232 | 248 | 264:
				shaderTween(distortion, 'distortion', 0.25, 0.6 + FlxG.random.float(-0.2, 0.2), 2);
			case 112 | 128 | 152 | 240 | 256 | 280:
				shaderTween(distortion, 'distortion', 1, 0.25, 6);
			case 160:
				bloomTo(2.1, 2.5, 8, 0, 4);
				shaderTween(distortion, 'distortion', 0.25, 0.1, 4);
				dadTrail.visible = false;
			case 224:
				moveCamOffset(boyfriend, 80, 90);
				bfTrail.visible = true;
				bloomTo(2.5, 2.1, 0, 8, 4);
				shaderTween(distortion, 'distortion', 0.25, 0.75, 4);
			case 288:
				moveCamOffset(boyfriend, -80, -90);
				bfTrail.visible = false;
				bloomTo(2.1, 2.5, 8, 0, 4);
				shaderTween(distortion, 'distortion', 0.75, 0.1, 4);
			case 416:
				dadTrail.visible = bfTrail.visible = true;
			case 672:
				dadTrail.visible = bfTrail.visible = false;
				camZoomMult = 0.7;
				coolSineY = coolSineX = true;
				coolSineMulti = 1.2;
				hud.tweenAlpha(0, s * 8);
				bloomTo(2.5, 2.4, 0, 10, 8);
				moveCamOffset(dad, 0, 180);
				moveStrumsY(-80, 8);
			case 802:
				moveCamOffset(dad, 0, 180);
				camMoveOffset = 0;
			case 896:
				camZoomMult = 1;
				coolSineY = coolSineX = false;
				camMoveOffset = 15;
				moveStrumsY(80, 4);
			case 928:
				FlxTween.tween(camHUD, {alpha: 0}, s * 24);
				moveCamOffset(dad, 0, -180);
			case 1052:
				bloomTo(2.4, 2.5, 10, 0, 4);
				FlxTween.tween(camHUD, {alpha: 1}, s * 4);
				moveCamOffset(dad, 0, -180);
				hud.tweenAlpha(1, s * 4);
			case 1172:
				forceBotplay(true);
				dadTrail.visible = true;
				hud.tweenAlpha(0, s * 4);
				FlxTween.tween(camHUD, {alpha: 0}, s * 4);
			case 1176:
				coolSineY = coolSineX = true;
				coolSineMulti = 1.4;
				camZoomMult = 0.9;
				for (strum in play.opponentStrums.members) strum.visible = false;
				for (note in play.unspawnNotes) if (!note.mustPress) note.visible = false;
				hideOpponentNotes = true;
				bloomTo(2.5, 2, 0, 12, 16);
			case 1184:
				for (spr in dadTrail.members) FlxTween.tween(spr, {alpha: 0.55}, s * 16);
				dadTrail.delay = 12;
				coolDadTrail = true;
				for (spr in bfTrail.members) FlxTween.tween(spr, {alpha: 1}, s * 16);
				bfTrail.visible = true;
				bfTrail.delay = 12;
				coolBfTrail = true;
				FlxTween.tween(overlay, {alpha: 1}, s * 64);
				overlay.visible = overlay.active = true;
				FlxTween.tween(camHUD, {alpha: 1}, s * 16);
				for (i => strum in play.playerStrums.members)
				{
					var target:StrumNote = play.opponentStrums.members[i];
					if (target != null && !Cards.on('purple'))
						FlxTween.tween(strum, {x: target.x}, s * 14, {ease: FlxEase.circInOut, startDelay: (Conductor.stepCrochet / 2000) * i});
				}
			case 1200:
				forceBotplay(false);
			case 1210:
				moveCamOffset(boyfriend, 80, 90);
			case 1304:
				if (gf != null)
				{
					gf.visible = gf.active = true;
					gf.alpha = 0.00001; // en el mod: visible para que la camara pudiera enfocarla
				}
			case 1308:
				FlxTween.tween(overlay, {alpha: 0}, s * 4);
			case 1312:
				tweenHUD(0, s * 12);
				if (gf != null) gf.alpha = 1;
				for (i => strum in play.playerStrums.members)
					FlxTween.tween(strum, {x: strum.x - 2600 - (600 * (3 - i))}, s * 6, {ease: FlxEase.circIn, startDelay: (Conductor.stepCrochet / 2000) * i});
			case 1324:
				bfTrail.visible = false;
			case 1376:
				moveCamOffset(boyfriend, -80, -90);
				bones.active = bones.visible = false;
				coolDadTrail = dadTrail.visible = false;
				dad.y -= 88;
				moveCamOffset(dad, -29, 240);
			case 1440:
				FlxTween.tween(camHUD, {alpha: 0}, s * 16);
				FlxTween.tween(camGame, {zoom: 0.7}, s * 64, {ease: FlxEase.circOut, onComplete: function(_)
				{
					play.defaultCamZoom = 1.2;
					lerpCam = true;
				}});
			case 1448:
				white.active = white.visible = true;
				white.alpha = 0;
				FlxTween.tween(white, {alpha: 1}, s * 56, {ease: FlxEase.circIn});
			case 1508:
				camHUD.visible = camGame.visible = false;
		}
	}

	override function destroy()
	{
		dadTrail = bfTrail = null; // los destruye PlayState con los demas miembros
		super.destroy();
	}
}
