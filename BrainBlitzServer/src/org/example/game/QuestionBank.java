package org.example.game;

import org.example.utils.Logger;
import java.io.*;
import java.util.*;

public class QuestionBank {
    private List<Question> questions;
    private Random random;
    private List<Integer> usedQuestions; // Track used questions to avoid repeats

    public QuestionBank() {
        this.questions = new ArrayList<>();
        this.random = new Random();
        this.usedQuestions = new ArrayList<>();
        loadQuestionsFromFile();

        if (questions.isEmpty()) {
            Logger.error("No questions loaded! Server cannot function properly.");
        } else {
            Logger.info("Loaded " + questions.size() + " questions");
        }
    }

    private void loadQuestionsFromFile() {
        // Try to find questions.txt
        String[] possiblePaths = {
                "src/org/example/questions.txt",           // Standard location
                "questions.txt",                            // Current directory
                "./src/org/example/questions.txt",          // Relative path
                "../src/org/example/questions.txt"          // Parent directory
        };

        for (String path : possiblePaths) {
            File file = new File(path);
            if (file.exists()) {
                Logger.info("Found questions file: " + file.getAbsolutePath());
                try (BufferedReader reader = new BufferedReader(new FileReader(file))) {
                    String line;
                    int lineNumber = 0;
                    while ((line = reader.readLine()) != null) {
                        lineNumber++;
                        line = line.trim();
                        if (!line.isEmpty()) {
                            parseQuestionLine(line, lineNumber);
                        }
                    }
                    return; // Exit after successful load
                } catch (IOException e) {
                    Logger.error("Error reading file: " + e.getMessage());
                }
            }
        }

        Logger.error("questions.txt not found in any location!");
    }

    private void parseQuestionLine(String line, int lineNumber) {
        try {
            String[] parts = line.split("\\|");
            if (parts.length < 9) {
                Logger.error("Line " + lineNumber + ": Invalid format (expected 9 fields, got " + parts.length + ")");
                return;
            }

            int id = Integer.parseInt(parts[0].trim());
            String text = parts[1].trim();
            String hint = parts[2].trim();

            List<String> options = new ArrayList<>();
            for (int i = 3; i <= 6; i++) {
                if (i < parts.length) {
                    options.add(parts[i].trim());
                }
            }

            int correctAnswerIndex = Integer.parseInt(parts[7].trim());
            int points = Integer.parseInt(parts[8].trim());

            questions.add(new Question(id, text, hint, options, correctAnswerIndex, points));
            Logger.debug("Loaded question " + id + ": " + text.substring(0, Math.min(50, text.length())) + "...");

        } catch (NumberFormatException e) {
            Logger.error("Line " + lineNumber + ": Invalid number format - " + e.getMessage());
        } catch (Exception e) {
            Logger.error("Line " + lineNumber + ": Error parsing - " + e.getMessage());
        }
    }

    // ✅ NEW METHOD: Get random question that hasn't been used yet
    public Question getRandomQuestion() {
        if (questions.isEmpty()) {
            Logger.error("No questions available!");
            return null;
        }

        // If all questions have been used, reset used questions list
        if (usedQuestions.size() >= questions.size()) {
            Logger.info("All questions have been used. Resetting for next rounds.");
            usedQuestions.clear();
        }

        // Get available questions (not used yet)
        List<Question> availableQuestions = new ArrayList<>();
        for (int i = 0; i < questions.size(); i++) {
            if (!usedQuestions.contains(i)) {
                availableQuestions.add(questions.get(i));
            }
        }

        // Select random question from available ones
        int randomIndex = random.nextInt(availableQuestions.size());
        Question selected = availableQuestions.get(randomIndex);

        // Mark this question as used
        int originalIndex = questions.indexOf(selected);
        usedQuestions.add(originalIndex);

        Logger.info("Selected random question: ID " + selected.getId() +
                " (Used: " + usedQuestions.size() + "/" + questions.size() + ")");

        return selected;
    }

    // ✅ Keep the original method for compatibility (now returns random)
    public Question getQuestion(int round) {
        return getRandomQuestion();
    }

    // ✅ Reset used questions (call when starting new game)
    public void resetUsedQuestions() {
        usedQuestions.clear();
        Logger.info("Reset used questions list");
    }

    public int getTotalQuestions() {
        return questions.size();
    }
}