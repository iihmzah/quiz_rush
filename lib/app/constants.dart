// Game rules (see CLAUDE.md business rules).
const questionsPerRound = 10;
const secondsPerQuestion = 15;
const feedbackDuration = Duration(seconds: 1);
const streakThreshold = 3;
const streakMultiplier = 1.5;
const scoreboardLimit = 20;
// Firestore writes wait forever while offline, so give up after this.
const scoreboardSubmitTimeout = Duration(seconds: 10);

// Open Trivia DB allows max 1 request per 5 seconds per IP.
const apiMinInterval = Duration(seconds: 5);

// Open Trivia DB endpoints.
const openTdbQuestionsUrl = 'https://opentdb.com/api.php';
const openTdbCategoriesUrl = 'https://opentdb.com/api_category.php';
const openTdbTokenUrl = 'https://opentdb.com/api_token.php';
