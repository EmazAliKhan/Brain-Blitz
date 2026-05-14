package org.example.server;

public class ServerConfig {
    public static final int PORT = 8080;
    public static int TOTAL_PLAYERS = 2;  // Default, can be changed
   // public static final int MIN_PLAYERS = 1;
   // public static final int COUNTDOWN_SECONDS = 5;
    public static final int QUESTION_TIME_SECONDS = 60;
    public static final int POINTS_PER_CORRECT = 100;

    // Method to set player count (can be called from frontend)
    public static void setTotalPlayers(int count) {
        TOTAL_PLAYERS = count;
        System.out.println("Player count set to: " + TOTAL_PLAYERS);
    }
}