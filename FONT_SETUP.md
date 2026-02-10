# Bebas Neue Font Setup

The app uses Bebas Neue for the greeting header to match Mindscapes. Here's how to add it:

## Step 1: Download Bebas Neue

1. Go to: https://fonts.google.com/specimen/Bebas+Neue
2. Click "Download family" button
3. Extract the zip file
4. Find `BebasNeue-Regular.ttf` in the extracted folder

## Step 2: Add Font to Xcode

1. Drag `BebasNeue-Regular.ttf` into your Xcode project
2. **Important**: In the dialog that appears:
   - ✅ Check "Copy items if needed"
   - ✅ Make sure "Today" target is checked
   - Click "Finish"

3. Verify the font is in your project:
   - Select `BebasNeue-Regular.ttf` in the file navigator
   - Look at File Inspector (right panel)
   - Under "Target Membership", make sure "Today" is checked

## Step 3: Register Font in Info.plist

The Info.plist already has this configured:

```xml
<key>UIAppFonts</key>
<array>
    <string>BebasNeue-Regular.ttf</string>
</array>
```

If you're manually adding it:
1. Open Info.plist
2. Right-click → Add Row
3. Key: `Fonts provided by application`
4. Expand the array (▶ icon)
5. Add item: `BebasNeue-Regular.ttf`

## Step 4: Build and Run

1. Clean Build Folder (Shift+Cmd+K)
2. Build (Cmd+B)
3. Run (Cmd+R)

The greeting "Good morning, [Name]" should now use Bebas Neue font!

## Troubleshooting

### Font not appearing (still using system font)

**Check Target Membership:**
1. Select `BebasNeue-Regular.ttf` in navigator
2. File Inspector → Target Membership
3. Make sure "Today" is checked

**Check Info.plist:**
1. Make sure `UIAppFonts` array exists
2. Make sure `BebasNeue-Regular.ttf` is in the array
3. Spelling must be EXACT (case-sensitive)

**Clean and Rebuild:**
1. Product → Clean Build Folder
2. Delete app from simulator/device
3. Build and run again

### "File not found" error

The font file must be:
- ✅ In your Xcode project
- ✅ Added to the Today target
- ✅ Listed in Info.plist UIAppFonts array
- ✅ Copied to bundle (not just referenced)

### Want to verify font is loaded?

Add this code temporarily to test:

```swift
// In DashboardView.onAppear
let familyNames = UIFont.familyNames
for family in familyNames {
    print("Family: \(family)")
    let fontNames = UIFont.fontNames(forFamilyName: family)
    for font in fontNames {
        print("  - \(font)")
    }
}
// Look for "Bebas Neue" in console output
```

## Alternative: Skip the Font

If you don't want to deal with font setup, the app works fine with the system font. Just change this line in `DashboardView.swift`:

```swift
// Change from:
.font(.custom("BebasNeue-Regular", size: 42))

// To:
.font(.system(size: 42, weight: .bold))
```

The app will look slightly different but still great!

## Font License

Bebas Neue is free and open source (SIL Open Font License). You can use it in your app without issues.

## What Uses This Font?

Only the greeting header uses Bebas Neue:
- "Good morning, [Name]"
- "Good afternoon, [Name]"
- "Good evening, [Name]"

Everything else uses the system font.
