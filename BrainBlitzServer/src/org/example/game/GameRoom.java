package org.example.game;

import org.example.server.ServerConfig;
import org.example.utils.Logger;
import java.util.*;
import java.util.concurrent.*;

public class GameRoom {
    private List<Player> players;
    private int currentRound;
    private boolean gameInProgress;
    private boolean countdownStarted;
    private ScheduledExecutorService scheduler;
    private QuestionBank questionBank;
    private Set<String> survivedPlayers;
    private Question currentQuestion;

    public GameRoom() {
        this.players = Collections.synchronizedList(new ArrayList<>());
        this.currentRound = 1;
        this.gameInProgress = false;
        this.countdownStarted = false;
        this.scheduler = Executors.newScheduledThreadPool(1);
        this.questionBank = new QuestionBank();
        this.survivedPlayers = new HashSet<>();
        this.currentQuestion = null;
    }

    public synchronized void addPlayer(Player player) {
        players.add(player);
        survivedPlayers.add(player.getName());

        broadcastMessage("{\"type\":\"PLAYER_JOINED\",\"name\":\"" + player.getName() +
                "\",\"count\":" + players.size() + "}");
        Logger.info(player.getName() + " joined. Players: " + players.size() + "/" + ServerConfig.TOTAL_PLAYERS);

        if (players.size() == ServerConfig.TOTAL_PLAYERS && !gameInProgress && !countdownStarted) {
            startLobbyCountdown();
        }
    }

    private void startLobbyCountdown() {
        countdownStarted = true;
        Logger.info("Lobby full! Starting countdown...");
        broadcastMessage("{\"type\":\"GAME_START_COUNTDOWN\",\"seconds\":5}");

        scheduler.schedule(() -> {
            if (players.size() == ServerConfig.TOTAL_PLAYERS && !gameInProgress) {
                startGame();
            } else {
                countdownStarted = false;
            }
        }, 5, TimeUnit.SECONDS);
    }

    private void startGame() {
        gameInProgress = true;
        Logger.info("Game starting with " + players.size() + " players!");
        broadcastMessage("{\"type\":\"GAME_START\"}");

        survivedPlayers.clear();
        for (Player p : players) {
            survivedPlayers.add(p.getName());
        }
        Logger.info("Initial survivors: " + survivedPlayers);

        questionBank.resetUsedQuestions();
        Logger.info("Reset used questions for new game");

        scheduler.schedule(this::startRound, 1, TimeUnit.SECONDS);
    }

    private void startRound() {
        if (!gameInProgress) return;

        // Send a test message first
        broadcastMessage("{\"type\":\"TEST\",\"message\":\"Connection is working!\"}");
        Logger.info("Sent TEST message to verify connection");

        currentQuestion = questionBank.getRandomQuestion();
        if (currentQuestion == null) {
            Logger.error("No question available!");
            endGame();
            return;
        }

        Logger.info("Round " + currentRound + " starting");
        Logger.info("Selected random question ID: " + currentQuestion.getId());
        Logger.info("Players in this round: " + survivedPlayers);
        broadcastMessage(currentQuestion.toJSON());

        scheduler.schedule(this::processRoundResults, ServerConfig.QUESTION_TIME_SECONDS, TimeUnit.SECONDS);
    }

    public void receiveAnswer(Player player, String answer, long timeTaken) {
        if (!gameInProgress || player.isEliminated()) return;

        if (currentQuestion == null) {
            Logger.error("No current question available for answer!");
            return;
        }

        boolean isCorrect = answer.equalsIgnoreCase(currentQuestion.getCorrectAnswer());

        if (isCorrect) {
            int points = ServerConfig.POINTS_PER_CORRECT;
            player.addScore(points);
            player.sendMessage("{\"type\":\"ANSWER_RESULT\",\"correct\":true,\"points\":" + points + "}");
            Logger.info(player.getName() + " answered correctly! +" + points + " points");
        } else {
            player.sendMessage("{\"type\":\"ANSWER_RESULT\",\"correct\":false,\"points\":0}");
            Logger.info(player.getName() + " answered incorrectly");
        }

        player.setLastAnswer(answer);
        player.setAnswerTime(timeTaken);
    }

