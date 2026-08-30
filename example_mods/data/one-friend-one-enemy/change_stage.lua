function onCreate()
      makeLuaSprite('black', 'overlays/blackscreen', -395, -460);
      scaleObject("black", 9.0, 9.0, true)
      setScrollFactor('black', 1.0, 1.0);
	  setProperty("black.visible", true)
	  addLuaSprite('black', true)
end



function onStepHit()
	if curStep == 256 then
		setProperty("black.visible", false)
	end
	if curStep == 504 then
		setProperty("black.visible", true)
	end
	if curStep == 530 then
		setProperty("black.visible", false)
		setProperty("angel.visible", false)
		setProperty("fondo.visible", false)
		setProperty("Cascada.visible", false)
		setProperty("hierba1.visible", false)
		setProperty("hierba2.visible", false)
		setProperty("hierba3.visible", false)
		setProperty("hierba4.visible", false)		
	end
end