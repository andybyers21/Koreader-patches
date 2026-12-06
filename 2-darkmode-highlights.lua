-- Visible highlights & text selection in KOReader Night Mode (device-agnostic)
--
-- 1. Keeps default light-mode saved highlight colours while raising their
--    opacity/luminance in KOReader's Night Mode so they remain clearly visible.
-- 2. Adjusts CREngine's active text-selection colour in Night Mode (default
--    #c0c0c0 inverts to #3f3f3f, which blends into black) so selecting text
--    is clearly visible while keeping the neutral light-mode look.

local Blitbuffer = require("ffi/blitbuffer")
local ReaderHighlight = require("apps/reader/modules/readerhighlight")
local ReaderView = require("apps/reader/modules/readerview")
local Screen = require("device").screen

-- Saved highlight opacity in Night Mode (0.20 = KOReader default, up to 0.85).
local NIGHT_LIGHTEN_FACTOR = 0.55

-- Active selection colour in CREngine (EPUB/reflowable) before night-mode inversion.
-- #787878 inverts to #878787 (medium-light grey), giving clear contrast against both
-- black background (#000000) and white text (#ffffff).
local NIGHT_SELECTION_COLOR = "#787878"
local DAY_SELECTION_COLOR = "#c0c0c0"

if not ReaderView._dmh_patched then
    ReaderView._dmh_patched = true

    local orig_drawHighlightRect = ReaderView.drawHighlightRect

    ReaderView.drawHighlightRect = function(self, bb, _x, _y, rect, drawer, color, draw_note_mark)
        local is_night = (Screen and Screen.night_mode) or (bb and bb.getInverse and bb:getInverse() == 1)

        if not is_night or drawer ~= "lighten" then
            return orig_drawHighlightRect(self, bb, _x, _y, rect, drawer, color, draw_note_mark)
        end

        local orig_factor = self.highlight and self.highlight.lighten_factor
        if self.highlight then
            self.highlight.lighten_factor = NIGHT_LIGHTEN_FACTOR
        end

        local effective_color = color or Blitbuffer.ColorRGB32(0xFF, 0xEB, 0x3B, 0xFF)
        local ok, err = pcall(orig_drawHighlightRect, self, bb, _x, _y, rect, drawer, effective_color, draw_note_mark)

        if self.highlight then
            self.highlight.lighten_factor = orig_factor
        end

        if not ok then
            error(err)
        end
    end
end

if not ReaderHighlight._dmh_patched then
    ReaderHighlight._dmh_patched = true

    local orig_onHold = ReaderHighlight.onHold

    ReaderHighlight.onHold = function(self, arg, ges)
        if not self.ui.paging and self.ui.document and self.ui.document._document
            and self.ui.document._document.setStringProperty then
            local sel_color = (Screen and Screen.night_mode) and NIGHT_SELECTION_COLOR or DAY_SELECTION_COLOR
            self.ui.document._document:setStringProperty("crengine.highlight.selection.color", sel_color)
        end
        return orig_onHold(self, arg, ges)
    end
end
