# Healthbar asset and parser hotfix

Extract into the directory containing `project.godot`, with directory paths preserved. Close Godot first, then reopen to import textures.

- Includes all 36 PNG files from the prior patch and layout.json.
- Replaces Scripts/UI/healthbar.gd: explicit bool annotations for `alive` and `active` fix the reported type inference errors.
- Includes the unchanged Scenes/UI/Healthbar.tscn in case missing dependencies were cleared by the editor.
- Does not replace entity scenes, maps, switcher, or other gameplay files. Requires the prior overhead healthbar patch and its existing project dependencies.

Validation: all PNGs passed Pillow integrity checks; all 27 explicit healthbar texture paths in the scene/script exist in this ZIP. Godot compilation and runtime testing were not available. The previous ZIP also contained the PNGs; the cause of the local missing-resource error has not been determined.
