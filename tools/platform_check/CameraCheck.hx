import backend.platform.PlatformCamera;
import backend.platform.PlatformWorld;

/** Juega una solucion de check.py y apunta, fotograma a fotograma, donde quedaria la camara de antes y la de ahora. Ver tools/platform_check/camera.py. */
class CameraCheck
{
	static function main()
	{
		var args:Array<String> = js.Syntax.code('process.argv.slice(2)');
		var fs:Dynamic = js.Lib.require('fs');
		var file:PlatformFile = haxe.Json.parse(fs.readFileSync(args[0], 'utf8'));
		var demo:{hold:Int, acts:Array<Int>, ?solid:Array<String>} = haxe.Json.parse(fs.readFileSync(args[1], 'utf8'));
		var world:PlatformWorld = new PlatformWorld(file, args[2] == '-' ? [] : args[2].split(','));
		world.skill = 940;

		var width:Float = world.columns * PlatformWorld.TILE, height:Float = world.lines * PlatformWorld.TILE;
		var camera:PlatformCamera = new PlatformCamera(width, height);
		var facing:Bool = true;
		var oldX:Float = 0, oldY:Float = 0;
		var rows:Array<String> = ['paso,bf_x,pies,suelo,vx,mira,antes_x,antes_y,despues_x,despues_y'];

		function eye():PlatformEye
		{
			var s = world.state;
			var x:Float = s.x / 256 + PlatformWorld.WIDTH / 2, y:Float = s.y / 256 + PlatformWorld.HEIGHT;
			if (s.ride > -1)
			{
				var exact = world.exactOf(s.ride, s.frame, s.memory), round = world.placeOf(s.ride, s.frame, s.memory);
				x += exact[0] - round[0] / 256;
				y += exact[1] - round[1] / 256;
			}
			return {x: x, feet: y, ground: s.air == 0, fall: s.vy / 256, held: s.held, peek: 0};
		}
		/** La de antes, tal cual era en PlatformState.look. */
		function old(now:Bool, at:PlatformEye)
		{
			var toX:Float = at.x + (facing ? 22 : -22);
			var toY:Float = at.feet - 11 - 14;
			var k:Float = now ? 1 : 1 - Math.exp(-(1 / 60) * 5);
			oldX = Math.max(0, Math.min(width - 320, oldX + (toX - 160 - oldX) * k));
			oldY = Math.max(0, Math.min(height - 180, oldY + (toY - 90 - oldY) * k));
		}
		function note()
		{
			var at = eye();
			rows.push([world.state.frame, at.x, at.feet, at.ground ? 1 : 0, world.state.vx, facing ? 1 : -1, Math.round(oldX * 4) / 4, Math.round(oldY * 4) / 4,
				Math.round(camera.x * 4) / 4, Math.round(camera.y * 4) / 4].join(','));
		}

		camera.reset(eye(), facing);
		old(true, eye());
		note();
		var total:Int = demo.acts.length * demo.hold + 90; // y un poco quieto al final
		for (i in 0...total)
		{
			var act:Int = Std.int(i / demo.hold);
			act = act < demo.acts.length ? demo.acts[act] : 4;
			var left:Bool = act > 5, right:Bool = act < 4, jump:Bool = act == 1 || act == 3 || act == 5 || act == 7, run:Bool = act < 2 || act == 7;
			if (left != right) facing = right;
			world.step(left, right, jump, run, true);
			if (world.state.dead) break;
			camera.step(eye());
			old(false, eye());
			note();
		}
		fs.writeFileSync(args[3], rows.join('\n') + '\n');
	}
}
