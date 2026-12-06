# QuizRush user guide

QuizRush is a quick trivia game: 10 questions, 15 seconds each. The faster and the more in a row you answer correctly, the more points you get.

## 1. Start the app

1. Open QuizRush. You see the login screen.
2. Tap **Play as guest** to start at once. A guest gets a name like `Player-A1B2`.
3. Or type an email and password and tap **Sign in**. New here? Tap **No account yet? Create account**, add a display name, then tap **Create account**.
4. The eye icon in the password box shows or hides the password.

> Note: until the app is connected to Firebase (see the README), accounts and the scoreboard only exist inside the running app on your phone.
> Your best score is always kept on the phone.

## 2. Home

Home shows `Hi, <your name>` and **Your best score** (`--` if you have not played yet). Buttons:

- **Play**: choose a category and start a round.
- **Scoreboard**: see the top scores.
- The door icon in the top corner signs you out and returns you to the login screen.

## 3. Play a round

1. Tap **Play**. Choose **Easy**, **Medium** or **Hard** at the top (Medium is selected at first).
2. Tap a category. The quiz opens and says "Getting questions…". The first load can take up to 15 seconds because the question
   server only allows one request every 5 seconds; the screen tells you this under the spinner.
3. Read the question. The ring shows the seconds left. It is green, turns amber at 10 seconds and red at 5 seconds.
4. Tap one of the four answers.
5. The correct answer turns green for 1 second. If you were wrong, your choice turns red and shakes. A line under the answers tells you
   what happened (for example "Correct! +25 points"). Then the next question slides in.
6. If time runs out, it counts as a wrong answer and the correct answer is shown.
7. Press Back during a round and you are asked **Quit this round?** Tap **Stay** to continue (the clock keeps running) or **Quit** to leave. A quit round is not saved.

The top bar shows which question you are on (for example `3 / 10`) and your score. A flame appears when you are on a streak.

## 4. Scoring

- Wrong answer or timeout: **0 points**.
- Correct answer: **10 points + the seconds left** on the clock.
- **Streak bonus:** from the **3rd correct answer in a row**, that answer's points are multiplied by 1.5 (rounded down), and so is every further correct answer in the streak.
  A wrong answer or timeout ends the streak.

Worked example, answering instantly (15 seconds left each time):

| Question | Result | Calculation | Points | Total |
|---|---|---|---:|---:|
| 1 | correct (streak 1) | 10 + 15 | 25 | 25 |
| 2 | correct (streak 2) | 10 + 15 | 25 | 50 |
| 3 | correct (streak 3) | (10 + 15) x 1.5 = 37.5, rounded down | 37 | 87 |

A perfect round where every answer is instant gives 25 + 25 + 8 x 37 = **346 points**. That is close to the practical maximum.

## 5. Results

After question 10 the Results screen shows:

- your score (counting up from 0), accuracy (percent correct) and best streak;
- **New best!** if you beat your previous best for that category and difficulty;
- confetti when you set a new best **or** your accuracy is 70% or more.

Buttons: **Play again** (same category and difficulty), **Scoreboard**, **Home**.

## 6. Scoreboard

Shows the top 20 scores, highest first. The first three get medals. Your own rows are highlighted and marked **(you)**.
Use the **Category** menu to see one category or **All categories**.
If there are no scores yet, you see "No scores yet — be the first!".

## 7. Dark mode and motion settings

The app follows your phone's light or dark setting. If you turn on "Remove animations" in the phone's accessibility settings,
the app skips the slide, shake, count-up and confetti. Everything still works.

## 8. Messages and what to do

| Message you see | Where | What it means | What to do |
|---|---|---|---|
| No internet connection. Check your connection and try again. | Categories, Quiz loading, sign-in | The phone could not reach the server (offline, or no answer within 10 seconds). | Check Wi-Fi or mobile data, then tap **Retry**. |
| The quiz server is busy. Wait a few seconds and try again. | Quiz loading | Open Trivia DB said you asked too often. | Wait about 5-10 seconds and tap **Retry**. |
| Not enough questions for this category and difficulty. Try another combination. | Quiz loading | That category has too few questions at that difficulty. | Go back and pick another category or difficulty. |
| Something went wrong loading questions. Please try again. | Quiz loading, Categories | Any other server problem (bad answer from the server, or the question list for your session ran out and could not be fixed). | Tap **Retry**. If it keeps happening, wait a minute. |
| Something went wrong. Please try again. | Scoreboard | The scoreboard failed in an unexpected way. | Tap **Retry**. |
| Couldn't reach the scoreboard. Your score is saved on this phone. | Results (warning), Scoreboard | The online scoreboard could not be reached or took longer than 10 seconds. Your best score is still stored locally. | Check your connection. Your score is safe on the phone. |
| Couldn't save your score on this phone. | Results (warning) | The phone's storage refused the write. | Free some space or restart the app and play again. |
| Wrong email or password. | Login | Email unknown or password wrong (the app does not say which, on purpose). | Check both and try again. |
| An account with this email already exists. | Login (create account) | You already registered this email. | Tap **Sign in** instead. |
| Password must be at least 6 characters. | Login | The password is too short. | Use 6 or more characters. |
| That email address doesn't look right. | Login | The email is not shaped like `name@site.com`. | Fix the email. |
| Enter your email. / Enter your password. / Enter a display name. | Login form | A required box is empty. | Fill it in. |
| Sign-in failed. Please try again. | Login | Any other sign-in problem. | Try again, or use **Play as guest**. |
| Quit this round? Your score for this round will not be saved. | Quiz (dialog) | You pressed Back during a round. | **Stay** to continue or **Quit** to leave. |
| Saving your score… | Results | The score is being stored. | Wait a moment. |
