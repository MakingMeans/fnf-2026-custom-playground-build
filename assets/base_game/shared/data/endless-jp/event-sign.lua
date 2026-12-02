-- Evento "sign" de endless-jp (custom_events/sign.lua de Vs Sonic.exe): un cartel "Future" o "Past" sube
-- desde abajo hasta el centro de la pantalla en 2 pulsos, girando y encogiendo, y se va por arriba en otros 2.
function onEvent(n, v1)
	if n == 'sign' then
		local trg = 'sign'..v1..math.floor(getSongPosition())
		local time = crochet / (1000 / 2) / playbackRate
		makeLuaSprite(trg, 'endless-jp/stage/'..v1..'Sign')
		setObjectCamera(trg, 'hud')
		scaleObject(trg, 0.75, 0.75, false)
		screenCenter(trg)
		setProperty(trg..'.angle', 10)
		setProperty(trg..'.y', screenHeight)
		doTweenY(trg, trg, (screenHeight - getProperty(trg..'.height')) / 2, time, 'cubeOut')
		doTweenAngle(trg..'a', trg, 0, time, 'cubeOut')
		doTweenX(trg..'x', trg..'.scale', 0.5, time, 'cubeOut')
		doTweenY(trg..'y', trg..'.scale', 0.5, time, 'cubeOut')
		addLuaSprite(trg, true)
	end
end

function onTweenCompleted(t)
	if string.match(t, '^sign%a+%d+$') then
		local time = crochet / (1000 / 2) / playbackRate
		doTweenY(t..'out', t, -getProperty(t..'.height'), time, 'expoIn')
		doTweenAngle(t..'outa', t, -10, time, 'expoIn')
		doTweenX(t..'outx', t..'.scale', 0.75, time, 'expoIn')
		doTweenY(t..'outy', t..'.scale', 0.75, time, 'expoIn')
		return
	end
	local gone = string.match(t, '^(sign%a+%d+)out$')
	if gone then removeLuaSprite(gone, true) end
end
