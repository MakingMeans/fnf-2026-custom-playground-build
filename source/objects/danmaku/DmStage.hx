package objects.danmaku;

import flixel.FlxObject;
import flixel.graphics.FlxGraphic;
import flixel.graphics.tile.FlxDrawTrianglesItem;
import flixel.graphics.tile.FlxGraphicsShader;
import flixel.system.FlxAssets.FlxShader;
import haxe.Json;

/**
 * El escenario de la fase, en 3D y con la camara de Touhou (29/12/2026): las piezas, sus texturas, el recorrido de la camara y la niebla son los de la fase de cada jefa,
 * sacados de sus juegos por tools/danmaku_stages.py (`data/danmaku/stages/castleN.json`). Va a 60 fotogramas por segundo de reloj, como ellos, vaya como vaya el juego.
 *
 * Lo que ahi es un guion, aqui son momentos y valores: entre dos momentos se va en linea recta, y dos seguidos con el mismo tiempo son un corte.
 */
@:access(flixel.graphics.tile.FlxDrawTrianglesItem)
class DmStage extends FlxObject
{
	static inline var FPS:Float = 60;
	static inline var CUT:Float = 5; // mas cerca de esto no se dibuja (lo mismo que `cerca` en ellos)
	/** Lo que tarda un fondo en fundirse con el siguiente (el usuario, 29/12/2026: ninguno aparece de golpe). Los dos se mueven mientras tanto. */
	static inline var BLEND:Float = 1.4;

	public static function has(id:String):Bool return Paths.fileExists('data/danmaku/stages/$id.json', TEXT);

	/** Cuanto se ve la fase (la carta la tapa) y cuanto la imagen de la carta. */
	public var spell:Float = 0;

	var wide:Float;
	var tall:Float;
	var clock:Float;
	var spellClock:Float = 0;
	var rate:Float;
	var bossAt:Null<Float>;
	var acts:Array<Float>;
	var goTo:Null<Float> = null;
	/** El fundido en curso: 1 = no hay, solo se ve el de ahora. El que se va sigue con su propio reloj. */
	var blend:Float = 1;
	var oldClock:Float = 0;
	var oldRate:Float = 1;
	var fade:Float = 1; // lo opaco que se esta pintando el de ahora
	var gain:Float;
	var spellGain:Float;

	var pages:Array<FlxGraphic> = [];
	var white:FlxGraphic;
	var looks:Array<DmLook> = [];
	var shapes:Map<Int, DmShape> = [];
	var places:Array<DmPlace> = [];
	var pictures:Array<DmPicture> = [];
	var spells:Array<Int> = [];
	var camera3:DmTrack;
	var shader:DmStageShader = new DmStageShader();
	var oldShader:DmStageShader = new DmStageShader(); // la del que se va: su niebla no es la del nuevo
	var cardShader:DmStageShader = new DmStageShader();
	var paint:DmStageShader; // con la que se esta pintando: la de la fase, la del que se va o la de la carta
	var end:Float;

	public function new(id:String, wide:Float, tall:Float)
	{
		super();
		this.wide = wide;
		this.tall = tall;
		moves = false;
		var data:Dynamic = Json.parse(Paths.getTextFromFile('data/danmaku/stages/$id.json'));
		clock = data.path;
		rate = data.rate;
		bossAt = data.boss;
		acts = data.acts == null ? [] : data.acts;
		gain = data.gain;
		spellGain = data.spellGain;
		end = data.end;
		shader.uTop.value = oldShader.uTop.value = cardShader.uTop.value = [data.top];
		shader.uGain.value = [gain];
		oldShader.uGain.value = [gain];
		cardShader.uGain.value = [spellGain];
		cardShader.uFog.value = [0, 0, 0];
		cardShader.uNear.value = [0];
		cardShader.uFar.value = [1000];
		for (i in 0...Std.int(data.pages)) pages.push(Paths.image('danmaku/stages/${id}_$i'));
		white = FlxGraphic.fromRectangle(2, 2, FlxColor.WHITE, false, 'dm_stage_white');
		camera3 = new DmTrack(data.camera);
		for (o in (data.looks : Array<Dynamic>)) looks.push(new DmLook(o));
		for (key in Reflect.fields(data.shapes)) shapes.set(Std.parseInt(key), new DmShape(Reflect.field(data.shapes, key)));
		var n:Int = 0;
		for (p in (data.places : Array<Array<Float>>)) places.push({shape: shapes.get(Std.int(p[0])), x: p[1], y: p[2], z: p[3], far: 0, n: n++});
		pictures = data.pictures;
		if (data.spells != null) spells = data.spells;
	}

