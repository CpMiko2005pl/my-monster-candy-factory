--!strict
-- Keys are UPPER CASE letters, digits, "-" and "_". endsAt is the first second (UTC) the code no longer works.
-- A code works only with enabled = true. Everything below is an example, so it is off until the owner turns it on.
export type Code = { minutes: number, endsAt: number, enabled: boolean }
return table.freeze({
	WELCOME = { minutes = 0.5, endsAt = 1803859200, enabled = false }, -- 2027-03-01
	SWEETSTART = { minutes = 0.25, endsAt = 1811808000, enabled = false }, -- 2027-06-01
	SPOOKY = { minutes = 0.25, endsAt = 1799971200, enabled = false }, -- 2027-01-15
} :: { [string]: Code })
