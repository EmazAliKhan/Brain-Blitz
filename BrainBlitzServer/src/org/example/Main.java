package org.example;

import org.example.server.GameServer;
import org.example.utils.Logger;

public class Main {
    public static void main(String[] args) {
        Logger.info("Starting Brain Blitz Server...");
        GameServer server = new GameServer();
        server.start();
       }
}