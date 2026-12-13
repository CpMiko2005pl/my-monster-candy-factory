--!strict
-- Guide: buy pads, coin pile and the new-player arrow path. See docs/PRZEWODNIK.md.
local Pad = require(script.Pad)
local Pile = require(script.Pile)
local Lead = require(script.Lead)
local Logic = require(script.Logic)

export type PadInfo = Pad.Info
export type PadHandle = Pad.Handle
export type PileHandle = Pile.Handle
export type LeadHandle = Lead.Handle
export type GetTarget = Lead.GetTarget

return {
	pad = Pad,
	pile = Pile,
	lead = Lead,
	logic = Logic,
}
