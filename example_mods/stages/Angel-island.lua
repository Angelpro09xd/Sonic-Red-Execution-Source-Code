
--How makeLuaSprite works:
--makeLuaSprite(<SPRITE VARIABLE>, <SPRITE IMAGE FILE NAME>, <X>, <Y>);
--"Sprite Variable" is how you refer to the sprite you just spawned in other methods like "setScrollFactor" and "scaleObject" for example

--so for example, i made the sprites "stagelight_left" and "stagelight_right", i can use "scaleObject('stagelight_left', 1.1, 1.1)"
--to adjust the scale of specifically the one stage light on left instead of both of them

function onCreate()
	-- background shit
	makeLuaSprite('angel', 'Angel-Island/suelo', -1250, 780);
	scaleObject("angel", 4.8, 4.8, true)
	setScrollFactor('angel', 1.0, 1.0);

	makeLuaSprite('fondo', 'Angel-Island/fondo', -1650, -20);
	scaleObject("fondo", 5.8, 5.8, true)
	setScrollFactor('fondo', 0.7, 0.7);

	makeAnimatedLuaSprite('Cascada', 'Angel-Island/Cascada', -2290, 380)
    addAnimationByPrefix('Cascada', 'dance', 'Cascada Cascada insana', 15, true)
    scaleObject("Cascada", 7.2, 7.2, true)
    setScrollFactor('Cascada', 0.7, 0.7);

	makeLuaSprite('hierba1', 'Angel-Island/hierba1', -1350, 180);
	scaleObject("hierba1", 4.8, 4.8, true)
	setScrollFactor('hierba1', 0.6, 0.6);

	makeLuaSprite('hierba2', 'Angel-Island/hierba2', -1780, -80);
	scaleObject("hierba2", 5.0, 5.0, true)
	setScrollFactor('hierba2', 0.6, 0.6);

	makeLuaSprite('hierba3', 'Angel-Island/hierba3', -1350, -280);
	scaleObject("hierba3", 4.8, 4.8, true)
	setScrollFactor('hierba3', 0.6, 0.6);

	makeLuaSprite('hierba4', 'Angel-Island/hierba4', -1780, -280);
	scaleObject("hierba4", 5.8, 5.8, true)
	setScrollFactor('hierba4', 0.6, 0.6);


	addLuaSprite('Cascada', false);
	addLuaSprite('fondo', false);
    addLuaSprite('angel', false);
	addLuaSprite('hierba1', false);
	addLuaSprite('hierba2', false);
	addLuaSprite('hierba3', false);
	addLuaSprite('hierba4', false);


end