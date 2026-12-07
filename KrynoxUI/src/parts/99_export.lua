-- The library remains content-neutral. These aliases are only API conveniences.
for _, name in ipairs({"Button", "Toggle", "Checkbox", "Input", "NumberInput", "Slider", "RangeSlider",
    "Dropdown", "Keybind", "ColorPicker", "Paragraph", "Label", "Groupbox", "Card", "Stat", "Grid"}) do
    if Section["Add" .. name] and not Section["Create" .. name] then
        Section["Create" .. name] = Section["Add" .. name]
    end
end
return KrynoxUI
