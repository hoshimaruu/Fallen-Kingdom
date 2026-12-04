# Team Name Popup — Click-Outside Dismissal

## Modified-file manifest
- `Scenes/UI/Main_menu.tscn`: TeamNameModal/Shade and PopupAnimationRoot mouse filters set to Stop; added Shade gui_input connection.
- `UI/main_menu.gd`: backdrop left-press handler calls existing guarded close function, consumes paired mouse release, retains textbox draft and refreshes validation when reopening.

## Validation
Static comparison against Fallen_Kingdom_Team_Name_Popup_Patch.zip passed. No nodes added or removed; all visibility settings, animation resources, other scene properties, and gameplay submission function unchanged. The original popup_close is 0.20 s by default, with cubic-in scale/opacity and linear shade fade as authored. Existing completion callback restores menu input and Play focus; existing parallax smoothing resumes once the modal hides. Backdrop and popup root use Stop; decorative descendants remain Ignore. Existing input handler blocks input during opening/closing/submission, so outside clicks are accepted once the popup is open. Draft text persists for the life of the menu instance, not across scene reloads.

Runtime testing not performed: no Godot executable available. Apply over the prior Team Name Popup Patch (merge instead of replacing if locally edited).

Manual checks (F6):
1. Open Play, type a name, click a blank area inside panel: stays open.
2. Click textbox and edit; click outside: closes without starting game or reopening, including holding the mouse down for longer than 0.2 seconds.
3. Reopen: draft text remains and confirmation button reflects validity.
4. Press Escape: closes; menu Play regains focus.
5. Confirm a valid name: original gameplay transition still runs.
