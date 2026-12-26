package states.stages.objects;

import flixel.math.FlxRect;

/**
 * HUD propio del pack Vocaloid V10 (decision suya del 17/12/2026, docs/history/DECISIONS.md; en el mod no habia barra).
 * Lo usan VocaloidVideoStage (las 43 de video) y VocaloidMikuStage (Laughing Fit e Ievan Polkka BF Mix):
 *  - Midscroll siempre: tus flechas al centro aunque la opcion este apagada, y las del rival ocultas, con sus notas.
 *  - Flechas y chispazos, los de siempre del juego (el usuario, 25/12/2026; hasta entonces, los de Hatsune Miku: Project Funkin).
 *  - La puntuacion, los fallos y la nota se ven, justo debajo de la barra (desde el 21/12/2026; antes se ocultaban como en el Lua del mod).
 *  - Barra de vida de ese mod, sin iconos: borde images/vocaloid/healthbarBorder (adornos en blanco y negro) y el
 *    relleno healthbarWhite dos veces, tenido con los colores de data/<cancion>/vocaloid.json (rival a la izquierda,
 *    tu a la derecha) y recortado donde va la vida. Va donde Psych pone su barra (tambien con downscroll), con su
 *    transparencia y oculta con "Hide HUD".
 * Se crea en createPost del escenario (ya existen las flechas) y se actualiza en su updatePost.
 */
class VocaloidHUD
{
	// donde va el relleno dentro del borde (el canal oscuro del centro empieza en x 44, filas 24 a 39)
	static inline var FILL_X:Int = 44;
	static inline var FILL_Y:Int = 26;

	var play:PlayState;
	var barBorder:FlxSprite;
	var barRival:FlxSprite;
	var barPlayer:FlxSprite;

	public function new(play:PlayState)
	{
		this.play = play;
		play.healthBar.visible = false;
		play.iconP1.visible = false;
		play.iconP2.visible = false;
		forceMiddleScroll();
		createHealthBar();
	}

	/** Tus flechas donde las pone Psych con midscroll; las del rival, y sus notas, ocultas. Las notas siguen a
	 *  su flecha (followStrumNote), asi que basta con mover las flechas. */
	function forceMiddleScroll()
	{
		if (!ClientPrefs.data.middleScroll)
			for (strum in play.playerStrums.members)
				strum.x += PlayState.STRUM_X_MIDDLESCROLL - PlayState.STRUM_X;
		for (strum in play.opponentStrums.members)
			strum.visible = false;
		for (note in play.unspawnNotes)
			if (!note.mustPress) note.multAlpha = 0;
	}

	function createHealthBar()
	{
		var colors:Dynamic = {};
		var path:String = 'data/${Paths.formatToSongPath(PlayState.SONG.song)}/vocaloid.json';
		if (Paths.fileExists(path, TEXT)) colors = haxe.Json.parse(Paths.getTextFromFile(path));

		// los siete videos con la letra justo ahi (el, 26/12/2026): la barra y la puntuacion, `lift` pixeles mas arriba. Con downscroll ya estan arriba
		if (colors.lift != null && !ClientPrefs.data.downScroll) play.healthBar.y -= colors.lift;
		barBorder = new FlxSprite().loadGraphic(Paths.image('vocaloid/healthbarBorder'));
		barBorder.screenCenter(X);
		barBorder.y = Math.round(play.healthBar.y + play.healthBar.height / 2 - barBorder.height / 2);
		// la puntuacion, los fallos y la nota (21/12/2026): justo debajo del borde de la barra, sin tocarlo, y lejos del SICK!! y el combo
		play.scoreTxt.y = barBorder.y + barBorder.height + 2;
		barRival = makeFill(colors.rival, FlxColor.RED);
		barPlayer = makeFill(colors.player, FlxColor.LIME);

		var index:Int = play.uiGroup.members.indexOf(play.healthBar);
		for (spr in [barPlayer, barRival, barBorder]) // insertados delante de la barra de Psych: el borde queda debajo
		{
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.alpha = ClientPrefs.data.healthBarAlpha;
			spr.visible = !Curses.hudHidden();
			play.uiGroup.insert(index, spr);
		}
		update();
	}

	function makeFill(hex:String, fallback:FlxColor):FlxSprite
	{
		var fill:FlxSprite = new FlxSprite(barBorder.x + FILL_X, barBorder.y + FILL_Y).loadGraphic(Paths.image('vocaloid/healthbarWhite'));
		var color:Null<FlxColor> = hex != null ? FlxColor.fromString(hex) : null;
		fill.color = color != null ? color : fallback;
		fill.clipRect = new FlxRect(0, 0, fill.frameWidth, fill.frameHeight);
		return fill;
	}

	/** Sin barra de vida (So Sorry lleva 12 HP; 24/12/2026). */
	public function hideBar()
		barBorder.visible = barRival.visible = barPlayer.visible = false;

	/** Como la barra de Psych (leftToRight = false): tu parte, a la derecha, crece con la vida. */
	public function update()
	{
		if (barBorder == null) return;
		var w:Float = barRival.frameWidth;
		var cut:Float = Math.round(w * (1 - FlxMath.bound(play.health, 0, 2) / 2));
		barRival.clipRect.set(0, 0, cut, barRival.frameHeight);
		barRival.clipRect = barRival.clipRect;
		barPlayer.clipRect.set(cut, 0, w - cut, barPlayer.frameHeight);
		barPlayer.clipRect = barPlayer.clipRect;
	}
}
