function onStartCountdown()
    for i = 0, getProperty('unspawnNotes.length')-1 do

		if not getPropertyFromGroup('unspawnNotes', i, 'mustPress') then
		    setPropertyFromGroup('unspawnNotes', i, 'visible', false);
		end
    end
end

function onCountdownTick(counter)
	if counter == 0 then
	    for i=0,4,1 do
	        setPropertyFromGroup('opponentStrums', i, 'visible', false);
	    end
	end
end