package formation.j5;

import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

public final class App {
    static HttpServer start(int port) throws IOException {
        var server = HttpServer.create(new InetSocketAddress("0.0.0.0", port), 0);
        server.createContext("/", exchange -> {
            var body = "Bonjour DevOps J5\n".getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().set("Content-Type", "text/plain; charset=utf-8");
            var commit = System.getenv("J5_GIT_COMMIT");
            if (commit != null && !commit.isBlank()) {
                exchange.getResponseHeaders().set("X-J5-Commit", commit);
            }
            exchange.sendResponseHeaders(200, body.length);
            try (var output = exchange.getResponseBody()) {
                output.write(body);
            }
        });
        server.start();
        return server;
    }

    public static void main(String[] args) throws IOException {
        start(8080);
    }
}
