--[[----------------------------------------------------------------------------
    Theatrics - Icon picker
    A grid with the icons of the game, for the selected sector. First the one of
    its action, then the ones that the emotes use, and then all the others.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Controls = ns.Controls
local Editor = ns.Editor
local Actions = ns.Actions
local L = ns.L

local IconPicker = {}
IconPicker.__index = IconPicker
ns.IconPicker = IconPicker

local COLUMNS, CELL_SIZE = 9, 38
local ICON_MARGIN = 3 -- from the edge of the cell to the icon
local ICON_CROP_START, ICON_CROP_END = 0.07, 0.93 -- the icons of the game bring an edge of their own
local CAPTION_HEIGHT = 18
local FIRST_ICON = 2 -- of the game: the first one it gives is the question mark

local OWN = 1 -- the first cell: the icon that the action has

--- Creates the picker, hidden. Whoever creates it gives it its place and its size.
function IconPicker.Create(parent)
    local self = setmetatable({}, IconPicker)
    self.frame = CreateFrame("Frame", nil, parent)
    self.frame:Hide()
    self.caption = Controls.CreateText(self.frame, "GameFontNormal", Theme.GOLD)
    self.caption:SetPoint("TOPLEFT")
    self.list = Controls.CreateList(self.frame, {
        width = CELL_SIZE,
        height = CELL_SIZE,
        count = COLUMNS,
        create = function(cell)
            cell.edge = cell:CreateTexture(nil, "BACKGROUND")
            cell.edge:SetAllPoints()
            cell.edge:SetColorTexture(unpack(Theme.GOLD))
            cell.icon = cell:CreateTexture(nil, "ARTWORK")
            cell.icon:SetPoint("TOPLEFT", ICON_MARGIN, -ICON_MARGIN)
            cell.icon:SetPoint("BOTTOMRIGHT", -ICON_MARGIN, ICON_MARGIN)
            cell.icon:SetTexCoord(ICON_CROP_START, ICON_CROP_END, ICON_CROP_START, ICON_CROP_END)
            cell.label = cell:CreateFontString(nil, "OVERLAY", "GameFontNormalSmallOutline")
            cell.label:SetPoint("CENTER")
        end,
        fill = function(cell, position)
            self:FillCell(cell, position)
        end,
    })
    self.list:SetPoint("TOPLEFT", 0, -CAPTION_HEIGHT)
    self.list:SetPoint("BOTTOMLEFT")
    self.frame:SetScript("OnHide", function()
        self:Forget()
    end)
    return self
end

--- Leaves the names of all the icons, which take a lot of memory.
function IconPicker:Forget()
    if self.gameIcons then
        self.gameIcons:Release()
        self.gameIcons = nil
    end
    self.frame:Hide() -- closing the window closes the picker too
end

--- Returns the icon of a cell as a sector keeps it. The first one is nil: the icon of the action.
function IconPicker:GetIcon(position)
    if position == OWN then
        return nil
    end
    local ours = Actions:GetCatalogIcons()
    position = position - OWN
    return ours[position] or self.gameIcons:GetIconByIndex(position - #ours + FIRST_ICON - 1)
end

function IconPicker:FillCell(cell, position)
    local slot, icon = Editor:GetSlot(), self:GetIcon(position)
    cell.icon:SetTexture(Actions:GetIcon({ type = slot.type, value = slot.value, icon = icon }))
    cell.label:SetText(position == OWN and L["ICON_OWN"] or "")
    cell.edge:SetShown(slot.icon == icon)
    cell:SetScript("OnClick", function()
        Editor:SetIcon(icon)
    end)
end

function IconPicker:IsOpen()
    return self.frame:IsShown()
end

function IconPicker:Refresh(keepsScroll)
    self.caption:SetText(L["FORM_ICON"])
    local count = OWN + #Actions:GetCatalogIcons() + self.gameIcons:GetNumIcons() - (FIRST_ICON - 1)
    self.list:SetDataProvider(CreateIndexRangeDataProvider(count), keepsScroll)
end

function IconPicker:Open()
    self.gameIcons = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType.None)
    self.frame:Show()
    self:Refresh()
end

function IconPicker:Close()
    self.frame:Hide()
end
