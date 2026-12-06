-- Nivel de prueba: sin cuenta atrás y se termina solo a los 3 segundos
-- (cuenta como superado, sin fallos), para probar los mapas sin tocar notas.
function onCreate()
	setProperty('skipCountdown', true)
end

function onSongStart()
	runTimer('quickEnd', 3)
end

function onTimerCompleted(tag)
	if tag == 'quickEnd' then endSong() end
end