	/** Sale la jefa: la fase se funde con su parte. */
	public function bossTime()
	{
		if (bossAt != null) goTo = bossAt;
	}

	/** Barra nueva: en algunas fases el cielo cambia con cada una (Yuyuko, Kaguya). */
	public function act(number:Int)
	{
		if (number > 0 && acts.length > 0) goTo = acts[Std.int(Math.min(number, acts.length)) - 1];
	}

	/** Empieza una carta: su imagen, desde el principio. */
	public function openSpell() spellClock = 0;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		clock += elapsed * FPS * rate;
		spellClock += elapsed * FPS;
		if (blend < 1)
		{
			oldClock += elapsed * FPS * oldRate;
			blend = Math.min(1, blend + elapsed / BLEND);
		}
		if (clock >= end && goTo == null) goTo = bossAt == null ? 0 : bossAt;
		if (goTo == null || blend < 1) return;
		if (spell < 1) // tapada por la carta, no hace falta fundir
		{
			oldClock = clock;
			oldRate = rate;
			blend = 0;
		}
		clock = goTo;
		rate = 1;
		goTo = null;
	}

	override public function destroy()
	{
		super.destroy();
		pages = null;
		shader = oldShader = cardShader = paint = null;
	}

	// ---------------------------------------------------------------------------------------- dibujar

	var eyeX:Float;
	var eyeY:Float;
	var eyeZ:Float;
	var m:Array<Float> = [for (i in 0...9) 0.0]; // derecha, arriba y adelante de la camara
	var focal:Float;
	var farEnd:Float;

	override public function draw()
	{
		if (!visible) return;
		for (cam in cameras)
		{
			if (!cam.visible || !cam.exists) continue;
			if (spell < 1)
			{
				if (blend < 1) drawStage(cam, oldClock, oldShader, 1);
				drawStage(cam, clock, shader, blend < 1 ? blend * blend * (3 - 2 * blend) : 1);
			}
			if (spell > 0) drawSpell(cam);
		}
	}

	function drawStage(cam:FlxCamera, clock:Float, shader:DmStageShader, fade:Float)
	{
		paint = shader;
		this.fade = fade;
		var c:Array<Float> = camera3.at(clock);
		eyeX = c[1];
		eyeY = c[2];
		eyeZ = c[3];
		var zx:Float = c[4], zy:Float = c[5], zz:Float = c[6];
		var k:Float = 1 / Math.max(1e-6, Math.sqrt(zx * zx + zy * zy + zz * zz));
		zx *= k;
		zy *= k;
		zz *= k;
		var xx:Float = c[8] * zz - c[9] * zy, xy:Float = c[9] * zx - c[7] * zz, xz:Float = c[7] * zy - c[8] * zx;
		k = 1 / Math.max(1e-6, Math.sqrt(xx * xx + xy * xy + xz * xz));
		xx *= k;
		xy *= k;
		xz *= k;
		m[0] = xx;
		m[1] = xy;
		m[2] = xz;
		m[3] = zy * xz - zz * xy;
		m[4] = zz * xx - zx * xz;
		m[5] = zx * xy - zy * xx;
		m[6] = zx;
		m[7] = zy;
		m[8] = zz;
		focal = c[10] * tall / 2;
		farEnd = c[15] > c[14] ? c[15] + 40 : 1e9;
		shader.uFog.value = [c[11] / 255, c[12] / 255, c[13] / 255];
		shader.uNear.value = [c[14]];
		shader.uFar.value = [Math.max(c[14] + 1, c[15])];

		fill(cam, c[11] / 255, c[12] / 255, c[13] / 255, fade);
		for (p in pictures)
			if (clock >= p.start && clock < p.end) picture(cam, looks[p.look], clock - p.start, 1, fade);

		for (p in places)
		{
			var q:DmQuad = p.shape.quads[0];
			p.far = (p.x + q.x - eyeX) * zx + (p.y + q.y - eyeY) * zy + (p.z + q.z - eyeZ) * zz;
		}
		places.sort(order);
		for (o in looks) o.read(clock);
		for (p in places)
		{
			if (p.far - p.shape.reach > farEnd || p.far + p.shape.reach < CUT) continue;
			var list:Array<DmQuad> = p.shape.quads;
			if (list.length > 2) // por dentro, tambien lo de lejos primero
			{
				for (q in list) q.far = q.x * zx + q.y * zy + q.z * zz;
				haxe.ds.ArraySort.sort(list, nearLast);
			}
			for (q in list) quad(cam, q, p.x - eyeX, p.y - eyeY, p.z - eyeZ);
		}
	}

	static function order(a:DmPlace, b:DmPlace):Int
	{
		if (a.shape.layer != b.shape.layer) return a.shape.layer - b.shape.layer;
		if (Math.abs(a.far - b.far) > 0.01) return a.far > b.far ? -1 : 1;
		return a.n - b.n;
	}

	static function nearLast(a:DmQuad, b:DmQuad):Int return Math.abs(a.far - b.far) < 0.01 ? 0 : (a.far > b.far ? -1 : 1);

	// una pieza: hasta cinco esquinas despues de recortarla por delante (x, y y z de camara, u y v)
	var loose:Array<Float> = [for (i in 0...20) 0.0];
	var cut:Array<Float> = [for (i in 0...40) 0.0];

	function quad(cam:FlxCamera, q:DmQuad, px:Float, py:Float, pz:Float)
	{
		var o:DmLook = looks[q.look];
		var ink:Array<Float> = o.ink;
		if (ink[4] < 0.004) return;
		px += q.x + o.moveX;
		py += q.y + o.moveY;
		pz += q.z + o.moveZ;
		var cx:Float = px * m[0] + py * m[1] + pz * m[2], cy:Float = px * m[3] + py * m[4] + pz * m[5], cz:Float = px * m[6] + py * m[7] + pz * m[8];
		var near:Bool = false, all:Bool = true;
		for (i in 0...4)
		{
			var ax:Float = q.corners[i * 3], ay:Float = q.corners[i * 3 + 1], az:Float = q.corners[i * 3 + 2];
			var x:Float = cx + (o.face ? ax : ax * m[0] + ay * m[1] + az * m[2]);
			var y:Float = cy + (o.face ? ay : ax * m[3] + ay * m[4] + az * m[5]);
			var z:Float = cz + (o.face ? az : ax * m[6] + ay * m[7] + az * m[8]);
			loose[i * 5] = x;
			loose[i * 5 + 1] = y;
			loose[i * 5 + 2] = z;
			loose[i * 5 + 3] = o.u + o.slideU + (i == 1 || i == 2 ? o.w : 0);
			loose[i * 5 + 4] = o.v + o.slideV + (i >= 2 ? o.h : 0);
			if (z < CUT) all = false else near = true;
		}
		if (!near) return;
		var count:Int = 0;
		var from:Array<Float> = loose;
		if (all) count = 4;
		else
		{
			for (i in 0...4)
			{
				var a:Int = i * 5, b:Int = ((i + 1) % 4) * 5;
				var za:Float = loose[a + 2], zb:Float = loose[b + 2];
				if (za >= CUT)
				{
					for (n in 0...5) cut[count * 5 + n] = loose[a + n];
					count++;
				}
				if ((za >= CUT) != (zb >= CUT))
				{
					var t:Float = (CUT - za) / (zb - za);
					for (n in 0...5) cut[count * 5 + n] = loose[a + n] + (loose[b + n] - loose[a + n]) * t;
					count++;
				}
			}
			from = cut;
		}
		// fuera del campo entera por un lado, no se manda
		var left:Bool = true, right:Bool = true, up:Bool = true, down:Bool = true, far:Bool = true;
		for (i in 0...count)
		{
			var z:Float = from[i * 5 + 2], sx:Float = from[i * 5] * focal / z, sy:Float = from[i * 5 + 1] * focal / z;
			if (sx > -wide / 2) left = false;
			if (sx < wide / 2) right = false;
			if (sy < tall / 2) up = false;
			if (sy > -tall / 2) down = false;
			if (z < farEnd) far = false;
		}
		if (left || right || up || down || far) return;
		var item:FlxDrawTrianglesItem = batch(cam, pages[o.page]);
		var first:Int = item.vertices.length >> 1;
		for (i in 0...count)
		{
			var z:Float = from[i * 5 + 2];
			vertex(item, wide / 2 + from[i * 5] * focal / z, tall / 2 - from[i * 5 + 1] * focal / z, z, from[i * 5 + 3], from[i * 5 + 4]);
		}
		triangles(item, first, count, ink[1], ink[2], ink[3], ink[4] * fade, o.add ? 0 : 1, o.add);
	}

	/** Todo va en tandas normales: Flixel no deja sumar luz con triangulos (no guarda el modo), asi que lo hace el sombreado (`add`). */
	inline function batch(cam:FlxCamera, page:FlxGraphic):FlxDrawTrianglesItem return cam.startTrianglesBatch(page, true, true, null, false, paint);

	inline function vertex(item:FlxDrawTrianglesItem, x:Float, y:Float, depth:Float, u:Float, v:Float)
	{
		item.vertices.push(x);
		item.vertices.push(y);
		item.uvtData.push(u);
		item.uvtData.push(v);
		item.uvtData.push(1 / depth);
	}

	function triangles(item:FlxDrawTrianglesItem, first:Int, count:Int, r:Float, g:Float, b:Float, a:Float, fog:Float, add:Bool)
	{
		if (item.colorMultipliers == null) item.colorMultipliers = [];
		if (item.colorOffsets == null) item.colorOffsets = [];
		for (i in 1...count - 1)
		{
			item.indices.push(first);
			item.indices.push(first + i);
			item.indices.push(first + i + 1);
			for (n in 0...3)
			{
				item.alphas.push(a);
				item.colorMultipliers.push(r);
				item.colorMultipliers.push(g);
				item.colorMultipliers.push(b);
				item.colorMultipliers.push(fog); // cuanto se llena de niebla: a lo que suma luz, la niebla solo se la quita
				item.colorOffsets.push(add ? 255 : 0); // suma luz: sale con el alfa a cero
				for (z in 0...3) item.colorOffsets.push(0);
			}
		}
	}

	function fill(cam:FlxCamera, r:Float, g:Float, b:Float, a:Float)
	{
		var item:FlxDrawTrianglesItem = batch(cam, white);
		var first:Int = item.vertices.length >> 1;
		vertex(item, 0, 0, 1e-4, 0, 0);
		vertex(item, wide, 0, 1e-4, 1, 0);
		vertex(item, wide, tall, 1e-4, 1, 1);
		vertex(item, 0, tall, 1e-4, 0, 1);
		triangles(item, first, 4, r, g, b, a, 0, false);
	}

	/** Una imagen plana, puesta como en ellos (su campo es de 384 x 448; el nuestro, algo mas ancho para su alto: se agranda lo justo para llenarlo). */
	function picture(cam:FlxCamera, o:DmLook, time:Float, light:Float, alpha:Float)
	{
		o.read(time);
		var a:Float = o.ink[4] * alpha;
		if (a < 0.004) return;
		var p:Array<Float> = o.place.at(time);
		var k:Float = Math.max(wide / 384, tall / 448);
		var w:Float = o.sizeW * p[3] * k, h:Float = o.sizeH * p[4] * k;
		var x:Float = p[1] * k + (wide - 384 * k) / 2, y:Float = p[2] * k + (tall - 448 * k) / 2;
		if (o.corner)
		{
			x += w / 2;
			y += h / 2;
		}
		if (o.ring)
		{
			ringOf(cam, o, x, y, w, p[5], light, a);
			return;
		}
		var c:Float = Math.cos(p[5]), s:Float = Math.sin(p[5]);
		var item:FlxDrawTrianglesItem = batch(cam, pages[o.page]);
		var first:Int = item.vertices.length >> 1;
		for (i in 0...4)
		{
			var right:Bool = i == 1 || i == 2, low:Bool = i >= 2;
			var ax:Float = right ? w / 2 : -w / 2, ay:Float = low ? h / 2 : -h / 2;
			vertex(item, x + ax * c - ay * s, y + ax * s + ay * c, 1e-4, o.u + o.slideU + (right ? o.w : 0), o.v + o.slideV + (low ? o.h : 0));
		}
		triangles(item, first, 4, o.ink[1] * light, o.ink[2] * light, o.ink[3] * light, a, 0, o.add);
	}

	static inline var WEDGES:Int = 28;

	/** Una textura que sale en circulo desde un punto (las nubes de la luna de Kaguya): de dentro a fuera corre la `u`, y alrededor da dos vueltas la `v`. */
	function ringOf(cam:FlxCamera, o:DmLook, x:Float, y:Float, reach:Float, turn:Float, light:Float, a:Float)
	{
		var item:FlxDrawTrianglesItem = batch(cam, pages[o.page]);
		var r:Float = o.ink[1] * light, g:Float = o.ink[2] * light, b:Float = o.ink[3] * light;
		for (band in 0...2)
		{
			var from:Float = band == 0 ? 0 : 0.15, to:Float = band == 0 ? 0.15 : 1;
			for (i in 0...WEDGES)
			{
				var first:Int = item.vertices.length >> 1;
				for (n in 0...4)
				{
					var k:Float = n == 1 || n == 2 ? to : from;
					var step:Float = (i + (n >= 2 ? 1 : 0)) / WEDGES;
					var angle:Float = step * Math.PI * 2 + turn;
					vertex(item, x + Math.cos(angle) * k * reach, y + Math.sin(angle) * k * reach, 1e-4, k + o.slideU, step * 2);
				}
				var start:Int = item.alphas.length;
				triangles(item, first, 4, r, g, b, a, 0, true);
				if (band == 0) for (n in [0, 3, 5]) item.alphas[start + n] = 0; // en el centro, nada
			}
		}
	}

	function drawSpell(cam:FlxCamera)
	{
		if (spells.length == 0) return;
		paint = cardShader;
		fill(cam, 0, 0, 0, spell);
		for (n in spells) picture(cam, looks[n], spellClock, 1, spell);
	}
}

