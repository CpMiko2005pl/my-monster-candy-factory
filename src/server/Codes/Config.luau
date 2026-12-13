--!strict
return table.freeze({
	maxLength = 24,
	maxUsed = 200,
	-- failed tries allowed inside `window` seconds, then `lock` seconds of silence
	maxFails = 5,
	window = 600,
	lock = 300,
	maxMinutes = 0.5,
	-- All enabled codes together stay inside this, so the quests (2 min a day) and codes keep the first rebirth
	-- under 10% faster even over two days (docs/ZADANIA.md).
	budgetMinutes = 0.5,
})
