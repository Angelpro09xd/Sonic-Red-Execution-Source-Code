
--How makeLuaSprite works:
--makeLuaSprite(<SPRITE VARIABLE>, <SPRITE IMAGE FILE NAME>, <X>, <Y>);
--"Sprite Variable" is how you refer to the sprite you just spawned in other methods like "setScrollFactor" and "scaleObject" for example

--so for example, i made the sprites "stagelight_left" and "stagelight_right", i can use "scaleObject('stagelight_left', 1.1, 1.1)"
--to adjust the scale of specifically the one stage light on left instead of both of them

function onCreate()
	-- background shit
	makeLuaSprite('suelo', 'Ring Hill/suelo', -550, 980);
	scaleObject("suelo", 1.6, 1.6, true)
	setScrollFactor('suelo', 1.0, 1.0);

	makeLuaSprite('cielo', 'Ring Hill/Cielo', -650, 1180);
	scaleObject("cielo", 1.6, 1.6, true)
	setScrollFactor('cielo', 1.0, 1.0);

	makeLuaSprite('anillo', 'Ring Hill/anillo', -650, 1180);
	scaleObject("anillo", 1.6, 1.6, true)
	setScrollFactor('anillo', 1.0, 1.0);

	makeLuaSprite('mo', 'Ring Hill/mont', -550, 980);
	scaleObject("mo", 1.6, 1.6, true)
	setScrollFactor('mo', 1.0, 1.0);

	makeLuaSprite('plantas', 'Ring Hill/plantas', -550, 780);
	scaleObject("plantas", 1.6, 1.6, true)
	setScrollFactor('plantas', 1.0, 1.0);
	
    addLuaSprite('cielo',false)
	addLuaSprite('anillo',false)
	addLuaSprite('mo', false);
    addLuaSprite('suelo', false);
	addLuaSprite('plantas', false);

end