/** Momentos y valores: `[tiempo, valores...]`, en orden. */
private class DmTrack
{
	var keys:Array<Array<Float>>;
	var out:Array<Float>;
	var last:Int = 0;

	var loop:Array<Float>; // desde donde se repite y cada cuanto

	public function new(keys:Array<Array<Float>>, ?loop:Array<Float>)
	{
		this.keys = keys;
		this.loop = loop;
		out = keys[0].copy();
	}

	public function at(time:Float):Array<Float>
	{
		if (keys.length == 1) return out;
		if (loop != null && time > loop[0]) time = loop[0] + (time - loop[0]) % loop[1];
		if (time < keys[last][0]) last = 0;
		while (last < keys.length - 1 && keys[last + 1][0] <= time) last++;
		var a:Array<Float> = keys[last];
		if (last == keys.length - 1)
		{
			// lo que corre sin parar sigue al mismo paso cuando se acaba lo apuntado
			var before:Array<Float> = keys[last - 1];
			var span:Float = a[0] - before[0];
			for (i in 1...a.length) out[i] = a[i] + (span > 0 && time > a[0] && endless ? (a[i] - before[i]) / span * (time - a[0]) : 0);
			return out;
		}
		var b:Array<Float> = keys[last + 1];
		var k:Float = (time - a[0]) / Math.max(1e-6, b[0] - a[0]);
		for (i in 1...a.length) out[i] = a[i] + (b[i] - a[i]) * k;
		return out;
	}