    private void processRoundResults() {
        if (!gameInProgress) return;

        if (currentQuestion == null) {
            Logger.error("No current question for round results!");
            endGame();
            return;
        }

        List<String> correctPlayers = new ArrayList<>();
        List<String> eliminatedPlayers = new ArrayList<>();
        Map<String, Integer> roundPoints = new HashMap<>();
        Map<String, Integer> totalScores = new HashMap<>();

        // Process all players
        for (Player player : players) {
            if (player.isEliminated()) continue;

            String answer = player.getLastAnswer();
            boolean isCorrect = answer != null && answer.equalsIgnoreCase(currentQuestion.getCorrectAnswer());

            if (isCorrect) {
                correctPlayers.add(player.getName());
                int points = ServerConfig.POINTS_PER_CORRECT;
                roundPoints.put(player.getName(), points);
                Logger.info(player.getName() + " survived round " + currentRound);
            } else {
                eliminatedPlayers.add(player.getName());
                player.setEliminated(true);
                survivedPlayers.remove(player.getName());
                Logger.info(player.getName() + " eliminated in round " + currentRound);
            }
            player.setLastAnswer(null);
        }

        // Get TOTAL scores for ALL players
        for (Player player : players) {
            totalScores.put(player.getName(), player.getScore());
        }

        // Build round points JSON
        StringBuilder roundPointsJson = new StringBuilder("{");
        for (Map.Entry<String, Integer> entry : roundPoints.entrySet()) {
            roundPointsJson.append("\"").append(entry.getKey()).append("\":").append(entry.getValue()).append(",");
        }
        if (roundPointsJson.length() > 1) roundPointsJson.deleteCharAt(roundPointsJson.length() - 1);
        roundPointsJson.append("}");

        // Build total scores JSON
        StringBuilder totalScoresJson = new StringBuilder("{");
        for (Map.Entry<String, Integer> entry : totalScores.entrySet()) {
            totalScoresJson.append("\"").append(entry.getKey()).append("\":").append(entry.getValue()).append(",");
        }
        if (totalScoresJson.length() > 1) totalScoresJson.deleteCharAt(totalScoresJson.length() - 1);
        totalScoresJson.append("}");

        // Broadcast round results
        broadcastMessage("{\"type\":\"ROUND_RESULT\",\"correct\":" + jsonArray(correctPlayers) +
                ",\"eliminated\":" + jsonArray(eliminatedPlayers) +
                ",\"survivors\":" + jsonArray(new ArrayList<>(survivedPlayers)) +
                ",\"roundPoints\":" + roundPointsJson.toString() +
                ",\"totalPoints\":" + totalScoresJson.toString() +
                ",\"round\":" + currentRound + "}");

        Logger.info("Round " + currentRound + " completed.");
        Logger.info("Round points: " + roundPointsJson.toString());
        Logger.info("Total scores: " + totalScoresJson.toString());
        Logger.info("Survivors: " + survivedPlayers);
        Logger.info("Eliminated: " + eliminatedPlayers);

        // Check if game should continue
        long activePlayers = players.stream().filter(p -> !p.isEliminated()).count();

        if (activePlayers <= 1 || currentRound >= 5) {
            // ✅ Add 5-second delay before ending game so players can see eliminated players
            Logger.info("Game will end in 5 seconds. Winner will be declared soon.");
            scheduler.schedule(() -> {
                if (gameInProgress) {
                    endGame();
                }
            }, 5, TimeUnit.SECONDS);
        } else {
            currentRound++;
            Logger.info("Moving to round " + currentRound + " in 5 seconds. Survivors: " + survivedPlayers);

            scheduler.schedule(() -> {
                if (gameInProgress) {
                    broadcastMessage("{\"type\":\"NEXT_ROUND\",\"round\":" + currentRound +
                            ",\"survivors\":" + jsonArray(new ArrayList<>(survivedPlayers)) + "}");
                    Logger.info("Sent NEXT_ROUND for round " + currentRound);

                    scheduler.schedule(this::startRound, 1, TimeUnit.SECONDS);
                }
            }, 5, TimeUnit.SECONDS);
        }
    }

    private void endGame() {
        gameInProgress = false;

        Player winner = players.stream()
                .max(Comparator.comparing(Player::getScore))
                .orElse(players.get(0));

        StringBuilder scoresJson = new StringBuilder("{");
        for (Player p : players) {
            scoresJson.append("\"").append(p.getName()).append("\":").append(p.getScore()).append(",");
        }
        if (scoresJson.length() > 1) scoresJson.deleteCharAt(scoresJson.length() - 1);
        scoresJson.append("}");

        broadcastMessage("{\"type\":\"GAME_END\",\"winner\":\"" + winner.getName() +
                "\",\"score\":" + winner.getScore() +
                ",\"scores\":" + scoresJson.toString() + "}");

        Logger.info("Game ended! Winner: " + winner.getName() + " with " + winner.getScore() + " points");
        scheduler.shutdown();
    }

    private void broadcastMessage(String message) {
        synchronized (players) {
            for (Player player : players) {
                player.sendMessage(message);
            }
        }
    }

    private String jsonArray(List<String> items) {
        StringBuilder json = new StringBuilder("[");
        for (int i = 0; i < items.size(); i++) {
            json.append("\"").append(items.get(i)).append("\"");
            if (i < items.size() - 1) json.append(",");
        }
        json.append("]");
        return json.toString();
    }

    public List<String> getPlayerNames() {
        List<String> names = new ArrayList<>();
        synchronized (players) {
            for (Player p : players) {
                names.add(p.getName());
            }
        }
        return names;
    }

    public void setPlayerReady(Player player, boolean ready) {
        player.setReady(ready);
        broadcastMessage("{\"type\":\"PLAYER_READY\",\"name\":\"" + player.getName() + "\",\"ready\":" + ready + "}");

        boolean allReady = players.stream().allMatch(Player::isReady);
        if (allReady && players.size() == ServerConfig.TOTAL_PLAYERS && !gameInProgress && !countdownStarted) {
            startLobbyCountdown();
        }
    }
}