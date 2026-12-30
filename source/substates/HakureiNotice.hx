package substates;

import backend.GameLines;
import backend.InputFormatter;
import backend.MechanicsGuide;

/**
 * El aviso de las mecanicas de Hakurei II, con el estilo de su HUD (el usuario, 30/12/2026; docs/maquetas_avisos.png, el tercero): sobre el hueco del campo de
 * juego, con la letra y el rosa de la cancion. Lo demas, como el de siempre (MechanicsNotice): sus textos, sus dibujos, ENTER y cuando sale.
 */
class HakureiNotice extends MechanicsNotice
{
	static inline final PINK:FlxColor = 0xFFFF3D87;
	static inline final LEFT_X:Int = 213;
	static inline final BOX_W:Int = 567;
	static inline final TEXT_X:Int = 317;
	static inline final TEXT_W:Int = 448;

	override function turn()
	{
		page.forEach(spr -> spr.destroy());
		page.clear();
		shown = list.slice(at, at + 4);
		at += 4;
		time = 0;
		FlxG.sound.play(Paths.sound('hakurei-ii/spellcard'), 0.6);
		#if debug backend.SelfShots.note('aviso de mecanicas: ' + [for (one in shown) one.id].join(', ')); #end

		var words:Array<Array<String>> = [for (one in shown) MechanicsGuide.words(one.id)];
		var says:Array<FlxText> = [for (line in words) letters(TEXT_X, 0, line[2], 20, 0xFFF0D8E4)];
		var high:Int = 134;
		for (txt in says) high += Std.int(txt.height) + 72;
		var y:Int = Std.int((FlxG.height - high) / 2);
		page.add(block(LEFT_X, y, BOX_W, high, PINK));
		page.add(block(LEFT_X + 3, y + 3, BOX_W - 6, high - 6, 0xFF100008));
		page.add(block(LEFT_X + 6, y + 6, BOX_W - 12, high - 12, 0xFF5A1C38));
		page.add(block(LEFT_X + 7, y + 7, BOX_W - 14, high - 14, 0xFF100008));
		var title:FlxText = letters(LEFT_X, y + 18, GameLines.at('mechanics_notice', 2), 30, 0xFFFF7DB4);
		title.fieldWidth = BOX_W;
		title.alignment = CENTER;
		page.add(title);

		var top:Int = y + 76;
		for (i => one in shown)
		{
			var name:FlxText = letters(TEXT_X, top, words[i][0].toUpperCase(), 25, FlxColor.WHITE);
			var tag:FlxText = letters(TEXT_X + name.width + 22, top + 3, words[i][1], 20, FlxColor.BLACK);
			var tall:Int = Std.int(says[i].height) + 34;
			var icon:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mechanics/${one.id}'));
			var zoom:Float = Math.min(68 / icon.frameWidth, 68 / icon.frameHeight);
			icon.scale.set(zoom, zoom);
			icon.updateHitbox();
			icon.setPosition(Std.int(265 - icon.width / 2), Std.int(top + tall / 2 - icon.height / 2));
			says[i].y = top + 32;
			for (spr in [icon, name, block(tag.x - 8, top, Std.int(tag.width) + 16, 27, MechanicsNotice.COLORS.get(one.tag)), tag, says[i]]) page.add(spr);
			top += tall + 38;
		}
		var key:FlxText = letters(LEFT_X, y + high - 40, controls.controllerMode ? InputFormatter.actionName('accept').toUpperCase() : 'ENTER / SPACE', 20, 0xFFFF7DB4);
		key.x = LEFT_X + BOX_W - key.width - 22;
		page.add(key);
	}

	function letters(x:Float, y:Float, text:String, size:Int, color:FlxColor):FlxText
	{
		var txt:FlxText = new FlxText(x, y, 0, text, size);
		txt.setFormat(Paths.font('vcr.ttf'), size, color, LEFT);
		if (txt.width > TEXT_W && x == TEXT_X) txt.fieldWidth = TEXT_W;
		return txt;
	}

	function block(x:Float, y:Float, w:Int, h:Int, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, color);
		spr.scale.set(w, h);
		spr.updateHitbox();
		return spr;
	}
}
