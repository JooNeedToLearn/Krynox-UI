-- Each control gets a clean window, including a cleanup check after the caller keeps its handle.
return function(test)
    local cases = {
        {"Button", {}, function(h, r, m, count) r.caption.Activated:Fire(); assert(count() == 1) end},
        {"Toggle", {Default = false}, function(h, r, m, count) h:SetValue(true); assert(h:GetValue() and count() == 1) end},
        {"Checkbox", {}, function(h) h:SetValue(true); assert(h:GetValue()) end},
        {"Input", {}, function(h, r) local box = r.row:FindFirstChild("Input"); box.Text = "Edit"; box.FocusLost:Fire(true); assert(h:GetValue() == "Edit") end},
        {"NumberInput", {Min = 0, Max = 10, Step = 2}, function(h) h:SetValue(8.5); assert(h:GetValue() == 8) end},
        {"Slider", {Min = 0, Max = 10, Step = 3}, function(h) h:SetValue(10); assert(h:GetValue() == 10) end},
        {"RangeSlider", {Min = 0, Max = 10}, function(h) h:SetValue({9, 1}); assert(table.concat(h:GetValue(), ",") == "1,9") end},
        {"Dropdown", {Options = {"A", "B"}}, function(h, r) h:SetValue("B"); r.trigger.Activated:Fire(); assert(r.popup); h:SetOptions({"C"}); assert(h:GetValue() == nil) end},
        {"MultiDropdown", {Options = {"A", "B"}}, function(h) h:SetValue({"B","A","B"}); assert(table.concat(h:GetValue(), ",") == "A,B") end},
        {"Keybind", {}, function(h, r, m) h:SetValue("MouseButton1"); assert(h:GetValue() == m.env.Enum.UserInputType.MouseButton1) end},
        {"ColorPicker", {}, function(h, r, m) h:SetValue(m.env.Color3.fromHex("AA9966")); h:SetTransparency(0.6); h:SetRainbow(true); assert(h:IsRainbow() and h:GetTransparency() == 0.6); r.trigger.Activated:Fire(); assert(r.popup) end},
        {"TextArea", {}, function(h, r, m, count) h:SetValue("one\ntwo"); assert(h:GetValue() == "one\ntwo" and count() == 1) end},
        {"SearchBar", {}, function(h, r, m, count) h:SetValue("Ab"); assert(h:GetValue() == "Ab" and count() == 1 and not h.box.MultiLine) end},
        {"RadioGroup", {Options = {"A","B"}}, function(h) h:SetValue("B"); assert(h:GetValue() == "B") end},
        {"Paragraph", {Content = "First"}, function(h, r) h:SetContent("Second"); assert(r.description.Text == "Second") end},
        {"Label", {}, function(h, r) h:SetText("A"); assert(r.row:FindFirstChild("Text").Text == "A") end},
        {"Tag", {}, function(h, r) h:SetText("Tag"); assert(r.row:FindFirstChild("Tag").Text == "Tag") end},
        {"Divider", {}, function(h, r) assert(#r.row:GetChildren() >= 2) end},
        {"Spacer", {}, function(h) h:SetSize(18) end},
        {"ProgressBar", {Min = 5, Max = 15}, function(h, r, m, count) h:SetValue(20); assert(h:GetValue() == 15 and count() == 1) end},
        {"RichText", {Text = "<b>A</b>"}, function(h) h:SetValue("<i>B</i>"); assert(h:GetValue() == "<i>B</i>") end},
        {"LoadingIndicator", {Default = true}, function(h) assert(h:GetValue()); h:SetValue(false); assert(not h:GetValue() and not h.clock) end},
        {"Stat", {Value = 22}, function(h) h:SetValue(28); h:SetDelta("+6"); assert(h:GetValue() == "28") end},
        {"Card", {Content = "a"}, function(h) h:SetContent("b"); assert(h.content.Text == "b") end},
        {"Table", {Columns = {"Name"}}, function(h) h:SetRows({{"Sample"}}); assert(h:GetRows()[1][1] == "Sample") end},
        {"Image", {}, function(h) h:SetImage("rbxasset://textures/ui/GuiImagePlaceholder.png"); h:SetHeight(100); assert(h.image.Size.Y.Offset == 100) end},
        {"Video", {}, function(h) assert(h.video:IsA("VideoFrame") and h.video.Video == "") end},
        {"Viewport", {}, function(h) h:SetFieldOfView(40); assert(h.camera.FieldOfView == 40) end},
        {"Code", {Code = "print(1)"}, function(h) h:SetCode("return 2"); assert(h:GetCode() == "return 2"); h:SetEditable(false) end},
        {"InfoIcon", {Text = "Detail"}, function(h) h:Open(); assert(h.popup.Visible); h:Close(); assert(not h.popup.Visible) end},
        {"Tooltip", {Text = "Detail"}, function(h) h.trigger.MouseEnter:Fire(); assert(h.popup.Visible); h.trigger.MouseLeave:Fire(); assert(not h.popup.Visible) end},
        {"ContextMenu", {Options = {{Title = "Option"}}}, function(h) h:Open(); assert(h.popup.Visible); h:Close() end},
        {"PlayerList", {IncludeLocalPlayer = true}, function(h, r, m, count) local p = m.services.Players.LocalPlayer; h.entries[p].Activated:Fire(); assert(h:GetSelected() == p and count() == 1); m.services.Players.PlayerRemoving:Fire(p); assert(not h:GetSelected() and not h.entries[p]) end},
        {"Groupbox", {}, function(h) local c = h:AddToggle({Title = "Nested"}); c:SetValue(true); assert(c:GetValue()); assert(h:PopOut()); assert(h:Dock()) end},
        {"VStack", {}, function(h) local c = h:AddToggle({Title = "Child"}); c:SetValue(true); assert(c:GetValue()) end},
        {"HStack", {}, function(h) assert(h:AddInput({Title = "Name"}):GetValue() == "") end},
        {"Grid", {}, function(h) assert(h:AddCard({Title = "Item"})) end},
        {"Tabbox", {}, function(h) local a = h:AddTab("a"); h:AddTab("b"); assert(a:AddToggle({Title = "a"})); assert(h:Select("b")) end},
        {"CopyButton", {Text = "Example"}, function(h, r, m, count, ui)
            local copied; ui:SetClipboardAdapter(function(text) copied = text; return true end)
            r.caption.Activated:Fire(); assert(copied == "Example")
        end},
    }
    for _, case in ipairs(cases) do
        test("Control " .. case[1], function(m, ui, w, tab, section)
            local hits, cfg = 0, table.clone(case[2])
            cfg.Name, cfg.Flag = case[1], "probe"
            cfg.Callback = function() hits += 1 end
            local handle = section["Create" .. case[1]](section, cfg)
            assert(w:GetControl("probe") == handle and handle:IsEnabled() and handle:IsVisible())
            case[3](handle, section.controls[1], m, function() return hits end, ui)
            handle:SetVisible(false); assert(not handle:IsVisible()); handle:SetVisible(true)
            handle:SetEnabled(false); assert(not handle:IsEnabled()); handle:SetEnabled(true)
            handle:SetDescription("Updated")
            handle:Destroy(); handle:Destroy()
            assert(not handle:IsVisible() and not handle:IsEnabled() and not w:GetControl("probe"))
        end)
    end
end
