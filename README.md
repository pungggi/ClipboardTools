# ClipboardTools

ClipboardTools is a PowerShell module that enables direct printing of clipboard content to a printer. It supports both text and images.

## Requirements

- PowerShell 5.1 or newer
- Windows operating system

## Installation

### Manual Installation

1. Download the module files to your PowerShell modules directory:

   ```powershell
   # Create the directory if it doesn't exist
   $modulePath = "$env:USERPROFILE\Documents\PowerShell\Modules\ClipboardTools"
   if (!(Test-Path $modulePath)) {
       New-Item -ItemType Directory -Path $modulePath -Force
   }
   ```

2. Copy all module files to this directory

3. Import the module:
   ```powershell
   Import-Module ClipboardTools
   ```

## Features

- Print text from clipboard with automatic word wrapping
- Print images from clipboard with automatic scaling
- Choose paper orientation (portrait/landscape) via parameter or interactive prompt
- Option to print silently without displaying a print dialog
- Convenient aliases for quick access

## Commands

### Out-ClipboardToPrinter

Sends the current clipboard content (text or image) to a printer with a print dialog.

```powershell
Out-ClipboardToPrinter [-Orientation <Default|Portrait|Landscape>] [-Copies <1..999>] [-NoConfirmation]
```

#### Parameters

- `-Orientation`: Paper orientation. Valid values: `Default`, `Portrait`, `Landscape`.
  If omitted (and not printing silently), you are asked for the orientation before the print dialog appears.
  Accepted answers: `p`/`l` or full words (`Portrait`, `Landscape`, also `Hochformat`/`Querformat`);
  empty input prints in Portrait (printer default).
- `-NoConfirmation`: Bypasses the print dialog and prints directly using default settings
- `-Copies`: Number of copies to print (default: `1`). Applied both in the print dialog and in silent mode.

### Out-ClipboardToPrinterSilent

Sends the current clipboard content (text or image) to a printer without showing a print dialog.

```powershell
Out-ClipboardToPrinterSilent [-Orientation <Default|Portrait|Landscape>] [-Copies <1..999>]
```

## Aliases

- `Print-Clipboard` - Alias for Out-ClipboardToPrinter
- `pclip` - Alias for Out-ClipboardToPrinter
- `pclips` - Alias for Out-ClipboardToPrinterSilent

## Examples

### Print text from clipboard

```powershell
# Copy text to clipboard first, then:
Print-Clipboard
# or use the shorter alias:
pclip
```

### Print image from clipboard

```powershell
# Copy an image to clipboard first, then:
Out-ClipboardToPrinter
```

### Print directly without dialog

```powershell
# Print clipboard content without showing a print dialog:
pclips
# or use the full command:
Out-ClipboardToPrinterSilent
```

### Choose orientation before printing

```powershell
# Interactive: you are asked for the orientation before the dialog appears
Print-Clipboard

# Or set it directly:
Print-Clipboard -Orientation Landscape
Print-Clipboard -Orientation Portrait

# Also works for silent printing:
Out-ClipboardToPrinterSilent -Orientation Landscape
```

### Print multiple copies

```powershell
# Print 3 copies (silently):
pclips -Orientation Landscape -Copies 3

# Also works with the dialog:
pclip -Copies 3
```

## Notes

- The module automatically detects whether the clipboard contains text or an image
- Images are automatically scaled to fit the page while maintaining aspect ratio
- Long text is automatically wrapped to fit the page width
- Text that spans multiple pages will be printed correctly across pages
- Orientation chosen via `-Orientation` or the interactive prompt is applied before printing; `Default` leaves the printer/driver setting untouched

## License

© Alessandro. All rights reserved.
