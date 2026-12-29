# ClipboardTools.psm1

function Out-ClipboardToPrinter {
    [CmdletBinding()]
    param(
        [ValidateSet('Default', 'Portrait', 'Landscape')]
        [string]$Orientation,

        [ValidateRange(1, 999)]
        [int]$Copies = 1,

        [switch]$NoConfirmation
    )

    # Add the necessary assemblies
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    try {
        # Check what type of data is in the clipboard
        $containsText = [System.Windows.Forms.Clipboard]::ContainsText()
        $containsImage = [System.Windows.Forms.Clipboard]::ContainsImage()

        if (-not ($containsText -or $containsImage)) {
            Write-Output "Clipboard is empty or contains unsupported format. Only text and images are supported."
            return
        }

        # Create a PrintDocument object
        $printDoc = New-Object System.Drawing.Printing.PrintDocument

        # Use exactly the requested number of copies (prevents the print dialog
        # from pre-filling a remembered/driver value like 3 copies)
        $printDoc.PrinterSettings.Copies = $Copies

        if ($containsImage) {
            # Handle image printing
            Write-Output "Image detected in clipboard. Preparing to print..."
            
            # Get the image from clipboard
            $image = [System.Windows.Forms.Clipboard]::GetImage()
            
            # Store the image for use in the PrintPage event
            $script:imageToPrint = $image
            
            # Set up the PrintPage event handler for image
            $printDoc.add_PrintPage({
                param($sender, $eventArgs)
                
                $graphics = $eventArgs.Graphics
                
                # Calculate dimensions to fit image on page while maintaining aspect ratio
                $imageRatio = $script:imageToPrint.Width / $script:imageToPrint.Height
                $pageRatio = $eventArgs.MarginBounds.Width / $eventArgs.MarginBounds.Height
                
                $destRect = New-Object System.Drawing.Rectangle
                
                if ($imageRatio -gt $pageRatio) {
                    # Image is wider than page (relative to height)
                    $destRect.Width = $eventArgs.MarginBounds.Width
                    $destRect.Height = [int]($destRect.Width / $imageRatio)
                    $destRect.X = $eventArgs.MarginBounds.Left
                    $destRect.Y = $eventArgs.MarginBounds.Top + ($eventArgs.MarginBounds.Height - $destRect.Height) / 2
                } else {
                    # Image is taller than page (relative to width)
                    $destRect.Height = $eventArgs.MarginBounds.Height
                    $destRect.Width = [int]($destRect.Height * $imageRatio)
                    $destRect.Y = $eventArgs.MarginBounds.Top
                    $destRect.X = $eventArgs.MarginBounds.Left + ($eventArgs.MarginBounds.Width - $destRect.Width) / 2
                }
                
                # Draw the image on the page
                $graphics.DrawImage($script:imageToPrint, $destRect)
                
                # No more pages
                $eventArgs.HasMorePages = $false
            })
        }
        elseif ($containsText) {
            # Handle text printing
            Write-Output "Text detected in clipboard. Preparing to print..."
            
            # Get the text from clipboard
            $clipboardContent = [System.Windows.Forms.Clipboard]::GetText()
            
            # Store the content for use in the PrintPage event
            $script:textToPrint = $clipboardContent
            $script:currentLine = 0
            $script:lines = $clipboardContent -split "
"
            
            # Set up the PrintPage event handler for text
            $printDoc.add_PrintPage({
                param($sender, $eventArgs)
                
                $font = New-Object System.Drawing.Font("Arial", 10)
                $brush = [System.Drawing.Brushes]::Black
                $yPos = $eventArgs.MarginBounds.Top
                $lineHeight = $font.GetHeight($eventArgs.Graphics)
                $maxWidth = $eventArgs.MarginBounds.Width
                
                # Print each line of text
                for ($i = $script:currentLine; $i -lt $script:lines.Length; $i++) {
                    $line = $script:lines[$i]
                    
                    # Handle long lines by measuring and potentially wrapping text
                    $textSize = $eventArgs.Graphics.MeasureString($line, $font, $maxWidth)
                    
                    # Draw the text - creating a rectangle inline
                    $rect = New-Object System.Drawing.RectangleF($eventArgs.MarginBounds.Left, $yPos, $maxWidth, $textSize.Height)
                    $eventArgs.Graphics.DrawString($line, $font, $brush, $rect)
                    
                    $yPos += $textSize.Height
                    
                    # Check if we've reached the bottom of the page
                    if ($yPos + $lineHeight > $eventArgs.MarginBounds.Bottom) {
                        $script:currentLine = $i + 1
                        $eventArgs.HasMorePages = ($script:currentLine -lt $script:lines.Length)
                        return
                    }
                }
                
                # No more pages
                $eventArgs.HasMorePages = $false
            })
        }

        # Determine orientation: explicit parameter wins; otherwise ask the user
        # (unless printing silently, in which case the printer default is kept)
        if (-not $PSBoundParameters.ContainsKey('Orientation')) {
            if ($NoConfirmation) {
                $Orientation = 'Default'
            } else {
                $answer = Read-Host "Paper orientation? [P]ortrait (Enter for default) or [L]andscape"
                switch -Regex ($answer.Trim().ToLower()) {
                    '^(l|landscape|quer)' { $Orientation = 'Landscape' }
                    default { $Orientation = 'Portrait' }
                }
            }
        }

        if ($Orientation -eq 'Landscape') {
            $printDoc.DefaultPageSettings.Landscape = $true
            Write-Output "Orientation set to Landscape."
        }

        # Print without confirmation if requested
        if ($NoConfirmation) {
            $printDoc.Print()
        } else {
            # Show print dialog (hidden top-most owner form ensures the dialog gets focus)
            $printDialog = New-Object System.Windows.Forms.PrintDialog
            $printDialog.Document = $printDoc
            $owner = New-Object System.Windows.Forms.Form
            $owner.ShowInTaskbar = $false
            $owner.WindowState = [System.Windows.Forms.FormWindowState]::Minimized
            $owner.TopMost = $true
            [void]$owner.Show()
            $owner.Activate()
            $result = $printDialog.ShowDialog($owner)
            $owner.Close()
            $owner.Dispose()
            
            if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
                $printDoc.Print()
            } else {
                Write-Output "Printing canceled by user."
                return
            }
        }
        
        Write-Output "Clipboard content sent to printer."
    }
    catch {
        Write-Error "An error occurred: $_"
    }
}

# Add an option for silent printing without dialog
function Out-ClipboardToPrinterSilent {
    param(
        [ValidateSet('Default', 'Portrait', 'Landscape')]
        [string]$Orientation = 'Default',

        [ValidateRange(1, 999)]
        [int]$Copies = 1
    )
    Out-ClipboardToPrinter -Orientation $Orientation -Copies $Copies -NoConfirmation
}

# Add aliases for convenience
Set-Alias -Name Print-Clipboard -Value Out-ClipboardToPrinter
Set-Alias -Name pclip -Value Out-ClipboardToPrinter
Set-Alias -Name pclips -Value Out-ClipboardToPrinterSilent

# Export functions and aliases
Export-ModuleMember -Function Out-ClipboardToPrinter, Out-ClipboardToPrinterSilent -Alias Print-Clipboard, pclip, pclips
