HOW TO UPLOAD (GitHub website)

Do these three rounds IN ORDER. Every round: be on the MAIN repo page
(top of the page shows just "FRAGMENTS- /"), then Add file > Upload files.

Round 1: open Upload_1, press Ctrl+A, drag everything onto GitHub, Commit changes.
Round 2: open Upload_2, press Ctrl+A (selects the "assets" folder), drag it in, Commit changes.
Round 3: open Upload_3, press Ctrl+A (selects the "assets" folder), drag it in, Commit changes.
         GitHub merges it into the same "assets" folder from round 2.

Then: Add file > Create new file, name it exactly
  .github/workflows/build-web.yml
and paste the contents of WORKFLOW_build-web.yml.txt. Commit changes.

Finally: Settings > Pages > Source = GitHub Actions, then Actions > Build web version > Run workflow.
