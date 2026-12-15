--!strict
-- Toys on the plot in the middle of a run (docs/ZABAWKI.md). Places are in local plot space like Plot/Layout:
-- the base is 62x44 studs, +Z faces the map centre, the belt runs along X at Z=0. Money is in seconds of income.
return table.freeze({
	-- Order in which toys appear in a run (by purchase id, so a new purchase order keeps them on their item).
	kinds = { "slide", "helpers", "garden", "lever", "bell" },

	-- Trampoline by the coin pile throws the player onto the upper floor, a winding chute brings them back down.
	slide = {
		unlock = "upper_floor",
		trampoline = { x = 27.5, y = 0, z = 15.5 },
		radius = 2.4, -- standing this close to the trampoline centre (flat distance) starts a ride
		-- Centre line of the chute surface, from the deck on the upper floor to the coin pile.
		path = {
			{ x = 15.5, y = 17.3, z = -10.5 },
			{ x = 16.5, y = 16.2, z = -5.5 },
			{ x = 18.5, y = 13.4, z = -0.5 },
			{ x = 20, y = 9.6, z = 3.6 },
			{ x = 20.8, y = 5.2, z = 6.8 },
			{ x = 21, y = 1.4, z = 10 },
		},
		segments = 8,
		width = 3,
		flight = 1.05, -- seconds in the air from the trampoline to the deck
		apex = 9, -- extra height of the jump arc above the straight line
		ride = 1.9, -- seconds down the chute
		seat = 1.9, -- root part height above the chute surface while sitting
		rest = 1.2, -- seconds after landing before the trampoline throws again
	},

	-- Hug a helper statue: it jumps, hearts fly, the monsters in the queue cheer. Just for fun.
	helpers = {
		unlock = "helper_monsters",
		spots = { { x = -26, z = 5 }, { x = 27, z = 5 } },
		touch = 4.5, -- walking this close counts as a hug
		reach = 60, -- tapping works from this far (flat distance from the player)
		cooldown = 2.5,
	},

	-- Candy bushes in the front garden. A ripe bush pays when picked, then grows back in `regrow` seconds.
	garden = {
		unlock = "candy_garden",
		bushes = {
			{ x = -23, z = 12 },
			{ x = -20, z = 14.8 },
			{ x = -17, z = 12 },
			{ x = -14, z = 14.8 },
			{ x = -11, z = 12 },
		},
		regrow = 90,
		seconds = 0.5,
		reach = 22, -- the player may tap a bush from this far (flat distance)
		touch = 2.6, -- running through a bush picks it
	},

	-- A big lever in front of the belt: 10 s of turbo, then it refills over `cooldown` seconds.
	lever = {
		unlock = "turbo_belts",
		at = { x = -6, z = 5 },
		seconds = 1.5,
		cooldown = 75,
		turbo = 10,
		reach = 22,
		touch = 2.2,
	},

	-- A bell on the castle tower with a rope down to the ground. Just for fun.
	bell = {
		unlock = "castle_tower",
		tower = { x = -23, z = -14 },
		height = 13,
		rope = { x = -23, z = -10.4 },
		touch = 2.2,
		cooldown = 4,
	},

	-- Server limits shared by every toy request.
	request = {
		gap = 0.12, -- seconds between two requests of one player (Guard)
		slack = 6, -- studs of lag the server forgives on top of reach
	},
	hintSeconds = 20, -- the label over a toy that has just appeared stays this long
	maxCoins = 2 ^ 53 - 1,
})
