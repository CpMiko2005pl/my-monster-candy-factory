--!strict
-- Showing off without shaming (docs/GRYWALNOSC.md point 13): rare, kind moments only.
-- Never a Robux purchase, never a rank, never a comparison with another player.
return table.freeze({
	announceCooldown = 20, -- at most one server announcement per 20 seconds
	queueLimit = 3, -- announcements that may wait for the cooldown
	tagDistance = 60, -- studs: the overhead tag fades past this
	galaxyId = "galaxy_machine", -- the purchase announced as "first Galaxy"
})
