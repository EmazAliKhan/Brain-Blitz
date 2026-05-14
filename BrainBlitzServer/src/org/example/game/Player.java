package org.example.game;

import java.io.PrintWriter;
import java.net.Socket;

public class Player {
    private String name;
    private Socket socket;
    private PrintWriter out;
    private int score;
    private boolean isReady;
    private boolean isEliminated;
    private String lastAnswer;
    private long answerTime;

    public Player(String name, Socket socket, PrintWriter out) {
        this.name = name;
        this.socket = socket;
        this.out = out;
        this.score = 0;
        this.isReady = false;
        this.isEliminated = false;
        this.answerTime = 0;
    }

    public String getName() { return name; }
    public Socket getSocket() { return socket; }
    public PrintWriter getOut() { return out; }
    public int getScore() { return score; }
    public void addScore(int points) { this.score += points; }
    public boolean isReady() { return isReady; }
    public void setReady(boolean ready) { isReady = ready; }
    public boolean isEliminated() { return isEliminated; }
    public void setEliminated(boolean eliminated) { isEliminated = eliminated; }
    public String getLastAnswer() { return lastAnswer; }
    public void setLastAnswer(String answer) { lastAnswer = answer; }
    public long getAnswerTime() { return answerTime; }
    public void setAnswerTime(long time) { answerTime = time; }

    public void sendMessage(String message) {
        out.println(message);
        out.flush();
    }
}