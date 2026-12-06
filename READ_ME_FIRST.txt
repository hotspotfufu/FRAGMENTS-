HOW TO UPLOAD (GitHub website)

Every round: be on the MAIN repo page (top shows just "FRAGMENTS- /"),
click Add file > Upload files.

IMPORTANT: double-click INTO each Upload folder first, press Ctrl+A there,
and drag what's inside. Never drag the Upload_ folder itself.

Round 1: inside Upload_1, Ctrl+A, drag, Commit changes.
Round 2: inside Upload_2, Ctrl+A (the "assets" folder), drag, Commit changes.
Round 3: inside Upload_3, Ctrl+A (the "assets" folder), drag, Commit changes.
Round 4: inside Upload_4, Ctrl+A (the "assets" folder), drag, Commit changes.
GitHub merges rounds 2-4 into the same "assets" folder.

Then: Add file > Create new file, name it exactly
  .github/workflows/build-web.yml
and paste the contents of WORKFLOW_build-web.yml.txt. Commit changes.

Finally: Settings > Pages > Source = GitHub Actions, then Actions > Build web version > Run workflow.
