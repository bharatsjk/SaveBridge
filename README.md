# SaveBridge

Move a standard Ship of Harkinian playthrough to an N64 save for Delta on iPhone. Conversion runs locally on an Apple Silicon Mac running macOS 14 or newer.

[Download the experimental Mac build](https://github.com/bharatsjk/SaveBridge/releases/tag/v0.1.0-beta.1)

## Transfer a save

1. Save in-game in Delta, then long-press Ocarina of Time and select **Manage Save File → Export Save File**. Keep an untouched backup. Importing replaces the entire game save.
2. Transfer the export to your Mac. In SaveBridge, choose your Ship of Harkinian file and select **Use template** to load the Delta export.
3. Pick a destination slot and export a new copy. The selected slot and its backup are replaced. Without a template the other slots will be blank.
4. AirDrop the copy to your iPhone. Use **Manage Save File → Import Save File** in Delta. Restart the game and load from the file select screen. Avoid resuming an old save state.

## Compatibility

Experimental. The converter passed 24 synthetic template tests covering slot placement, checksums and preservation of other data. The GUI and actual loading in Delta still need testing. The build is ad hoc signed and has no Apple notarization. macOS may block the downloaded app.

Designed for standard v3/v4 JSON saves, 32 KiB SRAM and 296,960-byte combined templates. Randomizers, Master Quest, emulator save states and port-specific features are unsupported. Report issues with the save format, game region and error message. Keep your saves private.

## Build from source

With Xcode command line tools installed, run `bash build.sh`. Open `outputs/SaveBridge.app`.

To run the converter tests with your own standard save:

```sh
swiftc Converter.swift Tests.swift -o work/test
work/test /path/to/file1.sav
```

Format references include the [CloudModding save layout](https://wiki.cloudmodding.com/oot/Save_Context) and [n64-to-soh](https://github.com/ctgl1987/n64-to-soh). This independent project includes no game files.
