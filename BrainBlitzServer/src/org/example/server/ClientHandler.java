package org.example.server;

import org.example.game.GameRoom;
import org.example.game.Player;
import org.example.utils.Logger;
import java.io.*;
import java.net.Socket;
import java.util.List;

public class ClientHandler implements Runnable {
    private Socket socket;
    private GameRoom gameRoom;
    private BufferedReader in;
    private PrintWriter out;
    private Player player;
    private boolean running;

    public ClientHandler(Socket socket, GameRoom gameRoom) {
        this.socket = socket;
        this.gameRoom = gameRoom;
        this.running = true;

        try {
            this.in = new BufferedReader(new InputStreamReader(socket.getInputStream()));
            this.out = new PrintWriter(socket.getOutputStream(), true);
        } catch (IOException e) {
            Logger.error("Error creating streams: " + e.getMessage());
        }
    }

    @Override
    public void run() {
        try {
            String joinMessage = in.readLine();
            if (joinMessage != null && joinMessage.contains("\"type\":\"JOIN\"")) {
                String playerName = extractValue(joinMessage, "name");
                player = new Player(playerName, socket, out);

                //  addPlayer returns false if rejected (game in progress or duplicate name).
                // In that case addPlayer already sent GAME_IN_PROGRESS / ERROR to the client.
                boolean accepted = gameRoom.addPlayer(player);

                if (!accepted) {
                    Logger.info("Join rejected for " + playerName + " — closing connection");
                    // Do NOT send PLAYER_LIST, do NOT enter the message loop.
                    return;
                }

                Logger.info("Player " + playerName + " connected");

                // Send current player list to the new player (this is the client's "ack")
                sendPlayerList();

                // Also send the new player's own ready status
                player.sendMessage("{\"type\":\"PLAYER_READY\",\"name\":\"" + playerName + "\",\"ready\":true}");

                String inputLine;
                while (running && (inputLine = in.readLine()) != null) {
                    processMessage(inputLine);
                }
            }
        } catch (IOException e) {
            Logger.error("Client disconnected: " + e.getMessage());
        } catch (Exception e) {
            Logger.error("Unexpected error: " + e.getMessage());
            e.printStackTrace();
        } finally {
            cleanup();
        }
    }

    private void sendPlayerList() {
        List<String> playerNames = gameRoom.getPlayerNames();
        StringBuilder playerListJson = new StringBuilder("[");
        for (int i = 0; i < playerNames.size(); i++) {
            playerListJson.append("\"").append(playerNames.get(i)).append("\"");
            if (i < playerNames.size() - 1) playerListJson.append(",");
        }
        playerListJson.append("]");

        String message = "{\"type\":\"PLAYER_LIST\",\"players\":" + playerListJson.toString() + "}";
        player.sendMessage(message);
        Logger.info("Sent player list to " + player.getName() + ": " + playerNames);
    }

    private void processMessage(String message) {
        try {
            if (message.contains("\"type\":\"READY\"")) {
                boolean ready = message.contains("\"ready\":true");
                gameRoom.setPlayerReady(player, ready);
                Logger.info(player.getName() + (ready ? " is ready" : " cancelled ready"));
            }
            else if (message.contains("\"type\":\"ANSWER\"")) {
                String answer = extractValue(message, "answer");
                long timeTaken = Long.parseLong(extractValue(message, "timeTaken"));
                Logger.info("Received answer from " + player.getName() + ": " + answer);
                gameRoom.receiveAnswer(player, answer, timeTaken);
            }
            else if (message.contains("\"type\":\"GET_PLAYERS\"")) {
                sendPlayerList();
                Logger.info("Sent player list to " + player.getName() + " (requested)");
            }
        } catch (Exception e) {
            Logger.error("Error processing message: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private String extractValue(String message, String key) {
        try {
            String search = "\"" + key + "\":\"";
            int start = message.indexOf(search);
            if (start == -1) {
                search = "\"" + key + "\":";
                start = message.indexOf(search);
                if (start != -1) {
                    start += search.length();
                    int end = message.indexOf(",", start);
                    if (end == -1) end = message.indexOf("}", start);
                    return message.substring(start, end);
                }
                return "";
            }
            start += search.length();
            int end = message.indexOf("\"", start);
            return message.substring(start, end);
        } catch (Exception e) {
            Logger.error("Error extracting value for key: " + key);
            return "";
        }
    }

    private void cleanup() {
        try {
            running = false;
            if (in != null) in.close();
            if (out != null) out.close();
            if (socket != null) socket.close();

            //  Notify GameRoom so the player is removed / eliminated on disconnect
            if (player != null) {
                gameRoom.removePlayer(player);
            }

            Logger.info("Cleaned up connection for " + (player != null ? player.getName() : "unknown"));
        } catch (IOException e) {
            Logger.error("Error closing connection: " + e.getMessage());
        }
    }
}
