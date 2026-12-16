--!strict
-- Guide: buy pads, coin pile and the new-player arrow path. See docs/PRZEWODNIK.md.
local Pad = require(script.Pad)
local Pile = require(script.Pile)
local Lead = require(script.Lead)
local Logic = require(script.Logic)
local Road = require(script.Road)
local Show = require(script.Show)

export type PadInfo = Pad.Info
export type PadHandle = Pad.Handle
export type PileHandle = Pile.Handle
export type LeadHandle = Lead.Handle
export type GetTarget = Lead.GetTarget
export type LeadOptions = Lead.Options

return {
	pad = Pad,
	pile = Pile,
	lead = Lead,
	logic = Logic,
	road = Road,
	show = Show,
}