	public var endless:Bool = false;
}

/** Como se ve una pieza: su textura y lo que le hace su guion (color y opacidad, correr, moverse). */
private class DmLook
{
	public var page:Int;
	public var u:Float;
	public var v:Float;
	public var w:Float;
	public var h:Float;
	public var add:Bool;
	public var face:Bool; // siempre de cara a la camara
	public var corner:Bool;
	public var ring:Bool;
	public var sizeW:Float = 0;
	public var sizeH:Float = 0;
	public var ink:Array<Float>;
	public var place:DmTrack = null;
	public var slideU:Float = 0;
	public var slideV:Float = 0;
	public var moveX:Float = 0;
	public var moveY:Float = 0;
	public var moveZ:Float = 0;

	var inks:DmTrack;
	var slide:DmTrack = null;
	var move:DmTrack = null;

	public function new(o:Dynamic)
	{
		page = o.tex;
		u = o.uv[0];
		v = o.uv[1];
		w = o.uv[2];
		h = o.uv[3];
		add = o.add == true;
		face = o.face == true;
		corner = o.corner == true;
		ring = o.ring == true;
		inks = new DmTrack(o.ink, o.inkLoop);
		ink = inks.at(0);
		if (o.slide != null)
		{
			slide = new DmTrack(o.slide);
			slide.endless = true;
		}
		if (o.move != null) move = new DmTrack(o.move, o.moveLoop);
		if (o.place != null)
		{
			place = new DmTrack(o.place, o.placeLoop);
			place.endless = o.placeLoop == null;
			sizeW = o.size[0];
			sizeH = o.size[1];
		}
	}

