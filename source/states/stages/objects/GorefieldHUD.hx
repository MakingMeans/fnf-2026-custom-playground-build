package states.stages.objects;

import flixel.ui.FlxBar;
import flixel.ui.FlxBar.FlxBarFillDirection;
import objects.Character;

/**
 * HUD de Gorefield (songs/ui_healthbar.hx del mod, Codename Engine 0.1.0), 17/11/2026:
 *  - Marco `gorefield/healthbar/healthbar_<color>` (healthBarColor del escenario: gray en los de Sansfield) a escala
 *    (0.995, 1.05), centrado y a 0.83 del alto de la pantalla, y la barra de 804x18 encima (+34 px) con los dos rellenos
 *    (filler_right vacio, filler_left lleno; se llena de derecha a izquierda con la vida).
 *  - Iconos que siguen a la vida, sin bote: los animados son atlas Sparrow con "idle" y "losing" (atributos
 *    animatedIcon / noLosingIcon / iconScale / iconoffsetx / iconoffsety del XML del personaje, que
 *    tools/ports/gorefield.py guarda en data/gorefield/icons.json); los demas, dos fotogramas (normal y perdiendo).
 *    Pierde el jugador por debajo del 20 % y el rival por encima del 80 %.
 *  - Los tres textos del HUD de Codename (Score / Misses / Accuracy con la letra de la precision en su color; las letras
 *    y colores de los escenarios de Sansfield), en vcr.ttf y por encima de la barra.
 * Karma (Cat Patella, 21/12/2026, `showKarma`): un tramo morado en el borde de la vida del jugador, tan largo como el karma que le queda por
 * cobrar (`play.karma`), y el rotulo «KR» al lado, como la barra de Undertale.
 * Sustituye a la barra de vida, los iconos, la puntuacion y la barra de tiempo de Psych (Codename no tiene).
 * En downscroll Codename volteaba la camara del HUD: aqui la barra, los iconos y los textos se colocan arriba en espejo.
 * El escenario llama a `update()` en cada fotograma (updatePost) y a `reloadIcons()` tras "Change Character".
 */
@:access(states.PlayState)
class GorefieldHUD
{
	/** comboRatings de los escenarios de Sansfield (data/stages/sans.hx, ultrasansfield.hx): [minimo, letra, color]. */
	public static var RATINGS:Array<Array<Dynamic>> = [
		[0, 'F', 0xFF941616], [0.5, 'E', 0xFFCF1414], [0.7, 'D', 0xFFFFAA44], [0.8, 'C', 0xFFFFA02D],
		[0.85, 'B', 0xFFFE8503], [0.9, 'A', 0xFF95FBFF], [0.95, 'S', 0xFF85FBFF], [1, 'S++', 0xFF0FF7FF]
	];
	static inline final BAR_Y:Float = 0.83; // del alto de la pantalla
	static inline final BAR_OFFSET:Float = 34;
	/** Textos de Codename: dentro de su barra por defecto (601 px, centrada, a 0.9 del alto) + 30. */
	static inline final TEXT_Y:Float = 0.9;

	static var iconData:Map<String, Dynamic>;

	var play:PlayState;
	public var bg:FlxSprite;
	public var bar:FlxBar;
	public var iconP1:FlxSprite;
	public var iconP2:FlxSprite;
	public var scoreText:FlxText;
	public var missesText:FlxText;
	public var accuracyText:FlxText;
	/** El tramo morado del karma encima de la barra (null sin `showKarma`) y su rotulo. */
	public var karmaBar:FlxSprite;
	public var karmaText:FlxText;
	/** healthBardisabled del mod: oculta los iconos. */
	public var disabled:Bool = false;

	var p1Offset:Array<Float> = [0, 0];
	var p2Offset:Array<Float> = [0, 0];
	var downScroll:Bool;
	var lastAccuracy:String = '';

	public function new(play:PlayState, frameColor:String = 'gray')
	{
		this.play = play;
		downScroll = ClientPrefs.data.downScroll;
		loadIconData();

		bg = new FlxSprite().loadGraphic(Paths.image('gorefield/healthbar/healthbar_' + frameColor));
		bg.scale.set(0.995, 1.05);
		bg.updateHitbox();
		bg.screenCenter(X);
		bg.antialiasing = ClientPrefs.data.antialiasing;

		bar = new FlxBar(0, 0, FlxBarFillDirection.RIGHT_TO_LEFT, 804, 18, null, '', 0, 2);
		// createImageBar copia sus pixeles: sin GPU Caching (16/12/2026)
		bar.createImageBar(Paths.image('gorefield/healthbar/filler_right', null, false), Paths.image('gorefield/healthbar/filler_left', null, false));
		bar.antialiasing = ClientPrefs.data.antialiasing;
		bar.updateHitbox();
		bar.screenCenter(X);

		var bgY:Float = FlxG.height * BAR_Y;
		var barY:Float = bgY + BAR_OFFSET;
		bg.y = downScroll ? FlxG.height - bgY - bg.height : bgY;
		bar.y = downScroll ? FlxG.height - barY - bar.height : barY;

		var textY:Float = FlxG.height * TEXT_Y + 30;
		scoreText = text(RIGHT, textY);
		missesText = text(CENTER, textY);
		accuracyText = text(LEFT, textY);

		// por encima de todo lo del HUD (en el mod se anadian al final del estado, despues de las flechas)
		for (part in [bg, bar]) addPart(part);
		createIcons();
		for (part in [scoreText, missesText, accuracyText]) addPart(part);

		play.healthBar.visible = play.scoreTxt.visible = false;
		play.iconP1.visible = play.iconP2.visible = false;
		play.timeBar.visible = play.timeTxt.visible = false;
		play.updateIconsPosition = function() {};
		play.updateIconsScale = function(elapsed:Float) {};
		play.health -= 0.02; // "ZERO WHY DO YOU DO THIS TO ME" (ui_healthbar.hx): la barra empieza algo desplazada
		update(0);
	}

