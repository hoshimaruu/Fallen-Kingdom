# Map 3 dialogue apostrophe fix

Extract these files into the existing Fallen Kingdom project root (the folder containing project.godot).
Run Apply_Map3_Apostrophe_Fix.cmd once with Godot stopped, then reopen Map 3 and test the dialogue.
You may delete the launcher and PowerShell script after applying.

The patch modifies only Data/map_3_dialogue.json locally, replacing U+2019 (curly apostrophe) with ASCII U+0027.
It handles both literal Unicode and JSON Unicode escapes, preserving existing dialogue entries, wording, line breaks, and pagination.
The screenshots show missing U+2019 glyphs in crown’s and life’s. No font, scene, gameplay, or UI changes are made.

Limitation: the mounted 20261208-103305 archive is truncated before its Data directory. An older intact archive confirms the dialogue format, but the exact current Map 3 JSON could not be extracted. Therefore this patch edits your actual local JSON instead of overwriting it with reconstructed dialogue.
The launcher uses Windows PowerShell. Both JSON versions are validated before the file is written. The original project is not included.
Validation: equivalent normalization tested on representative JSON including literal and escaped apostrophes; ZIP integrity checked. Windows PowerShell and Godot runtime are unavailable here, so the launcher and in-game rendering were not executed.