	public function read(time:Float)
	{
		ink = inks.at(time);
		if (slide != null)
		{
			var s:Array<Float> = slide.at(time);
			slideU = s[1] - Math.ffloor(s[1]); // las texturas se repiten: con la parte entera fuera no se pierde precision
			slideV = s[2] - Math.ffloor(s[2]);
		}
		if (move != null)
		{
			var s:Array<Float> = move.at(time);
			moveX = s[1];
			moveY = s[2];
			moveZ = s[3];
		}
	}
}

private class DmQuad
{
	public var look:Int;
	public var x:Float;
	public var y:Float;
	public var z:Float;
	public var corners:Array<Float>;
	public var far:Float = 0;

	public function new(q:Dynamic)
	{
		look = q.look;
		x = q.at[0];
		y = q.at[1];
		z = q.at[2];
		corners = q.corners;
	}
}

private class DmShape
{
	public var layer:Int;
	public var quads:Array<DmQuad>;
	public var reach:Float = 0; // lo que se aleja cualquier esquina del centro de la primera pieza

	public function new(o:Dynamic)
	{
		layer = o.layer;
		quads = [for (q in (o.quads : Array<Dynamic>)) new DmQuad(q)];
		for (q in quads)
			for (i in 0...4)
			{
				var dx:Float = q.x + q.corners[i * 3] - quads[0].x, dy:Float = q.y + q.corners[i * 3 + 1] - quads[0].y, dz:Float = q.z + q.corners[i * 3 + 2] - quads[0].z;
				reach = Math.max(reach, Math.sqrt(dx * dx + dy * dy + dz * dz));
			}
		reach += 80; // lo que pueda moverse por su guion
	}
}