	/** Cat Patella: dibuja el karma en la barra (encima del relleno, debajo de los iconos). */
	public function showKarma()
	{
		if (karmaBar != null) return;
		karmaBar = new FlxSprite().makeGraphic(1, 1, 0xFFD020FF);
		karmaBar.origin.set(0, 0);
		karmaBar.visible = false;
		karmaText = new FlxText(0, 0, 0, 'KR', 16);
		karmaText.setFormat(Paths.font('vcr.ttf'), 16, 0xFFD020FF, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		karmaText.borderSize = 1;
		karmaText.antialiasing = ClientPrefs.data.antialiasing;
		karmaText.visible = false;
		for (part in [karmaBar, karmaText]) addPart(part);
		// debajo de los iconos: justo detras del primero
		var at:Int = play.members.indexOf(iconP2);
		if (at > -1) for (part in [karmaBar, karmaText]) { play.remove(part, true); play.insert(at, part); }
		update(0);
	}

	/** El tramo morado: de donde acaba la vida hacia dentro, `karma` de largo (la barra entera son 2). */
	function updateKarma()
	{
		if (karmaBar == null) return;
		var amount:Float = Math.min(play.karma, play.health);
		var show:Bool = amount > 0.0005 && !ClientPrefs.data.hideHud;
		karmaBar.visible = show;
		karmaText.visible = !ClientPrefs.data.hideHud && karmaBar.alpha > 0;
		var edge:Float = bar.x + bar.width * (1 - FlxMath.bound(play.health, 0, 2) / 2);
		karmaBar.scale.set(Math.max(1, bar.width * amount / 2), bar.height);
		karmaBar.setPosition(edge, bar.y);
		karmaText.setPosition(bar.x - 34, bar.y + bar.height / 2 - karmaText.height / 2);
		karmaText.alpha = bar.alpha;
	}

	function addPart(spr:FlxSprite)
	{
		spr.cameras = [play.camHUD];
		spr.scrollFactor.set();
		if (ClientPrefs.data.hideHud) spr.visible = false;
		play.add(spr);
	}

	function text(align:FlxTextAlign, y:Float):FlxText
	{
		var barX:Float = (FlxG.width - 601) / 2;
		var txt:FlxText = new FlxText(barX + 50, y, 601 - 100, '', 16);
		txt.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, align, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = 1;
		txt.antialiasing = ClientPrefs.data.antialiasing;
		if (downScroll) txt.y = FlxG.height - y - txt.height;
		return txt;
	}

	// ------------------------------------------------------------------ iconos
	static function loadIconData()
	{
		if (iconData != null) return;
		iconData = new Map();
		var path:String = 'data/gorefield/icons.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return;
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		for (key in Reflect.fields(json)) iconData.set(key, Reflect.field(json, key));
	}

	/** createIcon() del mod. Sin datos en icons.json, el icono de Psych del personaje (dos fotogramas). */
	function makeIcon(char:Character, offset:Array<Float>):FlxSprite
	{
		var icon:FlxSprite = new FlxSprite();
		var data:Dynamic = char != null ? iconData.get(char.curCharacter) : null;
		var losing:Bool = true;
		if (data != null && data.animated == true)
		{
			icon.frames = Paths.getSparrowAtlas(data.icon);
			losing = data.losing != false;
			if (losing) icon.animation.addByPrefix('losing', 'losing', 24, true);
			icon.animation.addByPrefix('idle', 'idle', 24, true);
			icon.animation.play('idle');
		}
		else
		{
			var key:String = data != null ? data.icon : 'icons/icon-' + (char != null ? char.healthIcon : 'face');
			if (!Paths.fileExists('images/$key.png', openfl.utils.AssetType.IMAGE)) key = 'icons/icon-face';
			var graphic = Paths.image(key);
			icon.loadGraphic(graphic, true, Math.floor(graphic.width / 2), graphic.height);
			icon.animation.add('non-animated', [0, 1], 0, false);
			icon.animation.play('non-animated');
		}
		icon.flipX = char != null && char.isPlayer;
		icon.updateHitbox();
		var scale:Float = data != null && data.scale != null ? data.scale : 1;
		icon.scale.set(scale, scale); // sin updateHitbox, como el mod: se encoge desde el centro
		icon.antialiasing = ClientPrefs.data.antialiasing && (data == null || data.antialiasing != false) && (char == null || !char.noAntialiasing);
		var off:Array<Dynamic> = data != null ? data.offset : null;
		offset[0] = off != null ? off[0] : 0;
		offset[1] = off != null ? off[1] : 0;
		icon.ID = losing ? 1 : 0; // 1 = tiene animacion "losing"
		return icon;
	}

	function createIcons()
	{
		// el mod anade primero el del rival y despues el del jugador (que queda encima)
		iconP2 = makeIcon(play.dad, p2Offset);
		iconP1 = makeIcon(play.boyfriend, p1Offset);
		addPart(iconP2);
		addPart(iconP1);
	}

	/** Tras "Change Character": iconos nuevos en el mismo sitio de la lista y con la misma transparencia. */
	public function reloadIcons()
	{
		iconP1 = replaceIcon(iconP1, play.boyfriend, p1Offset);
		iconP2 = replaceIcon(iconP2, play.dad, p2Offset);
		update(0);
	}

	function replaceIcon(old:FlxSprite, char:Character, offset:Array<Float>):FlxSprite
	{
		var icon:FlxSprite = makeIcon(char, offset);
		icon.cameras = [play.camHUD];
		icon.scrollFactor.set();
		icon.alpha = old.alpha;
		icon.visible = old.visible;
		var index:Int = play.members.indexOf(old);
		if (index >= 0) play.insert(index, icon);
		else play.add(icon);
		FlxTween.cancelTweensOf(old);
		play.remove(old, true);
		old.destroy();
		return icon;
	}

	// ------------------------------------------------------------------ cada fotograma
	public function update(elapsed:Float)
	{
		bar.value = play.health;
		updateKarma();
		updateIcons();
		updateTexts();
	}

	/** updateIcons() del mod. */
	function updateIcons()
	{
		iconP1.visible = iconP2.visible = !disabled && !ClientPrefs.data.hideHud;
		if (disabled) return;
		var at:Float = bar.x + bar.width * (1 - bar.percent / 100);
		iconP1.x = at - 20 + p1Offset[0];
		iconP2.x = at - (iconP2.width - 20) + p2Offset[0];
		placeIcon(iconP1, p1Offset, bar.percent < 20);
		placeIcon(iconP2, p2Offset, bar.percent > 80);
	}

	function placeIcon(icon:FlxSprite, offset:Array<Float>, losing:Bool)
	{
		if (!downScroll) icon.y = bar.y - icon.height / 2 + offset[1];
		else icon.y = bar.y + bar.height - icon.height / 2 + offset[1]; // camara volteada en Codename: en espejo
		if (icon.animation.name == 'non-animated')
		{
			if (icon.animation.curAnim != null) icon.animation.curAnim.curFrame = losing ? 1 : 0;
		}
		else if (icon.ID == 1) icon.animation.play(losing ? 'losing' : 'idle');
	}

	/** Textos de Codename: "Accuracy:<precision> - <letra>", la letra en su color ("-%" y "[N/A]" sin notas). */
	function updateTexts()
	{
		scoreText.text = 'Score:${play.songScore}';
		missesText.text = 'Misses:${play.songMisses}';
		var accuracy:String;
		var letter:String;
		var color:FlxColor;
		if (play.totalPlayed <= 0)
		{
			accuracy = '-%';
			letter = '[N/A]';
			color = 0xFF888888;
		}
		else
		{
			var percent:Float = play.ratingPercent;
			accuracy = '${Math.round(percent * 10000) / 100}%';
			var rating:Array<Dynamic> = RATINGS[0];
			for (entry in RATINGS)
				if (percent >= entry[0]) rating = entry;
			letter = rating[1];
			color = rating[2];
		}
		var full:String = 'Accuracy:$accuracy - $letter';
		if (full == lastAccuracy) return;
		lastAccuracy = full;
		accuracyText.text = full;
		accuracyText.clearFormats();
		accuracyText.addFormat(new FlxTextFormat(color), full.length - letter.length, full.length);
	}

	// ------------------------------------------------------------------ transparencia (util_shit.hx)
	public function parts():Array<FlxSprite>
		return karmaBar != null ? [bg, bar, karmaBar, karmaText, iconP1, iconP2, scoreText, missesText, accuracyText]
			: [bg, bar, iconP1, iconP2, scoreText, missesText, accuracyText];

	/** tweenHealthBar(a, time) del mod. */
	public function tweenAlpha(alpha:Float, time:Float)
	{
		for (part in parts())
		{
			FlxTween.cancelTweensOf(part, ['alpha']);
			FlxTween.tween(part, {alpha: alpha}, time);
		}
	}

	public function setAlpha(alpha:Float)
	{
		for (part in parts())
		{
			FlxTween.cancelTweensOf(part, ['alpha']);
			part.alpha = alpha;
		}
	}

	public function destroy()
	{
		play = null;
	}
}
