import backend.platform.PlatformCamera;
import backend.platform.PlatformWorld;

/** Juega una solucion de check.py y apunta, fotograma a fotograma, donde esta BF y donde la camara. Ver tools/platform_check/camera.py. */
class CameraCheck
{
	static function main()
	{
		var args:Array<String> = js.Syntax.code('process.argv.slice(2)');
		var fs:Dynamic = js.Lib.require('fs');
		var file:PlatformFile = haxe.Json.parse(fs.readFileSync(args[0], 'utf8'));
		var demo:{hold:Int, acts:Array<Int>, ?solid:Array<String>, ?skill:Int} = haxe.Json.parse(fs.readFileSync(args[1], 'utf8'));
		var world:PlatformWorld = new PlatformWorld(file, args[2] == '-' ? [] : args[2].split(','));
		world.skill = demo.skill != null ? demo.skill : 940; // sus niveles, sin margen: a el le salen
		var camera:PlatformCamera = new PlatformCamera();
		camera.fence(file.rows);
		var rows:Array<String> = ['paso,bf_x,pies,suelo,camara_x,camara_y,parada,oido'];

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
			return {x: x, feet: y};
		}
		function note()
		{
			var at = eye();
			var free:Float = at.x - PlatformCamera.VIEW_W / 2;
			var stopped:Int = (camera.pinned() ? 1 : 0) + (Math.abs(camera.x - free) > 0.001 ? 2 : 0); // 1, de arriba abajo; 2, de lado
			rows.push([world.state.frame, at.x, at.feet, world.state.air == 0 ? 1 : 0, camera.x, camera.y, stopped].join(',') + ',' + world.heard.join(' '));
		}

		camera.reset(eye());
		note();
		var total:Int = demo.acts.length * demo.hold + 90; // y un poco quieto al final
		for (i in 0...total)
		{
			var act:Int = Std.int(i / demo.hold);
			var keys:Array<Bool> = PlatformWorld.ACTS[act < demo.acts.length ? demo.acts[act] : 4];
			world.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
			if (world.state.dead) break;
			camera.step(eye());
			note();
		}
		fs.writeFileSync(args[3], rows.join('\n') + '\n');
	}
}