private typedef DmPlace =
{
	shape:DmShape,
	x:Float,
	y:Float,
	z:Float,
	far:Float,
	n:Int
}

private typedef DmPicture =
{
	look:Int,
	start:Float,
	end:Float
}

/** La niebla, pixel a pixel (la profundidad sale de `gl_FragCoord.w`), y la luz justa para que las balas sean lo que mas brilla. */
class DmStageShader extends FlxShader
{
	@:glFragmentSource("
		#pragma header

		uniform vec3 uFog;
		uniform float uNear;
		uniform float uFar;
		uniform float uGain;
		uniform float uTop;

		void main()
		{
			vec4 t = texture2D(bitmap, openfl_TextureCoordv);
			float f = clamp((1.0 / gl_FragCoord.w - uNear) / (uFar - uNear), 0.0, 1.0);
			vec3 c = (t.rgb * openfl_ColorMultiplierv.rgb * (1.0 - f) + uFog * f * t.a * openfl_ColorMultiplierv.a) * uGain;
			float l = max(max(c.r, c.g), c.b);
			float knee = uTop * 0.5;
			if (l > knee) c *= (knee + (uTop - knee) * (1.0 - exp(-(l - knee) / (uTop - knee)))) / l;
			gl_FragColor = vec4(c, t.a * (1.0 - openfl_ColorOffsetv.r)) * openfl_Alphav;
		}")
	public function new()
	{
		super();
	}
}
