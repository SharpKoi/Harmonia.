# Harmonia - A Modern Tag-based Music Player
## TL;DR
- I almost have no experience or solid knowledges in Flutter development. The codes are mostly produced by LLM.
- I acknowledge that I engaged the programming in a bit, mainly for improving UI/UX.
- Even though I didn't test how well LLM would work if no refactoring engaged in, I assume that LLM has its limit to develop in a complex project so I often ask him to refactor the project for more readibility and maintainability.
- I'm not sure how much a developer needs to implement a well-done application by purely prompting LLM, but I believe that basic CS related knowledges(DS, Alg, Big-O, OS, debugger, ...etc), at least one programming language, and some basic aesthetic sense are the minimal requirements after the vibe coding work's done.
- I keep switching my language between English and Chinese and found it just works really smoothly.
- Cursor AI is surprisingly good at understanding a bundle of requirements I threw to it, and implements them very well. I'll say if we are dreamers then LLM is the dream builder.

## Daily Development Notes
### Day 1 - Implement Music Library UI
- Implement the music library page UI components
    - The search box
    - The tags selector
    - The Musics list
    - The Music Tile, containing the title, author, tags, 3 right-side buttons
- Used tools
    - I used `gpt-4o` to design and draw the UI page for me
    - I used `cursor-ai` to craft the whole flutter project
- Side notes
    - The styles of the UI `gpt-4o` generated are varying among every prompts. To constraint the gpt to generate an unified UI style, I uploaded the variant that I love the most and prompted gpt to strictly follow the given style to modify or extend other components. It then works well.
### Day 2 - Implement Music Importing
- Implement the function fo importing musics
    - Import musics from a folder or single files to library
    - Identify the correct absolute path for each imported music
    - Avoid duplicated imports
- Used tools
    - `cursor-ai`
    - `gemini-cli`(just tried it a bit but feels good)
- Side notes
    - Cursor failed(or is hard) to identify and fix certain errors. For example, CursorAI failed to fix the duplicated imports. It kept modifying the program for many times but still couldn't solve it. The problem was actually from the `file_picker` package, which uses cache path containing random numbers as the file path so that the program couldn't identify the duplicated imports by the cached path. 
    - Based on the observation above, we can see that cursor still couldn't deeply dig the root cause out, keeping guessing and retrying the same fixes instead of finding the reason by debugger or browser. The following conclusion could be therefore made:
        - A user without any knowledges about CS or App dev is mostly impossible to create such a well-done app, unless they know that some errors are specifically from the third-party packages, or know how to smartly leverage debuggers to identify the bugs.
        - What I guess is, a user with no CS knowledges still has an odd to successfully resolve all possible issues by forcing the LLM to print all variables at certain steps so that LLM might have a chance to identify specific, non-intuitive bugs. This still requires the user to at least know that most bugs can be identified from variables inspection as long as you have the required domain knowledges(LLM).
    - I didn't use LLM to setup elements that Flutter requires. I couldn't estimate how long it'll take if the setup process was also handled by cursor ai.
## Day 3 - Implement Tags & Tags Filtering
- Implement the tag model and the feature of filtering music by tags
    - The tag data model
    - The tag filtering dialog
    - The tag filtering logic
- Used tools
    - `cursor-ai`

## Day 4 - Implement Music Editing
- Implement the music editing feature
    - A dialog for user to edit music's title, artist, and tags
    - A dialog for user to add/remove/create tags of the music
- Used tools
    - `cursor-ai`
- Side notes
    - Cursor AI is surprisingly good at understanding a bundle of requirements I threw to it, and implements them very well.
    - Cursor AI can analyze error messages in logs to pinpoint exactly where the code went wrong, and then conduct self-correction.
    - Cursor AI can produce redudant variables or functions in order to fulfill my requirements beyond the current design.
        - For example, when I asked Cursor AI to remove the tag from the gridview at the meantime the user deletes it, it produces a variable `tempDeletedTags` to store the deleted tags and updates the gridview based on the "temp" variable. This is unnecessary because we are using stateful builder which can directly reflect the changes by updating the state.

## Day 5 - Implement Music Playing
- Implement music playing function
    - A play queue
    - A background music player
    - A music play control pane at the bottom

## Day 6 - Music Play Page
- Implement the music play page
    - play control area
    - lyrics display

## Day 7 - Play Queue Page
- Implement play queue visualization


## Day 8~ - Refactor
- Refactor music file import feature
- Refactor tags related features
