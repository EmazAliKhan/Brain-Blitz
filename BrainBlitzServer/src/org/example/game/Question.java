package org.example.game;

import org.example.server.ServerConfig;
import java.util.List;

public class Question {
    private int id;
    private String text;
    private String hint;
    private List<String> options;
    private int correctAnswerIndex;
    private String correctAnswer;
    private int points;

    public Question(int id, String text, String hint, List<String> options, int correctAnswerIndex, int points) {
        this.id = id;
        this.text = text;
        this.hint = hint;
        this.options = options;
        this.correctAnswerIndex = correctAnswerIndex;
        this.correctAnswer = options.get(correctAnswerIndex);
        this.points = points;
    }

    public int getId() { return id; }
    public String getText() { return text; }
    public String getHint() { return hint; }
    public List<String> getOptions() { return options; }
    public int getCorrectAnswerIndex() { return correctAnswerIndex; }
    public String getCorrectAnswer() { return correctAnswer; }
    public int getPoints() { return points; }

    public String toJSON() {
        StringBuilder json = new StringBuilder();
        json.append("{");
        json.append("\"type\":\"QUESTION\",");
        json.append("\"id\":").append(id).append(",");
        json.append("\"question\":\"").append(escapeJson(text)).append("\",");
        json.append("\"hint\":\"").append(escapeJson(hint)).append("\",");
        json.append("\"options\":[");
        for (int i = 0; i < options.size(); i++) {
            json.append("\"").append(escapeJson(options.get(i))).append("\"");
            if (i < options.size() - 1) json.append(",");
        }
        json.append("],");
        json.append("\"correctAnswerIndex\":").append(correctAnswerIndex).append(",");  // ✅ ADD THIS LINE
        json.append("\"time\":").append(ServerConfig.QUESTION_TIME_SECONDS);
        json.append("}");
        return json.toString();
    }

    private String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", "\\n")
                .replace("\r", "\\r")
                .replace("\t", "\\t");
    }
}