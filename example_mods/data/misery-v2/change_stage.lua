function onCreate()
      makeLuaSprite('black', 'overlays/blackscreen', -395, -460);
      scaleObject("black", 9.0, 9.0, true)
      setScrollFactor('black', 1.0, 1.0);
	  setProperty("black.visible", false)
	  addLuaSprite('black', true)
end



function onStepHit()
	if curStep == 384 then
		setProperty("black.visible", true)
	end
	if curStep == 424 then
		setProperty("black.visible", false)
	end
	if curStep == 808 then
		setProperty("black.visible", true)
	end
	if curStep == 824 then
		setProperty("black.visible", false)
	end
	if curStep == 1335 then
		setProperty("black.visible", true)
	end
end