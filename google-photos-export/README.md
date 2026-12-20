# Google Photos Bulk Export & Safe Removal Guide

Use this checklist to export your entire Google Photos library via Google Takeout, verify your local backup, optionally restore original EXIF metadata from `.json` sidecars, and safely delete the cloud copies without losing local files on your devices.

---

## Phase 1: Request a Bulk Export (Google Takeout)

1. Go to [Google Takeout](https://google.com) and sign in to the Google account containing your photos.
2. Under **Select data to include**, click **Deselect all**.
3. Scroll down and check **Google Photos**.
4. *(Optional)* Click **All photo albums included** if you want to filter specific year folders or albums instead of exporting everything. Click **OK**.
5. Scroll to the bottom and click **Next step**.
6. Configure your delivery settings:
   - **Transfer to:** Select **Send download link via email** (or choose a cloud destination if preferred).
   - **Frequency:** Select **Export once**.
   - **File type:** Select `.zip` (best cross-platform compatibility).
   - **File size:** Select `10 GB` or `50 GB` if your library is large to minimize the number of split archives. *(Note: Archives larger than 2 GB use Zip64; most modern OS extractors handle this natively).*
7. Click **Create export**.

---

## Phase 2: Download & Extract Your Archives

1. Wait for the email from Google Takeout confirming your export is ready (this can take anywhere from a few minutes to several hours depending on library size).
2. Download **all** `.zip` parts into a single folder before the expiration date listed in the email (typically 7 days).
3. Extract every archive into one combined destination folder so split albums merge cleanly:
   - **Linux / macOS (Terminal):**
     ```bash
     mkdir -p ~/GooglePhotos_Backup
     unzip 'takeout-*.zip' -d ~/GooglePhotos_Backup
     ```
     *(Tip: If prompted to overwrite duplicate metadata or folder entries, choose `[A]ll` or run `unzip -o 'takeout-*.zip' -d ~/GooglePhotos_Backup`).*
   - **Windows (PowerShell):**
     ```powershell
     New-Item -ItemType Directory -Force -Path "\$HOME\GooglePhotos_Backup"
     Get-ChildItem -Filter "takeout-*.zip" | Expand-Archive -DestinationPath "\$HOME\GooglePhotos_Backup" -Force
     ```
   - **GUI (All OS):** Select all `.zip` files, extract them to the same target directory, and choose **Merge** / **Replace** if prompted on folder collisions.

---

## Phase 3: *(Optional)* Merge `.json` Metadata Back into Your Media

Google Takeout strips some edits/timestamps from exported files and places the original capture dates, GPS coordinates, and descriptions into matching `.json` sidecar files.

### Option A: Automated Tool (`google-photos-takeout-helper`) — Easiest Cross-Platform Method
A dedicated community CLI tool (`gpth`) matches `.json` files (including truncated filenames), writes EXIF timestamps/GPS data, removes duplicates, and organizes photos chronologically.

1. Download the binary for **Linux**, **macOS**, or **Windows** from the [Google Photos Takeout Helper GitHub Releases](https://github.com).
2. Run it against your extracted Takeout directory:
   - **Linux / macOS:**
     ```bash
     chmod +x ./gpth-linux-x64
     ./gpth-linux-x64 -i ~/GooglePhotos_Backup/Takeout/Google\ Photos -o ~/GooglePhotos_Clean
     ```
   - **Windows (PowerShell):**
     ```powershell
     .\gpth-windows-x64.exe -i "\(HOME\GooglePhotos_Backup\Takeout\Google Photos" -o "\)HOME\GooglePhotos_Clean"
     ```
3. Follow the interactive prompts to choose folder organization (e.g., `year/month` or `all-in-one`) and whether to delete or keep the `.json` files afterward.

### Option B: Manual Command-Line Merge (`exiftool`)
If you prefer a standard package-manager tool to write `DateTimeOriginal`, GPS, and descriptions directly into your images in place:

1. Install **ExifTool**:
   - **Linux (Debian/Ubuntu):** `sudo apt install libimage-exiftool-perl`
   - **Linux (Arch/Fedora):** `sudo pacman -S perl-image-exiftool` / `sudo dnf install perl-Image-ExifTool`
   - **macOS (Homebrew):** `brew install exiftool`
   - **Windows (Winget / Scoop):** `winget install OliverBetz.ExifTool` or `scoop install exiftool`
2. Run ExifTool recursively on your extracted `Google Photos` folder:
   ```bash
   exiftool -r -d %s -tagsfromfile "%d/%F.json" \
     "-GPSAltitude<GeoDataAltitude" \
     "-GPSLatitude<GeoDataLatitude" \
     "-GPSLongitude<GeoDataLongitude" \
     "-Keywords<Tags" \
     "-Subject<Tags" \
     "-Caption-Abstract<Description" \
     "-ImageDescription<Description" \
     "-DateTimeOriginal<PhotoTakenTimeTimestamp" \
     -ext "*" -overwrite_original ~/GooglePhotos_Backup/Takeout/Google\ Photos
   ```
   *(Note: Google Takeout occasionally truncates `.json` filenames on very long file names; if any files are skipped, run a second pass matching `"%d/%F*.json"` or use Option A).*

---

## Phase 4: Verify Your Local Backup

Before deleting anything from Google Photos:
1. Check that the total file count and folder size locally roughly match what you expect from your Google account.
2. Open a sample of photos and videos across different years to confirm they play/render properly and show the right dates.
3. Back up this verified folder to a second drive or NAS if it is your only copy.

---

## Phase 5: Pause Sync Before Deleting

> **Warning:** Deleting a backed-up photo from Google Photos on the web will also delete the local copy on any phone or tablet where Backup/Sync is still turned on.

1. Open the **Google Photos** app on every phone or tablet signed into this account.
2. Tap your **Profile picture / Initials** in the top-right corner.
3. Tap **Google Photos settings** → **Backup**.
4. Toggle **Backup** **OFF** on every synced device.

---

## Phase 6: Remove Images from Google Photos

### Step 1: Move Photos to Trash
1. Open [Google Photos](https://google.com) in a desktop web browser.
2. Hover over the first photo you want to delete and click the **checkmark** in its top-left corner.
3. Scroll down to the bottom of the range you want to remove, hold the **`Shift`** key, and click the checkmark on the last photo to select the entire batch.
4. Click the **Trash icon** in the top-right corner and confirm **Move to trash**.
   - *Note:* If you have thousands of photos, delete in batches (e.g., a few thousand at a time) so the browser remains responsive.

### Step 2: Permanently Empty Trash (Reclaim Storage)
Items in Trash still count toward your Google Account storage until permanently deleted or 60 days pass.

1. In the left sidebar of [Google Photos](https://google.com), click **Trash**.
2. Do one final sanity check that your local backup is complete and intact.
3. Click **Empty trash** in the top-right corner, then click **Empty trash** again to confirm.
4. *(Optional)* Check [Google One Storage](https://google.com) after a few minutes to verify your freed storage quota.

---

## Appendix: Ephemeral Nix Shell Environments

If you are using Nix or NixOS, you can load all extraction, metadata, and verification utilities into a temporary shell without permanently installing them.

### Option 1: One-Liner (`nix shell` with Flakes)
Run this directly in your terminal to spawn a shell with `unzip`, `p7zip`, `exiftool`, `jq`, and `rsync`:

```bash
nix shell nixpkgs#unzip nixpkgs#p7zip nixpkgs#exiftool nixpkgs#jq nixpkgs#rsync
```

### Option 2: Declarative `shell.nix`
Save this file as `shell.nix` in your working backup directory and run `nix-shell`:

```nix
{ pkgs ? import <nixpkgs> {} }:

pkgs.mkShell {
  name = "google-photos-takeout-env";

  buildInputs = with pkgs; [
    unzip       # Extract standard Takeout .zip archives
    p7zip       # Alternative extractor for large Zip64 archives (7z x)
    exiftool    # Write .json sidecar timestamps and GPS data back into media
    jq          # Inspect or debug Takeout .json metadata files
    rsync       # Safely mirror verified backups to external drives or a NAS
    fdupes      # Optional: find and clean up duplicate media files
  ];

  shellHook = ''
    echo "Google Photos Takeout environment ready."
    echo "Available tools: unzip, 7z, exiftool, jq, rsync, fdupes"
  '';
}
```
