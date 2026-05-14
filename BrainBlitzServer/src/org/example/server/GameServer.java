package org.example.server;

import org.example.game.GameRoom;
import org.example.utils.Logger;
import java.io.IOException;
import java.net.ServerSocket;
import java.net.Socket;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class GameServer {
    private ServerSocket serverSocket;
    private GameRoom gameRoom;
    private ExecutorService threadPool;
    private boolean running;

    public GameServer() {
        this.gameRoom = new GameRoom();
        this.threadPool = Executors.newCachedThreadPool();
        this.running = true;
    }

    public void start() {
        try {
            serverSocket = new ServerSocket(ServerConfig.PORT);
            Logger.info("Brain Blitz Server started on port " + ServerConfig.PORT);
            Logger.info("Waiting for players...");

            while (running) {
                Socket clientSocket = serverSocket.accept();
                ClientHandler handler = new ClientHandler(clientSocket, gameRoom);
                threadPool.execute(handler);
                Logger.info("New client connected from " + clientSocket.getInetAddress());
            }
        } catch (IOException e) {
            Logger.error("Server error: " + e.getMessage());
        } finally {
            shutdown();
        }
    }

    public void shutdown() {
        try {
            running = false;
            if (serverSocket != null && !serverSocket.isClosed()) {
                serverSocket.close();
            }
            threadPool.shutdown();
            Logger.info("Server shutdown");
        } catch (IOException e) {
            Logger.error("Error during shutdown: " + e.getMessage());
        }
    }
}