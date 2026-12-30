package objects;

import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;

/** Lo que tenia un dibujo antes de darle la vuelta. */
private typedef Turned = {spr:FlxSprite, y:Float, flip:Bool, angle:Float}

/**
 * Las flechas, del otro lado (de arriba abajo o de abajo arriba): la Curse of the Wicked (`CurseEffects`) y los pisotones de Demise (30/12/2026; antes, dentro de
 * `CurseEffects`). Solo cambia donde se dibuja, asi que las notas se aciertan igual y vale con cualquier cancion, lleve los movimientos que lleve. La barra de vida
 * y lo demas del HUD pasan al otro lado para no taparlas. Lo usa `PlayState.draw`, con lo vueltas que esten (`PlayState.arrowTurn`).
 */
class ArrowTurn
{
	var play:PlayState;
	/** 0: como siempre; 1: del reves. */
	var share:Float = 0;
	final turned:Array<Turned> = [];

	public function new(play:PlayState)
		this.play = play;

	/** Antes de dibujar: todo lo de las flechas, en espejo. */
	public function turn(share:Float)
	{
		this.share = share;
		walk(play.noteGroup, true);
		walk(play.uiGroup, false);
		walk(play.comboGroup, false);
		if (play.phase) return;
		for (basic in play.members)
		{
			if (basic == null || basic == play.uiGroup || basic == play.noteGroup || basic == play.comboGroup || !basic.exists || !basic.visible || play.stays.contains(basic)) continue;
			if (basic.cameras.length == 1 && basic.cameras[0] == play.camHUD) walk(basic, play.mirrored.contains(basic));
		}
	}

	/** Despues de dibujar: cada cosa, a su sitio. */
	public function back()
	{
		for (old in turned)
		{
			old.spr.y = old.y;
			old.spr.flipY = old.flip;
			old.spr.angle = old.angle;
		}
		turned.resize(0);
	}

	function walk(basic:FlxBasic, arrows:Bool)
	{
		if (basic == null || !basic.exists || !basic.visible) return;
		if (Std.isOfType(basic, FlxTypedSpriteGroup))
		{
			for (part in (cast basic : FlxSpriteGroup).members) walk(part, arrows);
			return;
		}
		if (Std.isOfType(basic, FlxTypedGroup))
		{
			for (part in (cast basic : FlxTypedGroup<FlxBasic>).members) walk(part, arrows);
			return;
		}
		if (!Std.isOfType(basic, FlxSprite)) return;
		var spr:FlxSprite = cast basic;
		var middle:Float = spr.frameHeight > 0 ? spr.y - spr.offset.y + spr.origin.y + (spr.frameHeight / 2 - spr.origin.y) * spr.scale.y : spr.y + spr.height / 2;
		var move:Float = FlxG.height - 2 * middle;
		if (!arrows)
		{
			var tall:Float = spr.frameHeight * Math.abs(spr.scale.y);
			if (tall > FlxG.height / 2 || (middle > FlxG.height * 0.3 && middle < FlxG.height * 0.7)) return; // lo del centro no estorba
			if (middle > FlxG.height / 2) move = -FlxG.height * 0.75; // lo de abajo sube entero, sin cambiar de orden
		}
		turned.push({spr: spr, y: spr.y, flip: spr.flipY, angle: spr.angle});
		spr.y += move * FlxEase.quadInOut(share);
		if (!arrows || share < 0.5 || !Std.isOfType(spr, Note) || !(cast spr : Note).isSustainNote) return;
		spr.flipY = !spr.flipY;
		spr.angle = -spr.angle;
	}
}
